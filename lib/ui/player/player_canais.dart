import 'dart:async';
import 'dart:ui' as ui;
import 'dart:ui' show AppExitResponse;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../dados/preferencias.dart';
import '../../guia/programa.dart';
import '../../direto/sessao_direto.dart';
import '../../modelo/canal.dart';
import '../../protocolos/protocolo.dart';
import '../../rede/http.dart';
import '../definicoes/aprender.dart' show ModoUso;
import '../design/componentes.dart';
import '../design/ecra.dart';
import 'ajuste_toque.dart';
import 'aplicar_preferencias.dart';
import 'aviso_buffering.dart';
import 'cartao_erro.dart';
import 'compativel_sessao.dart';
import 'configuracao_mpv.dart';
import 'continuar_direto.dart';
import 'controlo_desentrelacamento.dart';
import 'controlos_player.dart';
import 'folha_outras_fontes.dart';
import 'desentrelacamento.dart';
import 'diagnostico.dart';
import 'estatisticas.dart';
import 'faixas.dart';
import 'filtro_desentrelacamento.dart';
import 'leitor_partilhado.dart';
import 'lista_canais.dart';
import '../design/mensagens.dart';
import 'maquina_controlos.dart';
import 'motor_exo.dart';
import 'motor_mpv.dart';
import 'motor_na_sessao.dart';
import 'motor_reproducao.dart';
import 'mpv_fora_da_ui.dart';
import 'numero_canal.dart';
import 'licoes.dart';
import 'painel_definicoes.dart';
import 'progresso.dart';
import 'relogio_direto.dart';
import 'saltos_direto.dart';
import 'taxa_ecra.dart';
import 'troca_player.dart';
import 'ultima_imagem.dart';
import 'vigia_abertura.dart';
import '../../idioma/idioma.dart';

/// A mensagem do leitor sem links: nas contas Xtream o link leva o utilizador e a password.
String mensagemErroPlayer(String e) {
  if (e.toLowerCase().contains('open codec')) return tr('este aparelho não conseguiu descodificar o vídeo');
  final limpo = semSegredos(e);
  final semPontuacao = limpo.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
  return semPontuacao.isEmpty ? tr('o canal não abriu') : tr('o canal não abriu ({0})', [limpo]);
}

/// O erro do mpv faz o canal falhar? Não quando é só a queixa do seek que o media_kit faz ao
/// ligar a superfície de vídeo do Android (num direto não se pode recuar, mas continua a tocar),
/// nem um pacote que não se descodificou (no corte da ligação o último chega a meio; o mpv salta-o
/// e continua, e o fim do buffer trata-se em [ContinuarDireto]).
bool erroFatalPlayer(String e) =>
    !e.contains('force-seekable') && !e.startsWith('Cannot seek') && !e.startsWith('Error decoding');

/// Dá o link (e os headers) de um canal. No Android chama o protocolo; na janela do player
/// do Windows pede-o à janela principal. `continuar`: o mesmo canal outra vez porque o servidor
/// cortou a ligação (não é um canal "visto" de novo).
typedef ResolverFonte = Future<FonteVideo> Function(Canal canal, {bool continuar});

/// Um canal de um portal Stalker (o link vem do `create_link`, pelo `cmd`).
bool canalStalker(Canal c) => c.cmd.isNotEmpty;

/// Cria o motor de um player (no Android o player é recriado para mudar a descodificação do mpv:
/// o vo fixa-se ao criar). Os testes dão um motor falso.
typedef CriarMotor = MotorReproducao Function(ModoDescodificacao modo, bool hardware);

/// O motor por omissão: o mpv do media_kit com a configuração do direto desta plataforma.
MotorReproducao criarMotorMpv(ModoDescodificacao modo, bool hardware) =>
    MotorMediaKit(ConfiguracaoMpv.para(PlataformaVideo.atual, modo: modo, hardware: hardware));

/// Cria o ExoPlayer de um player (Android; `tunel`: o modo túnel das preferências). Os testes dão
/// um motor falso.
typedef CriarMotorExo = MotorReproducao Function({required bool tunel});

/// O aviso quando o ExoPlayer não conseguiu tocar um canal e ele abriu no mpv.
String get avisoMotorMpv => tr('Este canal abriu com o motor mpv');

/// A nota das opções que só existem no mpv, com o ExoPlayer.
String get soNoMpv => tr('só no motor mpv');

/// De quanto em quanto tempo a barra volta a pedir o programa do canal.
const passoProgramas = Duration(seconds: 30);

/// O player: toca o canal `indice` de `canais`, com a barra de controlos e o painel de
/// definições ([ControlosPlayer]). As preferências ([Preferencias.atual]) aplicam-se a cada canal.
class PlayerCanais extends StatefulWidget {
  const PlayerCanais({super.key, required this.canais, required this.indice, required this.resolver,
      required this.nomeLista, required this.aoSair, this.alternarEcraInteiro, this.aoMudarCanal,
      this.criarMotor = criarMotorMpv, this.criarMotorExo = novoMotorExo, this.criarSessao,
      @visibleForTesting this.plataforma, @visibleForTesting this.agora, this.aoTempoVisto,
      this.listaDe, this.trocaAutomatica = false, this.aoFuncionar, this.programasDe, this.aviso,
      this.programaGuardado, this.aoRodar, this.imagemInicial,
      this.licoes = false});

  /// A primeira vez no player: ensina os gestos (ou as teclas) quando o canal dá imagem.
  final bool licoes;

  /// A imagem com que o player abriu (a do destaque): fica por baixo do indicador até o canal dar.
  final ui.Image? imagemInicial;

  /// O programa a dar em cada canal da lista do player (só do guia já lido).
  final ProgramaGuardado? programaGuardado;

  /// Num aparelho de toque: roda o ecrã (true = deitado). Ao alto, o vídeo fica em cima e os canais
  /// por baixo; null = sempre o ecrã todo.
  final ValueChanged<bool>? aoRodar;

  /// Diz-se uma vez, quando aparece a primeira imagem (por exemplo: a verificação ficou em pausa).
  final String? aviso;

  final List<Canal> canais;
  final int indice;
  final ResolverFonte resolver;
  final String nomeLista;
  final VoidCallback aoSair;

  /// Windows: F11 / duplo clique / botão.
  final VoidCallback? alternarEcraInteiro;

  /// O canal que está a tocar mudou (cima/baixo): ao sair, a lista foca este.
  final ValueChanged<int>? aoMudarCanal;

  /// O mpv: o motor no Windows, no Android quando é o das preferências, e o recurso quando o
  /// ExoPlayer não consegue tocar um canal.
  final CriarMotor criarMotor;

  /// O ExoPlayer (Android, quando é o motor das preferências: [Preferencias.motorAndroid]).
  final CriarMotorExo criarMotorExo;

  /// O direto gravado (recuar no direto pelo armazenamento): uma sessão por canal em direto
  /// progressivo ([gravavel]); o motor toca o URL local dela. null: sem gravação (como antes).
  final CriarSessaoDireto? criarSessao;

  /// Só para os testes: a plataforma (por omissão a deste aparelho).
  final PlataformaVideo? plataforma;

  /// Só para os testes: o relógio (por omissão o de parede). O do direto, o do proveito de uma
  /// ligação e o das paragens a meio do canal.
  final DateTime Function()? agora;

  /// O tempo visto de um canal (as estatísticas): chamado a cada [PlayerCanaisState.passoTempo]
  /// de reprodução a sério (o vídeo a tocar, sem estar a carregar, à vista e sem erro).
  final void Function(Canal canal, Duration tempo)? aoTempoVisto;

  /// O nome da lista de cada canal, quando os canais vêm de várias listas (as fontes de um jogo).
  /// null: todos são de [nomeLista].
  final String Function(Canal canal)? listaDe;

  /// Modo «Jogo»: os canais são fontes do mesmo canal em listas diferentes. Uma fonte que falha
  /// (erro do protocolo, do motor ou sem imagem no prazo) passa sozinha à seguinte que ainda não
  /// se tentou; ao fim de todas, o cartão de erro.
  final bool trocaAutomatica;

  /// O canal `i` deu imagem (para guardar «funcionou da última vez»).
  final ValueChanged<int>? aoFuncionar;

  /// O programa a dar e o seguinte de um canal (o guia da lista), para a barra; null = sem guia.
  /// Pede-se ao mudar de canal e a cada [passoProgramas] (o programa acaba).
  final ProgramasDoCanal? programasDe;

  @override
  State<PlayerCanais> createState() => PlayerCanaisState();
}

class PlayerCanaisState extends State<PlayerCanais> with WidgetsBindingObserver {
  late final _plataforma = widget.plataforma ?? PlataformaVideo.atual;
  late final _android = _plataforma == PlataformaVideo.android;

  final _prefs = Preferencias.atual;
  final _sessao = SessaoPlayer();
  late final DateTime Function() _agora = widget.agora ?? DateTime.now;
  late final _relogio = RelogioDireto(agora: _agora);
  final _controlos = GlobalKey<ControlosPlayerState>();

  /// Telemóvel Android (não a TV): volume do sistema e brilho da app com os deslizes laterais.
  late final AjusteToque? _ajuste = _android && !EcraTv.nativo ? AjusteToque() : null;

  // a configuração do mpv para direto (buffer, reconexão, descodificação por plataforma); no
  // Android o player é recriado para mudar a descodificação (o vo fixa-se ao criar)
  late ModoDescodificacao _modo = Preferencias.atual.modoAndroid;
  late bool _hardware = Preferencias.atual.hardware;
  late MotorReproducao _motor;

  /// O motor que está por trás agora (o do canal: [MotorNaSessao]).
  late TipoMotor _tipo;

  /// O ExoPlayer a ser largado antes de o mpv o substituir (quem abre a seguir espera por ele).
  Future<void>? _largando;

  /// Ao abrir no mpv um canal que o ExoPlayer não tocou: diz-se quando abrir.
  bool _avisarMpv = false;

  /// Já se disse o [PlayerCanais.aviso].
  bool _avisoDito = false;

  /// O canal ([_chave]) de que são os erros do motor agora: o que o motor abriu (ou para que foi
  /// criado). null entre a tecla do zapping e o `abrir` do canal novo: nesse intervalo o mesmo
  /// ExoPlayer ainda pode mandar um erro atrasado do canal anterior, que não é do novo.
  String? _chaveDoMotor;
  SaltosDireto? _saltos;

  /// O motor do mpv (media_kit), quando é ele que está por trás: as propriedades do mpv para o
  /// desentrelaçamento, o modo Compatível, as estatísticas, a taxa do ecrã e os saltos no cache.
  /// null noutro motor (essas funções ficam desligadas).
  MotorMediaKit? get _mk => switch (_motor) { final MotorMediaKit m => m, _ => null };
  MotorForaDaUi? get _mpv => _mk?.mpv;

  /// As leituras do mpv da barra, da barra de progresso e das estatísticas: de uma vez (um
  /// isolate por leitura, nunca na thread da UI) e partilhadas entre elas. Sem mpv: nada ("").
  late final _leitor = LeitorPartilhado((ps) => _mpv?.getProperties(ps) ?? Future.value(const <String, String>{}));
  final _subsPlayer = <StreamSubscription>[];
  int _larguraVista = 0;

  /// O tamanho da imagem e a posição, segundo os eventos do motor.
  Size? _tamanho;
  Duration _posicao = Duration.zero;

  /// O tamanho da imagem agora (no mpv lê-se na hora: chega depois de o vídeo ser construído).
  Size? get _tamanhoAgora => _mk?.tamanhoAtual ?? _tamanho;
  final _taxa = TaxaEcra();

  /// O fps do canal aberto no pedido `pedido` (do motor ou medido): sabido uma vez por abertura.
  ({int pedido, double fps})? _fpsConhecido;

  /// Cada pedido de modo de ecrã ([_ajustarTaxa]) leva um número: um mais novo cala os anteriores.
  int _ajusteTaxa = 0;
  double? _hzPedidos;
  double? _hzEcra;

  /// A imagem tapada (preto com o indicador) até a TV mudar de modo: no ExoPlayer o fps dos TS/HLS
  /// só se sabe depois de umas imagens, e a mudança de modo deixa a TV preta 2–3 s. Sem isto via-se
  /// ~1 s de imagem, depois preto e depois a imagem outra vez.
  bool _tapadoAteModo = false;
  Timer? _limiteTapado;

  /// O máximo que a imagem fica tapada depois da 1.ª imagem (o fps pode nunca chegar).
  static const limiteTapado = Duration(seconds: 6);

  /// Tapar a imagem até saber o modo: só quando a TV ainda não está num modo pedido por nós (o
  /// 1.º canal, ou depois de voltar à app); nos seguintes, com o mesmo fps, nada muda.
  bool get _deveTapar => _android && _prefs.ajustarTaxaEcra && !_taxa.temModoPedido;

  void _destapar(int pedido) {
    if (!mounted || pedido != _pedido || !_tapadoAteModo) return;
    _limiteTapado?.cancel();
    setState(() => _tapadoAteModo = false);
  }

  /// A imagem já aparece (1.ª imagem ou ao voltar à app): tapada, destapa no máximo daqui a [limiteTapado].
  void _limitarTapado() {
    _limiteTapado?.cancel();
    if (!_tapadoAteModo) return;
    final pedido = _pedido;
    _limiteTapado = Timer(limiteTapado, () => _destapar(pedido));
  }
  String? _aviso;
  Timer? _esconderAviso;
  bool _estatisticas = false;
  bool _buffering = false;
  double? _percentagemBuffer;
  bool _aTocar = true;

  /// O canal já deu imagem: as lições podem aparecer (e ficam até acabarem).
  bool _comLicoes = false;
  ModoUso get _modoUso => _ajuste != null ? ModoUso.toque : (_android ? ModoUso.comando : ModoUso.teclado);
  double _velocidade = 1;

  /// O direto gravado do canal aberto ([PlayerCanais.criarSessao]): no máximo uma; fecha-se antes
  /// de abrir outra. [_sessaoPronta]: já abriu (o motor toca o URL local dela).
  SessaoDireto? _sessaoDireto;
  String? _chaveSessao;
  bool _sessaoPronta = false;

