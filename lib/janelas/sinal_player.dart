import 'package:flutter/foundation.dart';

/// Há um player aberto? No Windows é outro processo (`JanelaPlayer`); no Android é uma página da
/// app. Quem abre um player dá-se como dono e sai quando ele fecha.
class SinalPlayer extends ChangeNotifier {
  /// O da app.
  static final instancia = SinalPlayer();

  /// O que o player diz a quem o abriu agora (a verificação ficou em pausa); null = nada. Quem
  /// ouve o sinal põe-no ao abrir.
  String? aviso;

  final _donos = Set<Object>.identity();

  bool get aberto => _donos.isNotEmpty;

  /// Repetido pelo mesmo dono, não conta duas vezes.
  void abrir(Object dono) {
    if (_donos.add(dono) && _donos.length == 1) notifyListeners();
  }

  void fechar(Object dono) {
    if (_donos.remove(dono) && _donos.isEmpty) notifyListeners();
  }
}
