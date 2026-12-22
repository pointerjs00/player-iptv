import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../campo_tv.dart' show focoAEscrever;

/// As teclas de atalho de um ecrã (Ctrl+F, F5, Del…): valem com o ecrã à vista (a rota dele em cima e a
/// secção ativa), esteja o foco onde estiver. A escrever num campo, só os que levam Ctrl e as teclas F.
class Atalhos extends StatefulWidget {
  const Atalhos({super.key, required this.teclas, required this.child});
  final Map<SingleActivator, VoidCallback> teclas;
  final Widget child;

  @override
  State<Atalhos> createState() => _AtalhosState();
}

class _AtalhosState extends State<Atalhos> {
  bool _aVista = true;

  static final _teclasF = {LogicalKeyboardKey.f2, LogicalKeyboardKey.f5};

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_tecla);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _aVista = TickerMode.valuesOf(context).enabled && (ModalRoute.of(context)?.isCurrent ?? true);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_tecla);
    super.dispose();
  }

  KeyEventResult _tecla(KeyEvent e) {
    if (!_aVista || e is! KeyDownEvent) return KeyEventResult.ignored;
    for (final MapEntry(key: t, value: f) in widget.teclas.entries) {
      if (!t.accepts(e, HardwareKeyboard.instance)) continue;
      if (!t.control && !_teclasF.contains(t.trigger) && focoAEscrever()) continue;
      f();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
