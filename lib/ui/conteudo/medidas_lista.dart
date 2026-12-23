import 'dart:math' as math;

/// As contas da lista dos canais: até onde anda quando o foco muda. Pára sempre no começo de uma
/// linha, ou no fim.
class MedidasLista {
  const MedidasLista({required this.linha, required this.margem});

  /// A altura de cada linha e a margem da lista.
  final double linha, margem;

  /// Onde começa a linha `i`, a contar do princípio da lista.
  double inicioDaLinha(int i) => margem + i * linha;

  /// A altura de tudo.
  double conteudo(int n) => 2 * margem + n * linha;

  double _maximo(double altura, int n) => math.max(0, conteudo(n) - altura);

  /// Até onde vai a lista quando o canal `i` recebe o foco, estando em `andar` (o destino do
  /// movimento em curso). Deixa sempre à vista a linha a seguir, para os dois lados. `primeiro` é o
  /// primeiro que é mesmo um canal (antes dele só há títulos).
  double alvo({required int i, required int n, required double altura, required double andar, int primeiro = 0}) {
    final maximo = _maximo(altura, n);
    if (maximo == 0) return 0;
    final topo = inicioDaLinha(i);
    // no primeiro canal veem-se os títulos antes dele (se couberem)
    if (i <= primeiro && topo + linha <= altura) return 0;
    if (topo + 2 * linha > andar + altura) {
      final k = math.max(0, ((topo + 2 * linha - altura) / linha).ceil());
      return math.min(math.min(k, i) * linha, maximo);
    }
    if (topo - linha < andar) return math.min(math.max(0, i - 1) * linha, maximo);
    return andar;
  }

  /// Para ir direto a um canal longe: fica a meio da área.
  double aoMeio({required int i, required int n, required double altura}) {
    if (inicioDaLinha(i) + 2 * linha <= altura) return 0;
    final k = ((inicioDaLinha(i) + linha / 2 - altura / 2) / linha).round();
    return math.min(math.max(0, k) * linha, _maximo(altura, n));
  }
}
