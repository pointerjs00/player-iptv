import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart' show OrdemCanais;
import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../realce_foco.dart';

/// O que se pode pedir para ver só.
enum FiltroCanais { programacao, favoritos, hd }

String nomeFiltro(FiltroCanais f) => switch (f) {
      FiltroCanais.programacao => tr('Com programação'),
      FiltroCanais.favoritos => tr('Favoritos'),
      FiltroCanais.hd => tr('HD e 4K'),
    };

/// A ordem e os filtros dos canais: um menu ao pé do botão ([ancora]) ou, no telemóvel, uma folha. Cada
/// escolha aplica-se logo e o menu fica aberto. [filtros] são os que fazem sentido nesta lista.
Future<void> mostrarOrdemEFiltros(BuildContext context,
    {required BuildContext ancora,
    required List<FiltroCanais> filtros,
    required OrdemCanais Function() ordem,
    required Set<FiltroCanais> Function() ativos,
    required ValueChanged<OrdemCanais> aoOrdenar,
    required ValueChanged<FiltroCanais> aoFiltrar}) async {
  final conteudo = _OrdemEFiltros(
      filtros: filtros, ordem: ordem, ativos: ativos, aoOrdenar: aoOrdenar, aoFiltrar: aoFiltrar);
  if (ecraTelemovel(context)) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Tokens.e8, 0, Tokens.e8, Tokens.e16), child: conteudo),
    );
  }
  final caixa = ancora.findRenderObject()! as RenderBox;
  final ecra = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final aqui = caixa.localToGlobal(Offset.zero, ancestor: ecra) & caixa.size;
  await showMenu<void>(
    context: context,
    position: RelativeRect.fromLTRB(aqui.right - 1, aqui.bottom + 4, ecra.size.width - aqui.right, 0),
    constraints: BoxConstraints.tightFor(width: ecraTv(context) ? 310 : 260),
    items: [_NoMenu(conteudo)],
  );
}

/// O conteúdo inteiro como uma só entrada do menu: carregar numa opção não o fecha.
class _NoMenu extends PopupMenuEntry<void> {
  const _NoMenu(this.conteudo);
  final Widget conteudo;

  @override
  double get height => 0;
  @override
  bool represents(void value) => false;
  @override
  State<_NoMenu> createState() => _NoMenuState();
}

class _NoMenuState extends State<_NoMenu> {
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: Tokens.e8), child: widget.conteudo);
}

class _OrdemEFiltros extends StatefulWidget {
  const _OrdemEFiltros({required this.filtros, required this.ordem, required this.ativos, required this.aoOrdenar,
      required this.aoFiltrar});
  final List<FiltroCanais> filtros;
  final OrdemCanais Function() ordem;
  final Set<FiltroCanais> Function() ativos;
  final ValueChanged<OrdemCanais> aoOrdenar;
  final ValueChanged<FiltroCanais> aoFiltrar;

  @override
  State<_OrdemEFiltros> createState() => _OrdemEFiltrosState();
}

class _OrdemEFiltrosState extends State<_OrdemEFiltros> {
  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    Widget titulo(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e12, Tokens.e12, Tokens.e12, Tokens.e4),
          child: Semantics(
            header: true,
            child: Text(t,
                style: TextStyle(color: Tokens.anelFoco, fontSize: tv ? 16 : 13.5, fontWeight: FontWeight.w600)),
          ),
        );
    Widget opcao(String t, bool sim, VoidCallback f, {bool primeira = false}) => RealceFoco(
          construir: (_, aoMudarFoco) => Semantics(
            checked: sim,
            child: ListTile(
              dense: true,
              autofocus: primeira,
              onFocusChange: aoMudarFoco,
              minTileHeight: tv || ecraTelemovel(context) ? 48 : 42,
              contentPadding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
              title: Text(t, style: TextStyle(fontSize: tv ? 17 : 15, fontWeight: FontWeight.w500)),
              trailing: sim ? Icon(Icons.check_rounded, size: tv ? 24 : 21, color: Tokens.anelFoco) : null,
              onTap: () => setState(f),
            ),
          ),
        );
    final ordem = widget.ordem(), ativos = widget.ativos();
    return Column(
      key: const Key('ordem-filtros'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        titulo(tr('Ordem')),
        opcao(tr('Da lista'), ordem == OrdemCanais.lista, () => widget.aoOrdenar(OrdemCanais.lista), primeira: true),
        opcao('A–Z', ordem == OrdemCanais.az, () => widget.aoOrdenar(OrdemCanais.az)),
        if (widget.filtros.isNotEmpty) titulo(tr('Mostrar só')),
        for (final f in widget.filtros) opcao(nomeFiltro(f), ativos.contains(f), () => widget.aoFiltrar(f)),
      ],
    );
  }
}

/// Os filtros ativos, cada um com um X para o tirar.
class FiltrosAtivos extends StatelessWidget {
  const FiltrosAtivos({super.key, required this.az, required this.ativos, required this.aoTirarOrdem, required this.aoTirar});
  final bool az;
  final Set<FiltroCanais> ativos;
  final VoidCallback aoTirarOrdem;
  final ValueChanged<FiltroCanais> aoTirar;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    Widget chip(String t, String dica, VoidCallback f) => Tooltip(
          message: dica,
          child: RealceFoco(
            construir: (_, aoMudarFoco) => Material(
              color: Tokens.filtroEscolhido,
              borderRadius: BorderRadius.circular(Tokens.raioPilula),
              child: InkWell(
                borderRadius: BorderRadius.circular(Tokens.raioPilula),
                onFocusChange: aoMudarFoco,
                onTap: f,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: Tokens.e8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(t, style: TextStyle(fontSize: tv ? 16 : 14, fontWeight: FontWeight.w500, color: Colors.white)),
                    const SizedBox(width: 6),
                    const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                  ]),
                ),
              ),
            ),
          ),
        );
    return Wrap(key: const Key('filtros-ativos'), spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
      for (final f in FiltroCanais.values)
        if (ativos.contains(f)) chip(nomeFiltro(f), tr('Tirar o filtro {0}', [nomeFiltro(f)]), () => aoTirar(f)),
      if (az) chip('A–Z', tr('Voltar à ordem da lista'), aoTirarOrdem),
    ]);
  }
}
