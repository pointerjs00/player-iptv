import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../dados/biblioteca.dart';
import '../dados/preferencias.dart';
import '../modelo/canal.dart';
import '../modelo/conta.dart';
import '../rede/http.dart';
import 'estado.dart';
import 'verificador.dart';
import 'video.dart' show AmostraVideo, amostraZona;

/// Corre verificações e guarda os resultados na coleção verificada, como a `Analise` do Python:
/// - no máximo `workers` ao mesmo tempo, um MAC de cada vez, preferindo servidores que não
///   estejam já a ser testados, e um pedido de cada vez por servidor;
/// - a ordem é a do último resultado: as que funcionavam, as nunca verificadas, as inconclusivas
///   e as que não funcionavam;
/// - aprende com cada servidor: se várias contas dele ficaram inconclusivas e quase nenhuma funcionou,
///   as outras ficam para o fim e testam-se uma só vez, sem insistir ([soDificeis]);
/// - as inconclusivas cujo motivo pode mudar voltam a ser testadas (com o dobro do tempo) quando
///   não há primeiras voltas para começar; a 2.ª volta continua onde a 1.ª ficou
///   ([ProgressoVerificacao]) e só espera uma pausa se o servidor recusou por limite;
/// - cada volta de uma conta tem um limite de tempo;
/// - pode-se juntar listas à fila a meio e cancelar uma só sem parar as outras;
/// - em pausa não corre nada: as que estavam a meio voltam ao início da fila e continuam depois
///   de onde ficaram.
class ServicoVerificacao extends ChangeNotifier {
  ServicoVerificacao(this.biblioteca,
      {ColecaoListas? colecao, Verificador? verificador, int? workers, RitmoHost? ritmo,
      this.preferencias, this.aoLerCanais, DateTime Function()? agora, bool? computador})
      : _computador = computador ?? Platform.isWindows,
        _workers = workers, // ignore: prefer_initializing_formals
        colecao = colecao ?? biblioteca,
        verificador = verificador ?? Verificador(),
        ritmo = ritmo ?? RitmoHost(),
        _agora = agora ?? DateTime.now;

  /// Dá os canais de teste.
  final Biblioteca biblioteca;

  /// Onde se gravam os resultados (o Gestor na app; a biblioteca por omissão).
  final ColecaoListas colecao;

  /// Recebe os canais que a verificação leu de uma lista que funciona ou ficou inconclusiva (uma
  /// vez por lista, só se vieram todos), para não ser preciso pedi-los outra vez.
  final Future<void> Function(Lista lista, ConteudoLista conteudo)? aoLerCanais;
  final Verificador verificador;
  final int? _workers;

  /// Quantas listas correm ao mesmo tempo: o valor dado ou o das Definições (lido a cada
  /// `_servir`: baixá-lo não cancela as que correm, só atrasa as novas).
  /// No computador, com muitas listas e sem ninguém ter escolhido outro número, são o dobro.
  int get workers {
    final n = _normais;
    return _aVer == null ? n : min(n, _maxAoVer);
  }

  int get _normais {
    final n = _workers ?? _opcoes.listasEmSimultaneo;
    return _workers == null && _computador && total > muitasListas && n == Preferencias.padraoListasEmSimultaneo
        ? n * 2
        : n;
  }

  /// Quantas ao mesmo tempo enquanto se vê um canal.
  static const _maxAoVer = 4;

  /// A conta do canal que se está a ver (null = nenhum).
  Conta? get aVer => _aVer;
  Conta? _aVer;

  /// Está a ver-se um canal desta conta: as listas do servidor e do MAC dela esperam (as que estavam a
  /// meio voltam ao início da fila) e as outras continuam, mais devagar. Null = já não se vê nada.
  void verCanalDe(Conta? c) {
    if (c == _aVer) return;
    _aVer = c;
    for (final t in _emCurso) {
      if (_reservada(t.lista.conta)) _interromper(t);
    }
    notifyListeners();
    _servir();
  }

  bool _reservada(Conta c) {
    final v = _aVer;
    return v != null && (_host(c) == _host(v) || (_mac(v).isNotEmpty && _mac(c) == _mac(v)));
  }

