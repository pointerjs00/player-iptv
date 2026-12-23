/// «Atualizar tudo»: procura listas nas fontes escolhidas, verifica-as com as de Ver TV e manda para
/// lá as que servem, à medida que aparecem. Vive fora dos ecrãs (continua ao sair do Gestor); o
/// estado não sobrevive ao fecho da app, as listas e os resultados sim.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../dados/area_gestor.dart';
import '../dados/biblioteca.dart';
import '../dados/preferencias.dart';
import '../importar/importar.dart';
import '../importar/pesquisa_fontes.dart';
import '../modelo/canal.dart';
import '../modelo/conta.dart';
import '../rede/http.dart';
import '../verificar/servico.dart';

enum FaseRotina {
  /// Ainda não correu (ou parou antes de encontrar alguma coisa).
  parada,
  aProcurar,
  aVerificar,

  /// Carregou-se em Parar com listas por verificar.
  interrompida,
  fim,
}

/// A ordem em que se verificam as listas encontradas: uma de cada fonte à vez (cada uma dá as mais
/// recentes primeiro) e, dessas, uma de cada servidor antes de repetir. Se um servidor está em baixo,
/// sabe-se cedo e sem gastar a vez dos outros.
List<Importada> ordemDaRotina(List<Importada> achadas) => _aVez(
    _aVez(achadas, (i) => (i.origem?.tipo, i.origem?.nome)), (i) => hostDe(i.conta.endereco).toLowerCase());

List<Importada> _aVez(List<Importada> todas, Object Function(Importada) grupo) {
  final vistas = <Object, int>{};
  final voltas = <int, List<Importada>>{};
  for (final i in todas) {
    final n = vistas.update(grupo(i), (n) => n + 1, ifAbsent: () => 0);
    voltas.putIfAbsent(n, () => []).add(i);
  }
  return [for (var n = 0; n < voltas.length; n++) ...voltas[n]!];
}

class Rotina extends ChangeNotifier {
  Rotina({
    required this.biblioteca,
    required this.area,
    required this.servico,
    this.pesquisa = const PesquisaFontes(),
    Preferencias? preferencias,
    this.espera = const Duration(seconds: 3),
    this.muitas = ServicoVerificacao.muitasListas,
    this.tirarImagem,
    DateTime Function()? agora,
  })  : _prefs = preferencias,
        _agora = agora ?? DateTime.now {
    servico.aoConcluir.add(_concluiu);
    if (tirarImagem != null) servico.aoDarImagem = _guardarVideo;
    servico.addListener(_aoMudarServico);
    biblioteca.addListener(_aoMudarListas);
    _opcoes.addListener(_verMeta);
    _paragens = servico.paragens;
  }

  final Biblioteca biblioteca;
  final AreaGestor area;
  final ServicoVerificacao servico;
  final PesquisaFontes pesquisa;
  final Preferencias? _prefs;
  final DateTime Function() _agora;

  /// Quanto se juntam resultados antes de os enviar (cada envio grava a biblioteca inteira).
  final Duration espera;

  /// Acima disto são «muitas listas»: há uma meta ([meta]).
  final int muitas;

  /// Tira uma imagem do início de um vídeo (null = não se mostram imagens dos canais).
  final Future<Uint8List?> Function(Uint8List video)? tirarImagem;

  late final Preferencias _opcoes = _prefs ?? Preferencias.atual;

  FaseRotina _fase = FaseRotina.parada;
  FaseRotina get fase => _fase;
  bool get aCorrer => aLerFontes || _fase == FaseRotina.aVerificar;

  /// Está a ler fontes e mais nada (a repetição das que falharam também pode ser a meio da
  /// verificação: aí conta como verificação).
  bool get aLerFontes => _fase == FaseRotina.aProcurar || (aRepetir && _fase != FaseRotina.aVerificar);

  /// Os sites e canais onde vai procurar.
  List<Fonte> get fontes => [
        for (final s in _opcoes.sitesDaRotina) Fonte.site(s),
        for (final c in _opcoes.canaisDaRotina) Fonte.telegram(c),
      ];

