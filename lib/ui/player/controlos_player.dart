import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../definicoes/aprender.dart' show ModoUso;
import '../design/andar_suave.dart';
import '../../guia/programa.dart';
import '../conteudo/painel_canal.dart' show horaCurta, intervaloPrograma;
import '../design/componentes.dart';
import '../design/ecra.dart';
import '../design/movimento.dart';
import '../design/ponto_direto.dart';
import '../design/tokens.dart';
import 'ajuste_toque.dart';
import 'aplicar_preferencias.dart';
import 'barra_progresso.dart';
import 'controlo_volume.dart';
import 'maquina_controlos.dart';
import 'numero_canal.dart';
import 'licoes.dart';
import 'painel_definicoes.dart';
import 'progresso.dart';
import 'relogio_direto.dart';
import '../../idioma/idioma.dart';

/// "Casa › Desporto · em direto": o subtítulo do canal no topo ([EstadoControlos.subtitulo]).
String subtituloCanal({required String lista, required String grupo}) =>
    grupo.trim().isEmpty ? tr('{0} · em direto', [lista]) : tr('{0} › {1} · em direto', [lista, grupo.trim()]);

/// O que a barra mostra do canal a tocar.
class EstadoControlos {
  const EstadoControlos({this.numero, required this.canal, required this.subtitulo, this.aTocar = true,
      this.velocidade = 1.0, this.erro = false, this.podeAlternar = false, this.programa, this.seguinte});

  /// O número do canal (em grande, antes do nome); null = sem número.
  final int? numero;
  final String canal;

  /// "lista › grupo · em direto" ([subtituloCanal]).
  final String subtitulo;
  final bool aTocar;
  final double velocidade;

  /// Está à vista o cartão de erro do canal (OK tenta de novo).
  final bool erro;

  /// Há um canal visto antes deste (o botão "Canal visto antes" aparece).
  final bool podeAlternar;

  /// O programa a dar e o seguinte (do guia da lista); null = não se sabe.
  final Programa? programa;
  final Programa? seguinte;
}

/// A barra de controlos e o painel de definições por cima do vídeo (`child`), e as teclas do
/// comando conforme o que está à vista ([MaquinaControlos]):
/// - escondida: cima/Canal+ = canal seguinte, baixo/Canal− = anterior, esquerda/direita recuam/avançam 10 s, OK mostra a barra;
/// - barra: as setas andam pelos botões; esconde-se após 5 s sem atividade;
/// - painel: as setas andam pelo painel; não se esconde sozinho.
/// Voltar fecha o painel, depois a barra, depois sai. Teclas multimédia sempre.
/// Os algarismos escrevem um número de canal (no ecrã; salta com OK ou após [tempoNumero]);
/// "último canal" (ou Backspace) alterna com o canal visto antes.
class ControlosPlayer extends StatefulWidget {
  const ControlosPlayer({
    super.key,
    required this.estado,
    required this.atraso,
    required this.aoAgir,
    required this.aoMudarVelocidade,
    required this.definicoes,
    required this.child,
    this.comEcraInteiro = false,
    this.comSaltos = true,
    this.lerInfoStream,
    this.lerProgresso,
    this.aoProcurar,
    this.esconderApos = const Duration(seconds: 5),
    this.aoNumero,
    this.ajusteToque,
    this.volume,
    this.passoVolume = 5,
    this.aoOutrasFontes,
    this.canais,
    this.aoAlto,
    this.aoRodar,
    this.licoes = const [],
    this.modo = ModoUso.teclado,
  });

  /// As lições da primeira vez, por cima do vídeo (vazio: nenhuma), ditas como neste aparelho.
  final List<Licao> licoes;
  final ModoUso modo;

  /// A lista de canais por cima do vídeo (`fechar` depois de se escolher um); null = sem ela.
  final Widget Function(BuildContext context, VoidCallback fechar)? canais;

  /// Telemóvel ao alto: o vídeo numa caixa (a `topo` do cimo, com `altura`) e, por baixo, `baixo`.
  /// null: o vídeo ocupa o ecrã todo. A árvore é a mesma: rodar não reabre o canal.
  final ({double topo, double altura, Widget baixo})? aoAlto;

  /// Telemóvel: passa a deitado (true) ou ao alto (false); null = sem o botão.
  final ValueChanged<bool>? aoRodar;

  /// Modo «Jogo»: abre as outras fontes do mesmo canal (null = sem o botão).
  final VoidCallback? aoOutrasFontes;

  /// O volume na barra (o do player, 0–100, e o silêncio); null = sem ele.
  final ({double valor, bool silencio, ValueChanged<double> aoMudar, ValueChanged<bool> aoSilencio})? volume;

  /// Quanto muda o volume em cada ← → da barra (%); no telemóvel, um degrau do sistema.
  final double passoVolume;

  /// Telemóvel Android: os deslizes nas laterais mudam o volume (direita) e o brilho (esquerda).
  final AjusteToque? ajusteToque;

  /// O número de canal escrito com os algarismos (null = os algarismos não fazem nada).
  final ValueChanged<int>? aoNumero;

  final EstadoControlos estado;

  /// Quanto se está atrás do direto (lido a cada segundo com a barra à vista).
  final Duration Function() atraso;

  /// Faz uma ação do player (canal, recuar, play/pausa, sair…).
  final ValueChanged<AcaoPlayer> aoAgir;
  final ValueChanged<double> aoMudarVelocidade;

  /// Os itens do painel (pedidos de novo a cada construção: mostram os valores atuais).
  final List<ItemDefinicao> Function() definicoes;

  /// Lê do player as [propriedadesInfoStream] (resolução, imagens/s, débito): só com a barra
  /// à vista, a cada segundo (no player verdadeiro, fora da thread da UI).
  final Future<Map<String, String>> Function()? lerInfoStream;

