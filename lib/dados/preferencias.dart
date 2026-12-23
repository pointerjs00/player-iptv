import '../edicao.dart';
import '../importar/posts_por_data.dart' show stbBase;
import '../importar/telegram.dart' show telegramCanalOmissao;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../ui/player/configuracao_mpv.dart';
import 'biblioteca.dart' show escreverAtomico;
import '../idioma/idioma.dart';

/// Como a imagem ocupa o ecrã.
enum FormatoImagem {
  /// Imagem inteira, com barras se o formato não for o do ecrã.
  ajustar('ajustar', 'Ajustar'),

  /// Enche o ecrã sem deformar (corta as pontas).
  preencher('preencher', 'Preencher'),

  /// Enche o ecrã deformando a imagem.
  esticar('esticar', 'Esticar'),

  /// Força 16:9 (canais com o formato mal marcado).
  r16x9('16:9', '16:9'),

  /// Força 4:3.
  r4x3('4:3', '4:3'),

  /// Aumenta a imagem ajustada em 25 % (tira as barras pretas gravadas na própria imagem).
  zoom('zoom', 'Zoom');

  const FormatoImagem(this.nome, this._rotulo);

  /// O nome guardado nas preferências.
  final String nome;

  /// O texto mostrado.
  final String _rotulo;
  String get rotulo => tr(_rotulo);

  static FormatoImagem deNome(String? n) => values.firstWhere((f) => f.nome == n, orElse: () => ajustar);
}

/// O desentrelaçamento do player (canais 1080i/576i/480i).
enum ModoDesentrelacamento {
  /// Só as imagens que o mpv vê entrelaçadas (o "ligado" de antes).
  automatico('automatico', 'Automático'),

  /// Todas as imagens, mesmo as que o mpv vê como progressivas (canais mal marcados).
  ligado('ligado', 'Ligado'),

  desligado('desligado', 'Desligado');

  const ModoDesentrelacamento(this.nome, this._rotulo);

  /// O nome guardado nas preferências.
  final String nome;

  /// O texto mostrado.
  final String _rotulo;
  String get rotulo => tr(_rotulo);

  /// null: nome desconhecido.
  static ModoDesentrelacamento? deNome(String? n) => values.where((m) => m.nome == n).firstOrNull;
}

/// O tamanho da interface na TV e no Windows (no telemóvel fica sempre a 100 %).
enum TamanhoInterface {
  /// Toda a interface a 80 % (cabe mais em cada ecrã).
  compacto('Compacto'),

  /// O tamanho de antes.
  normal('Normal');

  const TamanhoInterface(this._rotulo);

  /// O texto mostrado (o nome guardado é o `name`).
  final String _rotulo;
  String get rotulo => tr(_rotulo);

  static TamanhoInterface deNome(String? n) => values.firstWhere((t) => t.name == n, orElse: () => compacto);
}

/// O que a app ensina uma vez, depois da introdução.
enum Dica { player, verTv, gestor }

/// Já se viu esta dica: fica gravado logo.
void darDicaComoVista(Dica d, [Preferencias? preferencias]) {
  final p = preferencias ?? Preferencias.atual;
  if (!p._dicasPorVer.contains(d.name)) return;
  p.dicaVista(d);
  unawaited(p.guardar().catchError((Object _) {})); // fica por gravar e volta a tentar-se
}

/// O motor do player no Android (no Windows é sempre o mpv).
enum MotorAndroid {
  /// O ExoPlayer (Media3) numa `SurfaceView`: a imagem vai do descodificador para o ecrã.
  exoplayer('exoplayer', 'ExoPlayer'),

  /// O mpv (media_kit): desentrelaçamento, modo Compatível e descodificação por software.
  mpv('mpv', 'mpv');

  const MotorAndroid(this.nome, this.rotulo);

  /// O nome guardado nas preferências.
  final String nome;

  /// O texto mostrado.
  final String rotulo;

  /// Um nome desconhecido dá o ExoPlayer (a omissão).
  static MotorAndroid deNome(String? n) => values.firstWhere((m) => m.nome == n, orElse: () => exoplayer);
}

/// Como se recua no direto (Definições › Imagem e som › «Recuar no direto»).
enum RecuoDireto {
  /// O canal grava-se no armazenamento (até [Preferencias.reservaDiretoGb]) e apaga-se ao mudar de
  /// canal: recua-se e pausa-se minutos.
  armazenamento('armazenamento', 'Armazenamento',
      'Grava o canal no armazenamento interno para poderes recuar e pausar. Apagado ao mudar de canal.'),

  /// O canal grava-se num anel em RAM (128 MiB no Android, 256 MiB no Windows): menos tempo.
  memoria('memoria', 'Memória', 'Guarda os últimos minutos em memória (menos tempo, sem usar o armazenamento).'),

  /// Sem gravar (o mpv fica com o seu cache, como sempre). Os canais Stalker passam na mesma por um
  /// anel pequeno em RAM, só para coser as religações (sem recuo nem pausa com gravação).
  desligado('desligado', 'Desligado', 'Sem recuo no direto.');

  const RecuoDireto(this.nome, this._rotulo, this._descricao);

  /// O nome guardado nas preferências.
  final String nome;

  /// O texto mostrado.
  final String _rotulo;
  String get rotulo => tr(_rotulo);

  /// A explicação nas Definições (a da escolha atual).
  final String _descricao;
  String get descricao => tr(_descricao);

  /// Um nome desconhecido dá Armazenamento (a omissão).
  static RecuoDireto deNome(String? n) => values.firstWhere((r) => r.nome == n, orElse: () => armazenamento);
}

/// As datas em que a rotina do Gestor procura listas: uma regra, que vale para o dia em que corre.
enum PeriodoFontes {
  hoje('Hoje', 0),
  ontemEHoje('Ontem e hoje', 1),
  seteDias('Últimos 7 dias', 6);

