import '../../dados/biblioteca.dart';
import '../../modelo/canal.dart';

/// Os canais do grupo do canal [id], pela ordem escolhida nessa lista, e o lugar dele: o que o
/// player recebe para se poder mudar de canal. null se o canal já não existe (ou é um separador).
(List<Canal>, int)? canaisDoGrupoDe(ConteudoLista c, Lista l, String id) {
  final canal = c.canais.where((x) => x.id == id).firstOrNull;
  if (canal == null || canal.separador) return null;
  var canais = [for (final x in c.canais) if (x.grupo == canal.grupo) x];
  if (l.ordemCanais == OrdemCanais.az) {
    // fora da ordem da lista, um separador já não separa nada
    canais = ordenarCanais([for (final x in canais) if (!x.separador) x], l.ordemCanais);
  }
  return (canais, canais.indexOf(canal));
}
