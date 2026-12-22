import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// De onde se pediu um menu: o ponto do último clique (ou toque) ou, com o teclado, o elemento com o
/// foco. O [TemaConformeRealce], que envolve a app toda, é que a mantém a par.
abstract final class AncoraMenu {
  static Offset? _ponto;
  static int _donos = 0;

  static void ligar() {
    if (_donos++ > 0) return;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_ponteiro);
    HardwareKeyboard.instance.addHandler(_tecla);
  }

  static void desligar() {
    if (--_donos > 0) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_ponteiro);
    HardwareKeyboard.instance.removeHandler(_tecla);
    _ponto = null;
  }

  static void _ponteiro(PointerEvent e) {
    if (e is PointerDownEvent) _ponto = e.position;
  }

  static bool _tecla(KeyEvent e) {
    if (e is KeyDownEvent) _ponto = null;
    return false;
  }

  /// Em coordenadas do ecrã; null = não se sabe (o menu abre ao centro).
  static Offset? get atual {
    if (_ponto != null) return _ponto;
    final foco = FocusManager.instance.primaryFocus;
    if (foco == null || foco is FocusScopeNode || foco.context == null) return null;
    final r = foco.rect;
    return r.isEmpty ? null : Offset(r.left + (r.width / 2).clamp(0, 48), r.bottom - (r.height / 2).clamp(0, 12));
  }
}
