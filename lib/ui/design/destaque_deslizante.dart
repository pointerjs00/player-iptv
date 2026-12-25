import 'package:material_ui/material_ui.dart';

import 'movimento.dart';
import 'tokens.dart';

/// A curva de um destaque a deslizar de um item para outro: arranca e trava suavemente.
const curvaDeslizar = Cubic(.4, 0, .1, 1);

/// Um grupo em que só um item está escolhido, com o destaque a deslizar até ele (filtros, secções).
/// [dispor] põe os itens em fila ou em coluna; o destaque ([decoracao]) pinta-se por baixo deles,
/// à medida do primeiro [Material] de cada um (a parte que se vê, sem a margem do toque). Os itens
/// não devem pintar o seu próprio fundo de escolhido.
class DestaqueDeslizante extends StatefulWidget {
  const DestaqueDeslizante({super.key, required this.escolhido, required this.itens, required this.dispor,
      required this.decoracao, this.chave});

  final int escolhido;
  final List<Widget> itens;
  final Widget Function(List<Widget> itens) dispor;
  final Decoration decoracao;

  /// A chave do destaque (para os testes).
  final Key? chave;

  @override
  State<DestaqueDeslizante> createState() => _DestaqueDeslizanteState();
}

class _DestaqueDeslizanteState extends State<DestaqueDeslizante> {
  final _pilha = GlobalKey();
  final _chaves = <GlobalKey>[];
  Rect? _onde;
  int? _medido;
  bool _deslizar = false;

  RenderBox? _visivel(int i) {
    final raiz = i < 0 || i >= _chaves.length ? null : _chaves[i].currentContext;
    if (raiz == null) return null;
    Element? achado;
    void procurar(Element e) {
      if (achado != null || e.widget is ForaDoDestaque) return;
      if (e.widget is Material) {
        achado = e;
      } else {
        e.visitChildElements(procurar);
      }
    }

    raiz.visitChildElements(procurar);
    return (achado ?? raiz).findRenderObject() as RenderBox?;
  }

  void _medir() {
    if (!mounted) return;
    final pilha = _pilha.currentContext?.findRenderObject() as RenderBox?;
    final item = _visivel(widget.escolhido);
    Rect? r;
    if (pilha != null && pilha.hasSize && item != null && item.hasSize) {
      // pelo centro: o item com o foco pode estar aumentado
      r = Rect.fromCenter(
        center: pilha.globalToLocal(item.localToGlobal(item.size.center(Offset.zero))),
        width: item.size.width,
        height: item.size.height,
      );
    }
    final a = _onde;
    final igual = a == r || (a != null && r != null && (a.topLeft - r.topLeft).distance < .5 && (a.bottomRight - r.bottomRight).distance < .5);
    if (!igual) {
      setState(() {
        // a meio de um deslize, uma medida nova só muda o destino
        _deslizar = a != null && (_deslizar || _medido != widget.escolhido);
        _onde = r;
      });
    }
    _medido = widget.escolhido;
  }

  @override
  Widget build(BuildContext context) {
    MediaQuery.textScalerOf(context); // a letra do sistema muda os tamanhos
    while (_chaves.length < widget.itens.length) {
      _chaves.add(GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _medir());
    final r = _onde;
    return Stack(key: _pilha, clipBehavior: Clip.none, children: [
      if (r != null)
        AnimatedPositioned.fromRect(
          rect: r,
          duration: _deslizar ? duracaoAnimada(context) : Duration.zero,
          curve: curvaDeslizar,
          onEnd: () => _deslizar = false,
          child: IgnorePointer(child: DecoratedBox(key: widget.chave, decoration: widget.decoracao)),
        ),
      NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _medir());
          return false;
        },
        child: widget.dispor([
          for (final (i, f) in widget.itens.indexed)
            KeyedSubtree(key: _chaves[i], child: SizeChangedLayoutNotifier(child: f)),
        ]),
      ),
    ]);
  }
}

/// Uma parte de um item que o destaque não cobre (a caixa que marca, ao lado do nome do filtro).
class ForaDoDestaque extends StatelessWidget {
  const ForaDoDestaque({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// O destaque dos filtros: azul cheio, à forma dos chips.
final decoracaoFiltroEscolhido =
    BoxDecoration(color: Tokens.filtroEscolhido, borderRadius: BorderRadius.circular(Tokens.raioCampo));

/// Chips de uma só escolha com o fundo do escolhido a deslizar de um para outro.
class FiltrosDeslizantes extends StatelessWidget {
  const FiltrosDeslizantes({super.key, required this.escolhido, required this.chips, this.dispor = _emFila});

  /// Um grupo que parte em várias linhas (as opções das Definições, os diálogos).
  const FiltrosDeslizantes.partidos({super.key, required this.escolhido, required this.chips}) : dispor = _partidos;

  final int escolhido;
  final List<Widget> chips;
  final Widget Function(List<Widget> chips) dispor;

  static Widget _emFila(List<Widget> c) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, f) in c.indexed) ...[if (i > 0) const SizedBox(width: Tokens.e8), f],
      ]);

  static Widget _partidos(List<Widget> c) => Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: c);

  @override
  Widget build(BuildContext context) => Theme(
        // o Material dos chips pinta por baixo a cor da tela: tapava o destaque
        data: Theme.of(context).copyWith(canvasColor: Colors.transparent),
        child: ChipTheme(
        // o fundo do escolhido é o destaque que desliza; o visto mudava-lhes a largura
        data: ChipTheme.of(context).copyWith(selectedColor: Colors.transparent, showCheckmark: false),
        child: DestaqueDeslizante(
          chave: const Key('destaque-filtro'),
          escolhido: escolhido,
          itens: chips,
          dispor: dispor,
          decoracao: decoracaoFiltroEscolhido,
        ),
      ));
}