  bool get _comVerTv => _opcoes.fontesVerTv && biblioteca.listas.isNotEmpty;
  bool get semFontes => fontes.isEmpty && !_comVerTv;

  /// Um intervalo escolhido no calendário: vale só para a próxima vez.
  (DateTime, DateTime)? get soDestaVez => _soDestaVez;
  (DateTime, DateTime)? _soDestaVez;
  set soDestaVez((DateTime, DateTime)? v) {
    _soDestaVez = v;
    notifyListeners();
  }

  // ------------------------------------------------------------------ procurar

  /// A fonte a ser lida (o índice em [aLer]) e quantas listas já se encontraram.
  int fonteAtual = 0, encontradas = 0;
  List<Fonte> aLer = const [];

  /// As que não se conseguiram ler nesta rotina.
  List<ResultadoFonte> fontesFalhadas = const [];

  /// Está a repetir as fontes que falharam (com a verificação a correr ou já no fim).
  bool aRepetir = false;

  late (DateTime, DateTime) _datas;
  int _paragens = 0;

  /// Muda a cada rotina, e ao parar: a pesquisa que ficou para trás já não mexe em nada.
  int _corrida = 0;

  Future<void> atualizarTudo() async {
    if (aCorrer || aRepetir || semFontes) return;
    final minha = ++_corrida;
    _datas = _soDestaVez ?? _opcoes.periodoFontes.datas(_agora());
    _soDestaVez = null;
    _limpar();
    aLer = fontes;
    final comVerTv = _comVerTv;
    fonteAtual = encontradas = 0;
    _fase = FaseRotina.aProcurar;
    notifyListeners();
    final List<Importada> achadas;
    try {
      achadas = await _procurar(aLer, minha);
    } on Cancelado {
      if (minha == _corrida) _acabarSemListas();
      return;
    }
    if (minha != _corrida) return;
    await _verificar([...achadas, if (comVerTv) ...biblioteca.listas.map(daVerTv)], minha);
  }

  /// Esquece a ronda anterior: contas, «Ver já» e o que ficou por enviar.
  void _limpar() {
    _ids.clear();
    _pedidas.clear();
    _resultados.clear();
    _novas.clear();
    _acabadas.clear();
    _porEnviar.clear();
    _chaves.clear();
    _canais.clear();
    _imagens.clear();
    _videos.clear();
    _quandoBoas.clear();
    _inicio = _agora();
    _demorou = null;
    _saltadas.clear();
    _naMeta = _semMeta = false;
    fontesFalhadas = const [];
    erroEnvio = null;
    _verTvNoInicio = {for (final l in biblioteca.listas) chave(l.conta)};
  }

  Future<List<Importada>> _procurar(List<Fonte> quais, int minha) async {
    final r = await pesquisa.procurar(quais, _datas.$1, _datas.$2, aoProgresso: (i, _, n) {
      if (minha != _corrida || (fonteAtual == i && encontradas == n)) return;
      fonteAtual = i;
      encontradas = n;
      notifyListeners();
    }, cancelado: () => minha != _corrida);
    if (minha != _corrida) throw Cancelado();
    fontesFalhadas = [for (final x in r) if (x.falhou) x];
    return [for (final x in r) ...x.listas];
  }

  /// Parou-se de procurar: só continuam as listas que se pediram entretanto.
  void _acabarSemListas() {
    _fase = _ids.isEmpty ? FaseRotina.parada : FaseRotina.aVerificar;
    _aoMudarServico();
    _verMeta();
    notifyListeners();
  }

  /// Lê outra vez as fontes que falharam e junta o que derem a esta rotina.
  Future<void> repetirFalhadas() async {
    if (fontesFalhadas.isEmpty || aRepetir || _fase == FaseRotina.aProcurar) return;
    final minha = _corrida;
    aRepetir = true;
    aLer = [for (final f in fontesFalhadas) f.fonte];
    fonteAtual = encontradas = 0;
    notifyListeners();
    try {
      final achadas = await _procurar(aLer, minha);
      aRepetir = false;
      await _verificar(achadas, minha);
    } on Cancelado {
      // parada entretanto: as outras fontes falhadas ficam como estavam
    } finally {
      aRepetir = false;
      if (minha == _corrida) {
        _verSeAcabou();
        notifyListeners();
      }
    }
  }

