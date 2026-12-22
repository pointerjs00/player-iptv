import 'dart:math' as math;

/// As contas do destaque que encolhe com a lista: tudo o que se mexe sai de quanto a lista andou.
///
/// A lista nunca muda de tamanho. Em cima tem um espaço de [curso] (o que o destaque ocupa a mais
/// quando está inteiro) e, ao andar esse curso, o destaque fica em faixa. Depois disso a lista pára
/// sempre no começo de uma linha, ou no fim.
class MedidasLista {
  const MedidasLista({required this.curso, required this.linha, required this.margem});

  /// Quanto o destaque encolhe (0 = não há destaque), a altura de cada linha e a margem da lista.
  final double curso, linha, margem;

  /// 0 com o destaque inteiro, 1 em faixa.
  double progresso(double andar) => curso <= 0 ? 0 : (andar / curso).clamp(0.0, 1.0);

  /// Onde começa a linha `i`, a contar do princípio da lista.
  double inicioDaLinha(int i) => curso + margem + i * linha;

  /// A altura de tudo, sem a [folgaFinal].
  double conteudo(int n) => curso + 2 * margem + n * linha;

  /// O espaço extra no fim: uma lista que passe pouco do ecrã tem de andar o curso inteiro, senão o
  /// destaque ficava a meio.
  double folgaFinal(double altura, int n) {
    final anda = conteudo(n) - altura;
    return anda <= 0 ? 0 : math.max(0, curso - anda);
  }

  double _maximo(double altura, int n) => math.max(0, conteudo(n) + folgaFinal(altura, n) - altura);

  /// O começo da linha `k` encostado ao cimo.
  double _paragem(int k) => curso + k * linha;

  /// Até onde vai a lista quando o canal `i` recebe o foco, estando em `andar` (o destino do
  /// movimento em curso). Deixa sempre à vista a linha a seguir, para os dois lados. `primeiro` é o
  /// primeiro que é mesmo um canal (antes dele só há títulos).
  double alvo({required int i, required int n, required double altura, required double andar, int primeiro = 0}) {
    final maximo = _maximo(altura, n);
    if (maximo == 0) return 0;
    final topo = inicioDaLinha(i);
    // no primeiro canal o destaque volta inteiro (se couberem os títulos antes dele)
    if (i <= primeiro && topo + linha <= altura) return 0;
    if (topo + 2 * linha > andar + altura) {
      final precisa = topo + 2 * linha - altura;
      final k = math.max(0, ((precisa - curso) / linha).ceil());
      return math.min(_paragem(math.min(k, i)), maximo);
    }
    if (topo - linha < andar) return math.min(_paragem(math.max(0, i - 1)), maximo);
    return andar;
  }

  /// Para ir direto a um canal longe: fica a meio da área.
  double aoMeio({required int i, required int n, required double altura}) {
    if (inicioDaLinha(i) + 2 * linha <= altura) return 0;
    final k = ((inicioDaLinha(i) + linha / 2 - altura / 2 - curso) / linha).round();
    return math.min(_paragem(math.max(0, k)), _maximo(altura, n));
  }

  /// Onde pousa a lista largada com o destaque a meio.
  double pousar(double andar) => andar <= 0 || andar >= curso ? andar : (andar < curso * .4 ? 0 : curso);
}
