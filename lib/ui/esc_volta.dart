import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Por cima do Navigator da app: Esc faz o mesmo que o Voltar do comando. Só chega aqui o Esc que
/// ninguém tratou (um campo a escrever, a pesquisa com texto e o player ficam com ele); os
/// diálogos e os menus fecham-se com o Esc deles.
class EscVolta extends StatelessWidget {
  const EscVolta({super.key, required this.child});

  final Widget child;

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null || !ctx.mounted) return KeyEventResult.ignored;
    if (ModalRoute.of(ctx) is PopupRoute) return KeyEventResult.ignored;
    final n = Navigator.maybeOf(ctx);
    if (n == null) return KeyEventResult.ignored;
    n.maybePop();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _tecla,
        child: child,
      );
}