  const PeriodoFontes(this._rotulo, this._diasAntes);
  final String _rotulo;
  final int _diasAntes;
  String get rotulo => tr(_rotulo);

  (DateTime, DateTime) datas(DateTime agora) =>
      (DateTime(agora.year, agora.month, agora.day - _diasAntes), DateTime(agora.year, agora.month, agora.day));

  static PeriodoFontes deNome(String? n) => values.asNameMap()[n] ?? hoje;
}

/// As preferências da app (`preferencias.json`), partilhadas pelo player (aqui), pela
/// verificação e pelo ecrã de Definições. Valem para todos os canais, no Android e no Windows.
///
/// No Windows a janela principal e a janela do player (o mesmo exe com `--player`) têm cada
/// uma a sua cópia e gravam no mesmo ficheiro: cada uma grava só as chaves que mudou, relê o
/// ficheiro antes de gravar e usa um ficheiro temporário único; [recarregar] apanha o que a
/// outra janela gravou. A velocidade não é preferência: cada canal começa a 1×.
class Preferencias extends ChangeNotifier {
  /// O motor por omissão: o ExoPlayer na TV, o mpv no telemóvel. O ajuste da taxa do ecrã vem
  /// desligado (mudar o modo deixa a TV preta uns segundos): só quem o ligar.
  Preferencias._(this._pasta, {required bool tv})
      : _tv = tv,
        _ajustarTaxaEcra = false,
        _motorAndroid = tv ? MotorAndroid.exoplayer : MotorAndroid.mpv;

  /// Sem ficheiro (testes, ou antes de [abrir]): os valores por omissão.
  Preferencias.omissao({bool tv = false}) : this._(null, tv: tv);

  /// As preferências em uso (abertas no arranque, em `main`).
  static Preferencias atual = Preferencias.omissao();

  static const nomeFicheiro = 'preferencias.json';

  /// Quanto se espera pelo bloqueio do ficheiro (outra janela a gravar) antes de desistir.
  static Duration esperaBloqueio = const Duration(seconds: 5);

  /// O tempo limite da verificação por omissão e os seus limites, em segundos.
  /// O volume do sistema ao abrir o player no telemóvel Android, em % do máximo.
  static const padraoVolumeInicialSistema = 50;

  static const padraoTimeoutVerificacao = 8, minTimeoutVerificacao = 5, maxTimeoutVerificacao = 30;

  /// Quantas listas se verificam ao mesmo tempo (omissão e limites).
  static const padraoListasEmSimultaneo = 8, minListasEmSimultaneo = 1, maxListasEmSimultaneo = 20;

  /// O tempo limite de cada lista (todos os canais de teste), em segundos (omissão e limites).
  /// As metas que se podem escolher (0 = verificar todas).
  static const metasListas = [50, 100, 200, 0], padraoMetaListas = 100;

  static const padraoTempoLimiteLista = 30, minTempoLimiteLista = 10, maxTempoLimiteLista = 300;

  /// O espaço reservado para o direto gravado, em GB (omissão e limites).
  static const padraoReservaDiretoGb = 2, minReservaDiretoGb = 1, maxReservaDiretoGb = 3;

  /// O ficheiro da v1 (só tinha a descodificação e a taxa do ecrã): lido se não houver o novo.
  static const _antigo = 'preferencias_player.json';

  final Directory? _pasta;

  /// Numa TV, o motor de origem é outro.
  final bool _tv;

  ModoDesentrelacamento _modoDesentrelacamento = ModoDesentrelacamento.automatico;
  FormatoImagem _formato = FormatoImagem.ajustar;
  bool _hardware = true;
  double _volume = 100;
  int _volumeInicialSistema = padraoVolumeInicialSistema;
  ModoDescodificacao _modoAndroid = ModoDescodificacao.direto;
  bool _ajustarTaxaEcra;
  MotorAndroid _motorAndroid;
  bool _modoTunel = false;
  bool _pouparDados = true;
  bool _contarTempo = true;
  List<String> _canaisTelegram = List.of(canaisTelegramOmissao);
  Set<String> _favoritosTelegram = {};
  List<String> _sitesListas = List.of(sitesListasOmissao);
  Set<String> _favoritosSites = {};
  Set<String>? _fontesSites, _fontesTelegram; // null = ainda não se escolheu
  bool _fontesVerTv = true;
  bool _enviarInconclusivas = true;
  PeriodoFontes _periodoFontes = PeriodoFontes.hoje;
  bool _pausarAoVer = true;
  bool _videoNoDestaque = true;
  bool _dicas = true;
  bool _introducaoVista = false;
  Set<String> _dicasPorVer = {};
  bool _comecarPelasBoas = true;
  bool _retestarInconclusivas = true;
  int _metaListas = padraoMetaListas;
  bool _saltarFalhadas = true;
  bool _gestorPorServidor = true;
  int _timeoutVerificacao = padraoTimeoutVerificacao;
  int _listasEmSimultaneo = padraoListasEmSimultaneo;
  int _tempoLimiteLista = padraoTempoLimiteLista;
  String _userAgent = '';
  TamanhoInterface _tamanhoInterface = TamanhoInterface.compacto;
  RecuoDireto _recuoDireto = RecuoDireto.armazenamento;
  int _reservaDiretoGb = padraoReservaDiretoGb;
  Idioma _idioma = Idioma.pt;

  /// As chaves mudadas aqui e ainda não gravadas: só essas se escrevem (as outras são da outra janela).
  final _sujas = <String>{};

