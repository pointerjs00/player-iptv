import 'package:material_ui/material_ui.dart';

import '../../modelo/canal.dart' show semAcentos;
import 'tokens.dart';

/// O texto com a parte encontrada (`q`, já sem acentos) em [Tokens.anelFoco]; sem ela, só o texto.
/// `linhas` null: as que forem precisas.
Widget textoRealcado(String texto, String q, TextStyle estilo, {int? linhas = 1}) {
  final corte = linhas == null ? null : TextOverflow.ellipsis;
  final normal = q.isEmpty ? '' : semAcentos(texto);
  // só quando as posições batem certo (tirar os acentos quase nunca muda o comprimento)
  final i = q.isNotEmpty && normal.length == texto.length ? normal.indexOf(q) : -1;
  if (i < 0) return Text(texto, maxLines: linhas, overflow: corte, style: estilo);
  return Text.rich(
    TextSpan(children: [
      TextSpan(text: texto.substring(0, i)),
      TextSpan(text: texto.substring(i, i + q.length), style: const TextStyle(color: Tokens.anelFoco)),
      TextSpan(text: texto.substring(i + q.length)),
    ]),
    maxLines: linhas,
    overflow: corte,
    style: estilo,
  );
}
