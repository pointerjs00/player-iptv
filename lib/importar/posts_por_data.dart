/// Importação de pares "portal MAC" publicados no blog stbstalker (posts com a data no endereço).
/// O nome do ficheiro é genérico de propósito: o caminho da biblioteca vai no código compilado.
/// Porta de `tv-management/motor/stbstalker.py`.
library;

import '../idioma/idioma.dart';
import '../rede/http.dart';
import 'pares.dart';

export 'pares.dart' show extrairPares;

const stbBase = 'https://stbstalker.alaaeldinee.com/';

final _rePost = RegExp(r'(?:href=")?((?:https?://[^"\s]*?)?/\d{4}/\d{2}/[^"\s>]*?\.html)',
    caseSensitive: false);
final _reDataSlug = RegExp(r'(\d{1,2})-(\d{1,2})-(\d{4})\.html', caseSensitive: false);
final _reMaisAntigos = RegExp(r'href="([^"]*updated-max=[^"]*)"');

const _ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/124.0 Safari/537.36';

typedef PostStb = ({String url, DateTime data});

class ResultadoStb {
  ResultadoStb({this.linhas = const [], this.total = 0, this.posts = const [], this.erro});
  final List<String> linhas;
  final int total;
  final List<PostStb> posts;
  final String? erro;
}

Future<String> _ler(String url, Duration timeout) =>
    obterTexto(url, headers: {'User-Agent': _ua}, timeout: timeout, maxBytes: 16 * 1024 * 1024);

String _codigo(int? n) => n == null || n < 0 || n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF)
    ? '�'
    : String.fromCharCode(n);

String _desescapar(String t) => t
    .replaceAllMapped(RegExp(r'&#(\d+);'), (m) => _codigo(int.tryParse(m[1]!)))
    .replaceAllMapped(RegExp(r'&#[xX]([0-9a-fA-F]+);'), (m) => _codigo(int.tryParse(m[1]!, radix: 16)))
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&');

String _htmlParaTexto(String html) {
  var t = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  t = t.replaceAll(RegExp(r'</(p|div|li|h\d)>', caseSensitive: false), '\n');
  t = t.replaceAll(RegExp(r'<[^>]+>', dotAll: true), '');
  return _desescapar(t);
}

/// A data do slug do post, ex.: smart-stb-emu-pro-11-11-2026.html.
DateTime? dataDoPost(String url) {
  final m = _reDataSlug.firstMatch(url);
  if (m == null) return null;
  final d = int.parse(m[1]!), mes = int.parse(m[2]!), ano = int.parse(m[3]!);
  final data = DateTime(ano, mes, d);
  return data.year == ano && data.month == mes && data.day == d ? data : null;
}

String _legivel(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

/// Lança [Cancelado] se a pesquisa foi parada (vê-se entre páginas e entre posts).
void _verSeParou(bool Function()? cancelado) {
  if (cancelado?.call() ?? false) throw Cancelado();
}

/// Os posts com inicio <= data <= fim (mais recentes primeiro). Recua pelas páginas
/// antigas até passar `inicio`. Com `cancelado` a devolver true, pára com [Cancelado].
Future<List<PostStb>> postsEntre(DateTime inicio, DateTime fim,
    {String base = stbBase,
    Duration timeout = const Duration(seconds: 15),
    int maxPaginas = 20,
    bool Function()? cancelado}) async {
  inicio = _dia(inicio);
  fim = _dia(fim);
  final raiz = Uri.parse(base);
  final vistos = <String, DateTime>{};
  var url = base;
  for (var i = 0; i < maxPaginas; i++) {
    _verSeParou(cancelado);
    final pagina = await _ler(url, timeout);
    DateTime? maisAntigo;
    for (final m in _rePost.allMatches(pagina)) {
      final u = raiz.resolve(m[1]!).toString();
      final d = dataDoPost(u);
      if (d == null) continue;
      if (maisAntigo == null || d.isBefore(maisAntigo)) maisAntigo = d;
      vistos.putIfAbsent(u, () => d);
    }
    if (maisAntigo != null && maisAntigo.isBefore(inicio)) break;
    final m = _reMaisAntigos.firstMatch(pagina);
    if (m == null) break;
    url = raiz.resolve(_desescapar(m[1]!)).toString();
  }
  final posts = [
    for (final e in vistos.entries)
      if (!e.value.isBefore(inicio) && !e.value.isAfter(fim)) (url: e.key, data: e.value)
  ]..sort((a, b) => b.data.compareTo(a.data));
  return posts;
}

/// Junta os pares de todos os posts publicados entre as duas datas (inclusive).
///
/// `aoProgresso(posts lidos, posts, listas encontradas até agora)` diz como vai a leitura dos posts.
/// Com `cancelado` a devolver true, pára com [Cancelado] antes da página ou do post seguinte.
Future<ResultadoStb> importarEntre(DateTime inicio, DateTime fim,
    {String base = stbBase,
    Duration timeout = const Duration(seconds: 15),
    void Function(int lidos, int posts, int encontradas)? aoProgresso,
    bool Function()? cancelado}) async {
  inicio = _dia(inicio);
  fim = _dia(fim);
  if (fim.isBefore(inicio)) throw ArgumentError('a data de fim é anterior à data de início');
  final posts = await postsEntre(inicio, fim, base: base, timeout: timeout, cancelado: cancelado);
  if (posts.isEmpty) {
    final periodo = inicio == fim ? tr('em {0}', [_legivel(inicio)]) : tr('entre {0} e {1}', [_legivel(inicio), _legivel(fim)]);
    return ResultadoStb(erro: tr('Nenhum post publicado {0}.', [periodo]));
  }
  final linhas = <String>[];
  final vistos = <String>{};
  for (final (i, p) in posts.indexed) {
    _verSeParou(cancelado);
    String? texto;
    try {
      texto = _htmlParaTexto(await _ler(p.url, timeout));
    } on Exception {
      texto = null; // um post que não abre não impede os outros
    }
    _verSeParou(cancelado);
    if (texto != null) {
      for (final par in extrairPares(texto)) {
        if (vistos.add(chavePar(par))) linhas.add(par);
      }
    }
    aoProgresso?.call(i + 1, posts.length, linhas.length);
  }
  _verSeParou(cancelado);
  return ResultadoStb(linhas: linhas, total: linhas.length, posts: posts);
}
