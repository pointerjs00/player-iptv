import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';

import '../../dados/preferencias.dart';
import '../../janelas/ligacao_destaque.dart';
import '../../janelas/sinal_player.dart';
import '../../modelo/canal.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
import '../player/configuracao_mpv.dart';
import '../player/motor_mpv.dart';
import '../player/motor_reproducao.dart';
import '../player/mpv_fora_da_ui.dart';
import '../player/player_canais.dart' show erroFatalPlayer;
import '../poupanca_dados.dart';
import '../realce_foco.dart';
import 'imagens_destaque.dart';

/// O motor do destaque: sempre o mpv (o ExoPlayer desenha por baixo da interface inteira), sem som.
MotorReproducao criarMotorDestaque() => MotorMediaKit(ConfiguracaoMpv.destaque(PlataformaVideo.atual,
    modo: Preferencias.atual.modoAndroid, hardware: Preferencias.atual.hardware));

/// O canal do destaque a dar, sem som, depois de [espera] parado nele. Por baixo fica a última
/// imagem guardada (ou [semImagem]): é o que se vê enquanto não há vídeo, e quando não pode haver.
///
/// O vídeo larga-se (e a ligação ao servidor com ele) ao sair do ecrã, ao descer na página, com a
/// app escondida, com um player aberto ou uma verificação a correr, e ao fim de [maximo]. Não conta
/// para o último canal visto nem para as estatísticas. Se o servidor falhar, tenta-se mais algumas vezes
/// ([novasTentativas]) e não se diz nada.
///
/// Com a página a rolar (ou [emMovimento]) pára na imagem em que ia: na TV, desenhar o vídeo e a lista
/// a andar ao mesmo tempo fazia perder imagens às animações.
class VideoDestaque extends StatefulWidget {
  const VideoDestaque({super.key, required this.chave, required this.fonte, required this.semImagem,
      this.verificacoes = const [], this.criarMotor = criarMotorDestaque, this.imagens, this.redeLimitada,
      this.aparelhoFraco, this.emMovimento});

  /// O canal e a lista (o nome da imagem guardada).
  final String chave;

  /// O link do canal; null = não se pode abrir (sem canais guardados).
  final Future<FonteVideo?> Function() fonte;
  final Widget semImagem;

  /// As verificações da app: enquanto uma corre, o destaque não ocupa uma ligação.
  final List<ServicoVerificacao> verificacoes;

  /// O que está ao lado do vídeo está a andar (a lista de canais).
  final ValueListenable<bool>? emMovimento;

  final MotorReproducao Function() criarMotor;

  /// Para testes (por omissão, os da app).
  final Future<ImagensDestaque?> Function()? imagens;
  final Future<bool> Function()? redeLimitada, aparelhoFraco;

  static const espera = Duration(milliseconds: 1500);

  /// Sem imagem ao fim disto, desiste-se.
  static const prazoImagem = Duration(seconds: 15);

  /// Parado em Ver TV, o vídeo não gasta rede para sempre.
  static const maximo = Duration(minutes: 3);

  /// As esperas até pedir outra vez depois de uma falha; depois destas, desiste-se. As primeiras são
  /// curtas: há portais que respondem 404 aos primeiros pedidos de um canal e o dão ao 2.º ou 3.º,
  /// por mais que se espere entre eles (medido: conta o número de pedidos, não o tempo).
  static const novasTentativas = [
    Duration(milliseconds: 500),
    Duration(seconds: 1),
    Duration(seconds: 3),
    Duration(seconds: 8),
  ];

  @override
  State<VideoDestaque> createState() => _VideoDestaqueState();
}

class _VideoDestaqueState extends State<VideoDestaque> with WidgetsBindingObserver {
  final _prefs = Preferencias.atual;
  final _copia = GlobalKey();
  late final Listenable _sinais =
      Listenable.merge([_prefs, SinalPlayer.instancia, ?widget.emMovimento, ...widget.verificacoes]);
  ScrollPosition? _pagina;
  Timer? _espera, _prazo, _limite, _guardar;
  MotorReproducao? _motor;
  final _subs = <StreamSubscription<Object?>>[];

  /// Cada abertura leva um número: ao largar, a que ia a meio não abre nada.
  int _pedido = 0;
  bool _aAbrir = false;

