import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/guia/programa.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/canais_do_grupo.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';

import 'ajuda_dpad.dart';

/// O destaque grande de Ver TV.
final _agora = DateTime(2026, 11, 27, 21, 30);
final _s = _agora.millisecondsSinceEpoch ~/ 1000;

const _canais = [
  Canal(id: 'a', nome: 'RTP 1', grupo: 'PT'),
  Canal(id: 't', nome: '### ES ###', grupo: 'ES'),
  Canal(id: 'b', nome: 'SIC', grupo: 'PT'),
  Canal(id: 'c', nome: 'Antena 3', grupo: 'ES'),
  Canal(id: 'd', nome: 'Benfica TV', grupo: 'PT'),
];

void main() {
  late Biblioteca bib;
  late Directory pasta;
  final abertos = <String>[];

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('destaque');
    bib = await Biblioteca.abrir(pasta);
    abertos.clear();
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  Future<void> assentar(WidgetTester t) async {
    for (var i = 0; i < 12; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await t.pump();
    }
    await t.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester t, {bool cache = true}) async {
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      final l = bib.listas.single;
      if (cache) {
        await bib.guardarCanais(l.id, ConteudoLista(const ['PT', 'ES'], _canais));
        await bib.alternarFavorito(l.id, 'b');
        await bib.alternarFavorito(l.id, 'c');
      }
      await bib.registarVisto(l.id, _canais.first);
    });
    final guia = GuiaLista({
      'a': [Programa(_s - 900, _s + 900, 'Telejornal')],
      'b': [Programa(_s - 600, _s + 1200, 'Jornal da Noite')],
    }, criado: _agora);
    await t.pumpWidget(appTeste(Scaffold(
      body: TelaInicio(
          biblioteca: bib, agora: () => _agora, guiaGuardado: (_) async => guia,
          abrirCanal: (c, i) {
            abertos.add('${c[i].id} de ${c.map((x) => x.id).join()}');
            return null;
          }),
    )));
    await assentar(t);
  }

  final destaque = find.byKey(const Key('continuar-a-ver'));
  Finder no(String x) => find.descendant(of: destaque, matching: find.text(x));

  void pc(WidgetTester t) {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  test('os canais do grupo, pela ordem da lista ou A–Z, e o lugar do canal', () async {
    await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
    final l = bib.listas.single;
    final c = ConteudoLista(['PT', 'ES'], _canais);
    final (canais, i) = canaisDoGrupoDe(c, l, 'b')!;
    expect([for (final x in canais) x.id], ['a', 'b', 'd']);
    expect(i, 1);
    expect(canaisDoGrupoDe(c, l, 't'), isNull, reason: 'um separador não se abre');
    expect(canaisDoGrupoDe(c, l, 'zz'), isNull);
  });

  testWidgets('o programa em grande, o canal ao lado do selo e quanto falta', (t) async {
    pc(t);
    await abrir(t);
    expect(no('Em direto'), findsOneWidget);
    expect(no('RTP 1'), findsOneWidget);
    expect(t.widget<Text>(no('Telejornal')).style!.fontSize, greaterThanOrEqualTo(36));
    expect(find.descendant(of: destaque, matching: find.textContaining('faltam 15 min')), findsOneWidget);
  });

  testWidgets('«Favorito» põe e tira o canal dos favoritos', (t) async {
    pc(t);
    await abrir(t);
    expect(bib.listas.single.favoritos, isNot(contains('a')));
    await t.tap(find.byKey(const Key('destaque-favorito')));
    await assentar(t);
    expect(bib.listas.single.favoritos, contains('a'));
    expect(find.descendant(of: destaque, matching: find.byIcon(Icons.star_rounded)), findsOneWidget);
  });

  testWidgets('«Abrir a lista» abre-a no grupo e no canal, sem o pôr a dar', (t) async {
    pc(t);
    await abrir(t);
    await t.tap(find.byKey(const Key('destaque-lista')));
    await assentar(t);
    expect(find.byType(TelaConteudo), findsOneWidget);
    expect(abertos, isEmpty);
    expect(find.text('SIC'), findsOneWidget);
    expect(find.text('Antena 3'), findsNothing, reason: 'só os canais do grupo do canal');
    // o canal tem o foco: Enter abre-o
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await assentar(t);
    expect(abertos, ['a de abd']);
  });

  testWidgets('na TV, parar num favorito muda o destaque; «Ver» abre esse canal', (t) async {
    ecraTvTeste(t);
    await abrir(t);
    // (com a letra dos testes os botões partem em duas linhas)
    bool noFavorito() => find.descendant(
        of: find.byWidget(FocusManager.instance.primaryFocus!.context!.widget),
        matching: find.byKey(const Key('logo-favorito'))).evaluate().length == 1;
    for (var i = 0; i < 3 && !noFavorito(); i++) {
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    }
    expect(no('Telejornal'), findsOneWidget, reason: 'só depois de parar');
    await t.pump(const Duration(milliseconds: 400));
    await assentar(t);
    expect(no('Jornal da Noite'), findsOneWidget);
    // sem programa no guia: o canal em grande
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await t.pump(const Duration(milliseconds: 400));
    await assentar(t);
    expect(no('Antena 3'), findsOneWidget);
    expect(no('Em direto'), findsNothing);
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await assentar(t);
    expect(abertos, ['c de tc']);
    expect(no('Telejornal'), findsOneWidget, reason: 'depois de ver, volta ao último visto');
  });

  testWidgets('passar depressa pelos favoritos não mexe no destaque', (t) async {
    ecraTvTeste(t);
    await abrir(t);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump(const Duration(milliseconds: 200));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump(const Duration(milliseconds: 200));
    expect(no('Telejornal'), findsOneWidget);
    await assentar(t);
  });

  testWidgets('sem os canais guardados, abre a lista (que os vai buscar)', (t) async {
    pc(t);
    await abrir(t, cache: false);
    await t.tap(find.byKey(const Key('destaque-ver')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(TelaConteudo), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
