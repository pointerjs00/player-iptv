import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'movimento.dart';
import 'tokens.dart';

/// O que aparece no lugar de um botão em que se carregou: a forma do botão estica e desliza até à de
/// [child], que se descobre no fim. [origem]: onde estava o botão, em coordenadas do ecrã (null =
/// aparece logo).
class NasceDe extends StatefulWidget {
  const NasceDe({super.key, required this.origem, required this.child});
  final Rect? origem;
  final Widget child;

  @override
  State<NasceDe> createState() => _NasceDeState();
}

class _NasceDeState extends State<NasceDe> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);
  late final _aparecer = _c.drive(CurveTween(curve: const Interval(.6, 1)));
  bool _comecou = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_comecou) return;
    _comecou = true;
    if (widget.origem != null && !semAnimacoes(context)) _c.forward(from: 0);
  }

  @override
  void didUpdateWidget(NasceDe antigo) {
    super.didUpdateWidget(antigo);
    if (widget.origem != null && widget.origem != antigo.origem && !semAnimacoes(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: widget.origem == null ? null : _Forma(widget.origem!, _c, context),
        child: FadeTransition(opacity: _aparecer, child: widget.child),
      );
}

class _Forma extends CustomPainter {
  _Forma(this.origem, this.c, this.contexto) : super(repaint: c);
  final Rect origem;
  final Animation<double> c;
  final BuildContext contexto;

  @override
  void paint(Canvas canvas, Size size) {
    if (c.value >= 1) return;
    final caixa = contexto.findRenderObject()! as RenderBox;
    final de = Rect.fromPoints(caixa.globalToLocal(origem.topLeft), caixa.globalToLocal(origem.bottomRight));
    final t = Tokens.curva.transform(const Interval(0, .8).transform(c.value));
    final r = Rect.lerp(de, Offset.zero & size, t)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(lerpDouble(Tokens.raioBotao, size.height / 2, t)!)),
      Paint()..color = Tokens.acento.withValues(alpha: 1 - const Interval(.6, 1).transform(c.value)),
    );
  }

  @override
  bool shouldRepaint(_Forma a) => a.origem != origem;
}
