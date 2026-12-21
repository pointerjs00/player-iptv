import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/desporto/armazem_desporto.dart';
import 'package:player_iptv/desporto/cliente_desporto.dart';
import 'package:player_iptv/desporto/modelo.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/desporto/servico_jogos.dart';
import 'package:flutter/foundation.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/desporto/fontes/epg_listas.dart';
import 'package:player_iptv/desporto/onde_ver.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';

class _Fontes extends ChangeNotifier implements FontesDosCanais {
  _Fontes(this.porCanal);
  final Map<String, List<FonteCanal>> porCanal;
  int atualizacoes = 0;
  @override
  List<FonteCanal> fontes(String canalTv) => porCanal[canalTv] ?? const [];
  @override
  int get listasSemCache => 0;
  @override
  Future<void> atualizar() async => atualizacoes++;
}

/// O serviço que junta os jogos da ESPN com as grelhas, com um cliente HTTP falso que responde
/// com as respostas gravadas de 27/11/2026. O futebol desse dia (`espn-futebol-20261127.json`,
/// liga → resposta) foi passado para o formato da ESPN a partir da resposta gravada do FotMob, para
/// casar com a grelha da Sport TV do mesmo dia.
void main() {
  String resposta(String n) => File('test/desporto/respostas/$n').readAsStringSync();
  final futebol27 = resposta('espn-futebol-20261127.json');
  final sporttv = resposta('sporttv-guia.html');
  final nba = resposta('espn-nba-20261127.json');
  final fpb = resposta('fpb-calendario.html');
  final dia27 = DateTime(2026, 11, 27), dia28 = DateTime(2026, 11, 28);

  late Directory pasta;
  late DateTime agora;
  late List<Uri> pedidos;
  late Set<String> semRede; // anfitriões que falham

  /// A grelha da Vodafone (por omissão, vazia).
  late String Function(Uri u) vodafone;
  late ServicoJogos servico;

  /// O futebol de 27/11 que a ESPN dá agora, liga → resposta (os testes do ao vivo mudam-no).
  late String futebolAgora;

  Future<String> obter(Uri u, Map<String, String> _) async {
    pedidos.add(u);
    if (semRede.contains(u.host) || semRede.contains('*')) throw const SocketException('sem rede');
    if (u.host.contains('sporttv')) return sporttv;
    if (u.host.contains('espn')) {
      if (u.queryParameters['dates'] != '20261127') return '{"events":[]}';
      if (u.path.contains('/nba/')) return nba;
      final liga = RegExp(r'/soccer/([^/]+)/').firstMatch(u.path)?.group(1);
      final r = (jsonDecode(futebolAgora) as Map<String, dynamic>)[liga];
      return r == null ? '{"events":[]}' : jsonEncode(r);
    }
    if (u.host.contains('fpb')) return fpb;
    if (u.host.contains('vodafone')) return vodafone(u);
    throw StateError('pedido inesperado: ${u.host}');
  }

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('servico_jogos');
    agora = DateTime.utc(2026, 11, 27, 19);
    pedidos = [];
    semRede = {};
    futebolAgora = futebol27;
    vodafone = (_) => '{"result":{"objects":[]}}';
    final armazem = await ArmazemDesporto.abrir(pasta);
    final prefs = await PreferenciasJogos.abrir(pasta);
    servico = ServicoJogos(ClienteDesporto(armazem, obter: obter, agora: () => agora), prefs);
  });
  tearDown(() => pasta.deleteSync(recursive: true));

  JogoComCanais jogo(List<JogoComCanais> js, String casa) => js.singleWhere((j) => j.jogo.casa == casa);

  test('ao vivo: só os jogos a decorrer mudam (resultado e minuto), os canais ficam', () async {
    await servico.carregar(dia27);
    final antes = jogo(servico.jogos(FiltroJogos(dia27, soComCanal: false)), 'Marítimo');
    expect(antes.jogo.resultado, '2–1');
    expect(antes.canais, isNotEmpty);
    futebolAgora = futebol27.replaceFirst('"score": "2"', '"score": "3"').replaceAll("67'", "80'");
    agora = agora.add(ServicoJogos.intervaloAoVivo + const Duration(seconds: 1));
    pedidos.clear();
    await servico.atualizarAoVivo(dia27);
    final depois = jogo(servico.jogos(FiltroJogos(dia27, soComCanal: false)), 'Marítimo');
    expect(depois.jogo.resultado, '3–1');
    expect(depois.jogo.minuto, contains('80'));
    expect(depois.canais.map((t) => t.canal), antes.canais.map((t) => t.canal));
    expect(pedidos.map((u) => u.host).toSet(), {'site.api.espn.com'}, reason: 'só a fonte dos jogos a decorrer');
  });

  test('ao vivo: sem jogos a decorrer não pede nada', () async {
    servico.definir(dia27, [
      JogoComCanais(Jogo(id: 'espn:por.1:5887690', desporto: Desporto.futebol, competicaoId: 'liga-portugal',
          casa: 'Moreirense', fora: 'Santa Clara', inicio: DateTime.utc(2026, 11, 27, 20)), const []),
    ]);
    await servico.atualizarAoVivo(dia27);
    expect(pedidos, isEmpty);
  });

  test('ao vivo: um jogo que já devia ter começado também se pede (o primeiro do dia passa a «ao vivo»)', () async {
    servico.definir(dia27, [
      for (final (id, casa, hora) in [('1', 'Já começou', 18), ('2', 'Mais logo', 22)])
        JogoComCanais(Jogo(id: 'espn:por.1:$id', desporto: Desporto.futebol, competicaoId: 'liga-portugal',
            casa: casa, fora: 'X', inicio: DateTime.utc(2026, 11, 27, hora)), const []),
    ]);
    await servico.atualizarAoVivo(dia27);
    expect(pedidos, isNotEmpty);
    expect(pedidos.every((u) => u.path.contains('/por.1/')), isTrue, reason: 'só a liga desse jogo: $pedidos');
    // um que ficou «agendado» muito depois da hora (a fonte não o atualizou) deixa de se pedir
    pedidos.clear();
    agora = DateTime.utc(2026, 11, 28, 8);
    await servico.atualizarAoVivo(dia27);
    expect(pedidos, isEmpty);
  });

  test('um dia carregado há mais tempo do que a validade precisa de se carregar outra vez', () async {
    expect(servico.precisaCarregar(dia27), isTrue, reason: 'nunca carregado');
    await servico.carregar(dia27);
    expect(servico.precisaCarregar(dia27), isFalse);
    agora = agora.add(Validade.espnHoje + const Duration(minutes: 1));
    expect(servico.precisaCarregar(dia27), isTrue);
  });

  test('vários dias: carrega só os que faltam, e os jogos de uma competição vêm de todos, pela hora', () async {
    await servico.carregar(dia27);
    pedidos.clear();
    await servico.carregarDias([dia27, dia28]);
    expect(servico.temDia(dia28), isTrue);
    expect(pedidos.where((u) => u.path.contains('/soccer/')).map((u) => u.queryParameters['dates']).toSet(),
        {'20261128'}, reason: 'o dia 27 já estava');
    final js = servico.jogosDaCompeticao('liga-portugal', [dia27, dia28], soComCanal: false);
    expect(js.map((j) => j.jogo.casa), ['Marítimo', 'Moreirense']);
    expect(servico.jogosDaCompeticao('liga-portugal', [dia27], soComCanal: false).map((j) => j.jogo.casa), ['Marítimo'],
        reason: 'só os dias pedidos (o Moreirense é às 15:30 de 28/11 em Lisboa)');
  });

  test('fase 2: a NBA (ESPN) e a Liga Betclic (FPB) entram nos jogos do dia', () async {
    await servico.carregar(dia28);
    final js28 = servico.jogos(FiltroJogos(dia28, soComCanal: false));
    expect(js28.where((j) => j.jogo.competicaoId == 'nba').map((j) => j.jogo.casa), contains('Indiana Pacers'));
    final dia5 = DateTime(2026, 12, 5);
    await servico.carregar(dia5);
    final js5 = servico.jogos(FiltroJogos(dia5, soComCanal: false));
    expect(js5.map((j) => j.jogo.casa), contains('SC Braga'));
    expect(servico.estado.falhas, isEmpty);
  });

  test('com a ESPN em baixo, o resto aparece e o estado diz que a ESPN falhou', () async {
    semRede = {'site.api.espn.com'};
    final dia5 = DateTime(2026, 12, 5);
    await servico.carregar(dia5);
    expect(servico.estado.falhas, {FonteJogos.espn});
    expect(nomeFonte(FonteJogos.espn), 'ESPN');
    expect(servico.jogos(FiltroJogos(dia5, soComCanal: false)).map((j) => j.jogo.casa), contains('SC Braga'));
  });

  test('com a Sport TV a dar erro, os jogos aparecem e o estado diz que a Sport TV falhou', () async {
    semRede = {'www.sporttv.pt'};
    await servico.carregar(dia27);
    expect(servico.estado.carga, Carga.pronto);
    expect(servico.estado.falhas, {FonteJogos.sportTv});
    expect(nomeFonte(FonteJogos.sportTv), 'Sport TV');
    final js = servico.jogos(FiltroJogos(dia27, soComCanal: false));
    expect(js.map((j) => j.jogo.casa), contains('Marítimo'));
  });

  test('com a Sport TV em baixo, o canal vem da grelha da Vodafone; se a Vodafone falhar, o estado diz', () async {
    semRede = {'www.sporttv.pt'};
    final inicio = DateTime.utc(2026, 11, 27, 20, 5).millisecondsSinceEpoch ~/ 1000;
    vodafone = (u) => u.path == '/epg/2729/2026/11/27/18-00'
        ? '{"result":{"objects":[{"name":"Marítimo x CD Nacional: Liga Portugal Betclic (Live)",'
            '"startDate":$inicio,"endDate":${inicio + 7200}}]}}'
        : '{"result":{"objects":[]}}';
    await servico.carregar(dia27);
    final m = jogo(servico.jogos(FiltroJogos(dia27, soComCanal: false)), 'Marítimo');
    expect(m.canais.map((t) => (t.canal, t.confianca, t.origem)), contains(('sporttv1', Confianca.confirmado, 'vodafone')));

    semRede = {'cdn.pt.vtv.vodafone.com'};
    await servico.carregar(DateTime(2026, 11, 29));
    expect(servico.estado.falhas, {FonteJogos.vodafone});
    expect(nomeFonte(FonteJogos.vodafone), 'Vodafone');
  });

  test('o futebol da ESPN casa com a grelha da Sport TV', () async {
    await servico.carregar(dia27);
    final m = jogo(servico.jogos(FiltroJogos(dia27, soComCanal: false)), 'Marítimo');
    expect(m.canais.map((t) => t.canal), contains('sporttv1'));
  });

  test('sem rede e com a cache de há 2 h: os jogos ficam, marcados como velhos com a data', () async {
    await servico.carregar(dia27);
    expect(servico.estado.velho, isFalse);
    final antes = servico.jogos(FiltroJogos(dia27, soComCanal: false)).length;
    agora = agora.add(const Duration(hours: 2));
    semRede = {'*'};
    await servico.carregar(dia27);
    expect(servico.estado.falhas, isEmpty, reason: 'havia cache: não é uma falha');
    expect(servico.estado.velho, isTrue);
    expect(servico.estado.velhoDesde, DateTime.utc(2026, 11, 27, 19));
    expect(servico.jogos(FiltroJogos(dia27, soComCanal: false)), hasLength(antes));
  });

  test('os filtros: só com canal, só em direto, por competição e por desporto', () async {
    await servico.carregar(dia27);
    final todos = servico.jogos(FiltroJogos(dia27, soComCanal: false));
    final comCanal = servico.jogos(FiltroJogos(dia27));
    expect(comCanal.length, lessThan(todos.length));
    expect(comCanal.every((j) => j.canais.isNotEmpty), isTrue);
    final direto = servico.jogos(FiltroJogos(dia27, soDireto: true, soComCanal: false));
    expect(direto, isNotEmpty);
    expect(direto.every((j) => j.jogo.aDecorrer), isTrue);
    expect(direto.map((j) => j.jogo.casa), contains('Marítimo'));
    final liga = servico.jogos(FiltroJogos(dia27, competicoes: {'liga-portugal'}, soComCanal: false));
    expect(liga, isNotEmpty);
    expect(liga.every((j) => j.jogo.competicaoId == 'liga-portugal'), isTrue);
    expect(servico.jogos(FiltroJogos(dia27, desporto: Desporto.tenis, soComCanal: false)), isEmpty);
    expect(servico.jogos(FiltroJogos(dia28, soComCanal: false)), isEmpty, reason: 'dia ainda não carregado');
    // pela hora
    final horas = todos.map((j) => j.jogo.inicio).toList();
    expect(horas, [...horas]..sort());
  });

  test('a pesquisa por equipa: parte do nome, sem acentos nem maiúsculas, nas duas equipas', () async {
    await servico.carregar(dia27);
    List<String> casas(String q) =>
        [for (final j in servico.jogos(FiltroJogos(dia27, soComCanal: false, equipa: q))) j.jogo.casa];
    expect(casas('maritimo'), ['Marítimo']);
    expect(casas('NACION'), ['Marítimo'], reason: 'também a equipa de fora');
    expect(casas('  '), hasLength(servico.jogos(FiltroJogos(dia27, soComCanal: false)).length));
    expect(casas('zzz'), isEmpty);
  });

  test('por competição: pela ordem do catálogo, e os jogos de cada uma pela hora', () async {
    await servico.carregar(dia27);
    final grupos = agruparPorCompeticao(servico.jogos(FiltroJogos(dia27, soComCanal: false)));
    final ids = [for (final g in grupos) g.competicao.id];
    expect(ids.first, 'liga-portugal');
    expect(ids.toSet(), hasLength(ids.length), reason: 'uma vez cada');
    for (final g in grupos) {
      expect(g.jogos.every((j) => j.jogo.competicaoId == g.competicao.id), isTrue);
      final horas = [for (final j in g.jogos) j.jogo.inicio];
      expect(horas, [...horas]..sort());
    }
  });

  test('o guia das listas junta os canais que só as listas têm; se falhar, o estado diz', () async {
    final prefs = await PreferenciasJogos.abrir(pasta);
    final lista = Lista(id: '9', ordem: 9, conta: Conta('x', Tipo.xtream, 'http://x.invalido', utilizador: 'u', password: 'p'));
    final fontes = _Fontes({'canal11': [FonteCanal(lista, const Canal(id: '511', nome: 'CANAL 11', grupo: 'PT'), canalTv: 'canal11')]});
    var falhar = false;
    Future<List<ProgramaEpg>> obterEpg(Conta c, Canal canal, DateTime d) async {
      if (falhar) throw const SocketException('não respondeu');
      return [
        (inicio: DateTime.utc(2026, 11, 27, 19, 55), fim: DateTime.utc(2026, 11, 27, 22),
            titulo: 'Futebol: Nottingham Forest x Chelsea - Premier League (Direto)'),
      ];
    }

    Future<ServicoJogos> novo(Directory p) async => ServicoJogos(
        ClienteDesporto(await ArmazemDesporto.abrir(p), obter: obter, agora: () => agora), prefs,
        fontes: fontes, obterEpg: obterEpg);
    final s = await novo(pasta);
    await s.carregar(dia27);
    expect(fontes.atualizacoes, 1, reason: 'o índice dos canais atualiza-se antes');
    final forest = s.jogos(FiltroJogos(dia27, soComCanal: false)).singleWhere((j) => j.jogo.casa == 'Nottingham Forest');
    expect(forest.canais.map((t) => (t.canal, t.confianca)), contains(('canal11', Confianca.provavel)));

    falhar = true;
    final outra = Directory.systemTemp.createTempSync('servico_jogos2');
    addTearDown(() => outra.deleteSync(recursive: true));
    final s2 = await novo(outra);
    await s2.carregar(dia27);
    expect(s2.estado.falhas, {FonteJogos.listas});
    expect(s2.jogos(FiltroJogos(dia27, soComCanal: false)), isNotEmpty);
  });

  test('mudar de dia e voltar não pede de novo o que está na cache', () async {
    await servico.carregar(dia27);
    await servico.carregar(dia28);
    final n = pedidos.length;
    await servico.carregar(dia27);
    expect(pedidos.length, n, reason: 'tudo do dia 27 ainda vale');
    expect(servico.jogos(FiltroJogos(dia27, soComCanal: false)), isNotEmpty);
  });

  test('em dados móveis, sem forçar, nada vai à rede', () async {
    final armazem = await ArmazemDesporto.abrir(pasta);
    final prefs = await PreferenciasJogos.abrir(pasta);
    final movel = ServicoJogos(ClienteDesporto(armazem, obter: obter, agora: () => agora), prefs,
        emDadosMoveis: () async => true);
    await movel.carregar(dia27);
    expect(pedidos, isEmpty);
    await movel.carregar(dia27, forcar: true);
    expect(pedidos.map((u) => u.host).toSet(),
        containsAll(['site.api.espn.com', 'www.sporttv.pt', 'cdn.pt.vtv.vodafone.com']));
  });
}
