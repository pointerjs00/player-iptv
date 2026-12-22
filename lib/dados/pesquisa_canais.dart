/// A pesquisa de canais em todas as listas de Ver TV («Pesquisar listas e canais» no Início): os
/// nomes de cada lista, tirados da cache dos canais, num só texto por lista. Com 40 listas de 10 mil
/// canais ficam uns 30 MB em vez das centenas que os canais ocupariam.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../modelo/canal.dart';
import 'biblioteca.dart';

/// Os nomes dos canais de uma lista: `procura` sem acentos nem maiúsculas, uma linha por canal, com o
/// nome e o id na mesma linha dos outros dois textos.
class NomesCanais {
  const NomesCanais(this.procura, this.nomes, this.ids);
  final String procura, nomes, ids;

  static NomesCanais de(ConteudoLista c) {
    final p = StringBuffer(), n = StringBuffer(), i = StringBuffer();
    String linha(String s) => s.replaceAll('\n', ' ').replaceAll('\r', ' ');
    for (final x in c.canais) {
      if (x.separador || x.id.contains('\n')) continue;
      final nome = linha(x.nome);
      p..write(semAcentos(nome))..write('\n');
      n..write(nome)..write('\n');
      i..write(x.id)..write('\n');
    }
    return NomesCanais(p.toString(), n.toString(), i.toString());
  }
}

/// Um canal encontrado e a lista dele.
class CanalEncontrado {
  const CanalEncontrado(this.lista, this.id, this.nome, this.exato);
  final Lista lista;
  final String id, nome;

  /// O nome tem o texto tal como se escreveu (e não só as palavras dele, separadas).
  final bool exato;
}

/// Os canais de `n` com todas as palavras de `q` (sem acentos), até `maximo`.
List<CanalEncontrado> procurarNomes(NomesCanais n, Lista lista, String q, {int maximo = 20}) {
  final palavras = q.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList()
    ..sort((a, b) => b.length - a.length);
  if (palavras.isEmpty) return const [];
  final t = n.procura;
  final exatos = <int>[], soltos = <int>[];
  // o número da linha conta-se à medida que se avança: nunca se volta atrás
  var linha = 0, contadoAte = 0, i = 0;
  while (exatos.length < maximo) {
    i = t.indexOf(palavras.first, i);
    if (i < 0) break;
    var inicio = i == 0 ? 0 : t.lastIndexOf('\n', i - 1) + 1;
    if (inicio < contadoAte) inicio = contadoAte;
    for (var k = t.indexOf('\n', contadoAte); k >= 0 && k < inicio; k = t.indexOf('\n', k + 1)) {
      linha++;
    }
    contadoAte = inicio;
    final fim = t.indexOf('\n', i);
    final nome = t.substring(inicio, fim);
    if (nome.contains(q)) {
      exatos.add(linha);
    } else if (soltos.length < maximo && palavras.every(nome.contains)) {
      soltos.add(linha);
    }
    i = fim;
  }
  final linhas = [...exatos, ...soltos].take(maximo).toList();
  if (linhas.isEmpty) return const [];
  final nomes = _linhas(n.nomes, linhas), ids = _linhas(n.ids, linhas);
  return [for (final l in linhas) CanalEncontrado(lista, ids[l]!, nomes[l]!, exatos.contains(l))];
}

/// O texto das `quais` linhas de `t`.
Map<int, String> _linhas(String t, List<int> quais) {
  final faltam = [...quais]..sort();
  final r = <int, String>{};
  var linha = 0, inicio = 0;
  for (final q in faltam) {
    while (linha < q) {
      inicio = t.indexOf('\n', inicio) + 1;
      linha++;
    }
    r[q] = t.substring(inicio, t.indexOf('\n', inicio));
  }
  return r;
}

/// Lê os nomes de cada lista só na primeira pesquisa (e outra vez se a cache dela mudar).
class PesquisaCanais {
  PesquisaCanais(this.biblioteca);
  final Biblioteca biblioteca;
  final _guardados = <String, (DateTime, NomesCanais)>{};
  int _pedido = 0;

  /// Os canais com `texto` em todas as listas: primeiro nas que funcionam, depois nas inconclusivas e
  /// por verificar, e no fim nas que não funcionam. `aoAvancar` recebe os resultados à medida que as
  /// listas se leem; um pedido novo (ou [parar]) cala o anterior.
  Future<void> procurar(String texto,
      void Function(List<CanalEncontrado> achados, {required bool acabou}) aoAvancar, {int maximo = 60}) async {
    final meu = ++_pedido;
    final q = semAcentos(texto.trim());
    int ordem(Lista l) => switch (l.ultima?.estado) {
          'funciona' => 0,
          'inconclusivo' => 1,
          null => 2,
          _ => 3,
        };
    final listas = [...biblioteca.listas]..sort((a, b) {
        final o = ordem(a) - ordem(b);
        return o != 0 ? o : a.ordem - b.ordem;
      });
    _guardados.removeWhere((id, _) => biblioteca.porId(id) == null);
    final exatos = <CanalEncontrado>[], soltos = <CanalEncontrado>[];
    for (final l in listas) {
      final n = await _nomes(l.id);
      if (meu != _pedido) return;
      if (n == null) continue;
      final r = procurarNomes(n, l, q, maximo: 8);
      if (r.isEmpty) continue;
      exatos.addAll(r.where((c) => c.exato));
      soltos.addAll(r.where((c) => !c.exato));
      if (exatos.length >= maximo) break;
      aoAvancar([...exatos, ...soltos].take(maximo).toList(), acabou: false);
    }
    aoAvancar([...exatos, ...soltos].take(maximo).toList(), acabou: true);
  }

  void parar() => _pedido++;

  /// Fecha-se a pesquisa: os nomes deixam de ocupar memória.
  void largar() {
    parar();
    _guardados.clear();
  }

  Future<NomesCanais?> _nomes(String id) async {
    final data = await biblioteca.dataCache(id);
    if (data == null) return null;
    final g = _guardados[id];
    if (g != null && g.$1 == data) return g.$2;
    try {
      final n = await _lerNumIsolate(biblioteca.ficheiroCache(id).path);
      _guardados[id] = (data, n);
      return n;
    } catch (_) {
      return null; // uma cache estragada não impede as outras
    }
  }
}

// função de topo: a closure mandada para o isolate não leva o `this`
Future<NomesCanais> _lerNumIsolate(String caminho) => Isolate.run(() => NomesCanais.de(
    ConteudoLista.deJson(jsonDecode(File(caminho).readAsStringSync()) as Map<String, dynamic>)));
