import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/janelas/sinal_player.dart';

void main() {
  test('fica aberto enquanto houver um dono e só avisa quando muda', () {
    final s = SinalPlayer();
    var avisos = 0;
    s.addListener(() => avisos++);
    final a = Object(), b = Object();
    expect(s.aberto, isFalse);
    s.abrir(a);
    s.abrir(b);
    s.fechar(a);
    expect(s.aberto, isTrue);
    s.fechar(b);
    expect(s.aberto, isFalse);
    expect(avisos, 2);
  });

  test('o mesmo dono não conta duas vezes e um desconhecido não faz nada', () {
    final s = SinalPlayer();
    final a = Object();
    s.abrir(a);
    s.abrir(a);
    s.fechar(Object());
    expect(s.aberto, isTrue);
    s.fechar(a);
    expect(s.aberto, isFalse);
  });
}
