/// Os pares "portal MAC" de um texto (posts de blogs, mensagens do Telegram, páginas de sites).
/// Fica fora do `stbstalker.dart`: a edição de partilha usa-o sem levar o leitor do blog.
library;

import '../edicao.dart';
import '../modelo/conta.dart';

final _reMac = RegExp(r'\b([0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){5})\b');
final _reUrl = RegExp(r'''https?://[^\s"'<>)\]]+''', caseSensitive: false);

/// A chave de um par "portal MAC" (a mesma lista escrita de outra forma dá a mesma chave).
String chavePar(String par) {
  final c = contaDeLinha(par);
  return c == null ? par : chave(c);
}

/// Pares "portal MAC" do texto, cada MAC associado ao portal acima dele.
List<String> extrairPares(String texto) {
  final pares = <String>[];
  final vistos = <String>{};
  String? portal;
  for (final linha in texto.split(RegExp(r'\r\n|\r|\n'))) {
    final url = _reUrl.firstMatch(linha);
    if (url != null) {
      final u = url[0]!.replaceAll(RegExp(r'[.,);\]]+$'), '');
      // os links do próprio blog não são portais (o nome do blog não vai na edição de partilha)
      final doBlog = !edicaoPartilha && u.contains('stbstalker');
      if (!doBlog && !u.contains('blogger') && !u.contains('gstatic')) portal = u;
    }
    for (final m in _reMac.allMatches(linha)) {
      if (portal == null) continue;
      final par = '$portal ${m[1]!.toUpperCase()}';
      if (vistos.add(chavePar(par))) pares.add(par);
    }
  }
  return pares;
}