  /// Lê a janela da barra de progresso ([janelaDe]): só com a barra à vista, [intervaloProgresso]
  /// (no player verdadeiro, fora da thread da UI e partilhada com as outras leituras). null = sem
  /// barra de progresso.
  final Future<JanelaProgresso?> Function()? lerProgresso;

  /// Seek da barra de progresso (arrastar, esquerda/direita com ela focada) para `alvo` (segundos
  /// do mpv, dentro da janela).
  final Future<void> Function(JanelaProgresso janela, double alvo)? aoProcurar;

  /// A barra de progresso lê o player assim (a informação do stream e o atraso a cada 2).
  static const intervaloProgresso = Duration(milliseconds: 500);

  /// Windows: botão de ecrã inteiro e duplo clique.
  final bool comEcraInteiro;

  /// Os botões "Recuar 10 s" e "Avançar 10 s" (o motor sabe saltar no que já recebeu).
  final bool comSaltos;
  final Duration esconderApos;
  final Widget child;

  @override
  State<ControlosPlayer> createState() => ControlosPlayerState();
}

class ControlosPlayerState extends State<ControlosPlayer> {
  final _licoes = GlobalKey<LicoesPlayerState>();
  void _fez(Licao l) => _licoes.currentState?.fez(l);

  /// A barra sai para o gesto da lição servir (com ela à vista, as setas andam nos botões).
  void _limparParaLicao() {
    if (_m.vista != VistaPlayer.controlos) return;
    _m.esconder();
    _executar(AcaoPlayer.esconderControlos);
  }

  final _m = MaquinaControlos();
  // fora da navegação com as setas: com o ecrã todo, era o "vizinho" de qualquer botão da barra
  final _raiz = FocusNode(debugLabel: 'player', skipTraversal: true);
  final _play = FocusNode(debugLabel: 'play/pausa');
  final _botaoDefinicoes = FocusNode(debugLabel: 'definições');
  final _botaoLista = FocusNode(debugLabel: 'lista de canais');
  final _botaoVoltar = FocusNode(debugLabel: 'voltar');
  final _botaoDireto = FocusNode(debugLabel: 'voltar ao direto');
  final _progresso = FocusNode(debugLabel: 'progresso');
  final _painel = FocusNode(debugLabel: 'painel', skipTraversal: true);
  Timer? _esconder;

  /// Quanto já se deslizou na vertical (negativo = para cima).
  double _deslizado = 0;

  /// Só com o vídeo à vista, o cursor do rato some passado [_cursorApos]; volta ao mexer.
  static const _cursorApos = Duration(seconds: 2);
  Timer? _esconderCursor;
  bool _semCursor = false;

  void _agendarCursor() {
    _esconderCursor?.cancel();
    _semCursor = false;
    if (_m.vista != VistaPlayer.escondida) return;
    _esconderCursor = Timer(_cursorApos, () {
      if (mounted) setState(() => _semCursor = true);
    });
  }

  @override
  void initState() {
    super.initState();
    _agendarCursor();
  }

  Timer? _relogio;
  Timer? _fimInfo;
  Timer? _fimNumero;
  bool _infoCanal = false;
  String? _infoStream;
  bool _aLerInfo = false;
  JanelaProgresso? _janela;
  Future<void>? _leituraProgresso;
  int _tique = 0;

  /// Muda a cada canal: uma leitura de um canal anterior que chegue depois é deitada fora.
  int _geracao = 0;

  static String _chaveCanal(EstadoControlos e) => '${e.numero}\u0000${e.canal}\u0000${e.subtitulo}';

  VistaPlayer get vista => _m.vista;

  @override
  void didUpdateWidget(ControlosPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // outro canal: a janela do anterior não vale (traços até à leitura seguinte), nem as leituras
    // dela que ainda estão a caminho
    if (_chaveCanal(oldWidget.estado) != _chaveCanal(widget.estado)) {
      _janela = null;
      _geracao++;
    }
    // o cartão de erro saiu com o foco num botão dele: o foco volta ao player (senão nenhuma
    // tecla chegava aqui)
    if (oldWidget.estado.erro && !widget.estado.erro) {
      _depoisDoFrame(() {
        final foco = FocusManager.instance.primaryFocus;
        if (_m.vista == VistaPlayer.escondida && (foco == null || foco is FocusScopeNode)) {
          _raiz.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _esconder?.cancel();
    _esconderCursor?.cancel();
    _relogio?.cancel();
    _fimInfo?.cancel();
    _fimNumero?.cancel();
    _raiz.dispose();
    _play.dispose();
    _botaoDefinicoes.dispose();
    _botaoLista.dispose();
    _botaoVoltar.dispose();
    _botaoDireto.dispose();
    _progresso.dispose();
    _painel.dispose();
    super.dispose();
  }

  /// Mostra o nome do canal uns segundos (ao mudar de canal com a barra escondida).
  void mostrarInfoCanal() {
    _fimInfo?.cancel();
    setState(() => _infoCanal = true);
    _fimInfo = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _infoCanal = false);
    });
  }

  /// Volta a contar os 5 s (só com a barra; o painel não se esconde sozinho).
  void _agendar() {
    _esconder?.cancel();
    if (_m.vista != VistaPlayer.controlos) return;
    _esconder = Timer(widget.esconderApos, () {
      if (!mounted || _m.vista != VistaPlayer.controlos) return;
      // um diálogo por cima («Outras fontes»): esconder pedia o foco para o player, tirava-o ao
      // diálogo e as setas passavam a mudar de canal por baixo dele; volta a contar
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
        _agendar();
        return;
      }
      _executar(_m.voltar());
    });
  }

