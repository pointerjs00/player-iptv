import 'dart:async';

import 'package:flutter/widgets.dart';

/// Os textos do género «há 5 min» avançam com o ecrã parado: enquanto está à vista
/// ([TickerMode]), o ecrã reconstrói-se a cada minuto.
mixin AvancaComOTempo<T extends StatefulWidget> on State<T> {
  Timer? _minuto;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _minuto?.cancel();
      _minuto = null;
    } else {
      _minuto ??= Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _minuto?.cancel();
    super.dispose();
  }
}