  /// Só faltam as do servidor do canal que se está a ver.
  bool get esperaPeloCanal =>
      _aVer != null && ocupado && _emCurso.isEmpty && [..._fila, ..._reteste].every((t) => _reservada(t.lista.conta));

  final bool _computador;

  /// A partir de quantas são «muitas listas» (também para a meta de «Atualizar tudo»).
  static const muitasListas = 200;

  /// Um pedido de cada vez por servidor, partilhado por todas as verificações.
  final RitmoHost ritmo;

  /// As definições (por omissão as da app).
  final Preferencias? preferencias;

  /// O relógio da estimativa (trocável nos testes).
  final DateTime Function() _agora;

  Preferencias get _opcoes => preferencias ?? Preferencias.atual;

  /// O tempo limite de cada canal, das Definições (lido a cada volta: mudar vale logo).
  Duration get _timeout => Duration(seconds: _opcoes.timeoutVerificacao);

  /// O tempo limite de cada lista (todos os canais de teste), das Definições.
  Duration get _limiteLista => Duration(seconds: _opcoes.tempoLimiteLista);

  /// id da lista -> o passo em curso ("a pedir os canais", "na fila"...).
  final passos = <String, String>{};
  final _fila = <_Tarefa>[];
  final _reteste = <_Tarefa>[];
  final _emCurso = <_Tarefa>{};
  final _macsOcupados = <String>{};
  final _hostsOcupados = <String, int>{};
  int _aCorrer = 0;
  Cancelamento _cancelamento = Cancelamento();
  int feitas = 0, total = 0;

  /// Os ids das listas que acabaram na última ronda, pela ordem em que acabaram (o ecrã da
  /// verificação mostra o resultado de cada uma). Fica depois de a ronda acabar e só se esvazia
  /// quando começa outra.
  final concluidas = <String>[];

  /// Chamados com o id de cada lista que chegou ao fim, com o resultado definitivo já gravado (a
  /// 2.ª volta feita, se era precisa). As paradas e as canceladas não contam.
  final aoConcluir = <void Function(String id)>[];

  /// O canal que deu imagem em cada lista desta ronda (id da lista → canal e quantos canais ela tem).
  /// Sem a lista de canais (uma M3U lida aos bocados), não se sabe.
  final canalVisto = <String, (Canal, int)>{};

  /// Recebe o início do vídeo de cada lista que funcionou (até 1 MB), já lido para a verificar.
  void Function(String id, Uint8List video)? aoDarImagem;

  /// Quantas vezes se carregou em Parar.
  int paragens = 0;

  /// Quando a última ronda acabou (null enquanto decorre ou antes da primeira).
  DateTime? fimRonda;

  /// Quando começou esta ronda e quantas 1.as voltas já terminaram nela (para a estimativa).
  DateTime? _inicioRonda;
  int _nTerminadas = 0;

  /// O que já se sabe de cada servidor nesta ronda.
  final _servidores = <String, _Servidor>{};
  final _tempos1 = <Duration>[], _tempos2 = <Duration>[];

  /// A ronda acabou porque o utilizador carregou em Parar (não merece o aviso de "terminada").
  bool parada = false;

  /// Em pausa não começa nenhuma lista (as pedidas entretanto esperam na fila).
  bool get emPausa => _inicioPausa != null;
  DateTime? _inicioPausa;

  /// Quantas voltas já começaram (as interrompidas voltam à fila pela ordem em que começaram).
  int _nComecadas = 0;

  bool aVerificar(String id) => passos.containsKey(id);
  bool get ocupado => passos.isNotEmpty;

  /// Já só faltam as difíceis: as que ficaram inconclusivas e esperam a 2.ª volta, e as de servidores
  /// que estão a falhar. O resto da ronda já tem resultado.
  bool get soDificeis =>
      ocupado && _fila.every(_dificil) && _emCurso.every((t) => t.r1 != null || _dificil(t));

