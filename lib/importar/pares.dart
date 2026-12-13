/// Os pares "portal MAC" de um texto (posts de blogs, mensagens do Telegram, páginas de sites).
/// Fica fora do `posts_por_data.dart` (o leitor do stbstalker): a edição de partilha usa-o sem levar o leitor do blog.
library;

import '../edicao.dart';
import '../modelo/conta.dart';

final _reMac = RegExp(r'\b([0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){5})\b');
final _reUrl = RegExp(r'''https?://[^\s"'<>)\]]+''', caseSensitive: false);

/// Os links que nunca são portais (as imagens e o próprio blog). Constante escolhida na compilação:
/// o nome do blog não vai no pacote da edição de partilha.
const _naoPortais = edicaoPartilha ? ['blogger', 'gstatic'] : ['stbstalker', 'blogger', 'gstatic'];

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
      if (!_naoPortais.any(u.contains)) portal = u;
    }
    for (final m in _reMac.allMatches(linha)) {
      if (portal == null) continue;
      final par = '$portal ${m[1]!.toUpperCase()}';
      if (vistos.add(chavePar(par))) pares.add(par);
    }
  }
  return pares;
}