  void _atualizarRelogio() {
    final ver = _m.vista != VistaPlayer.escondida;
    if (ver && _relogio == null) {
      _lerInfo();
      _lerProgresso();
      // uma só cadência para tudo o que a barra lê: a janela do progresso a cada tique, o atraso
      // e a informação do stream a cada segundo
      _tique = 0;
      _relogio = Timer.periodic(ControlosPlayer.intervaloProgresso, (_) {
        if (!mounted) return;
        _lerProgresso();
        if ((++_tique).isEven) {
          setState(() {});
          _lerInfo();
        }
      });
    } else if (!ver) {
      _relogio?.cancel();
      _relogio = null;
    }
  }

  Future<void> _lerInfo() async {
    final ler = widget.lerInfoStream;
    if (ler == null || _aLerInfo || _m.vista == VistaPlayer.escondida) return;
    _aLerInfo = true;
    try {
      final texto = textoInfoStream(await ler());
      if (mounted && texto != _infoStream) setState(() => _infoStream = texto);
    } catch (_) {
      // o player pode estar a fechar: fica o último valor
    } finally {
      _aLerInfo = false;
    }
  }

  /// Lê a janela do progresso (uma leitura de cada vez; `nova`: depois de um seek, espera pela
  /// que está a caminho e lê outra — a que estava a caminho pode ser de antes do seek).
  Future<void> _lerProgresso({bool nova = false}) async {
    final ler = widget.lerProgresso;
    if (ler == null || _m.vista == VistaPlayer.escondida) return;
    final emCurso = _leituraProgresso;
    if (emCurso != null) {
      if (!nova) return;
      await emCurso;
      return _lerProgresso();
    }
    final geracao = _geracao;
    final leitura = () async {
      try {
        final j = await ler();
        if (mounted && geracao == _geracao) setState(() => _janela = j);
      } catch (_) {
        // o player pode estar a fechar: fica a última janela
      }
    }();
    _leituraProgresso = leitura;
    try {
      await leitura;
    } finally {
      _leituraProgresso = null;
    }
  }

  Future<void> _procurar(JanelaProgresso j, double alvo) async {
    _agendar();
    await widget.aoProcurar?.call(j, alvo);
    if (mounted) await _lerProgresso(nova: true);
  }

