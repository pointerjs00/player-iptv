import 'package:material_ui/material_ui.dart';

import 'movimento.dart';
import 'tokens.dart';

/// A estrela de favorito: ao marcar, salta e assenta. [de]: de quem é (um canal, um site): se a mesma
/// linha passa a ser de outro, não salta.
class Estrela extends StatefulWidget {
  const Estrela({super.key, required this.marcada, required this.de, this.tamanho = 24, this.apagada = Tokens.texto2,
      this.rotulo});
  final bool marcada;
  final Object de;
  final double tamanho;

  /// A cor sem estar marcada.
  final Color apagada;
  final String? rotulo;

  @override
  State<Estrela> createState() => _EstrelaState();
}

class _EstrelaState extends State<Estrela> with SingleTickerProviderStateMixin {
  static final _salto = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: .6, end: 1.35).chain(CurveTween(curve: Curves.easeOut)), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 55),
  ]);
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoLenta, value: 1);
  late final _escala = _c.drive(_salto);

  @override
  void didUpdateWidget(Estrela antiga) {
    super.didUpdateWidget(antiga);
    if (antiga.de != widget.de || !widget.marcada) {
      _c.value = 1;
    } else if (!antiga.marcada && !semAnimacoes(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: _escala,
        child: Icon(widget.marcada ? Icons.star_rounded : Icons.star_outline_rounded,
            size: widget.tamanho,
            color: widget.marcada ? Tokens.aviso : widget.apagada,
            semanticLabel: widget.rotulo),
      );
}
