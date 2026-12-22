import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Guarda o lugar de uma fila e só a constrói quando chega a vez dela, uma por frame. Ao abrir um
/// servidor entram dezenas de linhas ao mesmo tempo: construídas todas no mesmo frame, a animação
/// prendia logo no início.
class AosPoucos extends StatefulWidget {
  const AosPoucos({super.key, required this.altura, required this.adiar, required this.construir});

  final double altura;

  /// Lido só quando a fila entra: se for falso, é construída logo.
  final bool Function() adiar;
  final WidgetBuilder construir;

  @override
  State<AosPoucos> createState() => _AosPoucosState();
}

class _AosPoucosState extends State<AosPoucos> {
  static final _espera = <_AosPoucosState>[];
  static bool _marcado = false;

  static void _marcar() {
    if (_marcado || _espera.isEmpty) return;
    _marcado = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _marcado = false;
      if (_espera.isNotEmpty) _espera.removeAt(0)._construirJa();
      _marcar();
    });
  }

  late bool _pronta = !widget.adiar();

  void _construirJa() => setState(() => _pronta = true);

  @override
  void initState() {
    super.initState();
    if (_pronta) return;
    _espera.add(this);
    _marcar();
  }

  @override
  void dispose() {
    _espera.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _pronta ? widget.construir(context) : SizedBox(height: widget.altura);
}
