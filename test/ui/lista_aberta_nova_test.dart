import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/painel_canal.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';

import 'ajuda_dpad.dart';
import 'apoio_telemovel.dart';

/// A lista aberta: grupos fixados, países, etiquetas de qualidade, logótipos repetidos e filtros.

const _bandeira = 'http://127.0.0.1/pt.png';

final _conteudo = ConteudoLista(['PT | GERAL', 'PT | DESPORTO', 'UK | NEWS', 'Cinema'], const [
  Canal(id: '1', nome: 'PT: RTP 1 HD', grupo: 'PT | GERAL', logo: _bandeira),
  Canal(id: '2', nome: 'PT: SIC', grupo: 'PT | GERAL', logo: _bandeira),
  Canal(id: '3', nome: 'PT: TVI FHD', grupo: 'PT | GERAL', logo: _bandeira),
  Canal(id: '8', nome: 'PT: Canal Q', grupo: 'PT | GERAL', logo: _bandeira),
  Canal(id: '9', nome: 'PT: Porto', grupo: 'PT | GERAL', logo: _bandeira),
  Canal(id: '4', nome: 'PT: Bola Um', grupo: 'PT | DESPORTO', logo: 'http://127.0.0.1/bola.png'),
  Canal(id: '5', nome: 'PT: Bola Dois', grupo: 'PT | DESPORTO', logo: 'http://127.0.0.1/bola2.png'),
  Canal(id: '6', nome: 'World News 4K', grupo: 'UK | NEWS'),
  Canal(id: '7', nome: 'Filmes', grupo: 'Cinema'),
]);

final _grupos = find.byKey(const Key('lista-grupos'));
final _canais = find.byKey(const Key('lista-canais'));

List<String> _linhas(WidgetTester t, Finder coluna) => [
      for (final e in find.descendant(of: coluna, matching: find.byType(ListTile)).evaluate())
        find
            .descendant(of: find.byWidget(e.widget), matching: find.byType(Text))
            .evaluate()
            .map((x) => (x.widget as Text).data ?? (x.widget as Text).textSpan!.toPlainText())
            .first,
    ];

