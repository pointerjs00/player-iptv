import 'dart:async';

import 'package:flutter/foundation.dart';

/// Os avisos de [fonte], no máximo um por [intervalo]: com 16 listas a serem verificadas há dezenas
/// de passos por segundo, e o ecrã só precisa de seguir. O primeiro passa logo.
class AvisosJuntos extends ChangeNotifier {
  AvisosJuntos(this.fonte, this.intervalo) {
    fonte.addListener(_avisou);
  }

  final Listenable fonte;

  /// Zero: passam todos.
  final Duration Function() intervalo;
  Timer? _espera;
  bool _ha = false;

  void _avisou() {
    if (_espera != null) {
      _ha = true;
      return;
    }
    notifyListeners();
    final i = intervalo();
    if (i > Duration.zero) _espera = Timer(i, _acabou);
  }

  void _acabou() {
    _espera = null;
    if (!_ha) return;
    _ha = false;
    _avisou();
  }

  @override
  void dispose() {
    fonte.removeListener(_avisou);
    _espera?.cancel();
    super.dispose();
  }
}
