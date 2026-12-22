import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'movimento.dart';
import 'tokens.dart';

/// Abana [child] uma vez, de um lado para o outro, quando [motivo] passa a ser outro que não null (o
/// erro de um campo).
class Abanar extends StatefulWidget {
  const Abanar({super.key, required this.motivo, required this.child});
  final String? motivo;
  final Widget child;

  @override
  State<Abanar> createState() => _AbanarState();
}

class _AbanarState extends State<Abanar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoLenta, value: 1);

  @override
  void didUpdateWidget(Abanar antigo) {
    super.didUpdateWidget(antigo);
    if (widget.motivo != null && widget.motivo != antigo.motivo && !semAnimacoes(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        // três idas e voltas, cada vez mais curtas
        builder: (_, f) => Transform.translate(
            offset: Offset(_c.value == 1 ? 0 : 7 * (1 - _c.value) * math.sin(_c.value * math.pi * 6), 0), child: f),
        child: widget.child,
      );
}
