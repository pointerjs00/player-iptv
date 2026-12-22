import 'package:material_ui/material_ui.dart';

import 'ecra.dart';
import 'movimento.dart';
import 'tokens.dart';

/// O ponto vermelho do direto: ao aparecer pulsa três vezes (uma onda que cresce e se apaga) e
/// depois fica aceso. Parado com «reduzir movimento».
class PontoDireto extends StatefulWidget {
  const PontoDireto({super.key, this.tamanho = 8, this.cor = Tokens.direto});
  final double tamanho;
  final Color cor;

  @override
  State<PontoDireto> createState() => _PontoDiretoState();
}

class _PontoDiretoState extends State<PontoDireto> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (semAnimacoes(context)) {
      _c.stop();
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.repeat(count: 3);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final t = Curves.easeOut.transform(_c.value);
          return Container(
            key: const Key('ponto-direto'),
            width: widget.tamanho,
            height: widget.tamanho,
            decoration: BoxDecoration(
              color: widget.cor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: widget.cor.withValues(alpha: .75 * (1 - t)), spreadRadius: widget.tamanho * t),
              ],
            ),
          );
        },
      );
}

/// O selo do direto, o mesmo em toda a app: vermelho cheio, com o ponto e o texto a branco
/// («Em direto», «Ao vivo», «67'»). O vermelho cheio é só dele.
class SeloDireto extends StatelessWidget {
  const SeloDireto(this.texto, {super.key, this.tamanho, this.lido});
  final String texto;
  final double? tamanho;

  /// O que os leitores de ecrã dizem, quando não é o [texto].
  final String? lido;

  @override
  Widget build(BuildContext context) {
    final t = tamanho ?? (ecraTv(context) ? 14.0 : 12.5);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: t * .65, vertical: t * .22),
      decoration: BoxDecoration(color: Tokens.direto, borderRadius: BorderRadius.circular(Tokens.raioPequeno)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PontoDireto(tamanho: t * .5, cor: Colors.white),
        SizedBox(width: t * .45),
        Flexible(
          child: Text(texto,
              semanticsLabel: lido,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: t,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ),
      ]),
    );
  }
}