  void _depoisDoFrame(VoidCallback f) => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) f();
      });

  /// Mostra a barra (OK, toque, rato) com o foco no play/pausa.
  void _mostrar() {
    _fez(Licao.comandos);
    if (_m.vista != VistaPlayer.escondida) {
      _agendar();
      return;
    }
    _m.mostrar();
    _depoisMudarVista();
    _depoisDoFrame(_play.requestFocus);
  }

  void _depoisMudarVista() {
    setState(_agendarCursor);
    _atualizarRelogio();
    _agendar();
  }

  void _abrirPainel() {
    _m.abrirPainel();
    _depoisMudarVista();
    // (o autofocus não vale aqui: o foco já estava num botão da barra)
    _depoisDoFrame(() {
      final primeiro = _painel.traversalDescendants.where((n) => n.canRequestFocus).firstOrNull;
      primeiro?.requestFocus();
    });
  }

  void _abrirLista() {
    if (widget.canais == null) return;
    _fez(Licao.lista);
    _m.abrirLista(); // o foco vai para o canal que está a dar (autofocus da lista)
    _depoisMudarVista();
  }

  /// Escolheu-se um canal na lista: fica só o vídeo.
  void _fecharLista() {
    _m.esconder();
    _executar(AcaoPlayer.esconderControlos);
  }

  void _executar(AcaoPlayer a) {
    switch (a) {
      case AcaoPlayer.alternarLista:
        _m.vista == VistaPlayer.canais ? _fecharLista() : _abrirLista();
      case AcaoPlayer.fecharLista:
        _depoisMudarVista();
        _depoisDoFrame(_botaoLista.requestFocus);
      case AcaoPlayer.passar:
        break;
      case AcaoPlayer.mostrarControlos:
        _m.vista = VistaPlayer.escondida;
        _mostrar();
      case AcaoPlayer.esconderControlos:
        _raiz.requestFocus(); // antes de a barra deixar de ser focável
        _depoisMudarVista();
        // com o cartão de erro à vista, o foco volta a um botão dele (na raiz, esquerda/direita
        // não chegavam ao "Voltar" e o OK era sempre "tentar de novo")
        if (widget.estado.erro) _depoisDoFrame(_focarCartaoErro);
      case AcaoPlayer.fecharPainel:
        _depoisMudarVista();
        _depoisDoFrame(_botaoDefinicoes.requestFocus);
      case AcaoPlayer.algarismo:
        _fimNumero?.cancel();
        _fimNumero = Timer(tempoNumero, () {
          if (mounted && _m.numero.isNotEmpty) _executar(AcaoPlayer.irParaNumero);
        });
        setState(() {});
      case AcaoPlayer.irParaNumero:
        _fimNumero?.cancel();
        final n = _m.tirarNumero();
        setState(() {});
        if (n != null) widget.aoNumero?.call(n);
      case AcaoPlayer.cancelarNumero:
        _fimNumero?.cancel();
        setState(() {});
      default:
        _agir(a);
    }
  }

  void _agir(AcaoPlayer a) {
    if (a == AcaoPlayer.canalSeguinte || a == AcaoPlayer.canalAnterior) _fez(Licao.canal);
    widget.aoAgir(a);
  }

  /// O primeiro botão do cartão de erro (com a barra escondida, os únicos focáveis por baixo da
  /// raiz são os do vídeo: a barra fica fora da navegação e o painel não está à vista).
  void _focarCartaoErro() {
    if (_m.vista != VistaPlayer.escondida || !widget.estado.erro) return;
    _raiz.traversalDescendants.where((n) => n.canRequestFocus).firstOrNull?.requestFocus();
  }

  /// Um botão da barra: faz a ação e adia o esconder.
  void _botao(AcaoPlayer a) {
    _agendar();
    widget.aoAgir(a);
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    // o Voltar do comando no Android chega como tecla E como "voltar" do sistema (mesmo com a
    // tecla tratada): fica só o do sistema (PopScope), senão cada Voltar contava duas vezes
    if (e.logicalKey == LogicalKeyboardKey.goBack) return KeyEventResult.ignored;
    _agendar();
    if (e is KeyRepeatEvent) {
      // tecla presa: com a barra/painel é a navegação; escondida não muda de canal em rajada
      return _m.vista == VistaPlayer.escondida ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    if (widget.aoNumero == null && algarismoDe(e.logicalKey) != null) return KeyEventResult.ignored;
    // a lição pede a seta para cima: também serve com a barra à vista
    if (e.logicalKey == LogicalKeyboardKey.arrowUp && _licoes.currentState?.atual == Licao.canal) _limparParaLicao();
    // o foco saiu da raiz com o vídeo sozinho: está num botão do cartão de erro
    final focoNoErro = widget.estado.erro && _m.vista == VistaPlayer.escondida && !_raiz.hasPrimaryFocus;
    final a = _m.tecla(e.logicalKey, erro: widget.estado.erro, focoNoErro: focoNoErro);
    if (a == AcaoPlayer.passar) return KeyEventResult.ignored;
    _executar(a);
    return KeyEventResult.handled;
  }

  void _tocou() {
    switch (_m.vista) {
      case VistaPlayer.escondida:
        _mostrar();
      case VistaPlayer.controlos || VistaPlayer.painel || VistaPlayer.canais:
        _executar(_m.voltar());
    }
  }

  void _velocidadeSeguinte() {
    final i = velocidades.indexOf(widget.estado.velocidade);
    _agendar();
    widget.aoMudarVelocidade(velocidades[(i + 1) % velocidades.length]);
  }

  @override
  Widget build(BuildContext context) {
    final vista = _m.vista;
    final verBarra = vista != VistaPlayer.escondida;
    final duracao = duracaoAnimada(context, Tokens.duracaoMedia);
    final alto = widget.aoAlto;
    // o vídeo e o que vai por cima dele: o ecrã todo ou, ao alto, a caixa
    Widget naCaixa(Widget filho) => Positioned(
        left: 0, right: 0, top: alto?.topo ?? 0, bottom: alto == null ? 0 : null, height: alto?.altura, child: filho);
    return PopScope(
      // o Voltar do sistema quando não chega como tecla (gesto/predictive back)
      canPop: vista == VistaPlayer.escondida && _m.numero.isEmpty,
      onPopInvokedWithResult: (saiu, _) {
        saiu ? _fez(Licao.sair) : _executar(_m.voltar());
      },
      child: Focus(
        focusNode: _raiz,
        autofocus: true,
        onKeyEvent: _tecla,
        child: MouseRegion(
          // no cartão de erro há botões para carregar: aí o cursor fica
          cursor: _semCursor && vista == VistaPlayer.escondida && !widget.estado.erro
              ? SystemMouseCursors.none
              : MouseCursor.defer,
          onHover: (_) => _mostrar(),
          child: Stack(fit: StackFit.expand, children: [
            // à volta do vídeo (e não por cima): os botões do cartão de erro continuam a receber
            // os toques (o toque mais de dentro ganha)
            naCaixa(GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _tocou,
              onDoubleTap: widget.comEcraInteiro ? () => widget.aoAgir(AcaoPlayer.ecraInteiro) : null,
              onLongPress: () => widget.aoAgir(AcaoPlayer.estatisticas),
              onVerticalDragStart: widget.ajusteToque == null
                  ? (_) => _deslizado = 0
                  : (d) {
                      _deslizado = 0;
                      final largura = context.size?.width ?? 0;
                      if (largura > 0) widget.ajusteToque!.comecar(d.localPosition.dx / largura);
                    },
              onVerticalDragUpdate: widget.ajusteToque == null
                  ? (d) => _deslizado += d.delta.dy
                  : (d) {
                      _deslizado += d.delta.dy;
                      final altura = alto?.altura ?? context.size?.height ?? 0;
                      if (altura > 0) widget.ajusteToque!.mover(-d.delta.dy / altura);
                    },
              onVerticalDragEnd: (d) {
                if (widget.ajusteToque?.terminar() ?? false) return _fez(Licao.volume);
                if (_licoes.currentState?.atual == Licao.canal) _limparParaLicao();
                if (_m.vista != VistaPlayer.escondida) return;
                // devagar, ou parado antes de largar, manda o caminho feito e não a velocidade
                final v = d.primaryVelocity ?? 0;
                _agir((v.abs() < 50 ? _deslizado : v) < 0 ? AcaoPlayer.canalSeguinte : AcaoPlayer.canalAnterior);
              },
              child: widget.child,
            )),
            // o nome do canal ao fazer zapping (sem foco: as setas continuam a mudar de canal)
            // (ao alto já está escrito por baixo do vídeo)
            IgnorePointer(
              child: AnimatedOpacity(
                key: const ValueKey('infoCanal'),
                opacity: _infoCanal && !verBarra && alto == null ? 1 : 0,
                duration: duracao,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(Tokens.e24),
                    child: SuperficieVidro(
                      cor: const Color(0xCC0B0F17),
                      raio: Tokens.raioBotao,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: _Titulo(estado: widget.estado, linhas: ecraTelemovel(context) ? 2 : 1),
                    ),
                  ),
                ),
              ),
            ),
            naCaixa(ExcludeFocus(
              excluding: vista != VistaPlayer.controlos,
              child: IgnorePointer(
                ignoring: !verBarra,
                child: AnimatedOpacity(
                  key: const ValueKey('barra'),
                  // com a lista aberta vê-se o vídeo ao lado
                  opacity: verBarra && vista != VistaPlayer.canais ? 1 : 0,
                  duration: duracao,
                  curve: Tokens.curva,
                  child: alto == null ? _camadaBarra(context) : _barraAoAlto(context),
                ),
              ),
            )),
            if (alto != null) ...[
              // por trás das horas do sistema
              Positioned(top: 0, left: 0, right: 0, height: alto.topo, child: const ColoredBox(color: Colors.black)),
              Positioned(
                  top: alto.topo + alto.altura, left: 0, right: 0, bottom: 0, child: ExcludeFocus(child: alto.baixo)),
            ],
            if (widget.ajusteToque != null) naCaixa(IndicadoresAjuste(ajuste: widget.ajusteToque!)),
            if (_m.numero.isNotEmpty) IgnorePointer(child: MostradorNumero(numero: _m.numero)),
            if (widget.licoes.isNotEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  minimum: EdgeInsets.fromLTRB(
                      14, 14, 14, alto != null ? 28 : MediaQuery.sizeOf(context).height < 480 ? 76 : 116),
                  child: LicoesPlayer(
                    key: _licoes,
                    licoes: widget.licoes,
                    modo: widget.modo,
                    aoMostrar: _limparParaLicao,
                    aVista: vista != VistaPlayer.painel && !widget.estado.erro,
                  ),
                ),
              ),
            AnimatedSwitcher(
              duration: duracao,
              child: vista == VistaPlayer.painel
                  ? Focus(
                      key: const ValueKey('painel'),
                      focusNode: _painel,
                      canRequestFocus: false,
                      child: PainelDefinicoes(itens: widget.definicoes()),
                    )
                  : const SizedBox.shrink(),
            ),
            AnimatedSwitcher(
              duration: duracao,
              switchInCurve: Tokens.curva,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (filho, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                      position: a.drive(Tween(begin: const Offset(-.04, 0), end: Offset.zero)), child: filho)),
              child: vista == VistaPlayer.canais && widget.canais != null
                  ? KeyedSubtree(key: const ValueKey('canais'), child: widget.canais!(context, _fecharLista))
                  : const SizedBox.shrink(),
            ),
          ]),
        ),
      ),
    );
  }

  /// Ao alto, na caixa pequena do vídeo: em cima Voltar, o canal visto antes, as definições e o ecrã
  /// inteiro; ao meio os canais e a pausa; em baixo o direto e a barra de progresso. O resto está por
  /// baixo do vídeo ou deitado.
  Widget _barraAoAlto(BuildContext context) {
    final e = widget.estado;
    final atraso = widget.atraso();
    final emDireto = atraso < RelogioDireto.limiar;
    Widget botao(IconData i, String dica, VoidCallback? f, {double tamanho = 26, FocusNode? foco}) => IconButton(
        focusNode: foco,
        icon: Icon(i, size: tamanho),
        tooltip: dica,
        color: Tokens.texto,
        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        onPressed: f);
    return Stack(children: [
        // só escurece: um toque fora dos botões é do vídeo (esconde os comandos)
        const Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Color(0x73000000)))),
        Align(
          alignment: Alignment.topCenter,
          child: Row(children: [
            botao(Icons.arrow_back, tr('Voltar'), () => _botao(AcaoPlayer.sair), foco: _botaoVoltar),
            const Spacer(),
            if (e.podeAlternar)
              botao(Icons.swap_horiz_rounded, tr('Canal visto antes'), () => _botao(AcaoPlayer.alternarCanal)),
            botao(Icons.settings_rounded, tr('Definições'), _abrirPainel, foco: _botaoDefinicoes),
            if (widget.aoRodar case final rodar?)
              botao(Icons.fullscreen_rounded, tr('Ecrã inteiro'), () {
                _agendar();
                rodar(true);
              }, tamanho: 30),
          ]),
        ),
        Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            botao(Icons.skip_previous_rounded, tr('Canal anterior'), () => _botao(AcaoPlayer.canalAnterior), tamanho: 32),
            const SizedBox(width: Tokens.e24),
            Tooltip(
              message: e.aTocar ? tr('Pausa') : tr('Reproduzir'),
              child: IconButton.filled(
                focusNode: _play,
                style: IconButton.styleFrom(minimumSize: const Size.square(60)),
                onPressed: () => _botao(AcaoPlayer.playPausa),
                icon: Icon(e.aTocar ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 34),
              ),
            ),
            const SizedBox(width: Tokens.e24),
            botao(Icons.skip_next_rounded, tr('Canal seguinte'), () => _botao(AcaoPlayer.canalSeguinte), tamanho: 32),
          ]),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Tokens.e12, 0, Tokens.e12, Tokens.e4),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                _IndicadorDireto(emDireto: emDireto, atraso: atraso),
                const Spacer(),
                if (!emDireto)
                  TextButton(
                    focusNode: _botaoDireto,
                    onPressed: () => _botao(AcaoPlayer.voltarAoDireto),
                    child: Text(tr('Voltar ao direto'), style: const TextStyle(color: Tokens.texto)),
                  ),
              ]),
              if (widget.lerProgresso != null)
                BarraProgresso(
                  key: ValueKey(_chaveCanal(e)),
                  janela: _janela,
                  focusNode: _progresso,
                  aoProcurar: _procurar,
                  aoCima: _botaoVoltar.requestFocus,
                  aoBaixo: _play.requestFocus,
                  aoPlayPausa: () => _botao(AcaoPlayer.playPausa),
                  aoAtividade: _agendar,
                  semJanela: (s) => _botao(s < 0 ? AcaoPlayer.recuar : AcaoPlayer.avancar),
                ),
            ]),
          ),
        ),
    ]);
  }

  Widget _camadaBarra(BuildContext context) {
    final tv = ecraTv(context);
    // telemóvel ao alto: a pílula vai para baixo do nome, ⚙ / velocidade / canal visto antes sobem
    // para a linha do ← e em baixo ficam só ⏮ ⏪ ⏯ ⏩ ⏭ (numa linha)
    final alto = ecraTelemovel(context);
    // deitado, a velocidade, os canais e ⚙ também sobem: em baixo partiam para uma segunda linha
    final emCima = alto || widget.aoRodar != null;
    final e = widget.estado;
    final atraso = widget.atraso();
    final emDireto = atraso < RelogioDireto.limiar;
    final icone = tv ? 32.0 : 26.0;
    final margem = alto ? Tokens.e16 : Tokens.e24;
    // ao toque, alvos de 48 (o tema é compacto)
    final estiloIcone = alto ? IconButton.styleFrom(minimumSize: const Size.square(48)) : null;
    Widget botao(IconData i, String dica, AcaoPlayer a, {FocusNode? foco, bool ligado = true}) => IconButton(
        focusNode: foco,
        icon: Icon(i, size: icone),
        tooltip: dica,
        color: Tokens.texto,
        style: estiloIcone,
        onPressed: ligado ? () => _botao(a) : null);
    // ao lado dos outros, está sempre lá (apagado enquanto não há canal anterior): os botões não
    // mudam de sítio debaixo do rato ao fazer zapping
    final alternar = e.podeAlternar || !alto
        ? botao(Icons.swap_horiz_rounded, tr('Canal visto antes'), AcaoPlayer.alternarCanal, ligado: e.podeAlternar)
        : null;
    final velocidade = Tooltip(
      message: tr('Velocidade'),
      child: TextButton(
        onPressed: _velocidadeSeguinte,
        // ao alto, na linha do ←: um alvo de toque de 48 como os outros
        style: alto ? TextButton.styleFrom(minimumSize: const Size(56, 48)) : null,
        child: Text(textoVelocidade(e.velocidade), style: TextStyle(fontSize: tv ? 18 : 15, color: Tokens.texto)),
      ),
    );
    final definicoes = IconButton(
      focusNode: _botaoDefinicoes,
      icon: Icon(Icons.settings_rounded, size: icone),
      tooltip: tr('Definições'),
      color: Tokens.texto,
      style: estiloIcone,
      onPressed: _abrirPainel,
    );
    final outras = widget.aoOutrasFontes == null
        ? null
        : IconButton(
            icon: Icon(Icons.alt_route_rounded, size: icone),
            tooltip: tr('Outras fontes'),
            color: Tokens.texto,
            style: estiloIcone,
            onPressed: widget.aoOutrasFontes,
          );
    final lista = widget.canais == null
        ? null
        : IconButton(
            key: const Key('player-lista'),
            focusNode: _botaoLista,
            icon: Icon(Icons.format_list_bulleted_rounded, size: icone),
            tooltip: tr('Canais'),
            color: Tokens.texto,
            style: estiloIcone,
            onPressed: _abrirLista,
          );
    // junto do «há quanto tempo», por cima dos botões: aparece e desaparece sem os deslocar
    final voltarAoDireto = emDireto
        ? null
        : Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, e) {
              if (e is KeyUpEvent) return KeyEventResult.ignored;
              switch (e.logicalKey) {
                case LogicalKeyboardKey.arrowUp:
                  _botaoVoltar.requestFocus();
                case LogicalKeyboardKey.arrowDown:
                  (widget.lerProgresso != null ? _progresso : _play).requestFocus();
                case LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowRight:
                  break; // não há nada aos lados
                default:
                  return KeyEventResult.ignored;
              }
              return KeyEventResult.handled;
            },
            child: Tooltip(
              message: tr('Voltar ao direto'),
              child: TextButton.icon(
                focusNode: _botaoDireto,
                onPressed: () {
                  _play.requestFocus(); // este botão vai desaparecer
                  _botao(AcaoPlayer.voltarAoDireto);
                },
                icon: const Icon(Icons.skip_next_rounded, color: Tokens.mau),
                label: Text(tr('Voltar ao direto'), style: TextStyle(fontSize: tv ? 18 : 15, color: Tokens.texto)),
              ),
            ),
          );
    void irParaCima() => (emDireto ? _botaoVoltar : _botaoDireto).requestFocus();
    final transporte = [
      botao(Icons.skip_previous_rounded, tr('Canal anterior'), AcaoPlayer.canalAnterior),
      if (widget.comSaltos) botao(Icons.replay_10_rounded, tr('Recuar 10 s'), AcaoPlayer.recuar),
      Tooltip(
        message: e.aTocar ? tr('Pausa') : tr('Reproduzir'),
        child: FilledButton(
          focusNode: _play,
          onPressed: () => _botao(AcaoPlayer.playPausa),
          child: Icon(e.aTocar ? Icons.pause_rounded : Icons.play_arrow_rounded, size: icone),
        ),
      ),
      if (widget.comSaltos) botao(Icons.forward_10_rounded, tr('Avançar 10 s'), AcaoPlayer.avancar),
      botao(Icons.skip_next_rounded, tr('Canal seguinte'), AcaoPlayer.canalSeguinte),
    ];
    final indicador = _IndicadorDireto(emDireto: emDireto, atraso: atraso);
    final v = widget.volume;
    final volume = v == null
        ? null
        : ControloVolume(
            key: const ValueKey('controloVolume'),
            volume: v.valor,
            silencio: v.silencio,
            aoMudar: v.aoMudar,
            aoSilencio: v.aoSilencio,
            passo: widget.passoVolume,
            aoAtividade: _agendar,
            largura: tv ? 140 : (alto ? 160 : 110),
            tamanhoIcone: icone,
            estiloIcone: estiloIcone,
          );
    final lados = longeDaCamara(context, const EdgeInsets.symmetric(horizontal: Tokens.e16));
    return Stack(children: [
      // em cima: Voltar (fechar a janela/sair) e ecrã inteiro (Windows)
      Positioned(
        top: Tokens.e16,
        left: lados.left,
        right: lados.right,
        // BAIXO nos botões de cima volta sempre ao play/pausa (a procura direcional escolhia o
        // botão da barra mais perto na horizontal, ou um botão do vídeo pelo meio)
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: (_, e) {
            if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowDown) return KeyEventResult.ignored;
            _play.requestFocus();
            return KeyEventResult.handled;
          },
          child: Row(children: [
            _Vidro(child: botao(Icons.arrow_back, tr('Voltar'), AcaoPlayer.sair, foco: _botaoVoltar)),
            const Spacer(),
            if (emCima) ...[
              if (alto && alternar != null) ...[_Vidro(child: alternar), const SizedBox(width: Tokens.e8)],
              _Vidro(circulo: false, child: velocidade),
              const SizedBox(width: Tokens.e8),
              if (outras != null) ...[_Vidro(child: outras), const SizedBox(width: Tokens.e8)],
              if (lista != null) ...[_Vidro(child: lista), const SizedBox(width: Tokens.e8)],
              _Vidro(child: definicoes),
            ],
            if (widget.aoRodar case final rodar?) ...[
              const SizedBox(width: Tokens.e8),
              _Vidro(
                child: IconButton(
                  icon: Icon(Icons.fullscreen_exit_rounded, size: icone),
                  tooltip: tr('Ao alto, com os canais por baixo'),
                  color: Tokens.texto,
                  style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                  onPressed: () => rodar(false),
                ),
              ),
            ],
            if (widget.comEcraInteiro)
              _Vidro(child: botao(Icons.fullscreen, tr('Ecrã inteiro (F11)'), AcaoPlayer.ecraInteiro)),
          ]),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Stack(children: [
          // escurece só o fundo do ecrã (o texto lê-se sobre imagens claras) — sem desfoque; os toques
          // à volta do cartão são do vídeo (escondem os comandos)
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xB3000000), Color(0x00000000)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: longeDaCamara(
                context, EdgeInsets.fromLTRB(margem, Tokens.e32 * 2, margem, tv ? Tokens.e32 : Tokens.e16)),
            child: SuperficieVidro(
              cor: const Color(0xCC0B0F17),
              elevacao: 2,
              padding: EdgeInsets.fromLTRB(margem, Tokens.e16, margem, Tokens.e12),
              child: FocusTraversalGroup(
                policy: PoliticaSuave(),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _Titulo(estado: e, linhas: alto ? 2 : 1),
                        if (alto)
                          Padding(
                            padding: const EdgeInsets.only(top: Tokens.e8),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: Tokens.e8,
                              children: [indicador, ?voltarAoDireto],
                            ),
                          ),
                        if (widget.lerInfoStream != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_infoStream ?? '— · — · —',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: tv ? 16 : 13,
                                    color: Tokens.texto2,
                                    fontFeatures: const [FontFeature.tabularFigures()])),
                          ),
                        if (e.programa != null || e.seguinte != null)
                          Padding(
                            padding: const EdgeInsets.only(top: Tokens.e8),
                            child: _Programacao(atual: e.programa, seguinte: e.seguinte),
                          ),
                      ]),
                    ),
                    if (!alto) ...[
                      const SizedBox(width: Tokens.e16),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        indicador,
                        if (voltarAoDireto != null) ...[const SizedBox(height: Tokens.e4), voltarAoDireto],
                      ]),
                    ],
                  ]),
                  // sempre lá (mesmo sem nada lido): a barra não muda de altura
                  if (widget.lerProgresso != null) ...[
                    const SizedBox(height: Tokens.e8),
                    BarraProgresso(
                      // outro canal: estado novo (um alvo do canal anterior não fica nem é reenviado)
                      key: ValueKey(_chaveCanal(e)),
                      janela: _janela,
                      focusNode: _progresso,
                      aoProcurar: _procurar,
                      // CIMA vai ao "Voltar ao direto" (se houver) ou ao "Voltar" de cima e BAIXO ao play/pausa (a procura direcional
                      // podia escolher outro botão, ou nenhum)
                      aoCima: irParaCima,
                      aoBaixo: _play.requestFocus,
                      aoPlayPausa: () => _botao(AcaoPlayer.playPausa),
                      aoAtividade: _agendar,
                      semJanela: (s) => _botao(s < 0 ? AcaoPlayer.recuar : AcaoPlayer.avancar),
                    ),
                  ],
                  const SizedBox(height: Tokens.e12),
                  if (alto) ...[
                    // ⏮ ⏪ ⏯ ⏩ ⏭ numa linha (encolhe só se não couber de todo)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < transporte.length; i++) ...[
                          if (i > 0) const SizedBox(width: Tokens.e4),
                          transporte[i],
                        ],
                      ]),
                    ),
                    if (volume != null) ...[const SizedBox(height: Tokens.e4), volume],
                  ] else
                    // sem a barra de progresso, CIMA nos botões vai ao «Voltar ao direto» (se houver)
                    Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      includeSemantics: false,
                      onKeyEvent: (_, e) {
                        if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
                        if (emDireto || widget.lerProgresso != null) return KeyEventResult.ignored;
                        _botaoDireto.requestFocus();
                        return KeyEventResult.handled;
                      },
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Tokens.e8,
                        runSpacing: Tokens.e8,
                        children: [
                          ...transporte,
                          ?alternar,
                          const SizedBox(width: Tokens.e16),
                          ?volume,
                          if (!emCima) ...[velocidade, ?outras, ?lista, definicoes],
                        ],
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.estado, this.linhas = 1});
  final EstadoControlos estado;

  /// Até quantas linhas vai o nome do canal (2 no telemóvel ao alto).
  final int linhas;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final numero = estado.numero;
    final nomeESubtitulo = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(estado.canal,
          maxLines: linhas,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: tv ? 26 : 20, fontWeight: FontWeight.w700, color: Tokens.texto)),
      Text(estado.subtitulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: tv ? 16 : 13, color: Tokens.texto2)),
    ]);
    if (numero == null) return nomeESubtitulo;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      // o número do canal em azul elétrico, com brilho (o redesenho)
      Text('$numero',
          style: TextStyle(
              fontFamily: Tokens.letraTitulos,
              fontSize: tv ? 44 : 34,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.5,
              color: Tokens.acento,
              shadows: [Shadow(color: Tokens.acento.withValues(alpha: .6), blurRadius: 24)],
              fontFeatures: const [FontFeature.tabularFigures()])),
      const SizedBox(width: Tokens.e16),
      Flexible(child: nomeESubtitulo),
    ]);
  }
}

