import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'barra_seccoes.dart';
import 'tela_principal.dart';

/// As secções no telemóvel: uma cápsula a flutuar em baixo. O destaque branco (o mesmo da barra
/// lateral) desliza até à secção escolhida. O conteúdo passa por trás e desvanece até ao fundo do
/// ecrã; quem rola deixa em baixo a margem de `MediaQuery.paddingOf(context).bottom`.
class BarraTelemovel extends StatelessWidget {
  const BarraTelemovel({super.key, required this.seccoes, required this.atual, required this.aoEscolher});

  /// As secções à vista, pela ordem.
  final List<Seccao> seccoes;
  final Seccao atual;
  final ValueChanged<Seccao> aoEscolher;

  static const _altura = 64.0;
  static const _folga = 6.0;

  /// O ícone cheio da secção à vista (as outras usam o de [rotulosSeccoes]).
  static const _cheios = {
    Seccao.gestor: Icons.inventory_2_rounded,
    Seccao.definicoes: Icons.settings_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final sistema = MediaQuery.viewPaddingOf(context).bottom;
    final i = seccoes.indexOf(atual).clamp(0, seccoes.length - 1);
    final duracao = duracaoAnimada(context, Tokens.duracaoLenta);
    final n = seccoes.length;
    return Stack(children: [
      // o que passa por trás desvanece (sem tapar os toques ao lado da cápsula)
      const Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00040A19), Color(0xD9040A19), Tokens.fundo],
                stops: [0, .5, .8],
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(Tokens.e16, Tokens.e12, Tokens.e16, math.max(Tokens.e12, sistema + Tokens.e4)),
        child: DecoratedBox(
          key: const Key('capsula-seccoes'),
          decoration: BoxDecoration(
            color: Tokens.superficie2,
            borderRadius: BorderRadius.circular(_altura / 2),
            border: Border.all(color: Tokens.bordaCartao),
            boxShadow: Tokens.sombra2,
          ),
          child: SizedBox(
            height: _altura,
            child: Padding(
              padding: const EdgeInsets.all(_folga),
              child: Stack(children: [
                AnimatedAlign(
                  duration: duracao,
                  curve: Tokens.curva,
                  alignment: Alignment(n < 2 ? 0 : -1 + 2 * i / (n - 1), 0),
                  child: FractionallySizedBox(
                    key: const Key('destaque-seccao'),
                    widthFactor: 1 / n,
                    heightFactor: 1,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                    ),
                  ),
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (j, s) in seccoes.indexed)
                    Expanded(
                      child: _Item(
                        rotulo: tr(rotulosSeccoes[s]!.$1),
                        icone: j == i ? _cheios[s] ?? rotulosSeccoes[s]!.$2 : rotulosSeccoes[s]!.$2,
                        ativa: j == i,
                        aoEscolher: () => aoEscolher(s),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.rotulo, required this.icone, required this.ativa, required this.aoEscolher});
  final String rotulo;
  final IconData icone;
  final bool ativa;
  final VoidCallback aoEscolher;

  static const _raio = (BarraTelemovel._altura - 2 * BarraTelemovel._folga) / 2;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          selected: ativa,
          child: RealceFoco(
            raio: _raio,
            construir: (context, aoMudarFoco) => Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: aoEscolher,
                onFocusChange: aoMudarFoco,
                borderRadius: BorderRadius.circular(_raio),
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: ativa ? Tokens.fundo : Tokens.texto2),
                  duration: duracaoAnimada(context, Tokens.duracaoMedia),
                  builder: (_, cor, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Tokens.e4),
                    // com a letra do sistema grande, encolhe até caber
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icone, size: 23, color: cor),
                        const SizedBox(height: 2),
                        Text(rotulo,
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 12,
                                height: 1.25,
                                fontWeight: ativa ? FontWeight.w600 : FontWeight.w500,
                                color: cor)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
