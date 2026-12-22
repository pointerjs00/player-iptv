import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Um bloco que pode crescer ou encolher sozinho sem mexer no que se está a ver: já fora do ecrã, por
/// cima, a mudança da altura dele compensa-se no scroll (a fila «Acabadas» a aparecer não empurra a
/// grelha debaixo do dedo).
class SliverSemSalto extends SliverToBoxAdapter {
  const SliverSemSalto({super.key, super.child});

  @override
  RenderSliverToBoxAdapter createRenderObject(BuildContext context) => _RenderSemSalto();
}

class _RenderSemSalto extends RenderSliverToBoxAdapter {
  double? _antes;

  @override
  void performLayout() {
    super.performLayout();
    final antes = _antes;
    final agora = geometry!.scrollExtent;
    _antes = agora;
    if (antes == null || antes == agora) return;
    // só se este bloco já estava todo acima do que se vê
    if (constraints.scrollOffset > 0 && constraints.scrollOffset >= antes) {
      geometry = SliverGeometry(scrollOffsetCorrection: agora - antes);
    }
  }
}