  /// Desentrelaçamento (Automático por omissão: só nas imagens entrelaçadas). Grava-se em
  /// `modo_desentrelacamento`; os ficheiros e as cópias antigas só têm `desentrelacar` (true =
  /// Automático, false = Desligado), que se continua a gravar para as versões anteriores da app.
  ModoDesentrelacamento get modoDesentrelacamento => _modoDesentrelacamento;
  set modoDesentrelacamento(ModoDesentrelacamento v) {
    if (_modoDesentrelacamento == v) return;
    _sujas.add('desentrelacar');
    _mudar(_chaveModoDesentrelacamento, true, () => _modoDesentrelacamento = v);
  }

  static const _chaveModoDesentrelacamento = 'modo_desentrelacamento';

  /// Há desentrelaçamento (Automático ou Ligado). Ligar (o interruptor das Definições) dá
  /// Automático, a não ser que já esteja Ligado.
  bool get desentrelacar => _modoDesentrelacamento != ModoDesentrelacamento.desligado;
  set desentrelacar(bool v) => modoDesentrelacamento = !v
      ? ModoDesentrelacamento.desligado
      : (desentrelacar ? _modoDesentrelacamento : ModoDesentrelacamento.automatico);

  FormatoImagem get formato => _formato;
  set formato(FormatoImagem v) => _mudar('formato', _formato != v, () => _formato = v);

  /// Descodificação por hardware (desligada = software, para aparelhos com problemas).
  bool get hardware => _hardware;
  set hardware(bool v) => _mudar('hardware', _hardware != v, () => _hardware = v);

  /// Volume do player, 0–100.
  double get volume => _volume;
  set volume(double v) {
    final n = v.clamp(0, 100).toDouble();
    _mudar('volume', _volume != n, () => _volume = n);
  }

  /// Telemóvel Android: o volume do sistema (em % do máximo) ao abrir o player, 0–100.
  int get volumeInicialSistema => _volumeInicialSistema;
  set volumeInicialSistema(int v) {
    final n = v.clamp(0, 100);
    _mudar('volumeInicialSistema', _volumeInicialSistema != n, () => _volumeInicialSistema = n);
  }

  /// Descodificação por hardware no Android: direta (por omissão) ou "Compatível".
  ModoDescodificacao get modoAndroid => _modoAndroid;
  set modoAndroid(ModoDescodificacao v) => _mudar('modoAndroid', _modoAndroid != v, () => _modoAndroid = v);

  /// "Ajustar a taxa do ecrã ao canal" (ligada por omissão na TV).
  bool get ajustarTaxaEcra => _ajustarTaxaEcra;
  set ajustarTaxaEcra(bool v) => _mudar(_chaveTaxaEcra, _ajustarTaxaEcra != v, () => _ajustarTaxaEcra = v);

  /// A chave do ajuste da taxa do ecrã desde a 1.0.36 (a antiga, 'ajustarTaxaEcra', ignora-se).
  static const _chaveTaxaEcra = 'taxaEcraAoCanal';

  /// O motor do player no Android (por omissão o ExoPlayer na TV e o mpv no telemóvel; no
  /// Windows é sempre o mpv).
  MotorAndroid get motorAndroid => _motorAndroid;
  set motorAndroid(MotorAndroid v) => _mudar('motorAndroid', _motorAndroid != v, () => _motorAndroid = v);

  /// Os canais do Telegram guardados (Gestor › Importar › Listas do Telegram), pela ordem em
  /// que se juntaram. Os nomes sem "@".
  List<String> get canaisTelegram => List.unmodifiable(_canaisTelegram);

  /// Os canais do Telegram favoritos (aparecem primeiro; «Todos os favoritos» procura neles).
  Set<String> get favoritosTelegram => Set.unmodifiable(_favoritosTelegram);

  /// Junta um canal do Telegram (se ainda não estiver).
  void juntarCanalTelegram(String canal) {
    final ja = _canaisTelegram.any((c) => c.toLowerCase() == canal.toLowerCase());
    _mudar('canaisTelegram', !ja, () => _canaisTelegram = [..._canaisTelegram, canal]);
  }

  /// Tira um canal do Telegram (e dos favoritos).
  void removerCanalTelegram(String canal) {
    _mudar('canaisTelegram', _canaisTelegram.contains(canal),
        () => _canaisTelegram = [for (final c in _canaisTelegram) if (c != canal) c]);
    _mudar('favoritosTelegram', _favoritosTelegram.contains(canal),
        () => _favoritosTelegram = {..._favoritosTelegram}..remove(canal));
  }

  /// Põe/tira um canal do Telegram dos favoritos.
  void alternarFavoritoTelegram(String canal) => _mudar('favoritosTelegram', true, () {
        final f = {..._favoritosTelegram};
        if (!f.remove(canal)) f.add(canal);
        _favoritosTelegram = f;
      });

  /// Os sites guardados em «Listas de um site», pela ordem em que se juntaram (no máximo
  /// [maxSitesListas]).
  List<String> get sitesListas => List.unmodifiable(_sitesListas);

  /// Os sites favoritos («Todos os favoritos» lê-os todos seguidos).
  Set<String> get favoritosSites => Set.unmodifiable(_favoritosSites);

  /// Junta um site aos guardados (no fim; um repetido não se junta).
  void juntarSiteListas(String site) => _mudar(
      'sitesListas',
      !_sitesListas.contains(site) && _sitesListas.length < maxSitesListas,
      () => _sitesListas = [..._sitesListas, site]);

  /// Troca o endereço de um site guardado, no mesmo lugar (e continua favorito se era). Para um
  /// endereço que já está guardado não muda nada: devolve false.
  bool editarSiteListas(String antigo, String novo) {
    if (antigo == novo) return true;
    if (!_sitesListas.contains(antigo) || _sitesListas.contains(novo)) return false;
    _mudar('sitesListas', true, () => _sitesListas = [for (final s in _sitesListas) s == antigo ? novo : s]);
    _mudar('favoritosSites', _favoritosSites.contains(antigo),
        () => _favoritosSites = {for (final s in _favoritosSites) s == antigo ? novo : s});
    final fontes = _fontesSites;
    _mudar('fontesSites', fontes != null && fontes.contains(antigo),
        () => _fontesSites = {for (final s in fontes!) s == antigo ? novo : s});
    return true;
  }