  // ------------------------------------------------------------------ verificar

  /// As listas desta rotina (ids do Gestor) e o resultado das que já acabaram.
  final _ids = <String>{};
  final _resultados = <String, String>{};

  /// Destas, as que alguém pediu para verificar (juntou-as ou marcou-as): tudo se mostra da mesma
  /// maneira, mas é a pessoa que escolhe as que vão para Ver TV.
  final _pedidas = <String>{};

  /// Só há listas pedidas: não é «Atualizar tudo».
  bool get aPedido => _ids.isNotEmpty && _pedidas.length == _ids.length;

  /// As contas que estavam em Ver TV quando a rotina começou.
  Set<String> _verTvNoInicio = const {};

  /// Não rever as contas enquanto se põem as listas na fila (uma a uma).
  bool _aJuntar = false;

  int get total => _ids.length;
  int get feitas => _resultados.length;
  int get porVerificar => total - feitas;

  /// Já se disse «Pronto» e faltam só listas difíceis, que continuam em segundo plano.
  bool get aInsistir => _fase == FaseRotina.fim && !_naMeta && porVerificar > 0;

  /// Parou por já haver listas boas que cheguem; as outras ficam por verificar ([verificarResto]).
  bool get naMeta => _naMeta && porVerificar > 0;
  bool _naMeta = false;

  /// Pediu-se o resto: nesta vez a meta já não conta.
  bool _semMeta = false;

  bool get saoMuitas => total > muitas;

  /// Quantas têm de funcionar para parar (0 = verifica todas). Só há meta com muitas listas.
  int get meta => saoMuitas && !_semMeta ? _opcoes.metaListas : 0;
  set meta(int v) {
    _semMeta = false;
    _opcoes.metaListas = v;
    unawaited(_opcoes.guardar().catchError((Object _) {}));
    // já parada na meta anterior: com uma maior (ou sem nenhuma), continua
    if (naMeta && (meta == 0 || meta > funcionam)) return unawaited(_recomecar());
    _verMeta();
    notifyListeners();
  }

  void _verMeta() {
    if (_fase != FaseRotina.aVerificar || _aJuntar || _naMeta) return;
    if (meta == 0 || funcionam < meta || porVerificar == 0) return;
    _naMeta = true;
    servico.largar({for (final id in _ids) if (!_resultados.containsKey(id)) id});
    _verSeAcabou();
  }

  /// Verifica as que a meta deixou por verificar.
  Future<void> verificarResto() async {
    if (!naMeta) return;
    _semMeta = true;
    await _recomecar();
  }

  /// As encontradas que não se verificam: falharam há menos de [descansoFalhadas].
  int get saltadas => _saltadas.length;
  final _saltadas = <String>{};
  static const descansoFalhadas = Duration(days: 3);

  /// As que falharam há pouco saem de [listas] e ficam contadas em [saltadas]. As de Ver TV ficam sempre.
  void _saltar(List<Lista> listas) {
    if (!_opcoes.saltarFalhadas) return;
    final emVerTv = {for (final l in biblioteca.listas) chave(l.conta)};
    listas.removeWhere((l) {
      final salta = !emVerTv.contains(chave(l.conta)) && _falhouHaPouco(l);
      if (salta) _saltadas.add(l.id);
      return salta;
    });
  }

  bool _falhouHaPouco(Lista l) {
    final u = l.ultima;
    if (u == null || u.estado != 'nao_funciona') return false;
    final ha = _agora().difference(u.data);
    return !ha.isNegative && ha < descansoFalhadas;
  }
  int _n(String estado) => _resultados.values.where((e) => e == estado).length;
  int get funcionam => _n('funciona');
  int get inconclusivas => _n('inconclusivo');
  int get falharam => _n('nao_funciona');