  /// A sessão aberta é só para coser as religações (um canal Stalker com o recuo Desligado): o
  /// motor toca o URL local, mas a interface fica como no Desligado (sem recuo nem pausa com
  /// gravação).
  bool _soCostura = false;

  /// Sem gravador, num canal Stalker: o link da reabertura pede-se com o buffer abaixo de 5 s
  /// ([LinkAntecipado]); o [_vigiaLink] lê o buffer do motor a cada segundo.
  late final _linkSeguinte = LinkAntecipado(agora: _agora);
  Timer? _vigiaLink;

  /// O canal aberto toca a origem num direto progressivo (não HLS nem ficheiro).
  bool _origemProgressiva = false;

  /// O canal (chave) que grava em memória enquanto estiver aberto: o armazenamento acabou a meio.
  /// Outro canal volta ao disco.
  String? _soMemoria;

  /// A sessão aberta deixou de gravar (o armazenamento acabou): o canal reabre noutra, em memória.
  bool _sessaoEsgotada = false;

  /// O armazenamento acabou com a app escondida: ao voltar, o canal reabre em memória.
  bool _reabrirSemGravar = false;

  /// A app foi para segundo plano com o direto gravado: a sessão fechou (o gravado apagou-se) e,
  /// ao voltar, o canal abre no direto, como um canal novo.
  bool _reabrirAoVoltar = false;

  /// O ecrã fica ligado com o gravado em pausa ([_ecraEmPausa]), até [limiteEcraEmPausa].
  bool _ecraPreso = false;
  Timer? _soltarEcra;
  final _subsSessao = <StreamSubscription>[];

  /// O fecho das sessões anteriores (a seguinte só abre depois dele: nunca duas).
  Future<void> _fechoSessao = Future<void>.value();

  /// Quando chegou ao gravador o byte em que o motor foi aberto (o atraso é o tempo desde então
  /// menos o que o motor tocou).
  DateTime? _chegadaGravada;

  /// O que o motor tocou desde a abertura no gravado: só conta a posição do motor a tocar depois da
  /// primeira imagem ([_contarTocado]), e nunca desce (o `stop` do mpv põe a posição a 0).
  Duration _tocado = Duration.zero;
  bool _contarTocado = false;

  /// O último crescimento do gravado: [ContinuarDireto.limiteSemDados] sem ele conta como corte.
  DateTime? _cresceuEm;
  Timer? _semCrescimento;

  /// O motor sem mpv procura sozinho no canal aberto (HLS com janela, ficheiro): saltos e barra.
  bool _exoProcuravel = false;

  /// O desentrelaçamento: decide-se com a imagem, depois da primeira e a cada
  /// [_intervaloEntrelacamento] (ver `controlo_desentrelacamento.dart`). [_playerDoDesentrelacamento]:
  /// o player para que o meio foi posto (um player recriado não tem o vf do antigo).
  late final _deint = ControloDesentrelacamento(_plataforma);
  MotorReproducao? _playerDoDesentrelacamento;
  Timer? _vigiaEntrelacamento;
  static const _intervaloEntrelacamento = Duration(seconds: 10);

  /// O shader do Flutter (Android) e o ficheiro do shader do mpv (Windows), uma vez por processo.
  ui.FragmentProgram? _programaFlutter;
  static Future<String?>? _shaderMpv;

  /// A imagem que estava no ecrã quando o servidor cortou: fica por baixo do "A carregar…" até à
  /// primeira imagem do canal reaberto (em vez do preto).
  final _ultima = UltimaImagem();
  FaixasMotor _faixas = const FaixasMotor();
  FaixaAtual _faixa = const FaixaAtual();
  late List<Canal> _canais = widget.canais;
  late int _i = widget.indice;
  late final _historico = HistoricoCanais(widget.indice);
  String? _erroAtual;

  /// O erro do canal à vista (null: sem erro). No modo «Jogo» um erro agenda a troca de fonte.
  String? get _erro => _erroAtual;
  set _erro(String? v) {
    _erroAtual = v;
    if (v != null && widget.trocaAutomatica) _agendarTroca();
  }

  /// As fontes que já falharam nesta ronda (cada uma tenta-se uma vez).
  final _falhadas = <int>{};

  bool _aAbrir = true;
  int _pedido = 0;

  /// A reabrir o canal porque o buffer acabou (o servidor fechou a ligação): em vez do indicador
  /// de abertura mostra-se "A carregar…" (ver [ContinuarDireto]).
  bool _aRetomar = false;
  final _continuar = ContinuarDireto();

  /// Sem mpv (ExoPlayer): parado à espera de dados com o canal aberto; ao fim de
  /// [ContinuarDireto.limiteSemDados] a ligação conta como cortada ([_corteSemMpv]).
  Timer? _semDados;

