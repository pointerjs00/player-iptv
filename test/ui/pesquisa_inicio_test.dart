import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/design/janela.dart';
import 'package:player_iptv/ui/inicio/sem_salto.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';

import 'ajuda_dpad.dart' show appTeste;

/// O Início: «Pesquisar listas e canais», os atalhos do teclado e a página que não salta.
void main() {
  late Directory pasta;
  late Biblioteca bib;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('pesquisa-inicio');
    bib = await Biblioteca.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  final aberto = <String>[];

  Future<void> abrir(WidgetTester t) async {
    aberto.clear();
    t.view
      ..physicalSize = const Size(1280, 800)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await bib.adicionar([
        Importada(contaDeLinha('http://um.com/l.m3u')!, UltimaVerificacao(estado: 'nao_funciona', data: DateTime(2026, 12, 1))),
        Importada(contaDeLinha('http://dois.com/l.m3u')!, UltimaVerificacao(estado: 'funciona', data: DateTime(2026, 12, 1))),
      ]);
      for (final l in bib.listas) {
        await bib.guardarCanais(l.id, ConteudoLista(['PT'], const [
          Canal(id: '1', nome: 'RTP 1', grupo: 'PT'),
          Canal(id: '2', nome: 'SPORT TV 1 HD', grupo: 'PT'),
        ]));
      }
      await t.pumpWidget(appTeste(TelaInicio(biblioteca: bib, abrirCanal: (c, i) {
        aberto.add(c[i].id);
        return null;
      })));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pumpAndSettle();
  }

  final campo = find.widgetWithText(TextField, 'Pesquisar listas e canais');

  /// Escreve e espera pela pesquisa (lê as caches do disco, noutro isolate).
  Future<void> procurar(WidgetTester t, String texto) async {
    await t.tap(find.byType(TextField)); // o CampoTv só escreve depois de tocado
    await t.pump();
    await t.enterText(find.byType(TextField), texto);
    await t.pump(const Duration(milliseconds: 350));
    for (var i = 0; i < 40; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    await t.pumpAndSettle();
  }

  testWidgets('encontra canais em todas as listas, primeiro nas que funcionam, e abre logo no canal', (t) async {
    await abrir(t);
    expect(campo, findsOneWidget);
    await procurar(t, 'sport tv');
    expect(find.text('Canais · 2'), findsOneWidget);
    expect(find.text('Nenhuma lista com este filtro.'), findsNothing, reason: 'há canais');
    final achados = find.text('SPORT TV 1 HD');
    expect(achados, findsNWidgets(2));
    final boa = bib.listas.firstWhere((l) => l.ultima!.estado == 'funciona');
    expect(find.descendant(of: find.byKey(ValueKey('achado-${boa.id}-2')), matching: achados), findsOneWidget);
    expect(t.getTopLeft(find.byKey(ValueKey('achado-${boa.id}-2'))).dx, lessThan(t.getTopLeft(achados.last).dx));
    await t.runAsync(() async {
      await t.tap(achados.first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(aberto, ['2']);
  });

  testWidgets('sem resultados diz o que se procurou; o ✕ limpa', (t) async {
    await abrir(t);
    await procurar(t, 'zzz');
    expect(find.text('Nada com «zzz» nas listas nem nos canais.'), findsOneWidget);
    await t.tap(find.byKey(const Key('limpar-pesquisa')));
    await t.pumpAndSettle();
    expect(find.textContaining('zzz'), findsNothing);
    expect(find.byKey(const Key('limpar-pesquisa')), findsNothing);
  });

  testWidgets('uma letra só não procura canais', (t) async {
    await abrir(t);
    await procurar(t, 's');
    expect(find.byKey(const Key('canais-encontrados')), findsNothing);
  });

  testWidgets('Ctrl+F vai à pesquisa; Del pede para remover a lista com o foco', (t) async {
    await abrir(t);
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await t.pumpAndSettle();
    expect(find.byType(Janela), findsOneWidget, reason: 'o primeiro cartão tem o foco');
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyF);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    final foco = FocusManager.instance.primaryFocus!.context!;
    expect(find.descendant(of: find.byType(TextField), matching: find.byElementPredicate((e) => e == foco)),
        findsOneWidget);
    // a escrever, Del é do campo
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await t.pumpAndSettle();
    expect(find.byType(Janela), findsNothing);
  });

  testWidgets('um bloco que aparece por cima do que se vê não empurra a página', (t) async {
    final altura = ValueNotifier(0.0);
    addTearDown(altura.dispose);
    final c = ScrollController();
    addTearDown(c.dispose);
    await t.pumpWidget(MaterialApp(
      home: CustomScrollView(controller: c, slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
        SliverSemSalto(child: ValueListenableBuilder(valueListenable: altura, builder: (_, a, _) => SizedBox(height: a))),
        SliverList.builder(itemCount: 100, itemBuilder: (_, i) => SizedBox(height: 50, child: Text('linha $i'))),
      ]),
    ));
    c.jumpTo(600);
    await t.pump();
    final antes = t.getTopLeft(find.text('linha 12'));
    altura.value = 130;
    await t.pump();
    expect(t.getTopLeft(find.text('linha 12')), antes);
    // no topo, vê-se aparecer
    c.jumpTo(0);
    altura.value = 0;
    await t.pump();
    altura.value = 130;
    await t.pump();
    expect(c.offset, 0);
  });
}