  Future<void> _verificar(List<Importada> achadas, int minha) async {
    final lugar = {for (final (i, x) in ordemDaRotina(achadas).indexed) chave(x.conta): i};
    try {
      await area.adicionar(achadas);
    } catch (e) {
      // disco cheio: as listas estão no Gestor em memória e verificam-se na mesma
      erroEnvio = descreverErro(e);
    }
    if (minha != _corrida) return;
    // parada antes de repetir uma fonte: as que faltavam continuam com as novas
    final faltavam = [
      if (_fase == FaseRotina.interrompida && !_naMeta)
        for (final l in area.listas) if (_ids.contains(l.id) && !_resultados.containsKey(l.id)) l,
    ];
    final listas = [
      for (final l in area.listas)
        if (lugar.containsKey(chave(l.conta)) && !_resultados.containsKey(l.id) && !_ids.contains(l.id)) l,
    ]..sort((a, b) => lugar[chave(a.conta)]!.compareTo(lugar[chave(b.conta)]!));
    _saltar(listas);
    // pediram-se à mão e afinal também estavam nas fontes: vão para Ver TV como as outras
    for (final l in area.listas) {
      if (lugar.containsKey(chave(l.conta)) && _pedidas.remove(l.id) && _resultados.containsKey(l.id)) _paraEnviar(l.id);
    }
    for (final l in listas) {
      _ids.add(l.id);
      _chaves[l.id] = chave(l.conta);
    }
    // já há as que chegam: as que esta fonte trouxe ficam guardadas com as outras
    if (naMeta) return notifyListeners();
    _fase = FaseRotina.aVerificar;
    _porNaFila([...faltavam, ...listas]);
  }

  /// Verifica as listas que alguém juntou ou marcou. Com uma ronda a decorrer entram nela; senão
  /// começa outra. Com [saltarFalhadas], as que falharam há pouco ficam de fora (a não ser que
  /// sejam todas: quem junta uma só quer vê-la testada).
  void verificarPedidas(List<Lista> pedidas, {bool saltarFalhadas = false}) {
    final listas = [for (final l in pedidas) if (!servico.aVerificar(l.id)) l];
    if (listas.isEmpty) return;
    if (!aCorrer && !aRepetir && !aInsistir) {
      _corrida++;
      _limpar();
    }
    if (saltarFalhadas) {
      final antes = {..._saltadas}, todas = [...listas];
      _saltar(listas);
      if (listas.isEmpty) {
        listas.addAll(todas);
        _saltadas
          ..clear()
          ..addAll(antes);
      }
    }
    final lugar = {
      for (final (i, x) in ordemDaRotina([for (final l in listas) Importada(l.conta, l.ultima, l.origem)]).indexed)
        chave(x.conta): i,
    };
    listas.sort((a, b) => lugar[chave(a.conta)]!.compareTo(lugar[chave(b.conta)]!));
    for (final l in listas) {
      final k = chave(l.conta);
      if (_ids.add(l.id)) _pedidas.add(l.id);
      _saltadas.remove(l.id);
      _chaves[l.id] = k;
      // outra vez na mesma ronda: conta o resultado novo
      _resultados.remove(l.id);
      _acabadas.remove(k);
    }
    if (_fase != FaseRotina.aProcurar) _fase = FaseRotina.aVerificar;
    _porNaFila(listas);
  }

  void _porNaFila(List<Lista> listas) {
    _paragens = servico.paragens;
    _aJuntar = true;
    unawaited(servico.verificarVarias(listas));
    _aJuntar = false;
    _aoMudarServico();
    _verMeta();
    notifyListeners();
  }

  void _concluiu(String id) {
    if (!_ids.contains(id) || _resultados.containsKey(id)) return;
    final l = area.porId(id);
    if (l == null) return;
    _resultados[id] = l.ultima?.estado ?? 'inconclusivo';
    if (!_pedidas.contains(id)) _paraEnviar(id);
    if (_resultados[id] == 'funciona') {
      final k = chave(l.conta);
      _acabadas.insert(0, k);
      if (servico.canalVisto[id] case final c?) _canais[k] = c;
      _quandoBoas.add(_agora());
      if (_quandoBoas.length > 20) _quandoBoas.removeAt(0);
    }
    if (porVerificar == 0 && _inicio != null) _demorou = _agora().difference(_inicio!);
    notifyListeners();
    _verMeta();
    _verSeAcabou();
  }

