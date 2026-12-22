import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/destaque_lista.dart';
import 'package:player_iptv/ui/conteudo/painel_canal.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/design/ecra.dart';
import 'package:player_iptv/ui/inicio/video_destaque.dart';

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

  Future<void> abrir(WidgetTester t, int n,
      {Size ecra = const Size(1280, 720), double letra = 1, List<String> grupos = const ['G']}) async {
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view
      ..physicalSize = ecra
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, ConteudoLista(grupos, [
        for (final (k, g) in grupos.indexed)
          for (var i = 0; i < n; i++) Canal(id: '$g$i', nome: 'Canal $i', grupo: g, numero: k * n + i + 1),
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

  final lista = find.byKey(const Key('lista-canais'));

  /// Quanto o destaque já encolheu (0 = inteiro, 1 = faixa), pelo que está mesmo no ecrã.
  double encolhido(WidgetTester t) => t.widget<DestaqueLista>(find.byType(DestaqueLista)).p.value;

  /// Quantas linhas de canal estão inteiras à vista, por baixo do cabeçalho.
  int inteirosAVista(WidgetTester t) {
    final topo = t.getRect(find.byKey(const Key('contador-canais'))).bottom;
    final fundo = t.getRect(lista).bottom;
    return find.descendant(of: lista, matching: find.byType(ListTile)).evaluate().where((e) {
      final r = t.getRect(find.byWidget(e.widget));
      return r.top >= topo - 1 && r.bottom <= fundo + 1;
    }).length;
  }

  VideoDestaque video(WidgetTester t) => t.widgetList<VideoDestaque>(find.byType(VideoDestaque)).last;

  void focoAVista(WidgetTester t, String quando) {
    final foco = FocusManager.instance.primaryFocus!.rect;
    // a lista passa por baixo do cabeçalho, que está por cima dela enquanto o destaque não encolhe
    final topo = t.getRect(find.byKey(const Key('contador-canais'))).bottom;
    expect(foco.top, greaterThanOrEqualTo(topo - 1), reason: '$quando: tapado por cima');
    expect(foco.bottom, lessThanOrEqualTo(t.getRect(lista).bottom + 1), reason: '$quando: fora por baixo');
  }

  testWidgets('BAIXO e CIMA presos: o foco sempre à vista, a lista do mesmo tamanho, o destaque sem saltos', (t) async {
    await abrir(t, 200);
    final altura = t.getSize(lista);
    var antes = encolhido(t);
    expect(antes, 0);
    Future<void> preso(LogicalKeyboardKey k, int vezes) async {
      await t.sendKeyDownEvent(k);
      for (var i = 0; i < vezes; i++) {
        if (i > 0) await t.sendKeyRepeatEvent(k);
        // a repetição do comando é de ~50 ms: três imagens
        for (var f = 0; f < 3; f++) {
          await t.pump(const Duration(milliseconds: 16));
          expect(t.getSize(lista), altura, reason: 'a lista não muda de tamanho');
          final p = encolhido(t);
          expect((p - antes).abs(), lessThan(.45), reason: '${k.keyLabel} $i: o destaque saltou de $antes para $p');
          antes = p;
        }
        focoAVista(t, '${k.keyLabel} $i');
        expect(video(t).emMovimento!.value, isTrue, reason: 'o vídeo do destaque espera');
      }
      await t.sendKeyUpEvent(k);
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 400));
      expect(video(t).emMovimento!.value, isFalse, reason: 'parou: o vídeo pode continuar');
      antes = encolhido(t);
    }

    await preso(LogicalKeyboardKey.arrowDown, 40);
    expect(textosFocados(), contains('Canal 40'));
    expect(encolhido(t), 1);
    await preso(LogicalKeyboardKey.arrowUp, 40);
    expect(textosFocados(), contains('Canal 0'));
    expect(encolhido(t), 0, reason: 'no primeiro canal o destaque está inteiro');
  });

  testWidgets('mudar de grupo a meio da lista volta ao destaque inteiro', (t) async {
    await abrir(t, 100, grupos: ['G', 'H']);
    for (var i = 0; i < 30; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.pumpAndSettle();
    expect(encolhido(t), 1);
    await t.tap(find.descendant(of: find.byKey(const Key('lista-grupos')), matching: find.text('H')));
    await t.pumpAndSettle();
    expect(encolhido(t), 0);
    expect(find.descendant(of: lista, matching: find.text('Canal 0')).hitTestable(), findsOneWidget);
  });

  testWidgets('uma lista curta também se percorre toda, com o foco à vista', (t) async {
    await abrir(t, 8);
    for (var i = 1; i < 8; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(textosFocados(), contains('Canal $i'));
      focoAVista(t, 'canal $i');
    }
    for (var i = 6; i >= 0; i--) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.pumpAndSettle();
      focoAVista(t, 'canal $i a subir');
    }
    expect(encolhido(t), 0);
  });

  for (final (nome, tv, ecra, inteiro, faixa) in [
    ('TV', true, const Size(1280, 720), 6, 8),
    ('Windows', false, const Size(1240, 740), 7, 9),
  ]) {
    testWidgets('$nome: pelo menos $inteiro canais com o destaque inteiro e $faixa com ele em faixa', (t) async {
      EcraTv.nativo = tv;
      await abrir(t, 200, ecra: ecra);
      expect(inteirosAVista(t), greaterThanOrEqualTo(inteiro));
      for (var i = 0; i < 40; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pumpAndSettle();
      expect(encolhido(t), 1);
      expect(inteirosAVista(t), greaterThanOrEqualTo(faixa));
    });
  }

  for (final (nome, tv, ecra) in [
    ('TV 960×540', true, const Size(960, 540)),
    ('Windows 800×600', false, const Size(800, 600)),
    ('Windows baixo 1280×480', false, const Size(1280, 480)),
    ('telemóvel 320×640', false, const Size(320, 640)),
  ]) {
    testWidgets('com a letra a 200 % nada transborda e chega-se aos canais · $nome', (t) async {
      EcraTv.nativo = tv;
      await abrir(t, 40, ecra: ecra, letra: 2);
      expect(t.takeException(), isNull);
      for (var i = 0; i < 12; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      expect(find.descendant(of: lista, matching: find.byType(ListTile)).hitTestable(), findsWidgets);
    });
  }

  testWidgets('BAIXO na pesquisa volta ao canal onde se estava', (t) async {
    await abrir(t, 200);
    for (var i = 0; i < 3; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
    }
    await t.tap(find.byKey(const Key('pesquisa-canais')));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(textosFocados(), contains('Canal 3'));
  });
}