void main() {
  late Directory pasta;
  late Biblioteca bib;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('lista-nova');
    bib = await Biblioteca.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  Future<Lista> abrir(WidgetTester t, {Widget Function(Widget) app = appTeste}) async {
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, _conteudo);
      await t.pumpWidget(app(TelaConteudo(biblioteca: bib, lista: bib.listas.single, abrir: (_, _) => null)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    return bib.listas.single;
  }

  void computador(WidgetTester t) {
    t.view
      ..physicalSize = const Size(1550, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Finder naColuna(String s) => find.descendant(of: _grupos, matching: find.text(s));
  Finder nosCanais(String s) => find.descendant(of: _canais, matching: find.text(s));

  testWidgets('os grupos do mesmo país ficam juntos: abrir o país mostra-os, voltar a carregar fecha-o', (t) async {
    computador(t);
    await abrir(t);
    expect(naColuna('Portugal'), findsOneWidget);
    expect(naColuna('Desporto'), findsNothing);
    await t.tap(find.byKey(const Key('pais-Portugal')));
    await t.pumpAndSettle();
    expect(_linhas(t, _grupos), containsAllInOrder(['Portugal', 'Geral', 'Desporto']));
    await t.tap(naColuna('Desporto'));
    await t.pumpAndSettle();
    expect(_linhas(t, _canais), ['Bola Um', 'Bola Dois'], reason: 'sem o «PT: » de todos');
    await t.tap(find.byKey(const Key('pais-Portugal')));
    await t.pumpAndSettle();
    expect(naColuna('Desporto'), findsNothing);
  });

  testWidgets('com o comando: OK abre o país e ↓ entra nos grupos dele', (t) async {
    ecraTvTeste(t);
    await abrir(t);
    for (var i = 0; i < 6 && !textosFocados().contains('Portugal'); i++) {
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    }
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(textosFocados(), contains('Portugal'), reason: 'o foco não sai do país');
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    expect(textosFocados(), contains('Geral'));
  });

  testWidgets('o alfinete aparece com o rato, fixa o grupo em cima e depois tira-o', (t) async {
    computador(t);
    final l = await abrir(t);
    expect(find.byKey(const Key('fixar-grupo')), findsNothing);
    final rato = await t.createGesture(kind: PointerDeviceKind.mouse);
    await rato.addPointer(location: Offset.zero);
    addTearDown(rato.removePointer);
    await rato.moveTo(t.getCenter(naColuna('Cinema')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('fixar-grupo')));
    await t.pumpAndSettle();
    expect(l.gruposFixados, ['Cinema']);
    expect(naColuna('Fixados'), findsOneWidget);
    expect(naColuna('Cinema'), findsOneWidget, reason: 'sai do sítio de antes');
    expect(t.getTopLeft(naColuna('Cinema')).dy, lessThan(t.getTopLeft(naColuna('Grupos da lista')).dy));
    await rato.moveTo(t.getCenter(naColuna('Cinema')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('fixar-grupo')));
    await t.pumpAndSettle();
    expect(l.gruposFixados, isEmpty);
    expect(naColuna('Fixados'), findsNothing);
  });

  testWidgets('no telemóvel, fixar (no toque longo) põe o grupo à frente, na fila e na folha', (t) async {
    t.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final l = await abrir(t, app: appTelemovel);
    await t.tap(find.byKey(const Key('botao-grupo')));
    await t.pumpAndSettle();
    final folha = find.byKey(const Key('folha-grupos'));
    await t.longPress(find.descendant(of: folha, matching: find.text('Cinema')));
    await t.pumpAndSettle();
    await t.tap(find.text('Fixar em cima'));
    await t.pumpAndSettle();
    expect(l.gruposFixados, ['Cinema']);
    final fila = find.byKey(const Key('fila-grupos'));
    expect(
        find.descendant(of: fila, matching: find.byType(Text)).evaluate().take(2).map((e) => (e.widget as Text).data),
        ['Todos', 'Cinema']);
    await t.tap(find.byKey(const Key('botao-grupo')));
    await t.pumpAndSettle();
    expect(_linhas(t, folha).take(2), ['Todos os canais', 'Cinema']);
    expect(find.descendant(of: folha, matching: find.byIcon(Icons.push_pin_rounded)), findsOneWidget);
  });

  testWidgets('a qualidade vai em etiqueta, e um logótipo igual em todo o grupo dá lugar às iniciais', (t) async {
    computador(t);
    await abrir(t);
    await t.tap(find.byKey(const Key('pais-Portugal')));
    await t.pumpAndSettle();
    await t.tap(naColuna('Geral'));
    await t.pumpAndSettle();
    expect(_linhas(t, _canais), ['RTP 1', 'SIC', 'TVI', 'Canal Q', 'Porto']);
    expect(nosCanais('HD'), findsOneWidget);
    Iterable<String> logos() =>
        t.widgetList<LogoCanal>(find.descendant(of: _canais, matching: find.byType(LogoCanal))).map((l) => l.url);
    expect(logos(), everyElement(isEmpty), reason: 'a bandeira não distingue nenhum');
    await t.tap(naColuna('Desporto'));
    await t.pumpAndSettle();
    expect(logos(), everyElement(isNotEmpty));
  });

  test('as cores das iniciais dão contraste ao branco (4,5:1)', () {
    for (var i = 0; i < 400; i++) {
      final c = LogoCanal.cor('Canal $i').computeLuminance();
      expect(1.05 / (c + .05), greaterThanOrEqualTo(4.5), reason: '${LogoCanal.cor('Canal $i')}');
    }
  });

  testWidgets('«Mostrar só» HD e 4K filtra logo, com o menu aberto; o X tira o filtro', (t) async {
    computador(t);
    await abrir(t);
    await t.tap(find.byKey(const Key('ordem-canais')));
    await t.pumpAndSettle();
    final menu = find.byKey(const Key('ordem-filtros'));
    // sem favoritos nem guia, esses filtros não aparecem
    expect(find.descendant(of: menu, matching: find.text('Favoritos')), findsNothing);
    expect(find.descendant(of: menu, matching: find.text('Com programação')), findsNothing);
    await t.tap(find.descendant(of: menu, matching: find.text('HD e 4K')));
    await t.pumpAndSettle();
    expect(menu, findsOneWidget);
    expect(find.text('1 de 3'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(menu, findsNothing);
    await t.tap(find.descendant(of: find.byKey(const Key('filtros-ativos')), matching: find.text('HD e 4K')));
    await t.pumpAndSettle();
    expect(find.text('1 de 9'), findsOneWidget);
    expect(find.byKey(const Key('filtros-ativos')), findsNothing);
  });

  testWidgets('um filtro sem resultados diz porquê, e o foco do comando chega ao X', (t) async {
    ecraTvTeste(t);
    await abrir(t);
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    for (var i = 0; i < 6 && !textosFocados().contains('Cinema'); i++) {
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    }
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('ordem-canais')));
    await t.pumpAndSettle();
    await t.tap(find.text('HD e 4K'));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Nenhum canal com estes filtros.'), findsOneWidget);
    expect(textosFocados(), contains('Ordem e filtros'));
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    expect(textosFocados(), contains('HD e 4K'));
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(nosCanais('Filmes'), findsOneWidget);
    expect(textosFocados(), isNotEmpty, reason: 'o foco não se perde com o X');
  });
}