  /// Tira um site dos guardados (e dos favoritos).
  void removerSiteListas(String site) {
    _mudar('sitesListas', _sitesListas.contains(site),
        () => _sitesListas = [for (final s in _sitesListas) if (s != site) s]);
    _mudar('favoritosSites', _favoritosSites.contains(site),
        () => _favoritosSites = {..._favoritosSites}..remove(site));
  }

  void alternarFavoritoSite(String site) => _mudar('favoritosSites', true, () {
        final f = {..._favoritosSites};
        if (!f.remove(site)) f.add(site);
        _favoritosSites = f;
      });

  bool get _semFavoritos => _favoritosSites.isEmpty && _favoritosTelegram.isEmpty;

  /// Os sites onde «Atualizar tudo» procura: os escolhidos em «Mudar fontes»; antes de escolher, os
  /// favoritos (ou todos os guardados, se não há favoritos nenhuns).
  List<String> get sitesDaRotina => _daRotina(_sitesListas, _fontesSites, _favoritosSites);

  /// Os canais do Telegram onde «Atualizar tudo» procura (ver [sitesDaRotina]).
  List<String> get canaisDaRotina => _daRotina(_canaisTelegram, _fontesTelegram, _favoritosTelegram);

  List<String> _daRotina(List<String> guardados, Set<String>? escolhidos, Set<String> favoritos) {
    if (escolhidos == null && _semFavoritos) return List.unmodifiable(guardados);
    return [for (final x in guardados) if ((escolhidos ?? favoritos).contains(x)) x];
  }

  /// «Atualizar tudo» verifica também as listas que já estão em Ver TV.
  bool get fontesVerTv => _fontesVerTv;

  void escolherFontes({required Set<String> sites, required Set<String> canais, required bool verTv}) {
    _mudar('fontesSites', true, () => _fontesSites = {...sites});
    _mudar('fontesTelegram', true, () => _fontesTelegram = {...canais});
    _mudar('fontesVerTv', _fontesVerTv != verTv, () => _fontesVerTv = verTv);
  }

  /// «Atualizar tudo» envia para Ver TV também as listas inconclusivas.
  bool get enviarInconclusivas => _enviarInconclusivas;
  set enviarInconclusivas(bool v) =>
      _mudar('enviarInconclusivas', _enviarInconclusivas != v, () => _enviarInconclusivas = v);

  /// As datas em que «Atualizar tudo» procura.
  PeriodoFontes get periodoFontes => _periodoFontes;
  set periodoFontes(PeriodoFontes v) => _mudar('periodoFontes', _periodoFontes != v, () => _periodoFontes = v);

  /// A verificação faz pausa enquanto se vê um canal.
  bool get pausarAoVer => _pausarAoVer;
  set pausarAoVer(bool v) => _mudar('pausarAoVer', _pausarAoVer != v, () => _pausarAoVer = v);

  /// O canal do destaque de Ver TV a dar, sem som (desligado: só a imagem).
  bool get videoNoDestaque => _videoNoDestaque;
  set videoNoDestaque(bool v) => _mudar('videoNoDestaque', _videoNoDestaque != v, () => _videoNoDestaque = v);

  /// «Dicas na primeira vez»: as lições do player e as dicas de cada ecrã.
  bool get dicas => _dicas;
  set dicas(bool v) => _mudar('dicas', _dicas != v, () => _dicas = v);

  /// A introdução já se viu (ou saltou): não volta a abrir sozinha.
  bool get introducaoVista => _introducaoVista;
  set introducaoVista(bool v) => _mudar('introducaoVista', _introducaoVista != v, () => _introducaoVista = v);

  /// Ainda falta mostrar esta dica (só as arma a introdução: quem já usava a app não as vê).
  bool faltaDica(Dica d) => _dicas && _dicasPorVer.contains(d.name);

  void armarDicas(Iterable<Dica> ds) =>
      _mudar('dicasPorVer', true, () => _dicasPorVer = {..._dicasPorVer, for (final d in ds) d.name});

  void dicaVista(Dica d) => _mudar(
      'dicasPorVer', _dicasPorVer.contains(d.name), () => _dicasPorVer = {..._dicasPorVer}..remove(d.name));

  /// A verificação começa pelas listas que funcionaram da última vez.
  bool get comecarPelasBoas => _comecarPelasBoas;
  set comecarPelasBoas(bool v) => _mudar('comecarPelasBoas', _comecarPelasBoas != v, () => _comecarPelasBoas = v);

  /// As inconclusivas são testadas uma segunda vez, com mais tempo.
  bool get retestarInconclusivas => _retestarInconclusivas;
  set retestarInconclusivas(bool v) =>
      _mudar('retestarInconclusivas', _retestarInconclusivas != v, () => _retestarInconclusivas = v);

  /// Com muitas listas, «Atualizar tudo» pára quando já houver estas a funcionar (0 = verifica todas).
  int get metaListas => _metaListas;
  set metaListas(int v) {
    final n = metasListas.contains(v) ? v : padraoMetaListas;
    _mudar('metaListas', _metaListas != n, () => _metaListas = n);
  }

  /// «Atualizar tudo» não repete as listas que falharam nos últimos dias.
  bool get saltarFalhadas => _saltarFalhadas;
  set saltarFalhadas(bool v) => _mudar('saltarFalhadas', _saltarFalhadas != v, () => _saltarFalhadas = v);

  /// No Gestor, as listas juntas por servidor (false: uma a uma).
  bool get gestorPorServidor => _gestorPorServidor;
  set gestorPorServidor(bool v) => _mudar('gestorPorServidor', _gestorPorServidor != v, () => _gestorPorServidor = v);

