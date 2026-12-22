import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/realce_foco.dart';

import 'ajuda_dpad.dart';

/// Os títulos no meio dos canais («##### Portugal #####»): mostram-se como títulos e não se abrem.
void main() {
  late Directory pasta;
  late Biblioteca bib;
  late List<String> abertos;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('separadores');
    bib = await Biblioteca.abrir(pasta);
    abertos = [];
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  Canal c(String nome, {String grupo = 'G'}) => Canal(id: nome, nome: nome, grupo: grupo);

  Future<void> abrir(WidgetTester t, List<Canal> canais, {List<String> favoritos = const [], String? grupo}) async {
    ecraTvTeste(t);
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      final id = bib.listas.single.id;
      await bib.guardarCanais(id, ConteudoLista({for (final x in canais) x.grupo}.toList(), canais));
      for (final f in favoritos) {
        await bib.alternarFavorito(id, f);
      }
      await t.pumpWidget(appTeste(TelaConteudo(
        biblioteca: bib,
        lista: bib.listas.single,
        abrir: (canais, i) async {
          abertos.add(canais[i].nome);
          return null;
        },
      )));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
  }

  const k = LogicalKeyboardKey.arrowDown, cima = LogicalKeyboardKey.arrowUp;

  testWidgets('o título aparece limpo, não recebe o foco e tocar nele não abre nada', (t) async {
    await abrir(t, [c('##### Portugal #####'), c('RTP 1'), c('===== Desporto ====='), c('SPORT TV 1')]);
    expect(find.text('Portugal'), findsOneWidget);
    expect(find.text('##### Portugal #####'), findsNothing);
    await t.tap(find.text('Portugal'), warnIfMissed: false);
    await t.longPress(find.text('Desporto'), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(abertos, isEmpty);
    expect(bib.listas.single.favoritos, isEmpty);
    // DIREITA nos grupos vai ao 1.º canal a sério; ↓ e ↑ passam por cima do título
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    expect(textosFocados(), contains('RTP 1'));
    expect(find.text('1 de 2'), findsOneWidget, reason: 'o contador é só dos canais');
    await teclaDpad(t, k);
    expect(textosFocados(), contains('SPORT TV 1'));
    expect(find.text('2 de 2'), findsOneWidget);
    await teclaDpad(t, k);
    expect(textosFocados(), contains('SPORT TV 1'), reason: 'é o último');
    await teclaDpad(t, cima);
    expect(textosFocados(), contains('RTP 1'));
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(abertos, ['RTP 1']);
    // ↑ no 1.º canal vai à pesquisa, como sem títulos
    await teclaDpad(t, cima);
    expect(FocusManager.instance.primaryFocus?.debugLabel ?? '', isNot(contains('Grupo')));
    expect(textosFocados(), isNot(contains('RTP 1')));
  });

  testWidgets('muitos títulos seguidos: ↓ e ↑ chegam ao canal do outro lado, à vista', (t) async {
    await abrir(t, [
      c('RTP 1'),
      for (var i = 0; i < 30; i++) c('##### Título $i #####'),
      c('SIC'),
      for (var i = 0; i < 30; i++) c('Canal $i'),
    ]);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await teclaDpad(t, k);
    await t.pump(); // o SIC só se constrói depois do salto: o realce aparece no frame a seguir
    expect(textosFocados(), contains('SIC'));
    final vista = t.getRect(find.byKey(const Key('lista-canais')));
    expect(vista.contains(FocusManager.instance.primaryFocus!.rect.center), isTrue);
    expect(t.widgetList<MolduraFoco>(find.byType(MolduraFoco)).where((m) => m.focado), hasLength(1));
    await teclaDpad(t, cima);
    await t.pump();
    expect(textosFocados(), contains('RTP 1'));
    expect(t.widgetList<MolduraFoco>(find.byType(MolduraFoco)).where((m) => m.focado), hasLength(1));
  });

  testWidgets('os algarismos não vão a um título, e a pesquisa não o encontra', (t) async {
    await abrir(t, [c('##### Portugal #####'), c('RTP 1'), c('PORTUGAL FM')]);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await teclaDpad(t, k);
    expect(textosFocados(), contains('PORTUGAL FM'));
    await teclaDpad(t, LogicalKeyboardKey.digit1);
    expect(textosFocados(), contains('PORTUGAL FM'), reason: 'o 1 é o título');
    await t.pump(const Duration(seconds: 2));
    await teclaDpad(t, LogicalKeyboardKey.digit2);
    expect(textosFocados(), contains('RTP 1'));
    final campo = find.descendant(of: find.byKey(const Key('pesquisa-canais')), matching: find.byType(TextField));
    await t.tap(campo);
    await t.pumpAndSettle();
    await t.enterText(campo, 'portugal');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Canais · 1'), findsOneWidget);
  });

  testWidgets('abrir um canal que não chega a dar imagem não o põe nos vistos', (t) async {
    await abrir(t, [c('RTP 1')]);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(abertos, ['RTP 1']);
    expect(bib.listas.single.vistos, isEmpty);
    expect(bib.ultimoVisto, isNull);
  });

  testWidgets('tirar o último favorito em «Favoritos»: só um elemento fica com o realce', (t) async {
    await abrir(t, [c('RTP 1', grupo: 'A'), c('SIC', grupo: 'B'), c('TVI', grupo: 'C')], favoritos: ['SIC']);
    Iterable<MolduraFoco> realces() =>
        t.widgetList<MolduraFoco>(find.byType(MolduraFoco)).where((m) => m.focado);
    // «★ Favoritos» com o foco, entra e tira-o
    await teclaDpad(t, k);
    await teclaDpad(t, LogicalKeyboardKey.select);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    expect(textosFocados(), contains('SIC'));
    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    await t.pump(const Duration(seconds: 1));
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(bib.listas.single.favoritos, isEmpty);
    expect(realces(), hasLength(1));
    await teclaDpad(t, k);
    expect(realces(), hasLength(1));
  });

  testWidgets('saltar títulos de um lado para o outro não deixa o fundo do foco preso na linha anterior', (t) async {
    await abrir(t, [c('RTP 1'), c('##### Desporto #####'), c('SPORT TV 1'), c('##### Kids #####'), c('PANDA')]);
    // os fundos do foco (o focusColor do ListTile) que estão a pintar-se
    int fundos() {
      final material = Material.of(t.element(find.byKey(const Key('lista-canais')))) as dynamic;
      return (material.debugInkFeatures as List? ?? const []).whereType<InkHighlight>().where((h) => h.active).length;
    }

    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    expect(fundos(), 1);
    for (final (tecla, nome) in [(k, 'SPORT TV 1'), (k, 'PANDA'), (cima, 'SPORT TV 1'), (cima, 'RTP 1')]) {
      await teclaDpad(t, tecla);
      expect(textosFocados(), contains(nome));
      expect(fundos(), 1, reason: 'em $nome');
    }
  });
}
