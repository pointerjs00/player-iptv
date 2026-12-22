import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/painel_canal.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/design/ecra.dart';

import 'ajuda_dpad.dart';

/// A lista aberta não faz trabalho a mais enquanto se anda nela: é o que a deixa fluida.
void main() {
  late Directory pasta;
  late Biblioteca bib;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('lista_fluida');
    bib = await Biblioteca.abrir(pasta);
    EcraTv.nativo = true;
  });
  tearDown(() {
    EcraTv.nativo = false;
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  Future<void> abrir(WidgetTester t, int n) async {
    t.view
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, ConteudoLista(['G'], [
        for (var i = 0; i < n; i++) Canal(id: '$i', nome: 'Canal $i', grupo: 'G', numero: i + 1),
      ]));
      await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: bib.listas.single, abrir: (c, i) => null,
          guia: (_) => null)));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
  }

  testWidgets('mudar o foco só refaz a linha que o perde e a que o ganha', (t) async {
    await abrir(t, 200);
    final refeitos = <Element>{};
    final linhas = <String, Element>{
      for (var i = 0; i < 5; i++)
        '$i': t.element(find.descendant(of: find.byKey(const Key('lista-canais')), matching: find.byType(LogoCanal)).at(i)),
    };
    debugOnRebuildDirtyWidget = (e, _) => refeitos.add(e);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    expect(refeitos.any((e) => e.widget is TelaConteudo), isFalse, reason: 'o ecrã inteiro foi refeito');
    expect([for (final i in ['2', '3', '4']) if (refeitos.contains(linhas[i])) i], isEmpty);
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '2 de 200');
  });
}