  /// Já se vê o vídeo.
  bool _aDar = false;

  /// Parado na imagem em que ia, com o ecrã a andar.
  bool _suspenso = false;

  /// Este canal falhou ou já deu o tempo todo: não volta a tentar enquanto se estiver aqui.
  bool _acabou = false;

  /// As vezes que este canal já falhou desde que se está aqui.
  int _falhas = 0;
  bool _visivel = false;
  Uint8List? _png;
  ImagensDestaque? _imagens;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sinais.addListener(_avaliar);
    unawaited(_lerImagem());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visivel = TickerMode.valuesOf(context).enabled;
    // sair e voltar ao ecrã é uma vez nova
    if (visivel && !_visivel) {
      _acabou = false;
      _falhas = 0;
    }
    _visivel = visivel;
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _pagina) {
      _deixarPagina();
      _pagina = p
        ?..addListener(_avaliar)
        ..isScrollingNotifier.addListener(_avaliar);
    }
    _avaliar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _avaliar();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sinais.removeListener(_avaliar);
    _deixarPagina();
    _largar();
    super.dispose();
  }

  void _deixarPagina() => _pagina
    ?..removeListener(_avaliar)
    ..isScrollingNotifier.removeListener(_avaliar);

  bool get _aAndar => (widget.emMovimento?.value ?? false) || (_pagina?.isScrollingNotifier.value ?? false);

  bool get _podeDar {
    if (_acabou || !_visivel || !_prefs.videoNoDestaque || semAnimacoes(context)) return false;
    if (SinalPlayer.instancia.aberto || widget.verificacoes.any((v) => v.ocupado)) return false;
    final app = WidgetsBinding.instance.lifecycleState;
    if (app != null && app != AppLifecycleState.resumed && app != AppLifecycleState.inactive) return false;
    // desceu-se na página: metade da imagem já não se vê
    final p = _pagina;
    final caixa = context.findRenderObject();
    if (p == null || !p.hasPixels || caixa is! RenderBox || !caixa.hasSize) return true;
    return p.pixels < caixa.size.height * .5;
  }

  void _avaliar() {
    if (!mounted) return;
    if (!_podeDar) {
      _espera?.cancel();
      _espera = null;
      if (_aAbrir || _motor != null) _largar();
    } else if (_espera == null && !_aAbrir && _motor == null) {
      _abrirDepois(VideoDestaque.espera);
    } else {
      _suspender();
    }
  }

  void _abrirDepois(Duration d) => _espera = Timer(d, () {
        _espera = null;
        // só começa com tudo parado; se não, conta-se outra vez
        _aAndar ? _avaliar() : unawaited(_abrir());
      });

  /// Pára ou continua o vídeo conforme o ecrã anda.
  void _suspender() {
    final m = _motor;
    if (m == null || !_aDar || _suspenso == _aAndar) return;
    _suspenso = !_suspenso;
    unawaited(_suspenso ? m.pausar() : m.play());
  }

  Future<void> _abrir() async {
    final meu = ++_pedido;
    bool vale() => mounted && meu == _pedido;
    _aAbrir = true;
    LigacaoDestaque.instancia.ocupar(this, _largar);
    try {
      if (await (widget.aparelhoFraco ?? aparelhoFraco)()) return _desistir(meu);
      if (!vale()) return;
      if (await (widget.redeLimitada ?? redeLimitada)()) return _desistir(meu);
      if (!vale()) return;
      final f = await widget.fonte();
      if (f == null) return _desistir(meu);
      // o canal anterior (ou o player que se fechou) larga primeiro a ligação e o descodificador
      await VezDoAudio.instancia.esperar();
      if (!vale()) return;
      final m = _motor = widget.criarMotor();
      _subs
        ..add(m.erros.listen((e) {
          if (erroFatalPlayer(e.mensagem)) _falhou(meu);
        }))
        ..add(m.fim.listen((_) => _falhou(meu)))
        ..add(m.posicao.listen((p) {
          if (p > Duration.zero) _temImagem(meu);
        }));
      _prazo = Timer(VideoDestaque.prazoImagem, () => _desistir(meu));
      setState(() {}); // a textura tem de estar no ecrã para o mpv ter onde desenhar
      if (m is MotorMediaKit) await m.configurado;
      if (!vale()) return;
      await m.volume(0);
      if (!vale()) return;
      await m.abrir(f.url, f.headers);
    } catch (_) {
      _falhou(meu);
    } finally {
      if (meu == _pedido) _aAbrir = false;
    }
  }

  void _temImagem(int pedido) {
    if (!mounted || pedido != _pedido || _aDar) return;
    _prazo?.cancel();
    setState(() => _aDar = true);
    _suspender();
    _guardar = Timer(const Duration(seconds: 3), () => unawaited(_guardarImagem()));
    _limite = Timer(VideoDestaque.maximo, () async {
      await _guardarImagem();
      _desistir(pedido);
    });
  }

  /// Falhou ou o servidor cortou: larga a ligação e pede outra vez daqui a pouco; à última, desiste.
  void _falhou(int pedido) {
    if (!mounted || pedido != _pedido) return;
    if (_falhas >= VideoDestaque.novasTentativas.length) return _desistir(pedido);
    final d = VideoDestaque.novasTentativas[_falhas++];
    _largar();
    _abrirDepois(d);
  }

  void _desistir(int pedido) {
    if (!mounted || pedido != _pedido) return;
    _acabou = true;
    _largar();
  }

  /// Larga o vídeo e a ligação: o destaque fica na imagem.
  void _largar() {
    _pedido++;
    _aAbrir = false;
    for (final t in [_espera, _prazo, _limite, _guardar]) {
      t?.cancel();
    }
    _espera = null;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    final m = _motor;
    _motor = null;
    _aDar = _suspenso = false;
    LigacaoDestaque.instancia.deixar(this, m?.descartar());
    if (m == null) return;
    // pode vir a meio de uma construção (mudou o ecrã) ou do dispose
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) setState(() {});
      })
      ..ensureVisualUpdate();
  }

  Future<ImagensDestaque?> _guardadas() async => _imagens ??= await (widget.imagens ?? ImagensDestaque.doAparelho)();

  Future<void> _lerImagem() async {
    final png = await (await _guardadas())?.ler(widget.chave);
    if (mounted && png != null && _png == null) setState(() => _png = png);
  }

  /// A imagem que está a dar, para a próxima vez (nunca uma preta: um canal a abrir).
  Future<void> _guardarImagem() async {
    final b = _copia.currentContext?.findRenderObject();
    if (b is! RenderRepaintBoundary || !b.hasSize || b.size.width <= 0) return;
    ui.Image? img;
    try {
      img = await b.toImage(pixelRatio: math.min(1, 720 / b.size.width));
      final cores = await img.toByteData();
      if (cores == null || imagemPreta(cores)) return;
      final png = (await img.toByteData(format: ui.ImageByteFormat.png))?.buffer.asUint8List();
      if (png == null) return;
      if (mounted) setState(() => _png = png);
      await (await _guardadas())?.guardar(widget.chave, png);
    } catch (e) {
      debugPrint('destaque: a imagem não foi guardada ($e)');
    } finally {
      img?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _motor;
    final png = _png;
    return Stack(fit: StackFit.expand, children: [
      if (png == null)
        widget.semImagem
      else
        Image.memory(png,
            key: const Key('destaque-imagem'),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => widget.semImagem),
      if (m != null)
        AnimatedOpacity(
          opacity: _aDar ? 1 : 0,
          duration: duracaoAnimada(context, const Duration(milliseconds: 500)),
          child: IgnorePointer(
            child: RepaintBoundary(
              key: _copia,
              child: KeyedSubtree(
                key: const Key('destaque-video'),
                child: m is MotorMediaKit
                    ? m.videoMpv(ajuste: BoxFit.cover, prenderEcra: false)
                    : m.video(ajuste: BoxFit.cover),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Uma imagem (RGBA) quase toda preta?
bool imagemPreta(ByteData rgba) {
  final n = rgba.lengthInBytes ~/ 4;
  if (n == 0) return true;
  final passo = math.max(1, n ~/ 2000);
  var soma = 0, vistos = 0;
  for (var i = 0; i < n; i += passo, vistos++) {
    final o = i * 4;
    soma += rgba.getUint8(o) + rgba.getUint8(o + 1) + rgba.getUint8(o + 2);
  }
  return soma / (vistos * 3) < 10;
}