  /// A app está à vista (`resumed`). Fora dela o ExoPlayer está pausado pelo sistema: um corte não
  /// reabre o canal (tocava com a app escondida) nem conta a paragem; fica guardado em
  /// [_cortePendente] e trata-se ao voltar.
  bool get _aVista => (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed;

  /// De quanto em quanto tempo se conta o tempo visto (as estatísticas).
  static const passoTempo = Duration(seconds: 15);
  Timer? _relogioTempo;

  /// A reprodução a sério: o vídeo a tocar, sem estar a abrir nem a carregar, sem erro e com a
  /// app à vista. Só isto conta como tempo visto.
  bool get aReproduzir => _aTocar && !_aAbrir && !_buffering && _erro == null && _aVista;

  void _contarTempo() {
    if (!mounted || !aReproduzir) return;
    widget.aoTempoVisto?.call(_canais[_i], passoTempo);
  }

  /// Um corte que chegou com a app em segundo plano (null: nenhum); o valor é o `retomavel` dele.
  bool? _cortePendente;

  /// Quando o canal deu imagem pela última vez (para saber se uma reabertura valeu a pena).
  DateTime? _abriuEm;

  /// Num ficheiro com fim cortado pelo servidor, onde reabrir (null num direto: vai para o direto).
  Duration? _retomarEm;

  /// Num direto cortado: os PTS do que se viu por último (`demuxer-start-time` e `time-pos` no
  /// corte). Depois de reabrir salta-se para lá, para não repetir o que já se viu (quem foi até ao
  /// fim do buffer está à frente do bloco com que o servidor responde a uma ligação nova).
  ({double inicio, double posicao})? _continuarDe;

  /// O que a ligação atual deu de imagem nova (sem o ponto do filme nem o salto automático).
  var _ligacao = LigacaoDireto();

  /// O som enquanto se espera pelo salto depois de reabrir.
  final _mudo = MudoDuranteSalto();

  /// A reabrir com um salto por decidir ([_saltarParaOndeEstava]): sem som e com a última imagem
  /// por cima, para não se ver nem ouvir o bocado repetido.
  bool _saltoPendente = false;

  /// As linhas do ecrã que o vídeo ocupa (para o shader do Android; nas estatísticas). Medidas depois
  /// de cada layout ([MedidorLinhas]): redimensionar reconstrói quem depende delas.
  final _linhasNoEcra = ValueNotifier<double?>(null);

  /// A faixa de áudio escolhida pelo utilizador neste canal (volta a pôr-se depois de reabrir).
  FaixaMotor? _audioEscolhido;

  // nunca ecrã preto mudo: o "a abrir" só sai com imagem; sem ela em 20 s, erro
  /// Um stop que não acaba neste tempo é de um mpv que deixou de responder.
  static const _limiteStop = Duration(seconds: 5);

  /// Quanto tempo o ecrã fica ligado com o direto gravado em pausa (depois pode apagar; se a
  /// proteção de ecrã puser a app em segundo plano, o gravado apaga-se).
  static const limiteEcraEmPausa = Duration(minutes: 30);

  late final _vigia = VigiaAbertura(
    aoAbrir: () {
      if (!mounted) return;
      final retomou = _aRetomar;
      _abriuEm = _agora();
      _continuar.abriu();
      _contarTocado = _gravado;
      _ligacao.abriu((_mk?.player.state.position ?? _posicao).inMicroseconds / 1e6);
      _porMudo(_mudo.primeiraImagem(silencio: _sessao.silencio));
      _limitarTapado();
      setState(() {
        _aAbrir = false;
        _erro = null;
        // à espera do salto para onde se estava: a última imagem e o "A carregar…" ficam até lá
        if (!_saltoPendente) {
          _aRetomar = false;
          _ultima.largar();
        }
      });
      if (_avisarMpv) {
        _avisarMpv = false;
        mostrarMensagem(context, avisoMotorMpv);
      } else if (widget.aviso != null && !_avisoDito) {
        _avisoDito = true;
        mostrarMensagem(context, widget.aviso!);
      }
      if (widget.licoes && !_comLicoes) setState(() => _comLicoes = true);
      if (!retomou) widget.aoFuncionar?.call(_i);
      _vigiarImagem(_pedido);
      _verEntrelacamento(_pedido);
      _vigiarLink(_pedido);
      if (_mk == null) unawaited(_lerJanelaMotor());
      if (retomou) _reporFaixaAudio(_pedido);
    },
    aoFalhar: (motivo) {
      if (!mounted) return;
      _motor.parar();
      unawaited(_fecharSessao()); // erro final: o gravado apaga-se
      _taxa.repor();
      setState(() { _erro = motivo; _aAbrir = false; _aRetomar = false; _ultima.largar(); });
    },
  );

  Timer? _relogioProgramas;

  /// O canal de que são os programas à vista (outro canal: pedem-se os dele).
  Canal? _canalProgramas;
  (Programa?, Programa?) _programas = (null, null);

  /// Pede o programa do canal a tocar; uma resposta de outro canal (mudou entretanto) não conta.
  void _lerProgramas() {
    final ler = widget.programasDe;
    if (ler == null || !mounted) return;
    final c = _canais[_i];
    if (!identical(c, _canalProgramas)) {
      _canalProgramas = c;
      _programas = (null, null); // o do canal anterior não fica
    }
    ler(c).then((r) {
      if (mounted && identical(_canalProgramas, c)) setState(() => _programas = r);
    }, onError: (Object _) {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.aoTempoVisto != null) _relogioTempo = Timer.periodic(passoTempo, (_) => _contarTempo());
    if (widget.programasDe != null) _relogioProgramas = Timer.periodic(passoProgramas, (_) => _lerProgramas());
    // telemóvel: as barras do volume mostram o do sistema e acompanham-no
    _ajuste?.addListener(_aoMudarAjuste);
    if (_android && FiltroDesentrelacamento.suportado) {
      FiltroDesentrelacamento.programa().then((p) {
        if (mounted) setState(() => _programaFlutter = p);
      });
    }
    if (!_android) {
      _shaderMpv ??= getApplicationSupportDirectory().then(escreverShaderMpv, onError: (Object e) {
        debugPrint('desentrelaçamento: sem pasta para o shader ($e)');
        return null;
      });
    }
    _criarPlayer(_tipoPara(_canais[_i]));
    _abrir();
  }

  /// O motor com que o canal abre: no Android o das preferências (o mpv para os canais que o
  /// ExoPlayer não tocou nesta sessão); nas outras plataformas o mpv.
  TipoMotor _tipoPara(Canal c) =>
      MotorNaSessao.instancia.para(_chave(c), plataforma: _plataforma, preferido: _prefs.motorAndroid);

  /// O ExoPlayer está por trás (também um [MotorExo] dado pela fábrica do mpv, nos testes).
  bool get _exo => _tipo == TipoMotor.exoplayer || _motor is MotorExo;

  /// O volume que vai para o motor: sem mpv não há "mute", o silêncio é o volume a 0.
  /// O volume do motor. No telemóvel fica sempre a 100 %: quem manda é o volume do sistema.
  double get _volumeMotor => _ajuste != null
      ? 100
      : _mpv == null && _sessao.silencio
          ? 0
          : _prefs.volume;

  /// O volume do sistema que a barra mostra (%): só se reconstrói quando ele muda.
  int _volumeSistemaVisto = -1;

  void _aoMudarAjuste() {
    final a = _ajuste;
    if (a == null || !mounted) return;
    final v = (a.nivelVolume * 100).round();
    if (v == _volumeSistemaVisto) return;
    _volumeSistemaVisto = v;
    setState(() {});
  }

  void _criarPlayer(TipoMotor tipo) {
    _tipo = tipo;
    _ecraPreso = false; // um motor novo não tem o ecrã preso
    // um motor novo só tem erros do canal para que foi criado
    _chaveDoMotor = _chave(_canais[_i]);
    _motor = tipo == TipoMotor.exoplayer
        ? widget.criarMotorExo(tunel: _prefs.modoTunel)
        : widget.criarMotor(_modo, _hardware);
    final mpv = _mpv;
    _saltos = mpv == null ? null : SaltosDireto(mpv, _relogio);
    _tamanho = null;
    _leitor.esquecer();
    _subsPlayer.add(_motor.erros.listen((erro) {
      if (!mounted) return;
      // o ExoPlayer não toca este canal (formato ou descodificador): abre no mpv, que fica com ele
      // nesta sessão (um 2.º erro já é do mpv: nunca há ciclos)
      if (erro.formato && _tipo == TipoMotor.exoplayer) {
        final chave = _chaveDoMotor;
        // um erro atrasado do canal anterior (zapping no mesmo ExoPlayer): não é deste canal
        if (chave == null || chave != _chave(_canais[_i])) return;
        _passarAoMpv(chave, aviso: true);
        return;
      }
      // sem mpv (ExoPlayer): uma falha de rede com o canal já aberto é um corte do servidor, como o
      // fim do buffer no mpv; a reabrir segue a recuperação de baixo
      if (erro.rede && (_mk == null || _gravado) && !_aAbrir && !_aRetomar && _erro == null && _corteSemMpv(retomavel: true)) {
        return;
      }
      final e = erro.mensagem;
      if (e.isNotEmpty && erroFatalPlayer(e)) {
        // um erro atrasado do canal anterior (o servidor local fechou-lhe a ligação ao mudar de
        // canal), ou já há um cartão (a desistência do gravador fica): não é deste canal
        final chave = _chaveDoMotor;
        if (chave == null || chave != _chave(_canais[_i]) || _erro != null) return;
        // a reabrir depois de um corte: uma falha passageira (rede, 401) tenta-se outra vez
        if (_aRetomar && _tentarContinuarDepois(_pedido)) return;
        _vigia.parar();
        _taxa.repor();
        // nada toca por baixo do cartão (no ExoPlayer, voltar à app retomava o canal por trás dele)
        unawaited(_motor.parar());
        unawaited(_fecharSessao());
        setState(() { _erro = mensagemErroPlayer(e); _aAbrir = false; _aRetomar = false; _ultima.largar(); });
      }
    }));
    _subsPlayer.add(_motor.fim.listen((_) => _fimDoBuffer()));
    _subsPlayer.add(_motor.aCarregar.listen((b) {
      _vigia.buffering(b);
      if (!mounted) return;
      _vigiarSemDados(b);
      if (b != _buffering || (!b && _percentagemBuffer != null)) {
        // o % de uma paragem não passa para a seguinte
        setState(() { _buffering = b; if (!b) _percentagemBuffer = null; });
      }
    }));
    _subsPlayer.add(_motor.percentagemCarga.listen((p) {
      // guarda-se sempre: o mpv pode mandar o % antes do "buffering"
      _percentagemBuffer = p;
      if (mounted && _buffering) setState(() {});
    }));
    _subsPlayer.add(_motor.tamanhoVideo.listen((t) {
      _tamanho = t;
      final w = t?.width.round();
      if ((w ?? 0) > 0) _larguraVista = w!;
      _vigia.largura(w);
    }));
    _subsPlayer.add(_motor.posicao.listen((p) {
      _posicao = p;
      _vigia.tempo(p);
      if (_contarTocado && _aTocar && p > _tocado) _tocado = p;
    }));
    _subsPlayer.add(_motor.faixas.listen((t) {
      if (mounted) setState(() => _faixas = t);
    }));
    _subsPlayer.add(_motor.faixaAtual.listen((t) {
      if (mounted) setState(() => _faixa = t);
    }));
    // o ExoPlayer diz quando a primeira imagem chegou ao ecrã: o "A abrir…" sai logo
    _subsPlayer.add(_motor.primeiraImagem.listen((_) => _vigia.imagem()));
    _subsPlayer.add(_motor.fps.listen((fps) {
      // o fps que o motor mediu (TS e HLS no ExoPlayer não o dizem no formato): pede o modo de
      // ecrã, se este canal ainda não tinha fps
      if (!mounted || _fpsConhecido?.pedido == _pedido) return;
      _fpsConhecido = (pedido: _pedido, fps: fps);
      unawaited(_ajustarTaxa(_pedido));
    }));
  }

  /// Recria o player noutro motor ([tipo]), noutra descodificação (o vo do Android fixa-se ao
  /// criar) ou no lugar de um mpv que deixou de responder. Devolve a aposentação do antigo (quem
  /// abre não espera por ela: ver [prepararPlayer]).
  Future<void> _recriar(TipoMotor tipo, ModoDescodificacao modo, bool hardware) {
    _largarSubscricoes();
    final antigo = _motor;
    _modo = modo;
    _hardware = hardware;
    _criarPlayer(tipo);
    if (mounted) setState(() {});
    // pára o antigo (nunca toca por trás); nenhum pedido ao mpv antigo depois de destruído
    return antigo.descartar();
  }

  /// Do ExoPlayer para o mpv: o ExoPlayer é largado primeiro e só depois se cria o mpv (nunca dois
  /// motores ao mesmo tempo).
  Future<void> _largarExoECriar(TipoMotor tipo, ModoDescodificacao modo, bool hardware) async {
    _largarSubscricoes();
    final antigo = _motor;
    try {
      await antigo.descartar().timeout(_limiteStop);
    } catch (e) {
      debugPrint('exoplayer: não foi largado a tempo (${e.runtimeType})');
    }
    // saiu do player entretanto (o dispose já largou o antigo)
    if (!mounted) return;
    _modo = modo;
    _hardware = hardware;
    _criarPlayer(tipo);
    setState(() {});
  }

  void _largarSubscricoes() {
    for (final s in _subsPlayer) {
      s.cancel();
    }
    _subsPlayer.clear();
  }

  /// O ExoPlayer não tocou o canal (ou o utilizador pediu o modo compatível): o canal passa ao mpv
  /// nesta sessão e reabre já lá (no mesmo ponto, se se estava a reabrir depois de um corte).
  void _passarAoMpv(String chave, {required bool aviso}) {
    MotorNaSessao.instancia.passarAoMpv(chave);
    _vigia.parar();
    _avisarMpv = aviso;
    _abrir(continuar: _aRetomar, mesmoCanal: true);
  }

  /// A chave do canal para lembrar, nesta sessão, que precisa do modo "Compatível".
  String _chave(Canal c) => '${_listaDe(c)}|${c.id}';

  String _listaDe(Canal c) => widget.listaDe?.call(c) ?? widget.nomeLista;

  /// Modo «Jogo»: depois deste erro (no fim da tarefa, quando o estado já está assente), passa à
  /// fonte seguinte que ainda não falhou, ou mostra que nenhuma funcionou.
  void _agendarTroca() {
    final pedido = _pedido, i = _i;
    scheduleMicrotask(() {
      if (!mounted || pedido != _pedido || i != _i || _erroAtual == null) return;
      _trocarFonte(i);
    });
  }

  void _trocarFonte(int i) {
    _falhadas.add(i);
    int? seguinte;
    for (var d = 1; d < _canais.length; d++) {
      final j = (i + d) % _canais.length;
      if (!_falhadas.contains(j)) {
        seguinte = j;
        break;
      }
    }
    if (seguinte == null) {
      // sem o setter: este erro já não troca
      setState(() => _erroAtual = tr('Nenhuma das {0} fontes funcionou', [_canais.length]));
      return;
    }
    final de = _listaDe(_canais[i]), para = _listaDe(_canais[seguinte]);
    mostrarMensagem(
        context,
        de == para
            // a mesma lista tem o canal mais do que uma vez: diz-se qual, não «da lista X para a lista X»
            ? tr('{0} não respondeu; a tentar {1}, também na lista {2}…', [_canais[i].nome, _canais[seguinte].nome, de])
            : tr('{0} não respondeu na lista {1}; a tentar a lista {2}…', [_canais[i].nome, de, para]));
    _irPara(seguinte);
  }

  /// «Outras fontes»: as fontes do canal (o nome e a lista), a que toca marcada; a escolhida abre
  /// sem sair do player (e volta a poder ser tentada se tinha falhado).
  Future<void> _escolherFonte() async {
    final j = await mostrarOutrasFontes(
      context,
      [
        for (var k = 0; k < _canais.length; k++)
          (lista: _listaDe(_canais[k]), canal: _canais[k].nome, falhou: _falhadas.contains(k)),
      ],
      atual: _i,
    );
    if (j == null || j == _i || !mounted) return;
    _falhadas.remove(j);
    _irPara(j);
  }

  /// «Tentar de novo» no cartão: no modo «Jogo» começa outra ronda por todas as fontes.
  void _tentarDeNovo() {
    _falhadas.clear();
    _abrir();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden || AppLifecycleState.detached:
        _taxa.repor(); // a TV volta ao modo normal fora do player
        _pararVigiaSemDados(); // em segundo plano a espera por dados não conta
        if (state != AppLifecycleState.hidden) _fecharNoFundo();
      case AppLifecycleState.resumed:
        if (!_aAbrir && _erro == null) {
          if (_deveTapar) {
            setState(() => _tapadoAteModo = true);
            _limitarTapado();
          }
          _ajustarTaxa(_pedido);
        }
        // o corte que chegou com a app escondida reabre agora; uma paragem volta a contar
        final pendente = _cortePendente;
        _cortePendente = null;
        if (_reabrirAoVoltar) {
          _reabrirAoVoltar = false;
          _abrir(mesmoCanal: true); // o gravado apagou-se: o canal abre no direto
        } else if (_reabrirSemGravar) {
          _abrir(mesmoCanal: true); // o armazenamento acabou: o canal passa à memória
        } else if (pendente != null) {
          _corteSemMpv(retomavel: pendente);
        } else if (_buffering) {
          _vigiarSemDados(true);
        }
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// A app está em segundo plano (`paused`: Home, outra app, a proteção de ecrã do Fire TV).
  bool get _noFundo => switch (WidgetsBinding.instance.lifecycleState) {
        AppLifecycleState.paused || AppLifecycleState.detached => true,
        _ => false,
      };

  /// A app foi para segundo plano com o direto gravado: o motor pára, a sessão fecha (o gravado
  /// apaga-se e a origem fica livre) e o canal reabre no direto ao voltar. O que estava a abrir
  /// deixa de valer.
  void _fecharNoFundo() {
    if (_sessaoDireto == null) return;
    debugPrint('direto gravado: a app foi para segundo plano; o gravado apaga-se');
    _pedido++;
    _vigia.parar();
    _continuar.reiniciar();
    _cortePendente = null;
    _reabrirSemGravar = false;
    _reabrirAoVoltar = true;
    _ecraEmPausa(false);
    final parar = _motor.parar().timeout(_limiteStop).catchError((Object e) {
      debugPrint('player: o motor não parou a tempo antes de fechar o gravado (${e.runtimeType})');
    });
    unawaited(_fecharSessao(depoisDe: parar));
  }

  /// O ecrã ligado com o direto gravado em pausa (a proteção de ecrã do Fire TV punha a app em
  /// segundo plano, e o gravado apagava-se), até [limiteEcraEmPausa]; `false` solta-o.
  void _ecraEmPausa(bool sim) {
    _soltarEcra?.cancel();
    _soltarEcra = null;
    if (sim) {
      _soltarEcra = Timer(limiteEcraEmPausa, () {
        _soltarEcra = null;
        if (mounted) _ecraEmPausa(false);
      });
    }
    if (sim == _ecraPreso) return;
    _ecraPreso = sim;
    unawaited(_motor.manterEcraLigado(sim));
  }

  @override
  void didUpdateWidget(PlayerCanais oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.canais, widget.canais) || oldWidget.indice != widget.indice) {
      trocar(widget.canais, widget.indice);
    }
  }

  /// A janela principal mandou outro canal (Windows).
  void trocar(List<Canal> canais, int i) {
    _canais = canais;
    _i = i;
    _falhadas.clear();
    _historico.novaLista(i);
    _abrir();
  }

  /// O buffer chegou ao fim a meio do canal (o servidor fechou a ligação e o mpv não reconecta):
  /// pede o canal de novo, com "A carregar…", nunca em ciclo.
  Future<void> _fimDoBuffer() async {
    final mk = _mk;
    if (!mounted) return;
    // o direto gravado: o servidor local só acaba se a sessão acabou ([_corteGravado])
    if (_gravado) {
      _corteGravado();
      return;
    }
    // sem mpv: o que o motor diz do canal ([_corteSemMpv])
    if (mk == null) {
      _corteSemMpv();
      return;
    }
    final pedido = _pedido;
    // um ficheiro com fim (filme de uma lista M3U) acaba: só os diretos se pedem de novo
    final p = await mk.mpv.getProperties(const ['seekable', 'partially-seekable', 'demuxer-start-time', 'time-pos']);
    final eDireto = ContinuarDireto.eDireto(p['seekable']!, partiallySeekable: p['partially-seekable']!);
    if (!mounted || pedido != _pedido) return;
    // ou um ficheiro que o servidor cortou muito antes do fim (fica-se parado na última imagem):
    // reabre-se no ponto onde parou
    final posicao = mk.player.state.position;
    final cortado = !eDireto && ContinuarDireto.cortadoAntesDoFim(posicao: posicao, duracao: mk.duracao);
    final direto = eDireto || cortado;
    if (!ContinuarDireto.deve(
        fimDoBuffer: true, aAbrir: _aAbrir, erro: _erro != null, aTocar: _aTocar, direto: direto)) {
      return;
    }
    final abriu = _abriuEm;
    final posCorte = double.tryParse(p['time-pos'] ?? '');
    // o que a ligação deu de imagem nova (com os saltos à mão para o fim do buffer; sem o ponto do
    // filme nem o salto automático depois de reabrir), ou a parede
    final tocou = _ligacao.proveito(
        parede: abriu == null ? Duration.zero : _agora().difference(abriu), posicaoNoCorte: posCorte);
    if (!_continuar.permitir(tocou: tocou)) {
      _vigia.parar();
      _taxa.repor();
      unawaited(_motor.parar()); // nada toca por baixo do cartão
      setState(() {
        _erro = ContinuarDireto.desistencia;
        _ultima.largar();
      });
      return;
    }
    _retomarEm = cortado ? posicao : null;
    // sem os dois PTS não há salto por que esperar (nada de ~6 s sem som)
    _continuarDe = cortado
        ? null
        : ContinuarDireto.pontoDoCorte(inicio: p['demuxer-start-time'] ?? '', posicao: p['time-pos'] ?? '');
    // a última imagem fica no ecrã enquanto se reabre (antes de o stop/open a tirarem)
    await _ultima.guardar(MediaQuery.devicePixelRatioOf(context));
    if (!mounted || pedido != _pedido) {
      _ultima.largar();
      return;
    }
    _abrir(continuar: true);
  }

  /// Sem mpv: uma paragem à espera de dados com o canal aberto e a tocar que dura mais do que
  /// [ContinuarDireto.limiteSemDados] é um corte (o ExoPlayer num progressivo fica à espera para
  /// sempre). No direto gravado também (o motor encravado com o gravado a crescer): o
  /// [_corteSemMpv] reabre-o no URL local ([_corteGravado]).
  void _vigiarSemDados(bool aCarregar) {
    if (aCarregar && _mk == null && !_aAbrir && _erro == null && _aTocar && _aVista) {
      _semDados ??= Timer(ContinuarDireto.limiteSemDados, () {
        _semDados = null;
        if (!mounted) return;
        debugPrint('player: sem dados há ${ContinuarDireto.limiteSemDados.inSeconds} s; a reabrir');
        _corteSemMpv(retomavel: true);
      });
    } else if (!aCarregar) {
      _pararVigiaSemDados();
    }
  }

  void _pararVigiaSemDados() {
    _semDados?.cancel();
    _semDados = null;
  }

  /// Sem mpv (ExoPlayer): o servidor cortou a ligação (o stream acabou, ficou sem dados mais do que
  /// [ContinuarDireto.limiteSemDados], ou uma falha de rede com o canal aberto). Como o
  /// [_fimDoBuffer] do mpv: um direto reabre-se ("A carregar…"), com o mesmo limite de reaberturas
  /// sem proveito e a mesma mensagem ao desistir. `retomavel`: a ligação parou a meio (não é o fim do
  /// stream), por isso um ficheiro também se reabre, no ponto onde estava. Devolve se tratou o corte.
  bool _corteSemMpv({bool retomavel = false}) {
    _pararVigiaSemDados();
    if (_gravado) return _corteGravado();
    if (!mounted || _mk != null) return false;
    final direto = _motor.direto ?? true;
    if (!_aVista && !_aAbrir && _erro == null) {
      // com a app escondida não se reabre (o canal tocava em fundo): reabre-se ao voltar
      _cortePendente = (_cortePendente ?? false) || retomavel;
      debugPrint('player: corte com a app em segundo plano; reabre ao voltar');
      return true;
    }
    if (!ContinuarDireto.deve(
        fimDoBuffer: true, aAbrir: _aAbrir, erro: _erro != null, aTocar: _aTocar, direto: direto || retomavel)) {
      return false;
    }
    final abriu = _abriuEm;
    final tocou = _ligacao.proveito(
        parede: abriu == null ? Duration.zero : _agora().difference(abriu),
        posicaoNoCorte: _posicao.inMicroseconds / 1e6);
    if (!_continuar.permitir(tocou: tocou)) {
      _vigia.parar();
      _taxa.repor();
      unawaited(_motor.parar()); // nada toca por baixo do cartão
      setState(() {
        _erro = ContinuarDireto.desistencia;
        _ultima.largar();
      });
      return true;
    }
    debugPrint('player: o servidor cortou a ligação (motor ${_motor.nome}); a reabrir o canal');
    _retomarEm = direto ? null : _posicao;
    _continuarDe = null;
    _abrir(continuar: true);
    return true;
  }

  /// Uma reabertura (depois de um corte) falhou: tenta outra vez daqui a um pouco, com "A
  /// carregar…" à vista. Falso = já se tentou o suficiente (o cartão de erro aparece).
  /// Uma espera por tentativa: os vários erros da mesma falha (o `tcp` e o "Failed to open")
  /// não gastam as esperas seguintes.
  bool _tentarContinuarDepois(int pedido) {
    final r = _continuar.falhou(pedido, () {
      if (mounted && pedido == _pedido && _aRetomar) _abrir(continuar: true);
    });
    if (r == Retoma.desistir) return false;
    if (r == Retoma.agendada) _vigia.parar();
    return true;
  }

  /// Volta a pôr a faixa de áudio escolhida depois de o canal ser reaberto (se ainda existir).
  Future<void> _reporFaixaAudio(int pedido) async {
    final escolhido = _audioEscolhido;
    if (escolhido == null) return;
    // as faixas chegam com o canal; espera-se um pouco por elas
    for (var i = 0; i < 10 && mounted && pedido == _pedido; i++) {
      final igual = _faixas.audio.where((a) => a.id == escolhido.id).firstOrNull;
      if (igual != null) {
        if (_faixa.audio.id != igual.id) await _motor.escolherAudio(igual);
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
  }

  /// Abre o canal `_i`. `continuar`: o mesmo canal outra vez porque o buffer acabou. `mesmoCanal`:
  /// o mesmo canal outra vez noutro motor ou de volta ao direto (não é "visto" de novo nem mostra
  /// o nome).
  ///
  /// Com o direto gravado: o canal novo fecha antes a sessão do anterior; o mesmo canal (salto,
  /// recurso ao mpv, corte) continua a sessão e o motor abre o URL local em `gravado` (por omissão
  /// onde se está agora).
  Future<void> _abrir({bool continuar = false, bool mesmoCanal = false, ({Uri url, int desde})? gravado}) async {
    final pedido = ++_pedido;
    final canal = _canais[_i];
    final repetido = continuar || mesmoCanal;
    // o ponto no gravado fixa-se já, antes de qualquer parar ou reabertura (o mpv põe a posição a 0
    // no stop): onde se está agora, ou o alvo pedido
    final sessao = _sessaoDireto;
    if (sessao != null && _mesmaSessao(canal)) {
      gravado ??= _aquiNoGravado(sessao);
      _abrirNoGravado(sessao, gravado.desde);
    } else {
      gravado = null;
    }
    // o aviso do mpv é só do recurso, quando for ele a abrir
    _reabrirSemGravar = false;
    _reabrirAoVoltar = false;
    _ecraEmPausa(false);
    if (!repetido) {
      _avisarMpv = false;
      _soMemoria = null; // outro canal: volta a tentar o disco
      // os erros que o motor mandar até abrir o canal novo são do anterior
      _chaveDoMotor = null;
    }
    _vigiaLink?.cancel();
    _vigiaLink = null;
    _origemProgressiva = false;
    if (!continuar) {
      _linkSeguinte.esquecer(); // outro canal (ou o mesmo de novo): o link pedido antes não serve
      _continuar.reiniciar();
      _audioEscolhido = null;
      _abriuEm = null;
      _retomarEm = null;
      _continuarDe = null;
    }
    _saltoPendente = false;
    _pararVigiaSemDados();
    _cortePendente = null;
    _mudo.reiniciar();
    _ligacao = LigacaoDireto();
    _vigiaEntrelacamento?.cancel();
    _exoProcuravel = false;
    setState(() {
      if (!continuar) _ultima.largar();
      _aAbrir = true;
      _limiteTapado?.cancel();
      _tapadoAteModo = !continuar && _deveTapar;
      _aRetomar = continuar;
      _erro = null;
      _aTocar = true;
      _velocidade = 1;
    });
    _relogio.reiniciar();
    _leitor.esquecer();
    // o nome do canal uns segundos (no primeiro canal a barra ainda não foi construída)
    final controlos = _controlos.currentState;
    if (repetido) {
      // o mesmo canal: sem o nome por cima
    } else if (controlos != null) {
      controlos.mostrarInfoCanal();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _controlos.currentState?.mostrarInfoCanal());
    }
    try {
      _vigia.comecar(); // o prazo conta desde o pedido do link
      // outro canal (ou a sessão acabou): primeiro pára o motor (o servidor local não lhe corta a
      // ligação a meio), depois fecha a sessão anterior (o gravado apaga-se)
      if (!_mesmaSessao(canal) && _sessaoDireto != null) {
        try {
          await _motor.parar().timeout(_limiteStop);
        } catch (e) {
          debugPrint('player: o motor não parou a tempo antes de fechar o gravado (${e.runtimeType})');
        }
        if (!mounted) return;
        await _fecharSessao();
        if (!mounted || pedido != _pedido) return;
      }
      // ao mudar de canal, o anterior para já: senão continuava a tocar (e a mandar imagem e
      // posição) enquanto o link novo se resolve
      final modo =
          _android ? CompativelNaSessao.instancia.modoPara(_chave(canal), _prefs.modoAndroid) : _prefs.modoAndroid;
      final hardware = _prefs.hardware;
      // Windows: "Abrir em modo compatível" (cartão de erro) põe este canal por software
      final hardwareCanal = hardware && (_android || !CompativelNaSessao.instancia.software(_chave(canal)));
      // o ExoPlayer de um canal anterior ainda a ser largado: espera-se (senão eram dois motores)
      final largando = _largando;
      if (largando != null) await largando;
      if (!mounted || pedido != _pedido) return;
      final tipo = _tipoPara(canal);
      if (tipo != _tipo && _tipo == TipoMotor.exoplayer) {
        final l = _largando = _largarExoECriar(tipo, modo, hardware);
        await l;
        if (identical(_largando, l)) _largando = null;
        if (!mounted || pedido != _pedido) return;
      } else {
        if (tipo == TipoMotor.exoplayer && _tipo == TipoMotor.mpv) {
          // do mpv para o ExoPlayer: o mpv larga primeiro o descodificador (num aparelho com poucos
          // descodificadores, o ExoPlayer falhava ao criar o seu e o canal passava ao mpv sem razão);
          // um mpv que não pára a tempo não prende
          try {
            await _motor.parar().timeout(_limiteStop);
          } catch (e) {
            debugPrint('mpv: não parou a tempo antes do ExoPlayer (${e.runtimeType})');
          }
          if (!mounted || pedido != _pedido) return;
        }
        // um mpv que deixou de responder não se volta a usar: player novo
        final mpvNovo = tipo == TipoMotor.mpv &&
            ((_android && (modo != _modo || hardware != _hardware)) || (_mpv?.semResposta ?? false));
        await prepararPlayer(
          novo: tipo != _tipo || mpvNovo,
          zap: pedido > 1,
          parar: () => _motor.parar(),
          trocar: () => _recriar(tipo, modo, hardware),
          limiteStop: _limiteStop,
        );
      }
      // o desentrelaçamento: no mesmo canal (corte do servidor) e no mesmo mpv fica tudo como estava;
      // noutro canal tira-se o filtro do anterior e decide-se de novo com a imagem
      final playerNovo = !identical(_playerDoDesentrelacamento, _motor);
      _playerDoDesentrelacamento = _motor;
      final desentrelacamento = _deint.abrir(continuar: continuar, playerNovo: playerNovo);
      if (!mounted || pedido != _pedido) return;
      final f = await _fonte(pedido, canal, repetido: repetido, continuar: continuar, gravado: gravado);
      if (f == null || !mounted || pedido != _pedido) return;
      final mk = _mk;
      if (mk != null) {
        await mk.configurado;
        if (!mounted || pedido != _pedido) return;
        // as preferências em cada canal: 1×, volume, silêncio, atraso do áudio, desentrelaçamento…
        await aplicarAoAbrir(mk.mpv, _prefs, _sessao,
            plataforma: _plataforma,
            modo: _modo,
            hardware: hardwareCanal,
            limparFiltro: desentrelacamento.limpar,
            manterDesentrelacamento: desentrelacamento.manter,
            // um direto reaberto depois de um corte: a ligação nova traz logo a rajada (1 s chega)
            reabrirDireto: continuar && _retomarEm == null,
            volume: _ajuste != null ? 100 : null);
      } else {
        // outro motor: só o que a interface tem (1× e o volume; o silêncio é o volume a 0)
        await _motor.velocidade(1);
        await _motor.volume(_volumeMotor);
      }
      if (!mounted || pedido != _pedido) return;
      _vigia.abrindo();
      _larguraVista = 0;
      await VezDoAudio.instancia.esperar();
      if (!mounted || pedido != _pedido) return;
      _chaveDoMotor = _chave(canal);
      await _motor.abrir(f.url, f.cabecalhos, inicio: continuar && !f.gravado ? _retomarEm : null);
      // o modo de ecrã pede-se já (o fps sabe-se logo que o canal abre): a TV pisca a mudar de
      // modo enquanto o indicador de abertura ainda está à vista, não por cima da imagem
      if (mounted && pedido == _pedido) unawaited(_ajustarTaxa(pedido));
      // no gravado nunca há seek no motor (o URL local já começa onde se quer)
      final de = continuar && !f.gravado ? _continuarDe : null;
      if (de != null && mounted && pedido == _pedido) {
        _saltoPendente = true;
        _porMudo(_mudo.comecar());
        unawaited(_saltarParaOndeEstava(pedido, de).whenComplete(() => _acabouSalto(pedido)));
      }
    } catch (e) {
      if (!mounted || pedido != _pedido) return;
      // a reabrir depois de um corte: uma falha passageira (rede, create_link, 401) tenta-se outra vez
      if (continuar && _tentarContinuarDepois(pedido)) return;
      _vigia.parar();
      _taxa.repor();
      unawaited(_fecharSessao());
      setState(() {
        _erro = e is ErroLista ? e.mensagem : descreverErro(e);
        _aAbrir = false;
        _aRetomar = false;
        _ultima.largar();
      });
    }
  }

  /// As propriedades do mpv para as estatísticas (texto; "" quando não há).
  Future<Map<String, String>> _lerMpv() => _leitor.ler(propriedadesDiagnostico);

  /// A informação da barra (resolução, imagens/s, débito) num motor sem mpv: das estatísticas
  /// dele, com os nomes do mpv ([textoInfoStream]).
  Future<Map<String, String>> _infoDoMotor() async {
    unawaited(_lerJanelaMotor()); // os saltos e a barra aparecem quando o motor deixa procurar
    final e = await _motor.estatisticas();
    final r = e.resolucao, fps = e.fps, br = e.bitrate;
    return {
      if (r != null) 'width': '${r.width}',
      if (r != null) 'height': '${r.height}',
      if (fps != null) 'container-fps': '$fps',
      if (br != null) 'video-bitrate': '$br',
    };
  }

  /// A barra de progresso: num direto pelos saltos do cache ([SaltosDireto.irPara]: seek
  /// relativo, nunca reabre o canal, o relógio do direto fica certo); num filme, seek absoluto.
  Future<void> _procurar(JanelaProgresso janela, double alvo) async {
    final pedido = _pedido;
    final mpv = _mpv, saltos = _saltos;
    String? aviso;
    if (_comRecuo) {
      // a barra do gravado vai de −janela a 0 (o direto): reabre-se no ponto ([_irParaGravado])
      aviso = _irParaGravado(_segundos(-alvo) + atrasoDireto, _atrasoBruto, barra: true);
    } else if (mpv == null || saltos == null) {
      // sem mpv: o seek do motor, se ele procura sozinho (HLS, filmes)
      final m = _motor;
      if (m is! MotorComProcura || _aAbrir || !_exoProcuravel) return;
      final d = _segundos(alvo - janela.posicao);
      await (m as MotorComProcura).seekTo(_segundos(alvo));
      if (janela.direto && mounted && pedido == _pedido) d.isNegative ? _relogio.recuou(-d) : _relogio.avancou(d);
    } else if (janela.direto) {
      aviso = await saltos.irPara(alvo);
    } else if (pedido == _pedido) {
      await mpv.command(['seek', alvo.toStringAsFixed(3), 'absolute']);
    }
    _leitor.esquecer(); // a posição mudou
    if (!mounted || pedido != _pedido) return;
    if (aviso != null) _mostrarAviso(aviso);
    setState(() {});
  }

  // ---------------------------------------------------------------- direto gravado

  static Duration _segundos(double s) => Duration(microseconds: (s * 1e6).round());
  static double _emSegundos(Duration d) => d.inMicroseconds / 1e6;

  /// O motor toca o direto gravado (o URL local da sessão).
  bool get _gravado => _sessaoDireto != null && _sessaoPronta;

  /// O gravado serve para recuar e pausar (não é a sessão só para coser: [_soCostura]).
  bool get _comRecuo => _gravado && !_soCostura;

  /// A abrir, ou com o canal a falhar, mas com o direto gravado ligado: a barra e os saltos ficam à
  /// espera (sem fazer nada), senão apareciam e desapareciam em cada canal e os outros botões mudavam
  /// de sítio.
  bool get _recuoAEspera =>
      (_aAbrir || _erro != null) && widget.criarSessao != null && _prefs.recuoDireto != RecuoDireto.desligado;

  /// O canal continua na sessão que está aberta (a do mesmo canal, já pronta).
  bool _mesmaSessao(Canal canal) => _gravado && _chaveSessao == _chave(canal) && !_sessaoEsgotada;

  /// O que o motor abre: o URL local da sessão (sem cabeçalhos: são só da origem, que o gravador
  /// abre), ou a origem quando não há gravação (HLS, filmes, sem sessão, ou não é MPEG-TS).
  /// null: o pedido mudou entretanto.
  Future<({String url, Map<String, String> cabecalhos, bool gravado})?> _fonte(int pedido, Canal canal,
      {required bool repetido, bool continuar = false, ({Uri url, int desde})? gravado}) async {
    bool valido() => mounted && pedido == _pedido;
    final atual = _sessaoDireto;
    if (atual != null && _mesmaSessao(canal)) {
      // o ponto fixou-se no começo do _abrir ([_abrirNoGravado])
      final g = gravado ?? _aquiNoGravado(atual);
      return (url: g.url.toString(), cabecalhos: const <String, String>{}, gravado: true);
    }
    // depois de um corte sem gravador: o link pedido antes de o buffer acabar ([LinkAntecipado])
    final antecipado = continuar ? await _linkSeguinte.tomar() : null;
    if (!valido()) return null;
    var f = antecipado ?? await widget.resolver(canal, continuar: repetido);
    if (!valido()) return null;
    // Armazenamento grava no disco, Memória num anel em RAM; Desligado não grava, menos nos canais
    // Stalker: esses passam sempre pelo gravador (num anel pequeno, só para coser as religações)
    final recuo = _prefs.recuoDireto;
    final costura = recuo == RecuoDireto.desligado;
    final criar = costura && !canalStalker(canal) ? null : widget.criarSessao;
    if (criar == null || !gravavel(f.url)) return _daOrigem(f);
    // nunca duas: a anterior acabou de fechar (ou ainda fecha)
    await _fecharSessao();
    if (!valido()) return null;
    // em segundo plano não se grava: o canal abre ao voltar
    if (_noFundo) return _adiarParaAoVoltar();
    final s = costura
        ? criar(memoria: true, costura: true)
        : criar(memoria: recuo == RecuoDireto.memoria || _soMemoria == _chave(canal));
    _sessaoDireto = s;
    _chaveSessao = _chave(canal);
    _sessaoPronta = false;
    _soCostura = costura;
    final Uri? local;
    try {
      // cada religação do gravador pede o link outra vez (no Stalker só serve uma vez)
      local = await s.abrir(f, renovar: () => widget.resolver(canal, continuar: true));
    } catch (e) {
      if (identical(_sessaoDireto, s)) unawaited(_fecharSessao());
      if (!valido()) return null;
      rethrow;
    }
    // outro canal entretanto (quem o abriu já fechou esta sessão) ou a sessão acabou
    if (!valido() || !identical(_sessaoDireto, s)) return null;
    if (_noFundo) {
      unawaited(_fecharSessao());
      return _adiarParaAoVoltar();
    }
    final aviso = s.aviso;
    if (local == null) {
      // não é um MPEG-TS (uma playlist, um ficheiro) ou a gravação não começou: a origem, com um
      // link novo se o gravador já usou este
      final ligou = s.ligouOrigem;
      await _fecharSessao();
      if (!valido()) return null;
      if (ligou) {
        f = await widget.resolver(canal, continuar: true);
        if (!valido()) return null;
      }
      return _daOrigem(f);
    }
    if (aviso != null) _mostrarAviso(aviso); // a reserva baixou, ou passou à memória, por falta de espaço
    _sessaoPronta = true;
    _ouvirSessao(s);
    final p = s.posicaoDireto;
    _abrirNoGravado(s, p);
    return (url: s.urlDesde(p).toString(), cabecalhos: const <String, String>{}, gravado: true);
  }

  /// O motor toca a origem `f` (sem gravador).
  ({String url, Map<String, String> cabecalhos, bool gravado}) _daOrigem(FonteVideo f) {
    _origemProgressiva = gravavel(f.url);
    return (url: f.url, cabecalhos: f.headers, gravado: false);
  }

  /// Sem gravador, num direto progressivo de um canal Stalker: a cada segundo lê o buffer do motor
  /// e, abaixo de [LinkAntecipado.limiar], pede já o link da reabertura (só o pede: a stream nova só
  /// abre depois de a anterior acabar).
  void _vigiarLink(int pedido) {
    _vigiaLink?.cancel();
    _vigiaLink = null;
    if (_gravado || !_origemProgressiva || !canalStalker(_canais[_i])) return;
    var aLer = false;
    _vigiaLink = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted || pedido != _pedido) return t.cancel();
      if (aLer || !_aTocar || _aAbrir || _aRetomar || _erro != null || !_aVista) return;
      aLer = true;
      try {
        final buffer = await _bufferDoMotor();
        if (!mounted || pedido != _pedido) return;
        final canal = _canais[_i];
        _linkSeguinte.nivel(buffer, () => widget.resolver(canal, continuar: true));
      } catch (e) {
        debugPrint('player: o buffer do motor não se leu (${e.runtimeType})');
      } finally {
        aLer = false;
      }
    });
  }

  /// Quanto o motor tem no buffer à frente da posição (null: não se sabe). No mpv o
  /// `demuxer-cache-duration`; nos outros, as estatísticas do motor.
  Future<Duration?> _bufferDoMotor() async {
    final mpv = _mpv;
    if (mpv != null) {
      final s = double.tryParse((await mpv.getProperty('demuxer-cache-duration')).trim());
      return s == null || !s.isFinite || s < 0 ? null : _segundos(s);
    }
    return (await _motor.estatisticas()).buffer;
  }

  /// A app está em segundo plano a meio da abertura de um canal gravado: não abre (nem grava) até
  /// voltar. Devolve null (o [_fonte] não abre nada).
  Null _adiarParaAoVoltar() {
    _vigia.parar();
    _reabrirAoVoltar = true;
    return null;
  }

  /// Onde se está agora no gravado (para reabrir o motor sem mudar de ponto).
  ({Uri url, int desde}) _aquiNoGravado(SessaoDireto s) {
    final p = s.posicaoHa(_atrasoBruto);
    return (url: s.urlDesde(p), desde: p);
  }

  /// O motor vai abrir o gravado em `desde`: o atraso conta a partir daí.
  void _abrirNoGravado(SessaoDireto s, int desde) {
    _chegadaGravada = _agora().subtract(s.recuoDe(desde));
    _tocado = Duration.zero;
    _contarTocado = false;
  }

  void _ouvirSessao(SessaoDireto s) {
    _subsSessao.add(s.erros.listen((e) {
      if (!mounted || !identical(s, _sessaoDireto)) return;
      if (e.semEspaco) return _gravadoSemEspaco();
      // a origem falhou: o gravador volta a ligar sozinho; o player só vê a desistência
      if (!e.desistiu) {
        debugPrint('direto gravado: a origem falhou; o gravador volta a ligar');
        return;
      }
      _desistirGravado(semSegredos(e.mensagem));
    }));
    _subsSessao.add(s.crescimento.listen((_) => _cresceuEm = _agora()));
    _cresceuEm = _agora();
    _armarCrescimento();
  }

  /// O armazenamento acabou a meio: o gravador já parou e largou a origem. O canal passa a uma
  /// sessão em memória (o [_abrir] pára o motor e fecha esta sessão antes de pedir o link: uma só
  /// ligação). A meio de um zapping para outro canal não se reabre nada (o zapping fecha esta
  /// sessão); com a app escondida fica para quando voltar.
  void _gravadoSemEspaco() {
    final chave = _chaveSessao;
    if (chave == null) return;
    debugPrint('direto gravado: sem espaço no armazenamento; o recuo passa à memória');
    _sessaoEsgotada = true;
    if (chave != _chave(_canais[_i])) return; // já se está a abrir outro canal
    _soMemoria = chave;
    _mostrarAviso(avisoMemoria);
    if (!_aVista) {
      _reabrirSemGravar = true;
      return;
    }
    _abrir(mesmoCanal: true);
  }

  /// O gravador desistiu: o cartão de erro (nada toca por baixo) e o gravado apaga-se.
  void _desistirGravado(String mensagem) {
    _vigia.parar();
    _taxa.repor();
    unawaited(_motor.parar());
    unawaited(_fecharSessao());
    setState(() {
      _erro = mensagem;
      _aAbrir = false;
      _aRetomar = false;
      _ultima.largar();
    });
  }

  /// Pára o gravador, apaga a pasta e fecha o servidor da sessão aberta (depois de `depoisDe`: o
  /// motor a parar). A seguinte espera por isto.
  Future<void> _fecharSessao({Future<void>? depoisDe}) {
    final s = _sessaoDireto;
    if (s != null) _ecraEmPausa(false);
    _sessaoDireto = null;
    _chaveSessao = null;
    _sessaoEsgotada = false;
    _sessaoPronta = false;
    _soCostura = false;
    _chegadaGravada = null;
    _cresceuEm = null;
    _semCrescimento?.cancel();
    _semCrescimento = null;
    for (final x in _subsSessao) {
      unawaited(x.cancel());
    }
    _subsSessao.clear();
    if (s != null) {
      final antes = _fechoSessao;
      final fecho = (depoisDe ?? Future<void>.value()).then((_) => s.fechar()).catchError((Object e) {
        debugPrint('direto gravado: a sessão não fechou bem (${e.runtimeType})');
      });
      _fechoSessao = Future.wait([antes, fecho]).then((_) {});
    }
    return _fechoSessao;
  }

  /// Sair do player: o gravado apaga-se antes (no Windows a janela sai do processo).
  Future<void> _sair() async {
    await _fecharParaSair();
    widget.aoSair();
  }

  /// O motor larga o URL local e a sessão fecha (o gravado apaga-se). Espera pelo fecho no máximo
  /// [_limiteFechoAoSair]: um gravador encravado a parar não deixa o «Sair» sem efeito (o que
  /// ficar, a limpeza no arranque apaga).
  Future<void> _fecharParaSair() async {
    if (_sessaoDireto != null) {
      try {
        await _motor.parar().timeout(_limiteStop);
      } catch (_) {}
    }
    await _fecharSessao().timeout(_limiteFechoAoSair, onTimeout: () {
      debugPrint('direto gravado: a sessão não fechou em ${_limiteFechoAoSair.inSeconds} s; sai-se na mesma');
    });
  }

  static const _limiteFechoAoSair = Duration(seconds: 3);

  /// Windows: o X da janela do player (ou o fim da app) pede para sair. O gravado apaga-se antes,
  /// com um limite (uma sessão que não fecha fica para a limpeza no arranque).
  @override
  Future<AppExitResponse> didRequestAppExit() async {
    try {
      await _fecharParaSair().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('direto gravado: a sessão não fechou a tempo antes de sair (${e.runtimeType})');
    }
    return AppExitResponse.exit;
  }

  /// [ContinuarDireto.limiteSemDados] sem crescimento do gravado (a origem parou e o servidor local
  /// nunca fecha): conta como corte ([_corteGravado]), para o motor não ficar à espera para sempre.
  void _armarCrescimento() {
    _semCrescimento?.cancel();
    final desde = _cresceuEm ?? _agora();
    var falta = ContinuarDireto.limiteSemDados - _agora().difference(desde);
    if (falta.isNegative) falta = Duration.zero;
    _semCrescimento = Timer(falta, _verCrescimento);
  }

  void _verCrescimento() {
    _semCrescimento = null;
    if (!mounted || !_gravado) return;
    final c = _cresceuEm;
    if (c == null || _agora().difference(c) >= ContinuarDireto.limiteSemDados) {
      // ainda há gravado por tocar à frente: o motor não está à espera de nada
      final aFrente = c == null ? Duration.zero : _atrasoBruto - _agora().difference(c);
      _cresceuEm = _agora(); // o próximo conta daqui
      if (_aVista && _aTocar && !_aAbrir && _erro == null && aFrente < atrasoDireto + const Duration(seconds: 2)) {
        debugPrint('player: o gravado não cresce há ${ContinuarDireto.limiteSemDados.inSeconds} s; a reabrir o motor');
        _corteGravado();
      }
    }
    if (_gravado) _armarCrescimento();
  }

  /// O motor parou no direto gravado (o fim, um erro de rede, ou o gravado sem crescer): reabre-se
  /// o motor onde estava, no URL local, com o mesmo limite de reaberturas sem proveito. Com a app
  /// escondida não se reabre (fica para quando voltar).
  bool _corteGravado() {
    _pararVigiaSemDados();
    if (!mounted || !_gravado) return false;
    if (!_aVista && !_aAbrir && _erro == null) {
      _cortePendente = true;
      debugPrint('player: corte com a app em segundo plano; reabre ao voltar');
      return true;
    }
    if (!ContinuarDireto.deve(fimDoBuffer: true, aAbrir: _aAbrir, erro: _erro != null, aTocar: _aTocar, direto: true)) {
      return false;
    }
    final abriu = _abriuEm;
    final tocou = _ligacao.proveito(
        parede: abriu == null ? Duration.zero : _agora().difference(abriu), posicaoNoCorte: _emSegundos(_tocado));
    if (!_continuar.permitir(tocou: tocou)) {
      _desistirGravado(ContinuarDireto.desistencia);
      return true;
    }
    _abrir(continuar: true);
    return true;
  }

  /// Quanto se está atrás do fim do gravado: o tempo desde que chegou o byte em que o motor abriu,
  /// menos o que o motor tocou desde então (dentro da janela gravada).
  Duration get _atrasoBruto {
    final s = _sessaoDireto, c = _chegadaGravada;
    if (s == null || c == null) return Duration.zero;
    var a = _agora().difference(c) - _tocado;
    final j = s.janela;
    if (a > j) a = j;
    return a.isNegative ? Duration.zero : a;
  }

  /// O atraso que se mostra: atrás do direto local ([atrasoDireto] antes do fim).
  Duration get _atrasoGravado {
    final a = _atrasoBruto - atrasoDireto;
    return a.isNegative ? Duration.zero : a;
  }

  /// A barra do gravado: de −(janela) ao direto (0), em segundos; a posição é −atraso.
  JanelaProgresso? _janelaGravada() {
    final s = _sessaoDireto;
    if (!_gravado || s == null) return null;
    var j = s.janela - atrasoDireto;
    if (j.isNegative) j = Duration.zero;
    var a = _atrasoGravado;
    if (a > j) a = j;
    return JanelaProgresso(inicio: -_emSegundos(j), fim: 0, posicao: -_emSegundos(a), direto: true, bufferAte: 0);
  }

  /// Recuar (negativo) ou avançar `d`: no gravado reabre o motor noutro ponto; no mpv pelo cache
  /// ([SaltosDireto]); sem mpv pelo seek do motor, se ele procura sozinho (HLS, filmes).
  Future<String?> _saltarDe(Duration d) async {
    if (_comRecuo) return _irParaGravado(_atrasoBruto - d, _atrasoBruto);
    final saltos = _saltos;
    if (saltos != null) return d.isNegative ? saltos.recuar() : saltos.avancar();
    // a sessão só para coser: nunca o seek do motor no URL local
    if (_gravado) return null;
    return _saltoNativo(d);
  }

  /// Vai para `recuo` atrás do fim do gravado (estando a `atraso`): reabre o motor em
  /// `urlDesde(posicaoHa(recuo))`; perto do direto, no [SessaoDireto.urlDireto]. Nunca o seek do
  /// motor no URL local. `barra`: um alvo da barra (menos de 1 s não faz nada).
  String? _irParaGravado(Duration recuo, Duration atraso, {bool barra = false}) {
    final s = _sessaoDireto;
    if (!_gravado || s == null) return null;
    final j = s.janela;
    if (recuo > j) recuo = j;
    if (recuo.isNegative) recuo = Duration.zero;
    final passo = recuo - atraso;
    if (barra && passo.abs() < const Duration(seconds: 1)) return null;
    final avancar = passo.isNegative;
    if (!avancar && passo < const Duration(seconds: 1)) return tr('Não há mais para recuar');
    if (recuo - atrasoDireto < RelogioDireto.limiar) {
      if (avancar && _atrasoGravado < RelogioDireto.limiar) return tr('Já está em direto');
      _voltarAoDiretoGravado();
      return null;
    }
    final p = s.posicaoHa(recuo);
    _abrir(continuar: true, gravado: (url: s.urlDesde(p), desde: p));
    return null;
  }

  /// «Voltar ao direto» no gravado: o motor abre o [SessaoDireto.urlDireto].
  void _voltarAoDiretoGravado() {
    final s = _sessaoDireto;
    if (!_gravado || s == null) return;
    final p = s.posicaoDireto;
    _abrir(continuar: true, gravado: (url: s.urlDireto, desde: p));
  }

  /// Lê a janela do motor que procura sozinho e mostra (ou tira) os saltos e a barra.
  Future<JanelaMotor?> _lerJanelaMotor() async {
    final m = _motor;
    if (m is! MotorComProcura || _mk != null || _gravado) return null;
    JanelaMotor? j;
    try {
      j = await (m as MotorComProcura).janela();
    } catch (e) {
      debugPrint('player: a janela do motor não se leu (${e.runtimeType})');
    }
    if (!mounted || !identical(m, _motor)) return null;
    final procuravel = j?.procuravel ?? false;
    if (procuravel != _exoProcuravel) setState(() => _exoProcuravel = procuravel);
    return j;
  }

  /// A barra de progresso de um motor que procura sozinho: a janela dele (HLS) ou o ficheiro.
  Future<JanelaProgresso?> _janelaDoMotor() async {
    final j = await _lerJanelaMotor();
    if (j == null || !j.procuravel) return null;
    final fim = j.duracao ?? j.bufferAte ?? j.posicao;
    final buffer = j.bufferAte;
    return JanelaProgresso(
      inicio: 0,
      fim: _emSegundos(fim),
      posicao: _emSegundos(j.posicao),
      direto: j.direto,
      bufferAte: buffer == null ? null : _emSegundos(buffer),
    );
  }

  /// Recuar/avançar pelo seek do motor (sem mpv: HLS na janela, filmes), dentro da janela.
  Future<String?> _saltoNativo(Duration d) async {
    final m = _motor;
    if (m is! MotorComProcura) return null;
    final pedido = _pedido;
    final j = await _lerJanelaMotor();
    if (j == null || !j.procuravel || !mounted || pedido != _pedido || !identical(m, _motor)) return null;
    var alvo = j.posicao + d;
    if (alvo.isNegative) alvo = Duration.zero;
    final fim = j.duracao;
    if (fim != null && alvo > fim) alvo = fim;
    final andou = alvo - j.posicao;
    if (d.isNegative && -andou < const Duration(seconds: 1)) return tr('Não há mais para recuar');
    if (!d.isNegative && andou < const Duration(milliseconds: 500)) return tr('Já está no fim do buffer');
    await (m as MotorComProcura).seekTo(alvo);
    if (j.direto) andou.isNegative ? _relogio.recuou(-andou) : _relogio.avancou(andou);
    return null;
  }

  /// Android TV / Fire TV: pede o modo de ecrã que combina com o fps do canal (50 fps -> 50 Hz),
  /// para cada imagem ficar o mesmo tempo no ecrã (sem judder).
  Future<void> _ajustarTaxa(int pedido) async {
    if (!_android) return;
    await _lerHzEcra();
    if (!_prefs.ajustarTaxaEcra) return _destapar(pedido);
    // o fps do canal lê-se do mpv, ou das estatísticas do ExoPlayer: sem ele não se pede modo
    final mpv = _mpv;
    final motor = _motor;
    if (mpv == null && !_exo) return _destapar(pedido);
    final minha = ++_ajusteTaxa;
    // o container-fps costuma vir logo; senão o medido, que demora uns segundos (no ExoPlayer o
    // medido também chega pelo motor: [MotorReproducao.fps])
    try {
      for (var tentativa = 0; tentativa < 5; tentativa++) {
        if (!mounted || pedido != _pedido || !identical(motor, _motor) || minha != _ajusteTaxa) return;
        final conhecido = _fpsConhecido;
        double fps;
        if (conhecido != null && conhecido.pedido == pedido) {
          fps = conhecido.fps;
        } else if (mpv != null) {
          fps = double.tryParse(await mpv.getProperty('container-fps')) ?? 0;
          if (fps <= 0) fps = double.tryParse(await mpv.getProperty('estimated-vf-fps')) ?? 0;
        } else {
          fps = (await motor.estatisticas()).fps ?? 0;
        }
        if (fps > 0) {
          if (!mounted || pedido != _pedido || minha != _ajusteTaxa) return;
          _fpsConhecido = (pedido: pedido, fps: fps);
          final hz = await _taxa.ajustarPara(fps);
          final ecra = _hzEcra?.toStringAsFixed(2) ?? '?';
          final pedidoTexto = hz == null ? tr('nada pedido (já certo ou nenhum modo serve)') : 'pedido ${hz.toStringAsFixed(2)} Hz';
          debugPrint('taxa do ecrã: canal a ${fps.toStringAsFixed(2)} imagens/s; ecrã a $ecra Hz; $pedidoTexto');
          if (hz != null && mounted) {
            setState(() => _hzPedidos = hz);
            // a TV demora a mudar de modo: os Hz do sistema leem-se depois
            await Future<void>.delayed(const Duration(seconds: 3));
            await _lerHzEcra();
            debugPrint('taxa do ecrã: depois do pedido o ecrã está a ${_hzEcra?.toStringAsFixed(2) ?? '?'} Hz');
          }
          // o modo já está certo (ou acabou de mudar): a imagem aparece
          _destapar(pedido);
          return;
        }
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    } catch (_) {
      // o player fechou entretanto
      _destapar(pedido);
    }
  }

  /// Depois de reabrir um direto cortado: salta para o que se viu por último (pelos PTS:
  /// [ContinuarDireto.posicaoNoNovo]), para não o repetir. Espera (~6 s) que o cache do stream novo
  /// chegue lá; senão vai até onde dá. Nunca para trás. Leituras fora da UI.
  Future<void> _saltarParaOndeEstava(int pedido, ({double inicio, double posicao}) de) async {
    for (var i = 0; i < _tentativasRetoma; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted || pedido != _pedido) return;
      final mpv = _mpv;
      if (mpv == null) return;
      try {
        final m = await mpv.getProperties(const ['demuxer-start-time', 'time-pos', 'demuxer-cache-state']);
        if (!mounted || pedido != _pedido) return;
        final pos = double.tryParse(m['time-pos'] ?? '');
        final inicioNovo = double.tryParse(m['demuxer-start-time'] ?? '');
        if (pos == null || inicioNovo == null) continue; // o stream novo ainda não começou
        final alvo = ContinuarDireto.posicaoNoNovo(inicioAntigo: de.inicio, posicaoAntiga: de.posicao, inicioNovo: inicioNovo);
        if (alvo == null) return;
        final fim = fimProcuravel(m['demuxer-cache-state'] ?? '', pos);
        final aFrente = fim == null ? null : fim - pos - SaltosDireto.margemFim.inMicroseconds / 1e6;
        final r = ContinuarDireto.saltoAoRetomar(
            alvo: alvo,
            posicao: pos,
            aFrente: aFrente,
            // o servidor já fechou: o cache não cresce mais, decide-se já (nada de esperar ~6 s)
            ultimaTentativa: i == _tentativasRetoma - 1 || cacheNoFim(m['demuxer-cache-state'] ?? ''));
        if (r.esperar) continue;
        final salto = r.salto;
        final texto = salto == null ? tr('sem salto') : 'salta ${salto.toStringAsFixed(1)} s';
        debugPrint('player: reaberto; o que se viu por último fica a ${(alvo - pos).toStringAsFixed(1)} s; $texto');
        if (salto != null) {
          await mpv.command(['seek', salto.toStringAsFixed(3), 'relative']);
          _relogio.avancou(Duration(microseconds: (salto * 1e6).round()));
          // o salto não é imagem nova desta ligação (o proveito conta a partir daqui)
          _ligacao.saltou(pos + salto);
        }
        return;
      } catch (e) {
        debugPrint('player: salto depois de reabrir falhou ($e)');
        return;
      }
    }
  }

  static const _tentativasRetoma = 20; // ~6 s

  /// O salto depois de reabrir acabou (ou desistiu): volta o som e sai a última imagem, se o canal
  /// já deu imagem (senão o vigia trata disso).
  void _acabouSalto(int pedido) {
    if (!mounted || pedido != _pedido || !_saltoPendente) return;
    _saltoPendente = false;
    // o som só volta com imagem à vista (senão volta na primeira imagem, no aoAbrir)
    _porMudo(_mudo.acabouSalto(silencio: _sessao.silencio, temImagem: !_aAbrir));
    if (!_aAbrir && _aRetomar) {
      setState(() {
        _aRetomar = false;
        _ultima.largar();
      });
    }
  }

  void _porMudo(String? valor) {
    final mpv = _mpv;
    if (valor != null && mpv != null) unawaited(mpv.setProperty('mute', valor).catchError((Object _) => null));
  }

  /// Os Hz do ecrã segundo o Android (o mpv não os sabe com `mediacodec_embed`).
  Future<void> _lerHzEcra() async {
    final hz = await _taxa.hzAtual();
    if (mounted && hz != _hzEcra) setState(() => _hzEcra = hz);
  }

  /// Descodificação direta: se o canal abriu mas não há imagem (o descodificador recusou o
  /// stream e o mpv passou para software, que o mediacodec_embed não mostra), reabre este canal
  /// em "Compatível" nesta sessão. Só uma vez por canal (nunca em ciclo).
  Future<void> _vigiarImagem(int pedido) async {
    final mpv = _mpv;
    if (!_android || _modo != ModoDescodificacao.direto || !_hardware || mpv == null) return;
    final player = _motor;
    try {
      // duas leituras seguidas sem imagem (a saída de vídeo do media_kit troca de vo no arranque)
      for (final espera in const [Duration(seconds: 2), Duration(seconds: 1)]) {
        await Future<void>.delayed(espera);
        if (!mounted || pedido != _pedido || !identical(player, _motor)) return;
        final m = {
          for (final p in const ['video-codec', 'hwdec-current', 'vo-configured']) p: await mpv.getProperty(p),
        };
        // um mpv que não respondeu não diz nada sobre a imagem (é trocado no próximo canal)
        if (mpv.semResposta || !semImagemDireta(larguraVista: _larguraVista, propriedades: m)) return;
      }
    } catch (_) {
      return; // o player fechou entretanto
    }
    if (!mounted || pedido != _pedido) return;
    if (!CompativelNaSessao.instancia.marcar(_chave(_canais[_i]))) return;
    _mostrarAviso(tr('Modo compatível ativado para este canal'));
    _abrir();
  }

  void _mostrarAviso(String texto) {
    _esconderAviso?.cancel();
    setState(() => _aviso = texto);
    _esconderAviso = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _aviso = null);
    });
  }

  /// Mostra/esconde a sobreposição "Estatísticas" (Menu/I, toque longo, ou no painel).
  void alternarEstatisticas() => setState(() => _estatisticas = !_estatisticas);

  void _mudar(int delta) {
    final i = canalVizinho(_canais, _i, delta);
    if (i != null) _irPara(i);
  }

  /// Abre o canal `i` da lista (o atual fica como "canal visto antes").
  void _irPara(int i) {
    if (i < 0 || i >= _canais.length || _historico.irPara(i) == null) return;
    _i = i;
    widget.aoMudarCanal?.call(_i);
    _abrir();
  }

  /// O número escrito com os algarismos: o número do portal ou a posição na lista.
  void _irParaNumero(int n) {
    final i = indicePorNumero(_canais, n);
    if (i == null) {
      _mostrarAviso(tr('Não há o canal {0} nesta lista', [n]));
    } else {
      _irPara(i);
    }
  }

  Future<void> _tocar(bool tocar) async {
    if (tocar == _aTocar) return;
    setState(() => _aTocar = tocar);
    if (tocar) {
      _ecraEmPausa(false);
      _relogio.retomou();
      await _motor.play();
    } else {
      _pararVigiaSemDados(); // em pausa a espera não conta
      _relogio.pausou(); // o direto continua: fica-se para trás
      // o gravado em pausa: o ecrã fica ligado (sem a proteção de ecrã a pôr a app no fundo)
      if (_comRecuo) _ecraEmPausa(true);
      await _motor.pausar();
    }
  }

  Future<void> _saltar(Future<String?> Function() salto) async {
    final aviso = await salto();
    if (!mounted) return;
    if (aviso != null) _mostrarAviso(aviso);
    setState(() {});
  }

  void _agir(AcaoPlayer a) {
    switch (a) {
      case AcaoPlayer.canalAnterior:
        _mudar(-1);
      case AcaoPlayer.canalSeguinte:
        _mudar(1);
      case AcaoPlayer.alternarCanal:
        final anterior = _historico.anterior;
        if (anterior != null) _irPara(anterior);
      case AcaoPlayer.recuar:
        _saltar(() => _saltarDe(-SaltosDireto.salto));
      case AcaoPlayer.avancar:
        _saltar(() => _saltarDe(SaltosDireto.salto));
      case AcaoPlayer.voltarAoDireto:
        _saltar(() async {
          if (!_aTocar) await _tocar(true);
          if (_gravado) {
            _voltarAoDiretoGravado();
            return null;
          }
          // longe demais para o buffer: reabre o canal (link novo) — o seek ficava minutos atrás.
          // Se entretanto mudou de canal, não se mexe no canal novo.
          final pedido = _pedido;
          final saltos = _saltos;
          if (saltos == null) {
            // sem saltos (ExoPlayer): o canal outra vez, no direto
            if (mounted && pedido == _pedido) _abrir(mesmoCanal: true);
            return null;
          }
          final r = await saltos.voltarAoDireto(aindaValido: () => mounted && pedido == _pedido);
          if (r == VoltaAoDireto.reabrir && mounted && pedido == _pedido) _abrir();
          return null;
        });
      case AcaoPlayer.playPausa:
        _tocar(!_aTocar);
      case AcaoPlayer.tocar:
        _tocar(true);
      case AcaoPlayer.pausar:
        _tocar(false);
      case AcaoPlayer.estatisticas:
        alternarEstatisticas();
      case AcaoPlayer.ecraInteiro:
        widget.alternarEcraInteiro?.call();
      case AcaoPlayer.tentarDeNovo:
        _abrir();
      case AcaoPlayer.sair:
        _sair();
      case AcaoPlayer.passar || AcaoPlayer.mostrarControlos || AcaoPlayer.esconderControlos ||
            AcaoPlayer.fecharPainel || AcaoPlayer.alternarLista || AcaoPlayer.fecharLista || AcaoPlayer.algarismo || AcaoPlayer.irParaNumero ||
            AcaoPlayer.cancelarNumero:
        break;
    }
  }

  void _mudarVelocidade(double v) {
    setState(() => _velocidade = v);
    _relogio.mudouVelocidade(v);
    _motor.velocidade(v);
  }

  /// Muda uma preferência, guarda-a e aplica-a já.
  void _preferir(void Function(Preferencias p) mudar, [Future<void> Function()? aplicar]) {
    setState(() => mudar(_prefs));
    _prefs.guardar().catchError((Object e) => debugPrint('preferências não gravadas ($e)'));
    aplicar?.call();
  }

  String get _textoDesentrelacamento {
    final l = _tamanhoAgora?.height.round() ?? 0, n = _linhasNoEcra.value;
    if (_deint.meio == MeioDesentrelacamento.shaderFlutter && n != null && n > 0 && !shaderCabe(linhasVideo: l, linhasNoEcra: n)) {
      return tr('desligado (imagem reduzida no ecrã)');
    }
    return textoDesentrelacamento(_deint.meio,
        ligado: _prefs.desentrelacar, entrelacada: _deint.entrelacada, confirmado: _deint.confirmado);
  }

  /// O modo Ligado: também nas imagens que o mpv vê como progressivas.
  bool get _forcarDesentrelacamento => _prefs.modoDesentrelacamento == ModoDesentrelacamento.ligado;

  /// "Abrir em modo compatível" (cartão de erro): só este canal, nesta sessão (Compatível no
  /// Android, software no Windows).
  void _abrirCompativel() {
    // no ExoPlayer não há modo compatível: o mais compatível é o mpv
    if (_tipo == TipoMotor.exoplayer) return _passarAoMpv(_chave(_canais[_i]), aviso: false);
    CompativelNaSessao.instancia.pedir(_chave(_canais[_i]));
    _abrir();
  }

  bool get _shaderFlutterPronto => _programaFlutter != null && FiltroDesentrelacamento.suportado;

  /// O desentrelaçamento da app só no motor que o suporta e que expõe o mpv.
  bool get _comDesentrelacamento => _motor.suportaDesentrelacamento && _mpv != null;

  /// No Windows há sempre o shader do mpv; no Android, o do Flutter se o aparelho o permitir.
  bool get _desentrelacamentoPossivel =>
      _comDesentrelacamento && (!_android || _shaderFlutterPronto || _deint.filtros);

  /// O Android no modo direto (o mpv não vê as imagens: o filtro não se aplica).
  bool get _diretoAndroid => _android && _modo == ModoDescodificacao.direto && _hardware;

  /// O que o painel diz do desentrelaçamento (conforme o que há mesmo neste aparelho). As 50 imagens/s
  /// só quando o filtro existe; antes da primeira leitura do mpv não se promete nem se nega.
  /// Ligado: em todas as imagens (as que o mpv vê como progressivas também).
  String get _notaDesentrelacamento {
    if (_exo) return soNoMpv;
    if (!_desentrelacamentoPossivel) return tr('Este aparelho não permite o desentrelaçamento do player');
    final forcar = _forcarDesentrelacamento;
    if (_deint.filtrosPorSaber) {
      return forcar ? tr('Em todas as imagens, também nas que parecem progressivas') : tr('Só nas imagens entrelaçadas (1080i/576i/480i)');
    }
    if (_deint.filtros) {
      return _diretoAndroid
          ? tr('Por campo (50 imagens/s; 60 nos 480i); na descodificação Direta um direto entrelaçado reabre em Compatível')
          : tr('Por campo (50 imagens/s; 60 nos 480i), {0}', [forcar ? tr('em todas as imagens') : tr('só nas imagens entrelaçadas')]);
    }
    return forcar
        ? tr('Em todas as imagens; limpa as linhas sem dobrar as imagens/s')
        : tr('Só nas imagens entrelaçadas (1080i/576i/480i); limpa as linhas sem dobrar as imagens/s');
  }

  /// Lê do mpv se a imagem é entrelaçada e se o filtro posto funciona (de uma vez, fora da UI) e põe
  /// o meio certo; repete a cada [_intervaloEntrelacamento] (um canal pode passar de progressivo a
  /// entrelaçado), ou a cada segundo enquanto a imagem ou o filtro estão por medir.
  Future<void> _verEntrelacamento(int pedido) async {
    _vigiaEntrelacamento?.cancel();
    final mpv = _mpv;
    if (!_comDesentrelacamento || mpv == null) return;
    try {
      final m = await mpv.getProperties(propriedadesEntrelacamento(_plataforma));
      if (!mounted || pedido != _pedido) return;
      // Android direto: o filtro não se aplica, o canal reabre em Compatível (uma vez por canal); e
      // um Compatível com o filtro que perde imagens volta ao direto
      if (_deint.ler(m, ligado: _prefs.desentrelacar, direto: _diretoAndroid, chave: _chave(_canais[_i]))) {
        _mostrarAviso(_deint.avisoReabrir ?? tr('Modo compatível ativado para desentrelaçar este canal'));
        _abrir();
        return;
      }
      await _aplicarDesentrelacamento(pedido);
    } catch (e) {
      // o player fechou entretanto, ou o mpv falhou: tenta-se na próxima verificação
      debugPrint('desentrelaçamento: verificação falhou ($e)');
    }
    if (!mounted || pedido != _pedido) return;
    _vigiaEntrelacamento = Timer(_deint.verificarCedo ? const Duration(seconds: 1) : _intervaloEntrelacamento,
        () => _verEntrelacamento(pedido));
  }

  /// Põe o meio que serve agora (preferência, imagem, aparelho). Em fila (no controlo); um pedido de
  /// um canal que entretanto mudou ([pedido]) já não toca no mpv.
  Future<void> _aplicarDesentrelacamento([int? pedido]) async {
    final p = pedido ?? _pedido;
    final mpv = _mpv;
    if (!_comDesentrelacamento || mpv == null) return;
    final mudou = await _deint.aplicar(mpv,
        ligado: _prefs.desentrelacar,
        forcar: _forcarDesentrelacamento,
        shaderFlutter: _shaderFlutterPronto,
        direto: _diretoAndroid,
        caminhoShader: _shaderMpv ?? Future.value(),
        valido: () => mounted && p == _pedido);
    if (mudou && mounted) setState(() {});
  }

  /// O modo de descodificação do Android no painel: 0 direta, 1 compatível, 2 software.
  int get _descodificacaoAndroid =>
      !_prefs.hardware ? 2 : (_prefs.modoAndroid == ModoDescodificacao.direto ? 0 : 1);

  String get _rotuloModoAtual => !_hardware ? 'Software' : _modo.rotulo;

  List<ItemDefinicao> _definicoes() {
    final video = escolhaVideo(_faixas.video, _faixa.video);
    final audio = escolhaAudio(_faixas.audio, _faixa.audio);
    final legendas = escolhaLegendas(_faixas.legendas, _faixa.legenda);
    final possivel = _desentrelacamentoPossivel;
    final exo = _exo;
    return [
      DefinicaoEscolha(
        tr('Desentrelaçamento'),
        opcoes: [for (final m in ModoDesentrelacamento.values) m.rotulo],
        atual: (possivel ? _prefs.modoDesentrelacamento : ModoDesentrelacamento.desligado).index,
        aoMudar: possivel
            ? (i) => _preferir((p) => p.modoDesentrelacamento = ModoDesentrelacamento.values[i], _aplicarDesentrelacamento)
            : null,
        nota: _notaDesentrelacamento,
      ),
      DefinicaoEscolha(
        tr('Formato de imagem'),
        opcoes: [for (final f in FormatoImagem.values) f.rotulo],
        atual: _prefs.formato.index,
        aoMudar: (i) => _preferir((p) => p.formato = FormatoImagem.values[i]),
      ),
      DefinicaoEscolha(
        tr('Qualidade / faixa de vídeo'),
        opcoes: video.opcoes,
        atual: video.atual,
        // só com mais de uma faixa (escolher entre "Automática" e a única não muda nada)
        aoMudar: video.opcoes.length > 2 && _mk != null ? (i) => _mk?.escolherVideo(video.faixa(i)) : null,
        nota: video.opcoes.length <= 2 ? tr('Este canal só tem uma') : null,
      ),
      DefinicaoEscolha(
        tr('Faixa de áudio'),
        opcoes: audio.opcoes,
        atual: audio.atual,
        aoMudar: audio.opcoes.length > 2
            ? (i) {
                final faixa = audio.faixa(i);
                _audioEscolhido = faixa.id == 'auto' ? null : faixa;
                _motor.escolherAudio(faixa);
              }
            : null,
        nota: audio.opcoes.length <= 2 ? tr('Este canal só tem uma') : null,
      ),
      DefinicaoEscolha(
        tr('Legendas'),
        opcoes: legendas.opcoes,
        atual: legendas.atual,
        aoMudar: (i) {
          final faixa = legendas.faixa(i);
          _motor.escolherLegenda(faixa.id == FaixaMotor.nenhuma.id ? null : faixa);
        },
        nota: legendas.opcoes.length < 2 ? tr('Este canal não tem legendas') : null,
      ),
      DefinicaoPassos(
        'Volume',
        valor: '${_volumeVisivel.round()} %',
        menos: _volumeVisivel > 0 ? () => _mudarVolume(-5) : null,
        mais: _volumeVisivel < 100 ? () => _mudarVolume(5) : null,
      ),
      DefinicaoInterruptor(tr('Silêncio'), valor: _silencioVisivel, aoMudar: _definirSilencio),
      DefinicaoPassos(
        tr('Atraso do áudio'),
        valor: textoAtrasoAudio(_sessao.atrasoAudio),
        nota: exo ? soNoMpv : tr('Positivo: o som chega mais tarde'),
        menos: !exo && _sessao.atrasoAudio > -limiteAtrasoAudio ? () => _mudarAtrasoAudio(-1) : null,
        mais: !exo && _sessao.atrasoAudio < limiteAtrasoAudio ? () => _mudarAtrasoAudio(1) : null,
      ),
      if (_android)
        DefinicaoEscolha(
          tr('Descodificação'),
          opcoes: [ModoDescodificacao.direto.rotulo, ModoDescodificacao.compativel.rotulo, tr('Software (sem hardware)')],
          atual: _descodificacaoAndroid,
          aoMudar: exo
              ? null
              : (i) => _preferir((p) {
                    p.hardware = i != 2;
                    if (i != 2) p.modoAndroid = i == 0 ? ModoDescodificacao.direto : ModoDescodificacao.compativel;
                  }, () async => _abrir()),
          nota: exo
              ? soNoMpv
              : _rotuloModoAtual != [ModoDescodificacao.direto.rotulo, ModoDescodificacao.compativel.rotulo,
                  'Software'][_descodificacaoAndroid]
              ? tr('Este canal está em {0} (sem imagem na direta, ou entrelaçado)', [_rotuloModoAtual])
              : tr('Compatível: para imagem preta ou cores erradas'),
        )
      else
        DefinicaoInterruptor(
          tr('Descodificação por hardware'),
          valor: _prefs.hardware,
          aoMudar: (v) => _preferir((p) => p.hardware = v, () async {
            await _mpv?.setProperty('hwdec', hwdecEmTempoReal(_plataforma, hardware: v)!);
            await _aplicarDesentrelacamento();
          }),
          nota: tr('Desligue se a imagem aparecer com defeitos'),
        ),
      // só na TV (é ela que muda de taxa; no telemóvel a opção não diz nada a quem a vê)
      if (_android && ecraTv(context))
        DefinicaoInterruptor(
          tr('Ajustar a taxa do ecrã ao canal'),
          valor: _prefs.ajustarTaxaEcra,
          aoMudar: (v) => _preferir((p) => p.ajustarTaxaEcra = v, () async {
            if (v) {
              await _ajustarTaxa(_pedido);
            } else {
              await _taxa.repor();
              if (mounted) setState(() => _hzPedidos = null);
            }
          }),
          nota: tr('50 Hz nos canais a 50 imagens/s (sem saltos)'),
        ),
      DefinicaoAcao(
        tr('Informação do stream'),
        valor: _estatisticas ? tr('Esconder') : tr('Mostrar'),
        nota: tr('Resolução, codec, débito e buffer'),
        aoCarregar: alternarEstatisticas,
      ),
    ];
  }

  /// O volume que as barras mostram (%): o do sistema no telemóvel, o do player nos outros.
  double get _volumeVisivel => _ajuste == null ? _prefs.volume : _ajuste.nivelVolume * 100;
  bool get _silencioVisivel => _ajuste?.silencio ?? _sessao.silencio;

  void _mudarVolume(int passo) {
    final a = _ajuste;
    if (a != null) return a.passoVolume(passo.sign);
    _definirVolume(_prefs.volume + passo);
  }

  /// O volume do player (0–100): a barra do volume e o painel. Ouve-se logo; grava-se quando se
  /// pára de mexer (arrastar a barra mudava-o dezenas de vezes por segundo).
  void _definirVolume(double v) {
    // telemóvel: a barra muda o volume do sistema (o motor fica a 100 %)
    final a = _ajuste;
    if (a != null) return a.definirVolume(v / 100);
    setState(() => _prefs.volume = v);
    _motor.volume(_volumeMotor);
    _gravarVolume?.cancel();
    _gravarVolume = Timer(const Duration(milliseconds: 400), () {
      _prefs.guardar().catchError((Object e) => debugPrint('preferências não gravadas ($e)'));
    });
  }

  Timer? _gravarVolume;

  void _definirSilencio(bool v) {
    final a = _ajuste;
    if (a != null) return a.silenciar(v);
    if (v == _sessao.silencio) return;
    setState(() => _sessao.silencio = v);
    // durante a espera do salto o som fica desligado; o silêncio aplica-se no fim dela
    _porMudo(_mudo.mudouSilencio(v));
    if (_mpv == null) _motor.volume(_volumeMotor);
  }

  void _mudarAtrasoAudio(int direcao) {
    setState(() => _sessao.atrasoAudio = passoAtrasoAudio(_sessao.atrasoAudio, direcao));
    final mpv = _mpv;
    if (mpv != null) aplicarAtrasoAudio(mpv, _sessao.atrasoAudio);
  }

  @override
  void dispose() {
    _relogioTempo?.cancel();
    _relogioProgramas?.cancel();
    _limiteTapado?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _continuar.reiniciar(); // nenhuma reabertura marcada depois de sair
    _vigiaLink?.cancel();
    _linkSeguinte.esquecer();
    _pararVigiaSemDados();
    _ajuste?.removeListener(_aoMudarAjuste);
    _ajuste?.dispose(); // o brilho volta ao do sistema
    _esconderAviso?.cancel();
    _soltarEcra?.cancel();
    // o volume que ainda não foi gravado grava-se já
    if (_gravarVolume?.isActive ?? false) {
      _prefs.guardar().catchError((Object e) => debugPrint('preferências não gravadas ($e)'));
    }
    _gravarVolume?.cancel();
    _vigiaEntrelacamento?.cancel();
    _ultima.largar();
    _linhasNoEcra.dispose();
    _vigia.parar();
    _taxa.fechar();
    for (final s in _subsPlayer) {
      s.cancel();
    }
    // o mpv só se destrói depois dos pedidos que ainda lá estão; o gravado apaga-se depois de o
    // motor o largar (o servidor local não lhe corta a ligação a meio)
    final sessao = _sessaoDireto;
    final largar = _motor.descartar();
    if (sessao != null) {
      _semCrescimento?.cancel();
      unawaited(largar.timeout(_limiteStop).catchError((Object _) {}).whenComplete(_fecharSessao));
    } else {
      unawaited(largar);
    }
    super.dispose();
  }

  /// O nome do que se está a percorrer: o grupo, se for o mesmo em todos, ou a lista.
  late final String _tituloCanais = () {
    if (widget.listaDe != null) return tr('Outras fontes');
    final g = _canais.first.grupo;
    return g.isNotEmpty && _canais.every((c) => c.grupo == g) ? g : widget.nomeLista;
  }();

  ListaCanais _listaCanais({bool autofocus = false, VoidCallback? depois}) => ListaCanais(
        canais: _canais,
        atual: _i,
        autofocus: autofocus,
        programa: widget.programaGuardado,
        detalhe: widget.listaDe == null ? null : _listaDe,
        aoEscolher: (i) {
          depois?.call();
          if (i == _i) return;
          _falhadas.remove(i);
          _irPara(i);
        },
      );

  /// Ao alto num aparelho de toque: o vídeo em 16:9 no cimo, por baixo das horas do sistema.
  ({double topo, double altura, Widget baixo})? _aoAlto(BuildContext context, Canal canal) {
    final e = MediaQuery.sizeOf(context);
    if (widget.aoRodar == null || e.width >= e.height) return null;
    return (
      topo: MediaQuery.paddingOf(context).top,
      altura: e.width * 9 / 16,
      baixo: PorBaixoDoVideo(
        canal: canal.nome,
        subtitulo: subtituloCanal(lista: _listaDe(canal), grupo: canal.grupo),
        programa: _programas.$1,
        seguinte: _programas.$2,
        titulo: _tituloCanais,
        lista: _listaCanais(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canal = _canais[_i];
    // o ExoPlayer ajusta a SurfaceView no nativo (sem aumento no Flutter: o zoom fica preencher)
    final exo = _exo;
    final ajuste = exo ? ajusteVideoExo(_prefs.formato) : ajusteVideo(_prefs.formato);
    final mk = _mk;
    Widget video = mk == null
        ? _motor.video(ajuste: ajuste.fit, proporcao: ajuste.aspecto)
        : mk.videoMpv(
            ajuste: ajuste.fit,
            proporcao: ajuste.aspecto,
            // Android: o shader de desentrelaçamento por cima da textura (o tamanho lê-se na hora:
            // chega depois de o Video ser construído)
            envolverTextura: _deint.meio == MeioDesentrelacamento.shaderFlutter && _comDesentrelacamento
                ? (t) => ValueListenableBuilder<double?>(
                    valueListenable: _linhasNoEcra,
                    builder: (_, _, _) => TexturaDesentrelacada(
                        programa: _programaFlutter,
                        colunas: mk.tamanhoAtual?.width.round() ?? 0,
                        linhas: mk.tamanhoAtual?.height.round() ?? 0,
                        linhasNoEcra: _linhasNoEcra.value,
                        child: t))
                : null,
          );
    if (ajuste.escala != 1) video = ClipRect(child: Transform.scale(scale: ajuste.escala, child: video));
    if (_android) {
      // as linhas do ecrã que o vídeo ocupa: reduzido, o shader não serve (os campos já vêm misturados)
      video = MedidorLinhas(
          linhas: _linhasNoEcra,
          medir: (caixa, dpr) => linhasMostradas(
              caixa: caixa,
              dpr: dpr,
              colunas: _tamanhoAgora?.width.round() ?? 0,
              linhas: _tamanhoAgora?.height.round() ?? 0,
              fit: ajuste.fit,
              aspecto: ajuste.aspecto,
              escala: ajuste.escala),
          child: video);
    }
    video = _ultima.envolver(video);
    if (widget.programasDe != null && !identical(canal, _canalProgramas)) {
      _canalProgramas = canal;
      _programas = (null, null);
      WidgetsBinding.instance.addPostFrameCallback((_) => _lerProgramas());
    }

    return ColoredBox(
      // o vídeo do ExoPlayer está por baixo da interface: nada opaco por cima dele (as barras são a
      // caixa preta do nativo)
      color: exo ? Colors.transparent : Colors.black,
      child: ControlosPlayer(
        key: _controlos,
        estado: EstadoControlos(
          numero: numeroMostrado(_canais, _i),
          canal: canal.nome,
          subtitulo: subtituloCanal(lista: _listaDe(canal), grupo: canal.grupo),
          aTocar: _aTocar,
          velocidade: _velocidade,
          erro: _erro != null,
          podeAlternar: _historico.anterior != null,
          programa: _programas.$1,
          seguinte: _programas.$2,
        ),
        aoNumero: _irParaNumero,
        volume: (
          valor: _volumeVisivel,
          silencio: _silencioVisivel,
          aoMudar: _definirVolume,
          aoSilencio: _definirSilencio,
        ),
        passoVolume: _ajuste == null ? 5 : 100 / _ajuste.maxVolume,
        atraso: () => _comRecuo ? _atrasoGravado : _relogio.atraso,
        // sem mpv: a informação vem das estatísticas do motor e não há barra de progresso nem
        // saltos (só o mpv salta no que já recebeu)
        lerInfoStream: exo ? _infoDoMotor : () => _leitor.ler(propriedadesInfoStream),
        // o direto gravado: a janela gravada (nos dois motores); sem mpv, a janela do motor quando ele
        // procura sozinho (HLS, filmes)
        lerProgresso: _comRecuo || (exo && !_exoProcuravel && _recuoAEspera)
            ? () async => _janelaGravada()
            : exo
                ? (_exoProcuravel ? _janelaDoMotor : null)
                : () async => janelaDe(await _leitor.ler(propriedadesProgresso)),
        aoProcurar: _procurar,
        comSaltos: _comRecuo || !exo || _exoProcuravel || _recuoAEspera,
        aoAgir: _agir,
        aoMudarVelocidade: _mudarVelocidade,
        definicoes: _definicoes,
        // modo «Jogo» (fontes de várias listas): escolher outra sem sair
        aoOutrasFontes: widget.listaDe != null && _canais.length > 1 ? _escolherFonte : null,
        // no modo «Jogo» é o «Outras fontes»
        canais: widget.listaDe == null && _canais.length > 1
            ? (context, fechar) =>
                PainelCanais(titulo: _tituloCanais, lista: _listaCanais(autofocus: true, depois: fechar))
            : null,
        aoAlto: _aoAlto(context, canal),
        aoRodar: widget.aoRodar,
        comEcraInteiro: widget.alternarEcraInteiro != null,
        ajusteToque: _ajuste,
        modo: _modoUso,
        licoes: _comLicoes
            ? Licao.de(_modoUso, varios: _canais.length > 1, comLista: widget.listaDe == null && _canais.length > 1)
            : const [],
        child: Stack(fit: StackFit.expand, children: [
          video,
          // ao reabrir depois de um corte: a última imagem por baixo do "A carregar…"
          if (_aRetomar) ?_ultima.sobreposicao(),
          if (_aAbrir && _i == widget.indice && widget.imagemInicial != null)
            Opacity(opacity: .6, child: RawImage(image: widget.imagemInicial, fit: BoxFit.cover)),
          if (_aAbrir && !_aRetomar) const Center(child: CircularProgressIndicator()),
          // a TV vai mudar de modo (ou está a mudar): a imagem só aparece quando já não corta
          if (_tapadoAteModo && !_aAbrir && !_aRetomar && _erro == null)
            const ColoredBox(
              key: Key('tapar-modo-ecra'),
              color: Colors.black,
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_aviso != null)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: SuperficieVidro(
                  cor: const Color(0xD90B0F17),
                  raio: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Text(_aviso!, style: const TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ),
          // a meio do canal, à espera de dados (o arranque tem o indicador de cima)
          // e ao pedir o canal de novo quando o buffer acabou (o vídeo fica parado)
          AvisoBuffering(
              aberto: _erro == null && (!_aAbrir || _aRetomar),
              buffering: _buffering || _aRetomar,
              percentagem: _aRetomar ? null : _percentagemBuffer),
          if (_estatisticas)
            Positioned(
              top: 88, // por baixo do botão Voltar da barra
              left: 24,
              child: PainelEstatisticas(
                // o ExoPlayer: imagens perdidas e mostradas, fps, codec, resolução, débito e buffer
                ler: exo ? null : _lerMpv,
                lerMotor: exo ? _motor.estatisticas : null,
                geracao: _pedido,
                soInterface: exo,
                hzEcra: _hzEcra,
                extra: [
                  if (_android && !exo) (tr('Modo de descodificação'), _rotuloModoAtual),
                  if (mk != null) (tr('Saída · hwdec pedido'), '${mk.config.vo} · ${mk.config.hwdec}')
                  else (tr('Motor'), _motor.nome),
                  // com o ExoPlayer o modo túnel vem nas linhas do motor (se ficou mesmo ativo)
                  if (!exo) (tr('Desentrelaçamento'), _textoDesentrelacamento),
                  if (_android && (_linhasNoEcra.value ?? 0) > 0)
                    (tr('Linhas no ecrã · do vídeo'), '${_linhasNoEcra.value!.round()} · ${_tamanhoAgora?.height.round() ?? 0}'),
                  if (_hzPedidos != null) (tr('Taxa do ecrã pedida'), '${_hzPedidos!.toStringAsFixed(2)} Hz'),
                ],
              ),
            ),
          // o vídeo do ExoPlayer (por baixo da interface) guarda a última imagem do canal anterior
          if (exo && _erro != null) const ColoredBox(key: Key('tapar-video-erro'), color: Colors.black),
          if (_erro != null)
            CartaoErroCanal(
              texto: '${canal.nome}: $_erro',
              aoTentar: _tentarDeNovo,
              aoCompativel: _abrirCompativel,
              aoAnterior: _historico.anterior != null ? () => _agir(AcaoPlayer.alternarCanal) : null,
              aoVoltar: _sair,
            ),
        ]),
      ),
    );
  }
}