  /// O melhor lugar na fila das que correm agora: 0 = as que funcionavam, 1 = as novas, 2 e 3 = as que não
  /// deram da última vez (null = nenhuma na 1.ª volta).
  int? get aVezDe {
    int? r;
    for (final t in _emCurso) {
      if (t.r1 == null && (r == null || t.prioridade < r)) r = t.prioridade;
    }
    return r;
  }

  /// O servidor que está a falhar e tem mais listas à espera, e quantas são.
  (String, int)? get servidorAFalhar {
    final n = <String, int>{};
    for (final t in _fila) {
      if (_dificil(t)) n.update(_host(t.lista.conta), (x) => x + 1, ifAbsent: () => 1);
    }
    (String, int)? r;
    for (final e in n.entries) {
      if (r == null || e.value > r.$2) r = (e.key, e.value);
    }
    return r;
  }

  bool _dificil(_Tarefa t) => _servidores[_host(t.lista.conta)]?.dificil ?? false;

  /// O tempo que falta para acabar tudo (`null` antes de a primeira acabar e em pausa).
  Duration? get estimativaRestante => _estimar(comDificeis: true);

  /// O tempo que falta para só sobrarem as difíceis (ver [soDificeis]).
  Duration? get estimativaSemDificeis => _estimar(comDificeis: false);

