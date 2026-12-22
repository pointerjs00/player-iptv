import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// Quanto encolhe o que se está a premir, e em quanto tempo.
const escalaPremido = .97;
const duracaoPremir = Duration(milliseconds: 150);

/// Encolhe um pouco [child] enquanto está premido (o dedo, o rato ou o OK em baixo).
class Premir extends StatelessWidget {
  const Premir({super.key, required this.premido, required this.child, this.escala = escalaPremido});

  final bool premido;
  final double escala;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: premido && !semAnimacoes(context) ? escala : 1,
        duration: duracaoAnimada(context, duracaoPremir),
        curve: Curves.easeOut,
        child: child,
      );
}
