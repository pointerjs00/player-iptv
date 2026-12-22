import 'package:flutter/foundation.dart';

import '../modelo/conta.dart';

/// Há um player aberto? No Windows é outro processo (`JanelaPlayer`); no Android é uma página da
/// app. Quem abre um player dá-se como dono e sai quando ele fecha.
class SinalPlayer extends ChangeNotifier {
  /// O da app.
  static final instancia = SinalPlayer();

  /// O que o player diz a quem o abriu agora (a verificação ficou em pausa); null = nada. Quem
  /// ouve o sinal põe-no ao abrir.
  String? aviso;

  /// Quem tem um player aberto, e a conta da lista que lá se vê (null = não se sabe).
  final _donos = Map<Object, Conta?>.identity();

  bool get aberto => _donos.isNotEmpty;

  /// A conta da lista que se está a ver.
  Conta? get conta => _donos.isEmpty ? null : _donos.values.last;

  /// Repetido pelo mesmo dono, não conta duas vezes: serve para dizer que passou para outra lista.
  void abrir(Object dono, {Conta? conta}) {
    final antes = (aberto, this.conta);
    _donos[dono] = conta ?? _donos[dono];
    if ((aberto, this.conta) != antes) notifyListeners();
  }

  void fechar(Object dono) {
    if (!_donos.containsKey(dono)) return;
    _donos.remove(dono);
    if (_donos.isEmpty) notifyListeners();
  }
}
