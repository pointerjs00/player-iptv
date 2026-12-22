import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/adicionar.dart';
import 'package:player_iptv/ui/gestor/textos_gestor.dart';
import 'package:player_iptv/ui/verificar/dialogos_gestor.dart';

void main() {
  late Directory pasta;
  setUp(() => pasta = Directory.systemTemp.createTempSync('adicionar'));
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  test('texto do resumo', () {
    expect(ResumoImportacao(encontradas: 3, novas: 2, repetidas: 1).texto, '2 listas novas, 1 já existia.');
    expect(ResumoImportacao(encontradas: 1, novas: 1).texto, '1 lista nova.');
    expect(ResumoImportacao(erros: const ['x']).texto, 'x');
  });

  test('contaManual: cada tipo dá a conta certa ou diz o que falta', () {
    var r = contaManual(FormaLista.portalMac, endereco: 'portal.com:8080/c/', mac: '00-1a-79-ab-cd-ef');
    expect((r.conta!.tipo, r.conta!.endereco, r.conta!.mac), (Tipo.stalker, 'http://portal.com:8080/c/', '00:1A:79:AB:CD:EF'));
    expect(contaManual(FormaLista.portalMac, endereco: 'http://p.com/c/', mac: '00:1A:79:').erro, contains('MAC'));
    expect(contaManual(FormaLista.portalMac, endereco: '', mac: '00:1A:79:00:00:01').erro, contains('portal'));
    r = contaManual(FormaLista.xtreamLink, endereco: 'http://s.com:8080/get.php?username=ana&password=pw&type=m3u');
    expect((r.conta!.tipo, r.conta!.endereco, r.conta!.utilizador, r.conta!.password),
        (Tipo.xtream, 'http://s.com:8080', 'ana', 'pw'));
    expect(contaManual(FormaLista.xtreamLink, endereco: 'http://s.com:8080/').erro, contains('utilizador'));
    r = contaManual(FormaLista.xtreamConta, endereco: 's.com:8080/', utilizador: ' ana ', password: 'pw');
    expect((r.conta!.tipo, r.conta!.endereco, r.conta!.utilizador), (Tipo.xtream, 'http://s.com:8080', 'ana'));
    expect(contaManual(FormaLista.xtreamConta, endereco: 's.com', utilizador: 'ana').erro, contains('palavra-passe'));
    r = contaManual(FormaLista.m3u, endereco: 'https://x.com/l.m3u?a=1');
    expect((r.conta!.tipo, r.conta!.endereco), (Tipo.m3u, 'https://x.com/l.m3u?a=1'));
    expect(contaManual(FormaLista.m3u, endereco: 'ftp://x.com/l.m3u').erro, isNotNull);
    expect(macNormalizado('001a79000001'), '00:1A:79:00:00:01');
  });

  test('importarTexto devolve os ids das novas', () async {
    final b = await AreaGestor.abrir(pasta);
    await b.adicionar([Importada(contaDeLinha('http://a.com/l.m3u')!)]);
    final r = await importarTexto(b, 'http://a.com/l.m3u\nhttp://b.com/l.m3u');
    expect((r.encontradas, r.novas, r.repetidas), (2, 1, 1));
    expect(r.idsNovas, [b.listas.last.id]);
  });

  test('textoResultadoEnvio: contagens do ResumoEnvio, com singular e plural', () {
    expect(textoResultadoEnvio(8, const ResumoEnvio(adicionadas: 5, atualizadas: 3, removidas: 2)),
        '8 listas enviadas para Ver TV · 5 novas, 3 atualizadas, 2 removidas');
    expect(textoResultadoEnvio(1, const ResumoEnvio(adicionadas: 1, removidas: 1), aDecorrer: 1),
        '1 lista enviada para Ver TV · 1 nova, 1 removida · 1 ainda a verificar');
    expect(textoResultadoEnvio(2, const ResumoEnvio(atualizadas: 1)),
        '2 listas enviadas para Ver TV · 1 atualizada');
    expect(textoResultadoEnvio(2, const ResumoEnvio(), aDecorrer: 3),
        '2 listas enviadas para Ver TV · já lá estavam iguais · 3 ainda a verificar');
  });

  test('ficheiros/colar entram no Gestor e não no Player', () async {
    final bib = await Biblioteca.abrir(pasta);
    final area = await AreaGestor.abrir(pasta);
    expect((await importarTexto(area, 'http://x.com/l.m3u\nhttp://y.com/l.m3u')).texto, '2 listas novas.');
    expect(area.listas, hasLength(2));
    expect(bib.listas, isEmpty);
  });

  test('os textos da verificação: estimativa em minutos ou segundos, e o canal a testar', () {
    expect(textoEstimativa(const Duration(minutes: 3)), 'faltam cerca de 3 min');
    expect(textoEstimativa(const Duration(seconds: 40)), 'faltam cerca de 40 s');
    expect(textoEstimativa(const Duration(seconds: 33)), 'faltam cerca de 40 s');
    expect(textoEstimativa(const Duration(seconds: 65)), 'falta cerca de 1 min');
    expect(textoEstimativa(Duration.zero), 'está quase');
    expect(textoPasso('canal 2/3 · a abrir o stream'), 'A testar canal 2 de 3');
    expect(textoPasso('a resolver o DNS'), 'A resolver o DNS');
  });

  test('há quanto tempo: minutos, horas, ontem, dias e a data', () {
    final agora = DateTime(2026, 3, 10, 20);
    String h(Duration d) => haQuanto(agora.subtract(d), agora);
    expect(
        [for (final d in [Duration.zero, const Duration(minutes: 5), const Duration(hours: 3), const Duration(hours: 21), const Duration(days: 4), const Duration(days: 40)]) h(d)],
        ['agora', 'há 5 min', 'há 3 h', 'ontem', 'há 4 dias', '29/01/2026']);
  });
}