  /// Contar o tempo de visualização (as estatísticas do Início; ficam só no aparelho).
  bool get contarTempo => _contarTempo;
  set contarTempo(bool v) => _mudar('contarTempo', _contarTempo != v, () => _contarTempo = v);

  /// No telemóvel Android, com dados móveis (ou numa rede limitada): pedir confirmação antes do
  /// que pode gastar muitos dados (o guia de todos os canais, carregar canais, verificar listas).
  bool get pouparDados => _pouparDados;
  set pouparDados(bool v) => _mudar('pouparDados', _pouparDados != v, () => _pouparDados = v);

  /// O túnel de vídeo do ExoPlayer (desligado por omissão: só alguns aparelhos o suportam bem).
  bool get modoTunel => _modoTunel;
  set modoTunel(bool v) => _mudar('modoTunel', _modoTunel != v, () => _modoTunel = v);

  /// O tempo limite da verificação de cada canal, em segundos (5–30; 8 por omissão). A 2.ª
  /// volta das inconclusivas usa o dobro.
  int get timeoutVerificacao => _timeoutVerificacao;
  set timeoutVerificacao(int v) {
    final n = v.clamp(minTimeoutVerificacao, maxTimeoutVerificacao);
    _mudar('timeoutVerificacao', _timeoutVerificacao != n, () => _timeoutVerificacao = n);
  }

  /// Quantas listas se verificam ao mesmo tempo (1–20; 8 por omissão).
  int get listasEmSimultaneo => _listasEmSimultaneo;
  set listasEmSimultaneo(int v) {
    final n = v.clamp(minListasEmSimultaneo, maxListasEmSimultaneo);
    _mudar('listasEmSimultaneo', _listasEmSimultaneo != n, () => _listasEmSimultaneo = n);
  }

  /// O tempo limite de cada lista na verificação, em segundos (10–300; 30 por omissão).
  int get tempoLimiteLista => _tempoLimiteLista;
  set tempoLimiteLista(int v) {
    final n = v.clamp(minTempoLimiteLista, maxTempoLimiteLista);
    _mudar('tempoLimiteLista', _tempoLimiteLista != n, () => _tempoLimiteLista = n);
  }

  /// O user-agent personalizado ('' = o por omissão): só nos pedidos M3U e Xtream (o Stalker
  /// mantém o do MAG). Sem quebras de linha nem caracteres de controlo (é um cabeçalho HTTP).
  String get userAgent => _userAgent;
  set userAgent(String v) {
    var n = v.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    if (n.length > 200) n = n.substring(0, 200);
    _mudar('userAgent', _userAgent != n, () => _userAgent = n);
  }

  /// Definições › Avançado: volta tudo aos valores de origem.
  void reporAvancado() {
    motorAndroid = _tv ? MotorAndroid.exoplayer : MotorAndroid.mpv;
    modoTunel = false;
    modoAndroid = ModoDescodificacao.direto;
    modoDesentrelacamento = ModoDesentrelacamento.automatico;
    hardware = true;
    userAgent = '';
  }

  /// O tamanho da interface (Compacto por omissão): ver `escalaPara`.
  TamanhoInterface get tamanhoInterface => _tamanhoInterface;
  set tamanhoInterface(TamanhoInterface v) =>
      _mudar('tamanhoInterface', _tamanhoInterface != v, () => _tamanhoInterface = v);

  /// Como se recua no direto (Armazenamento por omissão).
  RecuoDireto get recuoDireto => _recuoDireto;
  set recuoDireto(RecuoDireto v) => _mudar('recuoDireto', _recuoDireto != v, () => _recuoDireto = v);

  /// O espaço reservado para o direto gravado, em GB (1–3; 2 por omissão). O gravado nunca passa
  /// disto (e baixa se o aparelho tiver pouco espaço livre).
  int get reservaDiretoGb => _reservaDiretoGb;
  set reservaDiretoGb(int v) {
    final n = v.clamp(minReservaDiretoGb, maxReservaDiretoGb);
    _mudar('reservaDiretoGb', _reservaDiretoGb != n, () => _reservaDiretoGb = n);
  }

  /// O idioma da interface (português por omissão). Na preferência atual ([atual]) muda logo o
  /// [idiomaApp] (os ecrãs reconstroem-se com os textos novos).
  Idioma get idioma => _idioma;
  set idioma(Idioma v) {
    _mudar('idioma', _idioma != v, () => _idioma = v);
    if (identical(this, atual)) idiomaApp.value = v;
  }

  void _mudar(String chave, bool mudou, VoidCallback f) {
    if (!mudou) return;
    f();
    _sujas.add(chave);
    notifyListeners();
  }

  /// Nunca lança: sem ficheiro, ficheiro estragado ou valores de outro tipo dão os valores
  /// por omissão (só os campos estragados; o ficheiro estragado fica guardado como `.bak`).
  static Future<Preferencias> abrir(Directory pasta, {bool tv = false}) async {
    final p = Preferencias._(pasta, tv: tv);
    for (final nome in const [nomeFicheiro, _antigo]) {
      final f = _ficheiro(pasta, nome);
      try {
        if (!await f.exists()) continue;
        var estragado = false;
        try {
          final lido = jsonDecode(utf8.decode(await f.readAsBytes()));
          if (lido is Map) {
            estragado = !p._ler(lido);
          } else {
            estragado = true;
          }
        } on FormatException {
          estragado = true;
        }
        if (estragado) await f.copy('${f.path}.bak');
      } catch (_) {
        // não se lê/copia: fica-se pelos valores por omissão
      }
      return p; // o primeiro ficheiro que existe é o que vale
    }
    return p;
  }