/// O programa a dar (com o progresso) e o seguinte, por baixo do nome do canal.
class _Programacao extends StatelessWidget {
  const _Programacao({required this.atual, required this.seguinte});
  final Programa? atual;
  final Programa? seguinte;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final agora = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final horas = TextStyle(fontSize: tv ? 15 : 12.5, color: Tokens.texto2, fontFeatures: const [FontFeature.tabularFigures()]);
    Widget rotulo(String texto, Color cor) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(Tokens.raioPilula),
          ),
          child: Text(texto,
              style: TextStyle(fontSize: tv ? 13.5 : 12, fontWeight: FontWeight.w600, color: cor)),
        );
    final atual = this.atual, seguinte = this.seguinte;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (atual != null) ...[
        Row(children: [
          rotulo(tr('Agora'), Tokens.anelFoco),
          const SizedBox(width: Tokens.e8),
          Flexible(
            child: Text(atual.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: tv ? 18 : 15, fontWeight: FontWeight.w500, color: Tokens.texto)),
          ),
          const SizedBox(width: Tokens.e8),
          Text(intervaloPrograma(atual), style: horas),
        ]),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Tokens.raioPilula),
            child: LinearProgressIndicator(
              value: atual.progresso(agora),
              minHeight: 3,
              backgroundColor: Tokens.vidroForte,
              color: Tokens.acento,
            ),
          ),
        ),
      ],
      if (seguinte != null) ...[
        if (atual != null) const SizedBox(height: 6),
        Row(children: [
          rotulo(tr('A seguir'), Tokens.texto2),
          const SizedBox(width: Tokens.e8),
          Text(horaCurta(seguinte.inicio), style: horas),
          const SizedBox(width: Tokens.e8),
          Flexible(
            child: Text(seguinte.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: tv ? 16 : 13.5, color: Tokens.texto2)),
          ),
        ]),
      ],
    ]);
  }
}

