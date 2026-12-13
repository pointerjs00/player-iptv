/// A grelha da Vodafone: os programas de um canal num dia, do guia TV do site (CDN pública, sem
/// chave). Substitui a grelha da MEO, que recusa os pedidos.
///   `https://cdn.pt.vtv.vodafone.com/epg/<id do canal>/AAAA/MM/DD/<bloco>`
/// Cada dia (de Lisboa) vem em quatro blocos de seis horas: 00-06, 06-12, 12-18 e 18-00. Os
/// programas estão em `result.objects[]`, com `name`, `startDate` e `endDate` (segundos Unix).
/// Dá sete dias à frente. Não marca o direto na DAZN; a Sport TV escreve «(Live)» e a BTV
/// «(Direto)». Ficam de fora os programas que não são jogos (ver [lerTitulo]).
library;

import 'dart:convert';

import '../catalogo.dart';
import '../cliente_desporto.dart';
import '../modelo.dart';
import '../nomes.dart';

const _base = 'https://cdn.pt.vtv.vodafone.com/epg';
const _blocos = ['00-06', '06-12', '12-18', '18-00'];

/// Quantos canais se pedem ao mesmo tempo (quatro pedidos cada).
const _canaisDeCadaVez = 6;

DateTime? _unix(Object? s) =>
    s is num ? DateTime.fromMillisecondsSinceEpoch(s.toInt() * 1000, isUtc: true) : null;

/// As emissões de `canal` num bloco da grelha (`texto`, a resposta da CDN).
List<Emissao> lerGrelhaVodafone(String texto, CanalTv canal) {
  try {
    final j = jsonDecode(texto);
    final res = j is Map ? j['result'] : null;
    final objs = res is Map ? res['objects'] : null;
    if (objs is! List) return const [];
    final r = <Emissao>[];
    for (final p in objs.whereType<Map>()) {
      final titulo = '${p['name'] ?? ''}'.trim();
      final inicio = _unix(p['startDate']), fim = _unix(p['endDate']);
      if (inicio == null || fim == null) continue;
      final t = lerTitulo(titulo);
      if (t == null) continue;
      r.add(Emissao(
        canal: canal.id,
        inicio: inicio,
        fim: fim,
        titulo: titulo,
        // sem marca a Vodafone não diz (a DAZN nunca marca)
        direto: t.direto ? true : null,
        origem: 'vodafone',
        modalidade: t.modalidade,
        evento: t.competicao,
      ));
    }
    return r;
  } catch (_) {
    return const [];
  }
}

/// A grelha de `canal` no dia `dia` (dia de calendário em Lisboa). Um bloco que falha não tira
/// os outros; só se falharem todos é que a grelha falhou.
Future<Lido<List<Emissao>>> grelhaVodafone(ClienteDesporto c, CanalTv canal, DateTime dia,
    {bool soCache = false}) async {
  final id = canal.vodafone;
  if (id == null) return const Lido(<Emissao>[]);
  final data = diaTexto(dia, '/');
  Object? erro;
  final lidos = (await Future.wait([
    for (final b in _blocos)
      c
          .texto('vodafone-$id-${diaTexto(dia)}-$b', Uri.parse('$_base/$id/$data/$b'), Validade.vodafone,
              soCache: soCache)
          .then<Lido<List<Emissao>>?>((r) => Lido.de(r, (t) => lerGrelhaVodafone(t, canal), const <Emissao>[]))
          .catchError((Object e) {
        erro ??= e;
        return null;
      }),
  ]))
      .nonNulls
      .toList();
  if (lidos.isEmpty && erro != null) throw erro!;
  return _juntar(lidos);
}

/// As grelhas de todos os canais do catálogo no dia `dia`. Só falha se falharem todos os canais.
Future<Lido<List<Emissao>>> grelhasVodafone(ClienteDesporto c, DateTime dia, {bool soCache = false}) async {
  final canais = [for (final k in catalogoCanais) if (k.vodafone != null) k];
  final lidos = <Lido<List<Emissao>>>[];
  Object? erro;
  for (var i = 0; i < canais.length; i += _canaisDeCadaVez) {
    final lote = canais.skip(i).take(_canaisDeCadaVez);
    lidos.addAll((await Future.wait([
      for (final k in lote)
        grelhaVodafone(c, k, dia, soCache: soCache).then<Lido<List<Emissao>>?>((l) => l).catchError((Object e) {
          erro ??= e;
          return null;
        }),
    ]))
        .nonNulls);
  }
  if (lidos.isEmpty && erro != null) throw erro!;
  return _juntar(lidos);
}

Lido<List<Emissao>> _juntar(List<Lido<List<Emissao>>> lidos) {
  DateTime? data;
  for (final l in lidos) {
    final d = l.data;
    if (d != null && (data == null || d.isBefore(data))) data = d;
  }
  return Lido([for (final l in lidos) ...l.dados], data: data, velho: lidos.any((l) => l.velho));
}