  /// Lê os campos do mapa; false se algum tinha o tipo errado (esse fica por omissão).
  /// [lidas] recebe as chaves lidas com sucesso.
  bool _ler(Map m, [Set<String>? lidas]) {
    var ok = true;
    T? campo<T>(String chave) {
      final v = m[chave];
      if (v == null) return null;
      if (v is T) {
        lidas?.add(chave);
        return v;
      }
      ok = false;
      return null;
    }

    final modoDeint = ModoDesentrelacamento.deNome(campo<String>(_chaveModoDesentrelacamento));
    final antigoDeint = campo<bool>('desentrelacar');
    if (modoDeint != null) {
      _modoDesentrelacamento = modoDeint;
    } else if (antigoDeint != null) {
      _modoDesentrelacamento = antigoDeint ? ModoDesentrelacamento.automatico : ModoDesentrelacamento.desligado;
    }
    final formato = campo<String>('formato');
    if (formato != null) _formato = FormatoImagem.deNome(formato);
    _hardware = campo<bool>('hardware') ?? _hardware;
    final volume = campo<num>('volume');
    if (volume != null) _volume = volume.clamp(0, 100).toDouble();
    final volumeSistema = campo<num>('volumeInicialSistema');
    if (volumeSistema != null) _volumeInicialSistema = volumeSistema.round().clamp(0, 100);
    final modo = campo<String>('modoAndroid');
    if (modo != null) _modoAndroid = ModoDescodificacao.deNome(modo);
    // a chave antiga ('ajustarTaxaEcra', ligada por omissão na TV até à 1.0.35) não se lê: o ajuste
    // fica desligado uma vez para todos e quem o voltar a ligar fica com a chave nova
    _ajustarTaxaEcra = campo<bool>(_chaveTaxaEcra) ?? _ajustarTaxaEcra;
    final motor = campo<String>('motorAndroid');
    if (motor != null) _motorAndroid = MotorAndroid.deNome(motor);
    _modoTunel = campo<bool>('modoTunel') ?? _modoTunel;
    _pouparDados = campo<bool>('pouparDados') ?? _pouparDados;
    _contarTempo = campo<bool>('contarTempo') ?? _contarTempo;
    final canaisTg = campo<List>('canaisTelegram');
    if (canaisTg != null) _canaisTelegram = [for (final c in canaisTg) if (c is String && c.isNotEmpty) c];
    final sites = campo<List>('sitesListas');
    if (sites != null) _sitesListas = [for (final x in sites) if (x is String && x.isNotEmpty) x].take(maxSitesListas).toList();
    final favSites = campo<List>('favoritosSites');
    if (favSites != null) _favoritosSites = {for (final x in favSites) if (x is String) x};
    final favTg = campo<List>('favoritosTelegram');
    if (favTg != null) _favoritosTelegram = {for (final c in favTg) if (c is String) c};
    Set<String>? textos(String chave) {
      final v = campo<List>(chave);
      return v == null ? null : {for (final x in v) if (x is String) x};
    }

    _fontesSites = textos('fontesSites') ?? _fontesSites;
    _fontesTelegram = textos('fontesTelegram') ?? _fontesTelegram;
    _fontesVerTv = campo<bool>('fontesVerTv') ?? _fontesVerTv;
    _enviarInconclusivas = campo<bool>('enviarInconclusivas') ?? _enviarInconclusivas;
    final periodo = campo<String>('periodoFontes');
    if (periodo != null) _periodoFontes = PeriodoFontes.deNome(periodo);
    _pausarAoVer = campo<bool>('pausarAoVer') ?? _pausarAoVer;
    _videoNoDestaque = campo<bool>('videoNoDestaque') ?? _videoNoDestaque;
    _dicas = campo<bool>('dicas') ?? _dicas;
    _introducaoVista = campo<bool>('introducaoVista') ?? _introducaoVista;
    _dicasPorVer = textos('dicasPorVer') ?? _dicasPorVer;
    _comecarPelasBoas = campo<bool>('comecarPelasBoas') ?? _comecarPelasBoas;
    _retestarInconclusivas = campo<bool>('retestarInconclusivas') ?? _retestarInconclusivas;
    final meta = campo<num>('metaListas')?.toInt();
    if (metasListas.contains(meta)) _metaListas = meta!;
    _saltarFalhadas = campo<bool>('saltarFalhadas') ?? _saltarFalhadas;
    _gestorPorServidor = campo<bool>('gestorPorServidor') ?? _gestorPorServidor;
    final tempo = campo<num>('timeoutVerificacao');
    if (tempo != null) {
      _timeoutVerificacao = tempo.toInt().clamp(minTimeoutVerificacao, maxTimeoutVerificacao);
    }
    final simultaneo = campo<num>('listasEmSimultaneo');
    if (simultaneo != null) {
      _listasEmSimultaneo = simultaneo.toInt().clamp(minListasEmSimultaneo, maxListasEmSimultaneo);
    }
    final limiteLista = campo<num>('tempoLimiteLista');
    if (limiteLista != null) {
      _tempoLimiteLista = limiteLista.toInt().clamp(minTempoLimiteLista, maxTempoLimiteLista);
    }
    final ua = campo<String>('userAgent');
    if (ua != null) _userAgent = (Preferencias.omissao()..userAgent = ua)._userAgent;
    final tamanho = campo<String>('tamanhoInterface');
    if (tamanho != null) _tamanhoInterface = TamanhoInterface.deNome(tamanho);
    final recuo = campo<String>('recuoDireto');
    if (recuo != null) _recuoDireto = RecuoDireto.deNome(recuo);
    final reserva = campo<num>('reservaDiretoGb');
    if (reserva != null) _reservaDiretoGb = reserva.toInt().clamp(minReservaDiretoGb, maxReservaDiretoGb);
    final idioma = campo<String>('idioma');
    if (idioma != null) _idioma = Idioma.deNome(idioma);
    return ok;
  }

