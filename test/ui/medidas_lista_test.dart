import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/ui/conteudo/medidas_lista.dart';

void main() {
  const m = MedidasLista(linha: 60, margem: 8);

  /// O máximo que uma lista de `n` linhas anda numa área com esta `altura`.
  double maximo(int n, double altura) => math.max(0, m.conteudo(n) - altura);

  for (final altura in [250.0, 480.0, 533.0]) {
    for (final n in [0, 1, 6, 7, 8, 9, 40, 5000]) {
      test('o foco a descer e a subir $n canais numa área de $altura', () {
        final max = maximo(n, altura);
        void confirmar(int i, double a) {
          expect(a, inInclusiveRange(0, max), reason: 'canal $i');
          final cima = m.inicioDaLinha(i) - a;
          expect(cima, greaterThanOrEqualTo(-.01), reason: 'canal $i por cima');
          expect(cima + m.linha, lessThanOrEqualTo(altura + .01), reason: 'canal $i por baixo');
          // nunca pára com uma linha cortada em cima (só no fim da lista)
          expect(a == max || (a / m.linha) % 1 == 0, isTrue, reason: 'canal $i parado em $a');
        }

        var a = 0.0;
        for (var i = 0; i < n; i++) {
          final antes = a;
          a = m.alvo(i: i, n: n, altura: altura, andar: a);
          confirmar(i, a);
          expect(a, greaterThanOrEqualTo(antes), reason: 'a descer nunca volta para trás');
          if (i + 1 < n) {
            expect(m.inicioDaLinha(i + 1) + m.linha - a, lessThanOrEqualTo(altura + .01), reason: 'vê-se o seguinte a $i');
          }
        }
        for (var i = n - 1; i >= 0; i--) {
          final antes = a;
          a = m.alvo(i: i, n: n, altura: altura, andar: a);
          confirmar(i, a);
          expect(a, lessThanOrEqualTo(antes), reason: 'a subir nunca volta para trás');
          if (i > 0) expect(m.inicioDaLinha(i - 1) - a, greaterThanOrEqualTo(-.01), reason: 'vê-se o anterior a $i');
        }
        expect(a, 0, reason: 'no primeiro canal volta ao princípio');
      });
    }
  }

  test('com o canal à vista a lista não anda', () {
    expect(m.alvo(i: 20, n: 100, altura: 480, andar: 17 * 60), 17 * 60);
  });

  test('os títulos antes do primeiro canal também voltam a ver-se', () {
    expect(m.alvo(i: 1, n: 100, altura: 480, andar: 60, primeiro: 1), 0);
    // muitos títulos: não cabem com o canal
    final a = m.alvo(i: 12, n: 100, altura: 480, andar: 12 * 60, primeiro: 12);
    expect(m.inicioDaLinha(12) - a, inInclusiveRange(0, 480 - 60));
  });

  test('ir a um canal longe: fica a meio', () {
    expect(m.aoMeio(i: 0, n: 5000, altura: 480), 0);
    final a = m.aoMeio(i: 2500, n: 5000, altura: 480);
    expect(m.inicioDaLinha(2500) - a, inInclusiveRange(150, 270));
    expect(a % m.linha, 0);
    expect(m.aoMeio(i: 4999, n: 5000, altura: 480), maximo(5000, 480));
  });
}
