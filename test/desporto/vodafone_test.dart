import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/desporto/armazem_desporto.dart';
import 'package:player_iptv/desporto/casador.dart';
import 'package:player_iptv/desporto/catalogo.dart';
import 'package:player_iptv/desporto/cliente_desporto.dart';
import 'package:player_iptv/desporto/fontes/espn.dart';
import 'package:player_iptv/desporto/fontes/vodafone.dart';
import 'package:player_iptv/desporto/modelo.dart';
import 'package:player_iptv/desporto/nomes.dart';

/// A grelha da Vodafone (CDN pública do guia TV), com respostas reais de 13/12/2026: a DAZN 1
/// (12-18 e 18-00) e a Sport TV 1 (18-00).
void main() {
  String resposta(String n) => File('test/desporto/respostas/$n').readAsStringSync();
  final dazn12 = resposta('vodafone-8829-20261213-12-18.json');
  final dazn18 = resposta('vodafone-8829-20261213-18-00.json');
  final spt18 = resposta('vodafone-2729-20261213-18-00.json');
  final por1 = resposta('espn-futebol-por1-20261213.json');
  final dazn1 = canalPorId('dazn1')!, sporttv1 = canalPorId('sporttv1')!;

  Jogo jogo(String casa, String fora, DateTime inicio, {String comp = 'premier-league'}) => Jogo(
      id: 'espn:x:$casa', desporto: Desporto.futebol, competicaoId: comp, casa: casa, fora: fora, inicio: inicio);

  group('títulos da Vodafone', () {
    test('«Casa x Fora: Competição» e «(Live)»', () {
      final t = lerTitulo('FC Porto x Estrela da Amadora: Liga Portugal Betclic (Live)')!;
      expect((t.casa, t.fora, t.competicao, t.direto), ('FC Porto', 'Estrela da Amadora', 'Liga Portugal Betclic', true));
      final m = lerTitulo('Mainz 05 x Freiburg: Bundesliga')!;
      expect((m.casa, m.fora, m.competicao, m.direto), ('Mainz 05', 'Freiburg', 'Bundesliga', false));
    });

    test('rescaldos, aquecimentos e resumos não são o jogo', () {
      expect(lerTitulo('FC Porto x Estrela da Amadora - Liga Portugal Betclic - Rescaldo (Live)'), isNull);
      expect(lerTitulo('Liga Portugal Betclic Antevisão - O Aquecimento (Live)'), isNull);
      expect(lerTitulo('Gil Vicente FC x Sporting CP: Liga Portugal Betclic (Long Summary)'), isNull);
      // o programa de estúdio da Sport TV+, o minuto a minuto do Porto Canal e o relato da Sporting TV
      expect(lerTitulo('FC Porto x Estrela da Amadora - Jogo Grande (Live)'), isNull);
      expect(lerTitulo('FC Porto x CF Estrela Amadora: Liga Portugal (Ao Minuto) - Universo Porto'), isNull);
      expect(lerTitulo('FC Porto x CF Estrela Amadora: Liga Portugal (Pré Match) - Universo Porto'), isNull);
      expect(lerTitulo('Sporting CP x Atlético CP: Taça de Portugal (Relato)'), isNull);
      expect(lerTitulo('Sporting x Atlético: Taça de Portugal'), isNotNull);
    });
  });

  test('cada canal do catálogo tem o id da Vodafone', () {
    for (final c in catalogoCanais) {
      expect(c.vodafone, isNotNull, reason: c.id);
    }
    expect({for (final c in catalogoCanais) c.vodafone}, hasLength(catalogoCanais.length));
  });

  test('a grelha da DAZN 1: os jogos, em UTC, sem os programas que não são jogos', () {
    final es = lerGrelhaVodafone(dazn18, dazn1);
    final cp = es.singleWhere((e) => e.titulo.startsWith('Crystal Palace'));
    expect(cp.canal, 'dazn1');
    expect(cp.origem, 'vodafone');
    expect(cp.inicio, DateTime.utc(2026, 12, 13, 19));
    expect(cp.fim, DateTime.utc(2026, 12, 13, 21));
    expect(cp.direto, isNull, reason: 'a DAZN não marca o direto');
    expect(lerGrelhaVodafone('não é json', dazn1), isEmpty);
  });

  test('a Sport TV 1: o FC Porto x Estrela (Live) da ESPN fica Confirmado', () {
    final j = lerFutebolEspn(por1, 'por.1', 'liga-portugal').firstWhere((j) => j.casa == 'FC Porto');
    final t = casar([j], lerGrelhaVodafone(spt18, sporttv1));
    expect(t.single.canal, 'sporttv1');
    expect(t.single.confianca, Confianca.confirmado);
    expect(t.single.origem, 'vodafone');
  });

  test('a DAZN 1: o jogo à hora fica Provável; a repetição da noite não conta', () {
    final es = [...lerGrelhaVodafone(dazn12, dazn1), ...lerGrelhaVodafone(dazn18, dazn1)];
    final cp = jogo('Crystal Palace', 'Manchester United', DateTime.utc(2026, 12, 13, 19));
    final br = jogo('Brighton & Hove Albion', 'Everton', DateTime.utc(2026, 12, 13, 14));
    final t = casar([cp, br], es);
    expect(t.map((t) => (t.jogoId, t.canal, t.confianca)), unorderedEquals([
      (cp.id, 'dazn1', Confianca.provavel),
    ]), reason: 'o Brighton x Everton das 14:00 não está na DAZN 1; o das 21:00 é repetição');
  });

  group('grelhaVodafone', () {
    late Directory pasta;
    setUp(() => pasta = Directory.systemTemp.createTempSync('vodafone'));
    tearDown(() => pasta.deleteSync(recursive: true));

    Future<ClienteDesporto> cliente(Future<String> Function(Uri u) obter) async => ClienteDesporto(
        await ArmazemDesporto.abrir(pasta),
        agora: () => DateTime.utc(2026, 12, 13, 12),
        obter: (u, _) => obter(u));

    test('pede os quatro blocos do dia de Lisboa e junta-os', () async {
      final pedidos = <String>[];
      final c = await cliente((u) async {
        pedidos.add(u.path);
        if (u.path.endsWith('/12-18')) return dazn12;
        if (u.path.endsWith('/18-00')) return dazn18;
        return '{"result":{"objects":[]}}';
      });
      final es = (await grelhaVodafone(c, dazn1, DateTime(2026, 12, 13))).dados;
      expect(pedidos, unorderedEquals([
        for (final b in ['00-06', '06-12', '12-18', '18-00']) '/epg/8829/2026/12/13/$b',
      ]));
      expect(es.map((e) => e.titulo), containsAll([
        'Arsenal x AFC Bournemouth - Premier League',
        'Crystal Palace x Manchester United - Premier League',
      ]));
    });

    test('um bloco que falha não tira os outros; se falharem todos, falha', () async {
      var todos = false;
      final c = await cliente((u) async {
        if (todos || !u.path.endsWith('/18-00')) throw const SocketException('sem rede');
        return dazn18;
      });
      expect((await grelhaVodafone(c, dazn1, DateTime(2026, 12, 13))).dados, isNotEmpty);
      todos = true;
      await expectLater(grelhaVodafone(c, dazn1, DateTime(2026, 12, 14)), throwsA(isA<SocketException>()));
    });

    test('grelhasVodafone: todos os canais do catálogo', () async {
      final canais = <String>{};
      final c = await cliente((u) async {
        canais.add(u.pathSegments[1]);
        return u.pathSegments[1] == '2729' && u.path.endsWith('/18-00') ? spt18 : '{"result":{"objects":[]}}';
      });
      final es = (await grelhasVodafone(c, DateTime(2026, 12, 13))).dados;
      expect(canais, {for (final c in catalogoCanais) '${c.vodafone}'});
      expect(es.map((e) => e.canal).toSet(), {'sporttv1'});
    });
  });
}