  Map<String, Object> _mapa() => {
        _chaveModoDesentrelacamento: _modoDesentrelacamento.nome,
        'desentrelacar': desentrelacar,
        'formato': _formato.nome,
        'hardware': _hardware,
        'volume': _volume,
        'volumeInicialSistema': _volumeInicialSistema,
        'modoAndroid': _modoAndroid.nome,
        _chaveTaxaEcra: _ajustarTaxaEcra,
        'motorAndroid': _motorAndroid.nome,
        'modoTunel': _modoTunel,
        'pouparDados': _pouparDados,
        'contarTempo': _contarTempo,
        'canaisTelegram': _canaisTelegram,
        'favoritosTelegram': _favoritosTelegram.toList(),
        'sitesListas': _sitesListas,
        'favoritosSites': _favoritosSites.toList(),
        'fontesSites': ?_fontesSites?.toList(),
        'fontesTelegram': ?_fontesTelegram?.toList(),
        'fontesVerTv': _fontesVerTv,
        'enviarInconclusivas': _enviarInconclusivas,
        'periodoFontes': _periodoFontes.name,
        'pausarAoVer': _pausarAoVer,
        'videoNoDestaque': _videoNoDestaque,
        'dicas': _dicas,
        'introducaoVista': _introducaoVista,
        'dicasPorVer': _dicasPorVer.toList(),
        'comecarPelasBoas': _comecarPelasBoas,
        'retestarInconclusivas': _retestarInconclusivas,
        'metaListas': _metaListas,
        'saltarFalhadas': _saltarFalhadas,
        'gestorPorServidor': _gestorPorServidor,
        'timeoutVerificacao': _timeoutVerificacao,
        'listasEmSimultaneo': _listasEmSimultaneo,
        'tempoLimiteLista': _tempoLimiteLista,
        'userAgent': _userAgent,
        'tamanhoInterface': _tamanhoInterface.name,
        'recuoDireto': _recuoDireto.nome,
        'reservaDiretoGb': _reservaDiretoGb,
        'idioma': _idioma.nome,
      };

  /// Todas as definições, para a cópia de segurança.
  /// (o que já se viu da introdução é deste aparelho: não vai na cópia)
  Map<String, Object> paraJson() => _mapa()
    ..remove('introducaoVista')
    ..remove('dicasPorVer');

  /// Aplica as definições de um mapa (cópia de segurança): só as chaves conhecidas e com o
  /// tipo certo mudam; ficam por gravar ([guardar]).
  void aplicar(Map m) {
    final lidas = <String>{};
    final outro = Preferencias.omissao(tv: _ajustarTaxaEcra).._ler(m, lidas);
    if (lidas.contains(_chaveModoDesentrelacamento) || lidas.contains('desentrelacar')) {
      modoDesentrelacamento = outro._modoDesentrelacamento;
    }
    if (lidas.contains('formato')) formato = outro._formato;
    if (lidas.contains('hardware')) hardware = outro._hardware;
    if (lidas.contains('volume')) volume = outro._volume;
    if (lidas.contains('volumeInicialSistema')) volumeInicialSistema = outro._volumeInicialSistema;
    if (lidas.contains('modoAndroid')) modoAndroid = outro._modoAndroid;
    if (lidas.contains(_chaveTaxaEcra)) ajustarTaxaEcra = outro._ajustarTaxaEcra;
    if (lidas.contains('motorAndroid')) motorAndroid = outro._motorAndroid;
    if (lidas.contains('modoTunel')) modoTunel = outro._modoTunel;
    if (lidas.contains('pouparDados')) pouparDados = outro._pouparDados;
    if (lidas.contains('contarTempo')) contarTempo = outro._contarTempo;
    if (lidas.contains('canaisTelegram')) {
      _mudar('canaisTelegram', true, () => _canaisTelegram = List.of(outro._canaisTelegram));
    }
    if (lidas.contains('sitesListas')) {
      _mudar('sitesListas', true, () => _sitesListas = List.of(outro._sitesListas));
    }
    if (lidas.contains('favoritosTelegram')) {
      _mudar('favoritosTelegram', true, () => _favoritosTelegram = {...outro._favoritosTelegram});
    }
    if (lidas.contains('favoritosSites')) {
      _mudar('favoritosSites', true, () => _favoritosSites = {...outro._favoritosSites});
    }
    if (lidas.contains('fontesSites')) {
      _mudar('fontesSites', true, () => _fontesSites = {...?outro._fontesSites});
    }
    if (lidas.contains('fontesTelegram')) {
      _mudar('fontesTelegram', true, () => _fontesTelegram = {...?outro._fontesTelegram});
    }
    if (lidas.contains('fontesVerTv')) {
      _mudar('fontesVerTv', _fontesVerTv != outro._fontesVerTv, () => _fontesVerTv = outro._fontesVerTv);
    }
    if (lidas.contains('enviarInconclusivas')) enviarInconclusivas = outro._enviarInconclusivas;
    if (lidas.contains('periodoFontes')) periodoFontes = outro._periodoFontes;
    if (lidas.contains('pausarAoVer')) pausarAoVer = outro._pausarAoVer;
    if (lidas.contains('videoNoDestaque')) videoNoDestaque = outro._videoNoDestaque;
    if (lidas.contains('dicas')) dicas = outro._dicas;
    if (lidas.contains('comecarPelasBoas')) comecarPelasBoas = outro._comecarPelasBoas;
    if (lidas.contains('retestarInconclusivas')) retestarInconclusivas = outro._retestarInconclusivas;
    if (lidas.contains('metaListas')) metaListas = outro._metaListas;
    if (lidas.contains('saltarFalhadas')) saltarFalhadas = outro._saltarFalhadas;
    if (lidas.contains('gestorPorServidor')) gestorPorServidor = outro._gestorPorServidor;
    if (lidas.contains('timeoutVerificacao')) timeoutVerificacao = outro._timeoutVerificacao;
    if (lidas.contains('listasEmSimultaneo')) listasEmSimultaneo = outro._listasEmSimultaneo;
    if (lidas.contains('tempoLimiteLista')) tempoLimiteLista = outro._tempoLimiteLista;
    if (lidas.contains('userAgent')) userAgent = outro._userAgent;
    if (lidas.contains('tamanhoInterface')) tamanhoInterface = outro._tamanhoInterface;
    if (lidas.contains('recuoDireto')) recuoDireto = outro._recuoDireto;
    if (lidas.contains('reservaDiretoGb')) reservaDiretoGb = outro._reservaDiretoGb;
    if (lidas.contains('idioma')) idioma = outro._idioma;
  }