/// "● Em direto" ou o atraso ("−0:20").
class _IndicadorDireto extends StatelessWidget {
  const _IndicadorDireto({required this.emDireto, required this.atraso});
  final bool emDireto;
  final Duration atraso;

  @override
  Widget build(BuildContext context) {
    if (emDireto) return SeloDireto(tr('Em direto'), tamanho: ecraTv(context) ? 16 : 14);
    const cor = Tokens.neutro;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(Tokens.raioPilula),
        border: Border.all(color: cor.withValues(alpha: .5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.history_rounded, size: 16, color: cor),
          const SizedBox(width: 6),
          Text(textoAtraso(atraso),
              style: const TextStyle(
                  color: Tokens.texto, fontWeight: FontWeight.w500, fontFeatures: [FontFeature.tabularFigures()])),
        ]),
      ),
    );
  }
}

/// Um botão redondo num círculo de vidro escuro (lê-se por cima de qualquer imagem).
class _Vidro extends StatelessWidget {
  const _Vidro({required this.child, this.circulo = true});
  final Widget child;

  /// false: uma pílula (para um botão com texto, como a velocidade).
  final bool circulo;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xB30B0F17),
          shape: circulo ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circulo ? null : BorderRadius.circular(Tokens.raioPilula),
          border: Border.all(color: Tokens.bordaVidro),
        ),
        child: child,
      );
}

/// O que a barra lê do mpv para [textoInfoStream].
const propriedadesInfoStream = ['width', 'height', 'container-fps', 'estimated-vf-fps', 'video-bitrate'];

String _decimal(double v, int casas) {
  var t = v.toStringAsFixed(casas);
  if (t.contains('.')) t = t.replaceFirst(RegExp(r'\.?0+$'), '');
  return t.replaceAll('.', ',');
}

/// "1280×720 · 50 fps · 3,1 Mb/s" (vírgula decimal; "—" no que não se sabe).
String textoInfoStream(Map<String, String> m) {
  double? n(String k) {
    final v = double.tryParse(m[k]?.trim() ?? '');
    return v != null && v > 0 ? v : null;
  }

  final w = n('width'), h = n('height');
  final fps = n('container-fps') ?? n('estimated-vf-fps');
  final br = n('video-bitrate');
  return [
    w != null && h != null ? '${w.round()}×${h.round()}' : '—',
    fps != null ? '${_decimal(fps, 2)} fps' : '—',
    br != null ? '${_decimal(br / 1e6, 1)} Mb/s' : '—',
  ].join(' · ');
}
