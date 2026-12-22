import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/modelo/origem.dart';
import 'package:player_iptv/ui/adicionar.dart';

final class _Ficheiro extends PlatformFile {
  _Ficheiro(this.f);
  final File f;
  @override
  String get name => 'minhas.txt';
  @override
  Uri get uri => f.uri;
  @override
  Future<Uint8List> readAsBytes() => f.readAsBytes();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  final data = DateTime.utc(2026, 12, 21, 20, 30);
  final site = Origem(TipoOrigem.site, data, nome: 'blog.pt');
  final telegram = Origem(TipoOrigem.telegram, data, nome: '@canal');
  Conta conta(String h) => contaDeLinha('http://$h.com/l.m3u')!;

  test('ida e volta do JSON; sem nome não o escreve', () {
    final j = jsonDecode(jsonEncode(site.paraJson()));
    expect(j, {'tipo': 'site', 'data': '2026-12-21T20:30:00.000Z', 'nome': 'blog.pt'});
    final o = Origem.deJson(j)!;
    expect((o.tipo, o.data.toUtc(), o.nome), (TipoOrigem.site, data, 'blog.pt'));
    expect(Origem(TipoOrigem.texto, data).paraJson().containsKey('nome'), isFalse);
  });

  test('o que não se reconhece dá null e a lista abre na mesma', () {
    for (final mau in [null, 'x', {'tipo': 'marte', 'data': '2026-12-21'}, {'tipo': 'site', 'data': 'ontem'}, {'tipo': 'site'}]) {
      expect(Origem.deJson(mau), isNull);
    }
    final j = Lista(id: 'a', ordem: 1, conta: conta('a')).paraJson()..['origem'] = {'tipo': 'marte'};
    expect(Lista.deJson(j)!.origem, isNull);
  });

  test('sem origem, o JSON da lista fica como antes', () {
    expect(Lista(id: 'a', ordem: 1, conta: conta('a')).paraJson().containsKey('origem'), isFalse);
  });

  test('de um site guarda-se só o host, nunca o utilizador e a palavra-passe', () {
    final o = Origem.doSite('https://ana:segredo@blog.pt:8080/listas?token=abc');
    expect((o.tipo, o.nome), (TipoOrigem.site, 'blog.pt'));
  });

  group('nas coleções', () {
    late Directory pasta;
    late Biblioteca b;
    late AreaGestor g;
    setUp(() async {
      pasta = Directory.systemTemp.createTempSync('origem');
      b = await Biblioteca.abrir(pasta);
      g = await AreaGestor.abrir(pasta);
    });
    tearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });

    test('a primeira origem fica; uma repetida só a dá se faltar; e grava-se', () async {
      await g.adicionar([Importada(conta('a'), null, site), Importada(conta('b'))]);
      await g.adicionar([Importada(conta('a'), null, telegram), Importada(conta('b'), null, telegram)]);
      expect(g.listas.map((l) => l.origem?.nome), ['blog.pt', '@canal']);
      expect((await AreaGestor.abrir(pasta)).listas.map((l) => l.origem?.nome), ['blog.pt', '@canal']);
      await b.adicionar([Importada(conta('a')), Importada(conta('c'), null, site)]);
      await b.adicionar([Importada(conta('a'), null, site)]);
      expect(b.listas.map((l) => l.origem?.nome), ['blog.pt', 'blog.pt']);
    });

    test('de Ver TV: a que a lista já tinha, senão «Ver TV»', () async {
      await b.adicionar([Importada(conta('a'), null, site), Importada(conta('b'))]);
      await g.importarDoPlayer(b);
      expect(g.listas.map((l) => l.origem?.tipo), [TipoOrigem.site, TipoOrigem.verTv]);
    });

    test('ao enviar, a origem vai para Ver TV pela mesma regra; «Ver TV» não é origem lá', () async {
      await b.adicionar([Importada(conta('a')), Importada(conta('b'), null, telegram), Importada(conta('d'))]);
      await g.importarDoPlayer(b);
      await g.adicionar([Importada(conta('c'), null, site)]);
      await b.receber(g.listas, ModoEnvio.adicionar);
      expect(b.listas.map((l) => l.origem?.nome), [null, '@canal', null, 'blog.pt']);
    });

    test('restaurar traz a origem se faltar; editar para outra conta apaga-a', () {
      final semOrigem = Lista(id: 'x', ordem: 1, conta: conta('a'));
      final comOrigem = Lista(id: 'y', ordem: 1, conta: conta('a'), origem: site);
      expect(planearRestauro([semOrigem], [comOrigem], substituir: false).listas.single.origem?.nome, 'blog.pt');
      expect(planearRestauro([semOrigem], [comOrigem], substituir: true).listas.single.origem?.nome, 'blog.pt');
    });

    test('editar para outra conta apaga a origem; mudar só o nome não', () async {
      await b.adicionar([Importada(conta('a'), null, site)]);
      final l = b.listas.single;
      await b.editar(l.id, l.conta, nomeProprio: 'Sala');
      expect(l.origem, isNotNull);
      await b.editar(l.id, conta('z'));
      expect(l.origem, isNull);
    });

    test('ficheiro (só o nome, sem pasta) e texto colado', () async {
      final f = File('${pasta.path}${Platform.pathSeparator}minhas.txt')..writeAsStringSync('http://a.com/l.m3u');
      await importarEscolhidos(g, [_Ficheiro(f)]);
      await importarTexto(g, 'http://b.com/l.m3u');
      await importarConta(g, conta('c'));
      expect([for (final l in g.listas) (l.origem?.tipo, l.origem?.nome)],
          [(TipoOrigem.ficheiro, 'minhas.txt'), (TipoOrigem.texto, ''), (TipoOrigem.texto, '')]);
    });
  });
}