  /// Cada servidor atende um pedido de cada vez, por isso as listas dele fazem-se em série; as de
  /// servidores diferentes, ao mesmo tempo. O que falta é o mais demorado de dois: o trabalho todo a
  /// dividir pelas listas em simultâneo, ou o servidor com mais trabalho pela frente. O tempo de cada
  /// lista é o que as outras do mesmo servidor demoraram ou, sem nenhuma, o do meio da ronda.
  ///
  /// Sem as difíceis, um servidor que está a falhar só conta até às falhas que lhe faltam para passar
  /// para o fim: contá-lo inteiro fazia o tempo saltar para o triplo e voltar a cair. As que ficaram
  /// inconclusivas da última vez contam como falhas prováveis.
  Duration? _estimar({required bool comDificeis}) {
    if (_inicioRonda == null || _nTerminadas == 0 || emPausa) return null;
    final agora = _agora();
    final meio = _mediana(_tempos1) ?? Duration.zero;
    final meio2 = _mediana(_tempos2) ?? meio * 2;
    final porServidor = <String, Duration>{};
    final contadas = <String, int>{}, provaveis = <String, int>{};
    if (!comDificeis) {
      for (final t in [..._emCurso, ..._fila]) {
        if (t.r1 == null && t.lista.ultima?.estado == 'inconclusivo') {
          provaveis.update(_host(t.lista.conta), (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    void somar(_Tarefa t, {bool aCorrer = false}) {
      if (!comDificeis && (t.r1 != null || _dificil(t))) return;
      final h = _host(t.lista.conta);
      final ate = comDificeis ? null : _servidores[h]?.falhasAteDificil(provaveis[h] ?? 0);
      if (ate != null && contadas.update(h, (n) => n + 1, ifAbsent: () => 1) > ate) return;
      var d = t.r1 != null ? meio2 : _servidores[h]?.media ?? meio;
      if (aCorrer) {
        final falta = d - agora.difference(t.inicio) ~/ t.nServidor;
        // passou do normal: já não se sabe, mas ainda falta alguma coisa
        d = falta > d ~/ 4 ? falta : d ~/ 4;
      }
      porServidor.update(h, (x) => x + d, ifAbsent: () => d);
    }

    for (final t in _emCurso) {
      somar(t, aCorrer: !t.interrompida); // uma interrompida recomeça
    }
    [..._fila, ..._reteste].forEach(somar);
    var total = Duration.zero, maior = Duration.zero;
    for (final d in porServidor.values) {
      total += d;
      if (d > maior) maior = d;
    }
    final emParalelo = total ~/ workers;
    return emParalelo > maior ? emParalelo : maior;
  }

  static Duration? _mediana(List<Duration> ds) {
    if (ds.isEmpty) return null;
    final o = [...ds]..sort();
    return (o[(o.length - 1) ~/ 2] + o[o.length ~/ 2]) ~/ 2;
  }

  Future<void> verificar(Lista l) {
    if (passos.containsKey(l.id)) return Future.value();
    final t = _Tarefa(l, _opcoes.comecarPelasBoas ? _prioridade(l) : 0);
    if (passos.isEmpty) {
      _inicioRonda = _agora();
      _servidores.clear();
      _tempos1.clear();
      _tempos2.clear();
      concluidas.clear();
      canalVisto.clear();
      fimRonda = null;
    } else if (concluidas.remove(l.id)) {
      // já acabou nesta ronda: volta a ser testada, mas conta uma só vez
      feitas--;
      total--;
    }
    if (passos.isEmpty) parada = false;
    passos[l.id] = _passoNaFila;
    total++;
    _porNaFila(t);
    notifyListeners();
    _servir();
    return t.acabou.future;
  }

  /// Pode ser chamado com o serviço ocupado: as novas juntam-se à fila e `total` cresce. Já vão
  /// ordenadas (a primeira arranca logo, antes de as outras chegarem).
  Future<void> verificarVarias(Iterable<Lista> ls) {
    final todas = ls.toList();
    return Future.wait([
      if (!_opcoes.comecarPelasBoas)
        for (final l in todas) verificar(l)
      else
        for (var p = 0; p < _nPrioridades; p++)
          for (final l in todas.where((l) => _prioridade(l) == p)) verificar(l),
    ]);
  }

  static const _nPrioridades = 4;

  /// Primeiro as que têm mais hipóteses: quem está com pressa tem logo listas boas.
  static int _prioridade(Lista l) {
    final e = l.ultima?.estado;
    if (e == EstadoV.funciona.valor) return 0;
    if (e == EstadoV.inconclusivo.valor) return 2;
    if (e == EstadoV.naoFunciona.valor) return 3;
    return 1;
  }

  /// Entra depois das que têm a mesma prioridade (ou melhor) e das interrompidas pela pausa.
  void _porNaFila(_Tarefa t) {
    final i = _fila.indexWhere((x) => !x.interrompida && x.prioridade > t.prioridade);
    _fila.insert(i < 0 ? _fila.length : i, t);
  }

  /// Interrompe as que estão a correr e não começa mais nenhuma até [retomar]. As interrompidas
  /// voltam à fila quando o pedido delas acabar de sair (nunca correm duas vezes ao mesmo tempo);
  /// uma que já está a gravar o resultado acaba normalmente.
  void pausar() {
    if (emPausa) return;
    _inicioPausa = _agora();
    _emCurso.forEach(_interromper);
    notifyListeners();
  }

  void _interromper(_Tarefa t) {
    // as que Parar já cancelou e ainda estão a sair não voltam
    if (t.aGravar || t.cancelamento!.cancelado) return;
    t.interrompida = true;
    passos[t.id] = t.r1 == null ? _passoNaFila : _passoReteste;
    t.cancelamento?.cancelar();
  }

  void retomar() {
    final desde = _inicioPausa;
    if (desde == null) return;
    _inicioPausa = null;
    final inicio = _inicioRonda;
    if (inicio != null) {
      // a ronda pode ter sido pedida já em pausa
      _inicioRonda = inicio.add(_agora().difference(inicio.isAfter(desde) ? inicio : desde));
    }
    notifyListeners();
    _servir();
  }

  static const _passoNaFila = 'na fila';
  static const _passoReteste = 'inconclusiva: à espera da 2.ª volta';

  /// Uma interrompida volta ao início, à frente das que ainda não tinham começado.
  static void _porNoInicio(List<_Tarefa> fila, _Tarefa t) {
    final i = fila.indexWhere((x) => !x.interrompida || x.nComeco > t.nComeco);
    fila.insert(i < 0 ? fila.length : i, t);
  }

  /// Pára tudo: as que estão a meio ficam com o resultado que tinham (as que esperavam a
  /// 2.ª volta ficam com o da 1.ª, que já está guardado, e contam no relatório da ronda).
  void parar() {
    parada = true;
    paragens++;
    _cancelamento.cancelar();
    _cancelamento = Cancelamento();
    for (final t in _emCurso) {
      t.interrompida = false; // as que a pausa interrompeu e ainda estão a sair não voltam
    }
    for (final t in _fila) {
      passos.remove(t.id);
      t.acabar();
    }
    _fila.clear();
    for (final t in _reteste) {
      passos.remove(t.id);
      feitas++;
      concluidas.add(t.id);
      t.acabar();
    }
    _reteste.clear();
    if (passos.isEmpty) _recomecarContas();
    notifyListeners();
  }

  /// Cancela só esta lista: sai da fila (ou da espera da 2.ª volta) ou, se está a correr, os
  /// pedidos dela param, o MAC e o servidor ficam logo livres para as outras e o resultado
  /// não é gravado (fica o que tinha). Sai de `total`; as outras continuam. Uma que já está a
  /// gravar o resultado já não se cancela (acaba normalmente).
  void cancelar(String id) {
    _Tarefa? t;
    final i = _fila.indexWhere((t) => t.id == id);
    if (i >= 0) {
      t = _fila.removeAt(i);
    } else {
      t = _reteste.where((t) => t.id == id).firstOrNull;
      if (t != null) {
        _reteste.remove(t);
      } else {
        t = _emCurso.where((t) => t.id == id && !t.cancelada).firstOrNull;
        if (t == null || t.aGravar) return;
        t.cancelada = true;
        t.cancelamento?.cancelar();
        _largar(t);
      }
    }
    t.cancelada = true;
    passos.remove(id);
    total--;
    if (passos.isEmpty) _recomecarContas();
    t.acabar();
    notifyListeners();
    _servir();
  }

  /// Larga estas e continua com as outras: as que esperavam a 2.ª volta acabam com o resultado da 1.ª;
  /// as da fila e as que estão a meio ficam como estavam.
  void largar(Set<String> ids) {
    final acabam = [for (final t in _reteste) if (ids.contains(t.id)) t];
    _reteste.removeWhere((t) => ids.contains(t.id));
    for (final t in [..._fila, ..._emCurso]) {
      if (!ids.contains(t.id) || t.cancelada || t.aGravar) continue;
      t.cancelada = true; // o que ainda está a sair já não mexe nas contas
      t.cancelamento?.cancelar();
      if (_emCurso.contains(t)) _largar(t);
      if (t.r1 != null) {
        acabam.add(t);
      } else {
        total--;
        passos.remove(t.id);
        t.acabar();
      }
    }
    _fila.removeWhere((t) => t.cancelada);
    for (final t in acabam) {
      _concluir(t, largada: true);
    }
    if (passos.isEmpty) _recomecarContas();
    notifyListeners();
    _servir();
  }

  void _recomecarContas() {
    feitas = total = 0;
    fimRonda = _agora();
    _inicioRonda = null;
    _nTerminadas = 0;
  }

  static String _mac(Conta c) => c.tipo == Tipo.stalker ? c.mac.trim().toUpperCase() : '';
  static String _host(Conta c) => hostDe(c.endereco).toLowerCase();

  /// Ocupa o MAC, o servidor e a vaga (da 1.ª volta ou do reteste) desta tarefa.
  void _ocupar(_Tarefa t) {
    final c = t.lista.conta;
    final m = _mac(c);
    if (m.isNotEmpty) _macsOcupados.add(m);
    _hostsOcupados.update(_host(c), (n) => n + 1, ifAbsent: () => 1);
    _aCorrer++;
    t
      ..largada = false
      ..aGravar = false
      ..interrompida = false
      ..nComeco = _nComecadas++
      ..inicio = _agora()
      ..nServidor = _hostsOcupados[_host(c)]!
      ..cancelamento = _cancelamento.filho();
    _emCurso.add(t);
  }

  /// Liberta o que [_ocupar] ocupou, uma só vez por volta (ao cancelar e quando a volta sai).
  /// Só mexe nas contas deste serviço: a vez de cada servidor no [RitmoHost] partilhado é
  /// devolvida pelo próprio pedido, na ordem em que chegou.
  void _largar(_Tarefa t) {
    if (t.largada) return;
    t.largada = true;
    _emCurso.remove(t);
    final c = t.lista.conta;
    _macsOcupados.remove(_mac(c));
    final h = _host(c);
    final n = (_hostsOcupados[h] ?? 1) - 1;
    if (n <= 0) {
      _hostsOcupados.remove(h);
    } else {
      _hostsOcupados[h] = n;
    }
    _aCorrer--;
  }

  /// Mais do que isto ao mesmo tempo no mesmo servidor não adianta (atende um pedido de cada vez) e
  /// atrasa saber-se que ele está a falhar.
  static const _maxPorServidor = 2;

  /// A próxima da fila cujo MAC não esteja em uso: primeiro as de um servidor livre e, no fim, as de um
  /// que está a falhar.
  int? _proxima() {
    int? ocupado, dificil;
    for (var i = 0; i < _fila.length; i++) {
      final c = _fila[i].lista.conta;
      final m = _mac(c);
      if (m.isNotEmpty && _macsOcupados.contains(m)) continue;
      if (_reservada(c)) continue;
      final n = _hostsOcupados[_host(c)] ?? 0;
      if (n >= _maxPorServidor) continue;
      if (_dificil(_fila[i])) {
        dificil ??= i;
      } else if (n == 0) {
        return i;
      } else {
        ocupado ??= i;
      }
    }
    return ocupado ?? dificil;
  }

  /// A próxima à espera da 2.ª volta com o MAC e o servidor livres: a 2.ª volta não junta
  /// carga a um servidor que já está a ser testado.
  int? _proximaReteste() {
    for (var i = 0; i < _reteste.length; i++) {
      final c = _reteste[i].lista.conta;
      final m = _mac(c);
      if (m.isNotEmpty && _macsOcupados.contains(m)) continue;
      if (!_reservada(c) && (_hostsOcupados[_host(c)] ?? 0) == 0) return i;
    }
    return null;
  }

  void _servir() {
    while (!emPausa && _aCorrer < workers) {
      final i = _proxima();
      if (i == null) {
        // sem primeiras para começar (nenhuma, ou à espera de um MAC): uma 2.ª volta
        final j = _proximaReteste();
        if (j == null) break;
        final t = _reteste.removeAt(j);
        _ocupar(t);
        _segundaVolta(t).whenComplete(() {
          _largar(t);
          if (!t.cancelamento!.cancelado) _tempos2.add(_duracao(t));
          if (t.cancelada) {
            // já saiu das contas ao cancelar
          } else if (t.interrompida) {
            _porNoInicio(_reteste, t);
          } else {
            _concluir(t);
          }
          notifyListeners();
          _servir();
        });
        continue;
      }
      final t = _fila.removeAt(i);
      _ocupar(t);
      _primeiraVolta(t).then((r) {
        _largar(t);
        if (!t.cancelamento!.cancelado) _aprender(t, r);
        if (t.cancelada) {
          // já saiu das contas ao cancelar
        } else if (t.interrompida) {
          _porNoInicio(_fila, t);
        } else if (r == null && t.cancelamento!.cancelado) {
          // parada a meio da 1.ª volta: fica como estava e não entra no relatório
          passos.remove(t.id);
          if (passos.isEmpty) _recomecarContas();
          t.acabar();
        } else if (r != null &&
            r.estado == EstadoV.inconclusivo &&
            r.repeticao != Repeticao.inutil &&
            _opcoes.retestarInconclusivas &&
            !_dificil(t) &&
            !t.cancelamento!.cancelado) {
          passos[t.id] = _passoReteste;
          t.r1 = r;
          t.progresso.soCandidatos(biblioteca.canaisTeste);
          _reteste.add(t);
        } else {
          _concluir(t);
        }
        notifyListeners();
        _servir();
      });
    }
  }

  Duration _duracao(_Tarefa t) => _agora().difference(t.inicio) ~/ t.nServidor;

  /// Junta esta 1.ª volta ao que se sabe do servidor. Se ele passou a difícil, as que esperavam a 2.ª
  /// volta ficam como estão, menos uma: se o servidor só esteve em baixo um bocado, é ela que o mostra.
  void _aprender(_Tarefa t, ResultadoVerificacao? r) {
    final d = _duracao(t);
    _tempos1.add(d);
    final h = _host(t.lista.conta);
    final s = _servidores.putIfAbsent(h, _Servidor.new);
    final antes = s.dificil;
    s.juntar(r?.estado, d);
    if (antes || !s.dificil) return;
    final esperam = [for (final x in _reteste) if (_host(x.lista.conta) == h) x];
    for (final x in esperam.skip(1)) {
      _reteste.remove(x);
      _concluir(x);
    }
  }

  void _concluir(_Tarefa t, {bool largada = false}) {
    passos.remove(t.id);
    feitas++;
    concluidas.add(t.id);
    if (passos.isEmpty) _recomecarContas();
    if (largada || !t.cancelamento!.cancelado) {
      for (final f in List.of(aoConcluir)) {
        f(t.id);
      }
    }
    t.acabar();
  }

  void Function(String) _aviso(_Tarefa t) => (texto) {
        if (!t.cancelada && !t.interrompida && passos.containsKey(t.id)) {
          passos[t.id] = texto;
          notifyListeners();
        }
      };

  /// Uma volta com o tempo por canal `timeout` e o limite da lista `limite`; continua o que as
  /// voltas anteriores desta lista já conseguiram.
  Future<ResultadoVerificacao> _umaVolta(_Tarefa t, Duration timeout, Duration limite) => runZoned(
      () => verificador.verificarComLimite(t.lista.conta, biblioteca.canaisTeste,
          timeout: timeout, limite: limite, cancelamento: t.cancelamento, aviso: _aviso(t)),
      zoneValues: {
        ritmoZona: ritmo,
        progressoZona: t.progresso,
        if (aoDarImagem != null) amostraZona: t.amostra,
        if (t.r1 == null && _dificil(t)) semInsistirZona: true,
      });

  /// Grava o resultado da volta; enquanto grava, `cancelar` ignora-a. Devolve false se a
  /// gravação falhou (a lista acaba na mesma, com o resultado que tinha).
  Future<bool> _gravar(_Tarefa t, ResultadoVerificacao r) async {
    t.aGravar = true;
    try {
      await colecao.registarVerificacao(t.id, paraUltima(r));
      await _entregarCanais(t, r);
      return true;
    } catch (_) {
      return false;
    } finally {
      t.aGravar = false;
    }
  }

  /// Espera pelo fim, para não juntar em memória listas de milhares de canais por escrever. Uma
  /// falha aqui (disco cheio) não mexe no resultado, que já está gravado.
  Future<void> _entregarCanais(_Tarefa t, ResultadoVerificacao r) async {
    final entregar = aoLerCanais;
    final c = t.progresso.conteudo;
    if (c != null && r.estado == EstadoV.funciona) {
      final canal = c.canais.where((x) => x.nome == r.canal).firstOrNull;
      if (canal != null) canalVisto[t.id] = (canal, c.totalCanais);
    }
    final video = t.amostra.bytes;
    t.amostra.bytes = null;
    if (video != null && r.estado == EstadoV.funciona) aoDarImagem?.call(t.id, video);
    if (entregar == null || t.canaisEntregues || r.estado == EstadoV.naoFunciona) return;
    if (c == null || !c.completa || c.canais.isEmpty) return;
    t.canaisEntregues = true;
    try {
      await entregar(t.lista, c);
    } catch (_) {
      // só se perde a poupança: os canais pedem-se ao abrir a lista
    }
  }

  /// O resultado da 1.ª volta (já guardado), ou null se foi parada, cancelada, falhou ou não
  /// se conseguiu gravar. Nunca lança: a lista sai sempre de `_emCurso`.
  Future<ResultadoVerificacao?> _primeiraVolta(_Tarefa t) async {
    final can = t.cancelamento!;
    passos[t.id] = 'a começar';
    notifyListeners();
    ResultadoVerificacao r;
    var falhou = false;
    try {
      r = await _umaVolta(t, _timeout, _limiteLista);
    } on Cancelado {
      return null; // parada: fica o resultado anterior
    } catch (e) {
      r = ResultadoVerificacao(EstadoV.inconclusivo, 'falha: ${descreverErro(e)}');
      falhou = true;
    }
    if (can.cancelado) return null; // parada ou cancelada: fica o resultado anterior
    _nTerminadas++;
    final gravou = await _gravar(t, r);
    return gravou && !falhou ? r : null;
  }

  Future<void> _segundaVolta(_Tarefa t) async {
    final can = t.cancelamento!;
    final r1 = t.r1!;
    passos[t.id] = 'inconclusiva: a testar outra vez';
    notifyListeners();
    try {
      // a pausa só serve a um servidor que recusou por limite (ligações, 429, MAC em uso)
      if (r1.repeticao == Repeticao.depoisDePausa) await esperarCancelavel(verificador.pausaReteste, can);
      // no reteste, o dobro do tempo: por canal e por lista
      final r2 = await _umaVolta(t, _timeout * 2, _limiteLista * 2);
      if (can.cancelado) return; // parada ou cancelada: fica o resultado da 1.ª volta
      // esgotou o tempo: fica o resultado da 1.ª volta, com o seu motivo (diz mais)
      if (r2.tempoEsgotado) return;
      // o reteste pode não chegar à data
      final r = r2.validade.isEmpty && r1.validade.isNotEmpty ? r2.com(validade: r1.validade) : r2;
      // o servidor tinha voltado: as que faltam dele já podem valer a pena
      if (r.estado == EstadoV.funciona) _servidores[_host(t.lista.conta)]?.recuperou();
      await _gravar(t, r); // se falhar, fica o resultado da 1.ª volta
    } on Cancelado {
      // parada: fica o resultado da 1.ª volta
    } catch (_) {
      // fica o resultado da 1.ª volta
    }
  }
}

/// O que as 1.as voltas de uma ronda disseram de um servidor.
class _Servidor {
  int _inconclusivas = 0, _boas = 0, _n = 0;
  Duration _soma = Duration.zero;

  void juntar(EstadoV? e, Duration demorou) {
    if (e == EstadoV.inconclusivo) _inconclusivas++;
    if (e == EstadoV.funciona) _boas++;
    _n++;
    _soma += demorou;
  }

  /// Uma 2.ª volta deu imagem.
  void recuperou() => _boas++;

  /// Três inconclusivas por cada uma que funciona (e mais três). Uma prova de que a lista não funciona
  /// não conta: aí o servidor respondeu.
  bool get dificil => _inconclusivas >= _limite;
  int get _limite => 3 * (_boas + 1);

  /// Quantas inconclusivas faltam para ser difícil, se com as `provaveis` falha mais do que funciona
  /// (null: não falha).
  int? falhasAteDificil(int provaveis) => _inconclusivas + provaveis > _boas ? _limite - _inconclusivas : null;

  /// Quanto demora uma lista dele (null: ainda não se sabe).
  Duration? get media => _n == 0 ? null : _soma ~/ _n;
}

/// Uma lista pedida ao serviço, da fila até acabar.
class _Tarefa {
  _Tarefa(this.lista, this.prioridade);
  final Lista lista;
  final acabou = Completer<void>();

  /// O cancelamento da volta em curso (filho do do serviço: `parar()` cancela-o também).
  Cancelamento? cancelamento;
  ResultadoVerificacao? r1;
  bool largada = true, cancelada = false;

  /// A pausa interrompeu-a: volta ao início da fila (e continua marcada até recomeçar).
  bool interrompida = false;

  /// A ordem por que começou a última volta.
  int nComeco = 0;

  /// Quando começou a última volta, e quantas do mesmo servidor corriam então (com ela).
  DateTime inicio = DateTime(0);
  int nServidor = 1;

  /// O lugar na fila, pelo último resultado (o menor primeiro).
  final int prioridade;

  /// O que as voltas desta lista já conseguiram (a 2.ª continua daí).
  final progresso = ProgressoVerificacao();
  final amostra = AmostraVideo();

  /// Os canais lidos já seguiram para [ServicoVerificacao.aoLerCanais].
  bool canaisEntregues = false;

  /// A gravar o resultado da volta: `cancelar` ignora-a (o resultado seria gravado na mesma).
  bool aGravar = false;

  String get id => lista.id;

  void acabar() {
    if (!acabou.isCompleted) acabou.complete();
  }
}