  void _paraEnviar(String id) {
    _porEnviar.add(id);
    if (_porEnviar.length == 1 || _temporizador == null) {
      _temporizador?.cancel();
      _temporizador = Timer(espera, _enviar);
    }
  }

  bool _pausada = false;

  void _aoMudarServico() {
    if (_aJuntar) return;
    if (servico.emPausa != _pausada) {
      _pausada = servico.emPausa;
      if (_pausada) unawaited(_enviar());
    }
    if (aInsistir && servico.paragens != _paragens) return _largarDificeis();
    if ((_fase != FaseRotina.aVerificar && !aInsistir) || _naMeta) return;
    if (servico.paragens != _paragens) {
      _interrompida();
      return;
    }
    // as que se cancelaram ou se removeram do Gestor deixam de contar
    final antes = _ids.length, eraPedida = aPedido;
    _ids.removeWhere((id) => !_resultados.containsKey(id) && !servico.aVerificar(id));
    if (_ids.length != antes) {
      _pedidas.retainAll(_ids);
      // cancelaram-se todas as que se pediram: é como se não se tivesse pedido nada
      if (_ids.isEmpty && eraPedida) _fase = FaseRotina.parada;
      notifyListeners();
    }
    _verSeAcabou();
  }

  void _interrompida() {
    _paragens = servico.paragens;
    _corrida++; // uma fonte a ser lida outra vez também pára
    aRepetir = false;
    _fase = porVerificar == 0 ? FaseRotina.fim : FaseRotina.interrompida;
    unawaited(_enviar());
    notifyListeners();
  }

  /// Parou-se com o «Pronto» já dito: as difíceis ficam com o que se soube delas (as que esperavam a
  /// 2.ª volta têm o resultado da 1.ª) e as outras saem das contas.
  void _largarDificeis() {
    _paragens = servico.paragens;
    final ate = servico.concluidas.toSet();
    for (final id in [..._ids]) {
      if (_resultados.containsKey(id)) continue;
      if (ate.contains(id)) {
        _concluiu(id);
      } else {
        _ids.remove(id);
        _pedidas.remove(id);
      }
    }
    unawaited(_enviar());
    notifyListeners();
  }

  /// Não falta nada, ou só faltam as difíceis e já há listas boas para ver.
  bool get _chega => _naMeta || porVerificar == 0 || (funcionam > 0 && servico.soDificeis);

  /// Só se diz «Pronto» com as últimas já em Ver TV.
  void _verSeAcabou() {
    if (_fase != FaseRotina.aVerificar || aRepetir || !_chega) return;
    final minha = _corrida;
    unawaited(_enviar().then((_) {
      if (minha != _corrida || _fase != FaseRotina.aVerificar || aRepetir || !_chega) return;
      _fase = FaseRotina.fim;
      notifyListeners();
    }));
  }

  /// Pára tudo: a pesquisa, ou a verificação inteira (também a que se pediu à mão).
  void parar() {
    if (_fase == FaseRotina.aProcurar) {
      _corrida++;
      _acabarSemListas();
    } else if (aLerFontes) {
      _corrida++; // fica com o que já havia, e com as fontes por repetir
      aRepetir = false;
      notifyListeners();
    } else {
      servico.parar();
    }
  }

  /// Verifica as que ficaram por verificar quando se parou.
  Future<void> continuar() async {
    if (_fase == FaseRotina.interrompida) await _recomecar();
  }

  Future<void> _recomecar() async {
    final minha = _corrida;
    _naMeta = false;
    _fase = FaseRotina.aVerificar;
    _paragens = servico.paragens;
    _aJuntar = true; // as que ainda estão a sair não contam como canceladas
    notifyListeners();
    await _livre();
    _aJuntar = false;
    if (minha != _corrida || _fase != FaseRotina.aVerificar) return;
    if (servico.paragens != _paragens) return _interrompida();
    _porNaFila([for (final l in area.listas) if (_ids.contains(l.id) && !_resultados.containsKey(l.id)) l]);
  }

  /// As que Parar interrompeu demoram um instante a sair: até lá não entram outra vez na fila.
  Future<void> _livre() async {
    if (!servico.ocupado) return;
    final c = Completer<void>();
    void ver() {
      if (!servico.ocupado && !c.isCompleted) c.complete();
    }

    servico.addListener(ver);
    await c.future;
    servico.removeListener(ver);
  }

