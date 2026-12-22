import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/ui/conteudo/medidas_lista.dart';

void main() {
  const m = MedidasLista(curso: 106, linha: 60, margem: 8);

  /// O máximo que uma lista de `n` linhas anda numa área com esta `altura`.
  double maximo(int n, double altura) => math.max(0, m.conteudo(n) + m.folgaFinal(altura, n) - altura);

  test('o progresso do destaque vai de 0 a 1 no curso, e não passa daí', () {
    expect(m.progresso(-20), 0);
    expect(m.progresso(53), .5);
    expect(m.progresso(106), 1);
    expect(m.progresso(9000), 1);
  });

  test('a folga do fim: nada se tudo cabe; senão a lista anda pelo menos o curso', () {
    for (final altura in [300.0, 480.0, 700.0]) {
      for (var n = 0; n < 40; n++) {
        final f = m.folgaFinal(altura, n);
        if (m.conteudo(n) <= altura) {
          expect(f, 0, reason: '$n em $altura');
        } else {
          expect(maximo(n, altura), greaterThanOrEqualTo(m.curso), reason: '$n em $altura');
        }
        if (m.conteudo(n) - altura >= m.curso) expect(f, 0, reason: 'sem folga a mais: $n em $altura');
      }
    }
  });

  test('largada a meio: volta ao princípio antes dos 40%, completa depois', () {
    expect(m.pousar(0), 0);
    expect(m.pousar(106 * .39), 0);
    expect(m.pousar(106 * .41), 106);
    expect(m.pousar(106), 106);
    expect(m.pousar(777), 777);
  });

  for (final altura in [250.0, 480.0, 533.0]) {
    for (final n in [0, 1, 6, 7, 8, 9, 40, 5000]) {
      test('o foco a descer e a subir $n canais numa área de $altura', () {
        final max = maximo(n, altura);
        void confirmar(int i, double a) {
          expect(a, inInclusiveRange(0, max), reason: 'canal $i');
          final cima = m.inicioDaLinha(i) - a;
          expect(cima, greaterThanOrEqualTo(-.01), reason: 'canal $i por cima');
          expect(cima + m.linha, lessThanOrEqualTo(altura + .01), reason: 'canal $i por baixo');
          // nunca pára com o destaque a meio, nem com uma linha cortada em cima (só no fim da lista)
          final emLinha = ((a - m.curso) / m.linha) % 1 == 0;
          expect(a == 0 || a == max || (a >= m.curso && emLinha), isTrue, reason: 'canal $i parado em $a');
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
        expect(a, 0, reason: 'no primeiro canal o destaque volta inteiro');
      });
    }
  }

  test('com o canal à vista a lista não anda', () {
    expect(m.alvo(i: 20, n: 100, altura: 480, andar: 106 + 17 * 60), 106 + 17 * 60);
  });

  test('os títulos antes do primeiro canal também voltam a ver-se', () {
    expect(m.alvo(i: 1, n: 100, altura: 480, andar: 106, primeiro: 1), 0);
    // muitos títulos: não cabem com o canal
    final a = m.alvo(i: 12, n: 100, altura: 480, andar: 106 + 12 * 60, primeiro: 12);
    expect(m.inicioDaLinha(12) - a, inInclusiveRange(0, 480 - 60));
  });

  test('ir a um canal longe: fica a meio, com o destaque em faixa', () {
    expect(m.aoMeio(i: 0, n: 5000, altura: 480), 0);
    final a = m.aoMeio(i: 2500, n: 5000, altura: 480);
    expect(m.inicioDaLinha(2500) - a, inInclusiveRange(150, 270));
    expect((a - m.curso) % m.linha, 0);
    expect(m.aoMeio(i: 4999, n: 5000, altura: 480), maximo(5000, 480));
  });
}
