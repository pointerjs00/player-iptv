import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ecra.dart';

/// Esbate a ponta de uma fila que desliza para os lados, só do lado onde há mais para ver. Na TV
/// não: o comando encosta o item em foco à ponta e ele ficava meio apagado.
class FilaEsbatida extends StatefulWidget {
  const FilaEsbatida({super.key, required this.child});

  final Widget child;

  /// A largura da parte esbatida.
  static const largura = 44.0;

  @override
  State<FilaEsbatida> createState() => FilaEsbatidaState();
}

class FilaEsbatidaState extends State<FilaEsbatida> {
  /// Quanto há por ver de cada lado, de 0 (nada) a 1 ([FilaEsbatida.largura] ou mais).
  double antes = 0, depois = 0;

  bool _medir(ScrollMetrics m) {
    if (m.axis != Axis.horizontal || !m.hasContentDimensions) return false;
    double parte(double v) => (v / FilaEsbatida.largura).clamp(0.0, 1.0);
    final a = parte(m.extentBefore), d = parte(m.extentAfter);
    if ((a - antes).abs() < .01 && (d - depois).abs() < .01) return false;
    void mudar() => setState(() {
          antes = a;
          depois = d;
        });
    // as medidas também chegam a meio do layout
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) mudar();
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (ecraTv(context)) return widget.child;
    final fila = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _medir(n.metrics),
      child: NotificationListener<ScrollNotification>(onNotification: (n) => _medir(n.metrics), child: widget.child),
    );
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) {
        final p = r.width <= 0 ? 0.0 : math.min(.5, FilaEsbatida.largura / r.width);
        Color c(double falta) => Colors.black.withValues(alpha: 1 - falta);
        return LinearGradient(
          colors: [c(antes), Colors.black, Colors.black, c(depois)],
          stops: [0, p, 1 - p, 1],
        ).createShader(r);
      },
      child: fila,
    );
  }
}