  /// O mapa do ficheiro: vazio se não existe, null se existe mas está estragado (não é um mapa
  /// JSON). Lança [FileSystemException] se está bloqueado (a outra janela a trocá-lo): quem
  /// chama repete.
  static Future<Map<String, Object?>?> _lerFicheiro(File f) async {
    final List<int> bytes;
    try {
      bytes = await f.readAsBytes();
    } on PathNotFoundException {
      return {};
    }
    try {
      final lido = jsonDecode(utf8.decode(bytes));
      if (lido is Map) return {for (final e in lido.entries) '${e.key}': e.value};
    } on FormatException {
      // estragado
    }
    return null;
  }

  /// Repete [f] enquanto o ficheiro estiver bloqueado pela outra janela (Windows).
  static Future<T> _repetir<T>(Future<T> Function() f) async {
    for (var tentativa = 1;; tentativa++) {
      try {
        return await f();
      } on FileSystemException {
        if (tentativa >= 8) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 15 * tentativa));
      }
    }
  }

  /// Relê o ficheiro (gravado por outra janela) e aplica o que lá está, exceto o que mudou aqui
  /// e ainda não foi gravado. A janela do player chama-o ao abrir cada canal.
  Future<void> recarregar() async {
    final pasta = _pasta;
    if (pasta == null) return;
    final Map<String, Object?> m;
    try {
      m = await _repetir(() => _lerFicheiro(_ficheiro(pasta, nomeFicheiro))) ?? {};
    } on FileSystemException {
      return; // bloqueado de vez: fica-se com o que se tem
    }
    for (final k in _sujas) {
      m.remove(k);
    }
    final antes = jsonEncode(_mapa());
    _ler(m);
    if (identical(this, atual)) idiomaApp.value = _idioma;
    if (jsonEncode(_mapa()) != antes) notifyListeners();
  }

  Future<void> _gravacao = Future.value();

  /// Fecha o ficheiro de bloqueio `preferencias.lock` (exclusivo, entre processos) à volta de
  /// [f]; espera até [esperaBloqueio] e lança [FileSystemException] se não o conseguir.
  static Future<T> _comBloqueio<T>(Directory pasta, Future<T> Function() f) async {
    await pasta.create(recursive: true);
    final raf = await _ficheiro(pasta, 'preferencias.lock').open(mode: FileMode.append);
    try {
      final limite = DateTime.now().add(esperaBloqueio);
      while (true) {
        try {
          await raf.lock(FileLock.exclusive);
          break;
        } on FileSystemException {
          if (DateTime.now().isAfter(limite)) {
            throw const FileSystemException('as preferências estão a ser gravadas por outra janela');
          }
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
      }
      try {
        return await f();
      } finally {
        try {
          await raf.unlock();
        } on FileSystemException {
          // fechar o ficheiro também larga o bloqueio
        }
      }
    } finally {
      await raf.close();
    }
  }

  /// Grava (atómico: escreve ao lado, com um nome único por gravação, e troca), com o ficheiro
  /// bloqueado para os outros processos: lê, junta só as chaves mudadas aqui (a outra janela
  /// pode ter gravado as dela) e escreve. Se o ficheiro está estragado, guarda-o como `.bak` e
  /// escreve o estado completo. Se não consegue (bloqueio, disco), lança e as chaves continuam
  /// por gravar. As gravações desta instância correm uma de cada vez.
  Future<void> guardar() {
    final pasta = _pasta;
    if (pasta == null) return Future.value();
    final feito = _gravacao.then((_) async {
      final chaves = Set.of(_sujas);
      final valores = Map<String, Object>.of(_mapa())..removeWhere((k, _) => !chaves.contains(k));
      await _comBloqueio(pasta, () async {
        final f = _ficheiro(pasta, nomeFicheiro);
        var m = await _repetir(() => _lerFicheiro(f));
        if (m == null) {
          try {
            await f.copy('${f.path}.bak');
          } on FileSystemException {
            // sem cópia: escreve-se na mesma o estado completo
          }
          m = Map<String, Object?>.of(_mapa());
        }
        m.addAll(valores);
        await _repetir(() => escreverAtomico(f, jsonEncode(m)));
      });
      // deixam de estar por gravar só as que ninguém mudou entretanto
      final agora = _mapa();
      for (final k in chaves) {
        if (agora[k] == valores[k]) _sujas.remove(k);
      }
    });
    _gravacao = feito.then<void>((_) {}, onError: (Object e) => debugPrint('preferências não gravadas ($e)'));
    return feito;
  }

  static File _ficheiro(Directory pasta, String nome) => File('${pasta.path}${Platform.pathSeparator}$nome');
}

/// Os canais do Telegram de uma instalação nova (nenhum na edição de partilha: cada um junta os seus).
const canaisTelegramOmissao = edicaoPartilha ? <String>[] : <String>[telegramCanalOmissao];

/// Os sites de «Listas de um site» de uma instalação nova (nenhum na edição de partilha: cada um
/// junta os seus).
const sitesListasOmissao = edicaoPartilha ? <String>[] : <String>[stbBase];

/// Quantos sites recentes se guardam.
const maxSitesListas = 50;
