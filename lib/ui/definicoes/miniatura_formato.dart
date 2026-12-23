import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../dados/preferencias.dart' show FormatoImagem;
import '../design/tokens.dart';

/// O que cada formato faz à imagem: uma cena em 4:3 (com barras gravadas, como nos canais antigos)
/// num ecrã 16:9.
class MiniaturaFormato extends StatelessWidget {
  const MiniaturaFormato(this.formato, {super.key});
  final FormatoImagem formato;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Tokens.raioPequeno),
          child: RepaintBoundary(child: CustomPaint(painter: _Cena(formato), child: const SizedBox.expand())),
        ),
      );
}

class _Cena extends CustomPainter {
  const _Cena(this.formato);
  final FormatoImagem formato;

  static const _ecra = Rect.fromLTWH(0, 0, 320, 180);
  static const _cena = Rect.fromLTWH(0, 0, 320, 240);

  /// Onde fica a imagem num ecrã de 320×180.
  Rect get _onde => switch (formato) {
        FormatoImagem.ajustar || FormatoImagem.r4x3 => const Rect.fromLTWH(40, 0, 240, 180),
        FormatoImagem.preencher => const Rect.fromLTWH(0, -30, 320, 240),
        FormatoImagem.esticar || FormatoImagem.r16x9 => _ecra,
        FormatoImagem.zoom => const Rect.fromLTWH(10, -22.5, 300, 225),
      };

  @override
  void paint(Canvas canvas, Size size) {
    final o = _onde;
    final preto = Paint()..color = const Color(0xFF000000);
    canvas
      ..scale(size.width / _ecra.width, size.height / _ecra.height)
      ..clipRect(_ecra)
      ..drawRect(_ecra, preto)
      ..translate(o.left, o.top)
      ..scale(o.width / _cena.width, o.height / _cena.height)
      ..clipRect(_cena)
      ..drawRect(
          _cena,
          Paint()
            ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .42, .75],
                colors: [Color(0xFF20183F), Color(0xFFA8465A), Color(0xFFF3A45C)]).createShader(_cena))
      ..drawCircle(const Offset(214, 112), 30, Paint()..color = const Color(0xFFFFE2A8));
    for (final (cor, y, a, fase) in const [
      (Color(0xFF7C3A5C), 126.0, 20.0, 0.0),
      (Color(0xFF4D2748), 152.0, 18.0, 9.0),
      (Color(0xFF28172F), 178.0, 14.0, 18.0),
    ]) {
      final p = Path()..moveTo(0, 240);
      for (var i = 0; i <= 40; i++) {
        final q = i / 40 * 6 + fase;
        p.lineTo(i * 8, y - a * (math.sin(q) * .6 + math.sin(q * 2.3) * .4));
      }
      canvas.drawPath(p..lineTo(320, 240), Paint()..color = cor);
    }
    canvas
      ..drawRect(const Rect.fromLTWH(0, 0, 320, 15), preto)
      ..drawRect(const Rect.fromLTWH(0, 225, 320, 15), preto);
  }

  @override
  bool shouldRepaint(_Cena antes) => antes.formato != formato;
}