  // ------------------------------------------------------------------ enviar

  final _porEnviar = <String>{};
  final _novas = <String>{};
  final _acabadas = <String>[];
  Timer? _temporizador;
  Future<void> _envios = Future.value();

  /// O último envio não se conseguiu gravar (null = tudo bem). Tenta-se outra vez no seguinte.
  String? erroEnvio;

  Future<void> _enviar() {
    _temporizador?.cancel();
    _temporizador = null;
    if (_porEnviar.isEmpty) return _envios;
    return _envios = _envios.then((_) => _enviarJa());
  }

  Future<void> _enviarJa() async {
    final ids = Set.of(_porEnviar);
    _porEnviar.clear();
    final la = {for (final l in biblioteca.listas) chave(l.conta)};
    final listas = [
      for (final id in ids)
        if (area.porId(id) case final l? when _serve(l, la)) l,
    ];
    if (listas.isEmpty) return;
    try {
      await biblioteca.receber(listas, ModoEnvio.adicionar, canaisDe: area.canaisGuardados);
      _novas.addAll([for (final l in listas) if (!la.contains(chave(l.conta))) chave(l.conta)]);
      erroEnvio = null;
    } catch (e) {
      erroEnvio = descreverErro(e);
      _porEnviar.addAll(ids);
    }
    notifyListeners();
  }

  /// As que já lá estão recebem o resultado, seja qual for; das outras só vão as boas (e as
  /// inconclusivas, se assim se escolheu). Uma que se tirou de Ver TV a meio não volta.
  bool _serve(Lista l, Set<String> emVerTv) {
    final k = chave(l.conta);
    if (emVerTv.contains(k)) return true;
    if (_verTvNoInicio.contains(k)) return false;
    return switch (l.ultima?.estado) {
      'funciona' => true,
      'inconclusivo' => _opcoes.enviarInconclusivas,
      _ => false,
    };
  }

  // ------------------------------------------------------------------ o que se mostra

  /// A chave de cada lista desta rotina (id do Gestor → [chave]).
  final _chaves = <String, String>{};

  /// As listas desta rotina, pela ordem em que entraram, e o resultado de cada uma (null = falta).
  Iterable<String> get ids => _ids;
  String? resultadoDe(String id) => _resultados[id];

  /// O canal que deu imagem nesta lista de Ver TV, e quantos ela tem (null = não se sabe).
  (Canal, int)? canalDe(Lista l) => _canais[chave(l.conta)];
  final _canais = <String, (Canal, int)>{};

  /// Uma imagem do canal que a verificação abriu nesta lista de Ver TV (null = não há).
  Uint8List? imagemDe(Lista l) => _imagens[chave(l.conta)];
  final _imagens = <String, Uint8List>{};
  final _videos = <String, Uint8List>{};
  bool _aTirar = false;

  /// As que se mostram em «Ver já»: das outras não se guarda nada.
  static const maximoImagens = 20;

  /// Uma de cada vez, à parte da verificação, que não espera por elas.
  void _guardarVideo(String id, Uint8List video) {
    final k = _chaves[id];
    if (k == null || !_ids.contains(id) || _imagens.length + _videos.length >= maximoImagens) return;
    _videos[k] = video;
    if (!_aTirar) unawaited(_tirarImagens());
  }

  Future<void> _tirarImagens() async {
    _aTirar = true;
    try {
      while (_videos.isNotEmpty && !_fechada) {
        final k = _videos.keys.first, video = _videos[k]!;
        Uint8List? imagem;
        try {
          imagem = await tirarImagem!(video);
        } catch (_) {
          // fica o logótipo
        }
        // outra rotina entretanto: o vídeo já não é desta
        if (!identical(_videos[k], video)) continue;
        _videos.remove(k);
        if (imagem == null) continue;
        _imagens[k] = imagem;
        notifyListeners();
      }
    } finally {
      _aTirar = false;
    }
  }

