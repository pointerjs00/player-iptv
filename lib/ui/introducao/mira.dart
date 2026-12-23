import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../modelo/canal.dart';
import '../conteudo/painel_canal.dart' show LogoCanal;
import '../design/design.dart';

/// Quantas barras tem a mira.
const barrasMira = 7;

/// A mira técnica da introdução: sete barras apagadas que ganham cor à medida que a lista responde
/// e, com imagem, se abrem para o canal. Só pinta retângulos: nada muda de tamanho no ecrã.
class Mira extends StatefulWidget {
  const Mira({super.key, required this.acesas, required this.aberta, this.aProcurar = false, this.canal, this.imagem});

  /// Quantas barras têm cor (0 a [barrasMira]).
  final int acesas;
  final bool aberta;

  /// A luz que passa nas barras anda mais depressa.
  final bool aProcurar;

  /// O que está por trás das barras.
  final Canal? canal;
  final Uint8List? imagem;

  @override
  State<Mira> createState() => _MiraState();
}

class _MiraState extends State<Mira> with TickerProviderStateMixin {
  late final _acende = AnimationController.unbounded(vsync: this, value: widget.acesas.toDouble());
  late final _abre =
      AnimationController(vsync: this, duration: _duracao, value: widget.aberta ? 1 : 0);
  late final _luz = AnimationController(vsync: this);

  static const _barra = Duration(milliseconds: 520), _atraso = 45;
  static final _duracao = _barra + const Duration(milliseconds: _atraso * (barrasMira - 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ritmo();
  }

  /// A luz só passa enquanto as barras estão à frente.
  void _ritmo() {
    if (semAnimacoes(context) || widget.aberta) return _luz.stop();
    _luz.repeat(period: Duration(milliseconds: widget.aProcurar ? 1500 : 4200));
  }

  @override
  void didUpdateWidget(Mira antiga) {
    super.didUpdateWidget(antiga);
    final parado = semAnimacoes(context);
    if (antiga.acesas != widget.acesas) {
      final alvo = widget.acesas.toDouble();
      if (parado) {
        _acende.value = alvo;
      } else {
        _acende.animateTo(alvo,
            duration: Duration(milliseconds: 260 + 90 * (alvo - _acende.value).abs().round()), curve: Curves.easeOut);
      }
    }
    if (antiga.aberta != widget.aberta) {
      if (!widget.aberta || parado) {
        _abre.value = widget.aberta ? 1 : 0;
      } else {
        _abre.forward(from: 0);
      }
    }
    if (antiga.aberta != widget.aberta || antiga.aProcurar != widget.aProcurar) _ritmo();
  }

  @override
  void dispose() {
    _acende.dispose();
    _abre.dispose();
    _luz.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Stack(fit: StackFit.expand, children: [
          if (widget.canal case final c?) _Canal(c, widget.imagem),
          RepaintBoundary(child: CustomPaint(painter: _Barras(_acende, _abre, _luz))),
        ]),
      );
}

/// O canal por trás das barras: a imagem que a verificação viu ou, sem ela, o logótipo.
class _Canal extends StatelessWidget {
  const _Canal(this.canal, this.imagem);
  final Canal canal;
  final Uint8List? imagem;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B3D86), Color(0xFF0B1B42)])),
        child: Stack(fit: StackFit.expand, children: [
          Align(alignment: const Alignment(.35, 0), child: LogoCanal(canal.logo, canal.nome, tamanho: 132)),
          if (imagem case final i?)
            Image.memory(i,
                key: const Key('imagem-introducao'),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                frameBuilder: (context, img, frame, ja) => ja
                    ? img
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: duracaoAnimada(context, const Duration(milliseconds: 350)),
                        child: img)),
        ]),
      );
}

class _Barras extends CustomPainter {
  _Barras(this.acende, this.abre, this.luz) : super(repaint: Listenable.merge([acende, abre, luz]));
  final AnimationController acende, abre, luz;

  static const _cores = [
    (Color(0xFF0C1D45), Color(0xFFDFE8F5)),
    (Color(0xFF0E224F), Color(0xFFE3C04C)),
    (Color(0xFF112759), Color(0xFF38B7C9)),
    (Color(0xFF132C64), Color(0xFF3CAE6B)),
    (Color(0xFF112759), Color(0xFFB254B8)),
    (Color(0xFF0E224F), Color(0xFFD9493F)),
    (Color(0xFF0C1D45), Color(0xFF2F6FE8)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (abre.value >= 1) return;
    final ms = _MiraState._duracao.inMilliseconds * abre.value;
    final largura = size.width / barrasMira;
    final tinta = Paint();
    for (var i = 0; i < barrasMira; i++) {
      final t = ((ms - i * _MiraState._atraso) / _MiraState._barra.inMilliseconds).clamp(0.0, 1.0);
      final alto = size.height * (1 - Tokens.curva.transform(t));
      if (alto <= 0) continue;
      // a sobrepor 1 px: sem riscas entre barras
      final r = Rect.fromLTWH(i * largura, i.isEven ? 0 : size.height - alto, largura + 1, alto);
      final (base, cor) = _cores[i];
      canvas.drawRect(r, tinta..color = Color.lerp(base, cor, (acende.value - i).clamp(0.0, 1.0))!);
      if (luz.isAnimating && acende.value <= i) {
        final fase = (luz.value - i * .07) % 1;
        final brilho = fase < .5 ? math.sin(fase * 2 * math.pi) * .1 : 0.0;
        if (brilho > 0) canvas.drawRect(r, tinta..color = Tokens.anelFoco.withValues(alpha: brilho));
      }
    }
  }

  @override
  bool shouldRepaint(_Barras a) => false;
}
