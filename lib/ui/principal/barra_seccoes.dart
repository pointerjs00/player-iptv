import 'package:material_ui/material_ui.dart';

import '../../marca.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'tela_principal.dart';
import '../../idioma/idioma.dart';

/// O nome e o ícone de cada secção (a barra lateral e a do telemóvel).
const rotulosSeccoes = {
  Seccao.verTv: ('Ver TV', Icons.live_tv_rounded),
  Seccao.jogos: ('Jogos', Icons.sports_soccer_rounded),
  Seccao.gestor: ('Gestor', Icons.inventory_2_outlined),
  Seccao.definicoes: ('Definições', Icons.settings_outlined),
};

/// A barra lateral das secções (ecrãs largos e TV): estreita, com o logótipo em cima e, por
/// secção, o ícone com um rótulo curto por baixo; a secção à vista fica num cartão branco. As
/// setas dentro da barra e a passagem para o conteúdo tratam-se em [TelaPrincipal].
class BarraSeccoes extends StatelessWidget {
  const BarraSeccoes({super.key, required this.atual, required this.aoEscolher, this.focos, this.soIcones = false,
      this.seccoes = const [Seccao.verTv, Seccao.gestor, Seccao.definicoes]});

  /// As secções à vista, pela ordem.
  final List<Seccao> seccoes;

  /// A largura da barra.
  static const largura = 112.0;
  static const larguraSoIcones = 72.0;

  /// Sem os nomes (janela média): ficam na dica do rato.
  final bool soIcones;

  /// A secção à vista.
  final Seccao atual;

  /// OK (ou toque) numa secção.
  final ValueChanged<Seccao> aoEscolher;

  /// O foco de cada secção (indexado por [Seccao.index]).
  final List<FocusNode>? focos;

  @override
  Widget build(BuildContext context) {
    // um telemóvel deitado: sem o logótipo, para as secções caberem
    final baixo = MediaQuery.sizeOf(context).height < 480 && !ecraTv(context);
    // até às bordas do ecrã, com as secções afastadas da câmara e das barras do sistema
    final folga = MediaQuery.paddingOf(context);
    return SizedBox(
        width: (soIcones ? larguraSoIcones : largura) + folga.left,
        child: Material(
          color: Tokens.fundo.withValues(alpha: .6),
          shape: const Border(right: BorderSide(color: Tokens.bordaVidro)),
          child: ListView(
            padding: (soIcones
                    ? EdgeInsets.fromLTRB(10, baixo ? Tokens.e12 : 28, 10, Tokens.e12)
                    : const EdgeInsets.fromLTRB(Tokens.e16, 28, Tokens.e16, Tokens.e16)) +
                EdgeInsets.only(left: folga.left, top: folga.top, bottom: folga.bottom),
            children: [
              if (!baixo) ...[
                const Center(child: MarcaApp()),
                const SizedBox(height: 28),
              ],
              // o cartão branco desliza até à secção escolhida
              DestaqueDeslizante(
                chave: const Key('destaque-seccao'),
                escolhido: seccoes.indexOf(atual),
                decoracao: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_ItemSeccao.raioDe(soIcones)),
                  boxShadow: [
                    BoxShadow(color: Tokens.acento.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 10)),
                  ],
                ),
                dispor: (itens) => Column(children: [
                  for (final f in itens) Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
                ]),
                itens: [
                  for (final (i, s) in seccoes.indexed)
                    _ItemSeccao(
                      rotulo: tr(rotulosSeccoes[s]!.$1),
                      icone: rotulosSeccoes[s]!.$2,
                      ativa: s == atual,
                      soIcone: soIcones,
                      atalho: mostrarDicasComando(context) && !ecraTv(context) ? 'Ctrl+${i + 1}' : null,
                      focusNode: focos?[s.index],
                      aoEscolher: () => aoEscolher(s),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
  }
}

/// Uma secção da barra: o ícone e o rótulo por baixo. A ativa tem por baixo o cartão branco que
/// desliza, e o texto escuro; o foco do comando tem a mira, como o resto da app.
class _ItemSeccao extends StatelessWidget {
  const _ItemSeccao({required this.rotulo, required this.icone, required this.ativa, required this.aoEscolher,
      this.focusNode, this.soIcone = false, this.atalho});

  final String rotulo;
  final IconData icone;
  final bool ativa, soIcone;

  /// As teclas que a abrem (só no computador).
  final String? atalho;
  final VoidCallback aoEscolher;
  final FocusNode? focusNode;

  static double raioDe(bool soIcone) => soIcone ? 16 : 22;
  double get raio => raioDe(soIcone);

  @override
  Widget build(BuildContext context) {
    final item = RealceFoco(
      raio: raio,
      construir: (context, aoMudarFoco) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: ativa ? Tokens.fundo : Tokens.texto2),
        duration: duracaoAnimada(context, Tokens.duracaoMedia),
        builder: (_, cor, _) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            focusNode: focusNode,
            onFocusChange: aoMudarFoco,
            onTap: aoEscolher,
            borderRadius: BorderRadius.circular(raio),
            child: SizedBox(
              height: soIcone ? 52 : 78,
              width: double.infinity,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icone, color: cor, size: 24),
                if (!soIcone) ...[
                  const SizedBox(height: 6),
                  Text(rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: ativa ? FontWeight.w600 : FontWeight.w500, color: cor)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
    // a dica do rato é também o nome para os leitores de ecrã
    if (!soIcone && atalho == null) return item;
    return Tooltip(
      message: atalho == null ? rotulo : '$rotulo ($atalho)',
      excludeFromSemantics: !soIcone,
      child: item,
    );
  }
}

/// O ícone da app (ferramentas/gerar_icones.py), com o nome para os leitores de ecrã.
class MarcaApp extends StatelessWidget {
  const MarcaApp({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: nomeApp,
        child: Image.asset('assets/marca/logo.png', width: 46, height: 46, filterQuality: FilterQuality.medium),
      );
}