  /// Quando se viu funcionar cada uma das últimas: o ritmo a que aparecem.
  final _quandoBoas = <DateTime>[];
  DateTime? _inicio;

  /// Quanto demorou a rotina toda (null = ainda não acabou tudo).
  Duration? get demorou => _demorou;
  Duration? _demorou;

  /// Quanto falta para o «Pronto» (null = ainda não se sabe) e se é por chegar à meta.
  (Duration, bool)? get estimativa {
    final tudo = funcionam > 0 ? servico.estimativaSemDificeis : servico.estimativaRestante;
    if (tudo == null) return null;
    if (meta == 0 || _quandoBoas.length < 5) return (tudo, false);
    final porBoa = _agora().difference(_quandoBoas.first) ~/ (_quandoBoas.length - 1);
    final ateMeta = porBoa * (meta - funcionam);
    return ateMeta < tudo ? (ateMeta, true) : (tudo, false);
  }

  Set<String> get _chavesDaRotina =>
      {for (final id in _resultados.keys) if (area.porId(id) != null) ?_chaves[id]};

  List<Lista> _emVerTv(String estado) {
    final minhas = _chavesDaRotina;
    return [
      for (final l in biblioteca.listas)
        if (l.ultima?.estado == estado && minhas.contains(chave(l.conta))) l,
    ];
  }

  /// As desta rotina que estão em Ver TV e funcionam (ou ficaram inconclusivas).
  int get boasEmVerTv => _emVerTv('funciona').length;
  int get inconclusivasEmVerTv => _emVerTv('inconclusivo').length;

  /// Quantas das [boasEmVerTv] entraram com esta rotina (as inconclusivas contam-se à parte).
  int get novas => _emVerTv('funciona').where((l) => _novas.contains(chave(l.conta))).length;

  /// As que já estavam em Ver TV quando começou e deixaram de funcionar.
  List<Lista> get deixaramDeFuncionar =>
      [for (final l in _emVerTv('nao_funciona')) if (_verTvNoInicio.contains(chave(l.conta))) l];

  /// As listas de Ver TV que esta rotina viu funcionar, a mais recente primeiro.
  List<Lista> get acabadas {
    if (_acabadas.isEmpty) return const [];
    final porChave = {for (final l in biblioteca.listas) chave(l.conta): l};
    return [for (final k in _acabadas) if (porChave[k] case final l? when l.ultima?.estado == 'funciona') l];
  }

  /// As que se mostram em «Ver já», a mais recente primeiro: as de Ver TV e, das que se pediram, também
  /// as que ainda só estão no Gestor.
  List<Lista> get paraVer {
    if (_acabadas.isEmpty) return const [];
    bool boa(Lista? l) => l?.ultima?.estado == 'funciona';
    final emVerTv = {for (final l in biblioteca.listas) chave(l.conta): l};
    final doGestor = {for (final id in _pedidas) if (_resultados[id] == 'funciona') _chaves[id]!: area.porId(id)};
    return [
      for (final k in _acabadas)
        if (boa(emVerTv[k])) emVerTv[k]! else if (boa(doGestor[k])) doGestor[k]!,
    ];
  }

  /// As pedidas que funcionam e ainda não estão em Ver TV.
  List<Lista> get porEnviar {
    if (_pedidas.isEmpty) return const [];
    final la = {for (final l in biblioteca.listas) chave(l.conta)};
    return [
      for (final id in _pedidas)
        if (_resultados[id] == 'funciona')
          if (area.porId(id) case final l? when !la.contains(_chaves[id])) l,
    ];
  }

  void _aoMudarListas() {
    if (_fase != FaseRotina.parada) notifyListeners();
  }

  bool _fechada = false;

  @override
  void notifyListeners() {
    if (!_fechada) super.notifyListeners();
  }

  @override
  void dispose() {
    _fechada = true;
    _corrida++;
    _temporizador?.cancel();
    servico.aoConcluir.remove(_concluiu);
    if (tirarImagem != null) servico.aoDarImagem = null;
    _videos.clear();
    servico.removeListener(_aoMudarServico);
    biblioteca.removeListener(_aoMudarListas);
    _opcoes.removeListener(_verMeta);
    super.dispose();
  }
}
