import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/design/movimento.dart';

import 'ajuda_dpad.dart';

/// Abrir e voltar de um ecrã sem trabalho pesado a meio da animação.
void main() {
  bool fotografado(WidgetTester t, String texto) => t
      .widgetList<SnapshotWidget>(find.ancestor(of: find.text(texto, skipOffstage: false), matching: find.byType(SnapshotWidget, skipOffstage: false)))
      .any((s) => s.controller.allowSnapshotting);

  Future<NavigatorState> doisEcras(WidgetTester t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(
      navigatorKey: nav,
      theme: ThemeData(
          pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values) p: const TransicaoSuaveBuilder(),
      })),
      home: const Scaffold(body: Text('de baixo')),
    ));
    nav.currentState!.push(rotaSuave<void>(const Scaffold(body: Text('de cima'))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    return nav.currentState!;
  }

  testWidgets('ao abrir, só o ecrã que sai é uma fotografia; o que entra fica vivo', (t) async {
    await doisEcras(t);
    expect(fotografado(t, 'de baixo'), isTrue);
    expect(fotografado(t, 'de cima'), isFalse);
    await t.pumpAndSettle();
    expect(fotografado(t, 'de cima'), isFalse);
  });

  testWidgets('ao voltar, os dois são fotografias, e no fim o ecrã fica vivo', (t) async {
    final nav = await doisEcras(t);
    await t.pumpAndSettle();
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(fotografado(t, 'de baixo'), isTrue);
    expect(fotografado(t, 'de cima'), isTrue);
    await t.pumpAndSettle();
    expect(fotografado(t, 'de baixo'), isFalse);
    expect(find.text('de cima'), findsNothing);
  });

  testWidgets('os canais de uma lista só se constroem depois de o ecrã ter entrado', (t) async {
    final pasta = Directory.systemTemp.createTempSync('transicao');
    addTearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });
    await t.runAsync(() async {
      final bib = await Biblioteca.abrir(pasta);
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, ConteudoLista(['G'], [
        for (var i = 0; i < 50; i++) Canal(id: '$i', nome: 'Canal $i', grupo: 'G', numero: i + 1),
      ]));
      await t.pumpWidget(appTeste(const Text('Ver TV')));
      t.state<NavigatorState>(find.byType(Navigator).first).push(rotaSuave<void>(
          TelaConteudo(biblioteca: bib, lista: bib.listas.single, abrir: (c, i) => null, guia: (_) => null)));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('lista-canais')), findsNothing, reason: 'a meio da entrada');
      await t.pump(const Duration(milliseconds: 200));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await t.pump();
      expect(find.byKey(const Key('lista-canais')), findsOneWidget);
    });
  });
}
