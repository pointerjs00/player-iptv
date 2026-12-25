import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart';
import 'package:player_iptv/ui/gestor/linha_gestor.dart';

import 'apoio_gestor.dart';
import 'apoio_telemovel.dart' show carregarRoboto;

Finder _barra(String a) => find.byKey(ValueKey('acao-$a'));

void main() {
  setUpAll(carregarRoboto);

  for (final (nome, largura) in [('no computador', 1200.0), ('no telemóvel', 400.0)]) {
    testWidgets('«Remover» fica afastado das outras ações, $nome', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
      await a.abrir(t, largura: largura, altura: 900);
      // no telemóvel, a barra só aparece com listas marcadas
      await tocar(t, find.byKey(const Key('marcar-todas')));
      final entreOutras = t.getRect(_barra('guardar')).left - t.getRect(_barra('enviar')).right;
      final ateRemover = t.getRect(_barra('remover')).left - t.getRect(_barra('guardar')).right;
      expect(ateRemover, greaterThanOrEqualTo(entreOutras + 16));
      expect(find.byKey(const Key('traco-remover')), findsOneWidget);
    });
  }

  testWidgets('a barra cabe em qualquer largura de janela', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    for (var l = 600.0; l <= 1300; l += 10) {
      // (de raiz: um transbordo só se diz uma vez por cada linha)
      await t.pumpWidget(const SizedBox());
      await a.abrir(t, largura: l, altura: 900);
      for (final marcada in [false, true]) {
        if (marcada) await tocar(t, find.byKey(const Key('marcar-todas')));
        final e = t.takeException();
        expect(e, isNull, reason: 'largura $l $e');
        expect(t.getSize(find.byKey(const Key('alvo'))).width, greaterThan(90), reason: 'largura $l');
      }
    }
  });

  testWidgets('sem nada marcado, a barra diz o que fazer e não deixa apagar', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    await a.abrir(t);
    await tocar(t, find.byKey(const ValueKey('filtro-Não funcionam')));
    expect(t.widget<Text>(find.byKey(const Key('alvo'))).data,
        'Marca as listas que queres: por estado, por servidor ou uma a uma.');
    expect(_barra('remover'), findsNothing);
    expect(find.byKey(const Key('sugestao')), findsNothing, reason: 'aqui não há boas nem por verificar');
  });

  testWidgets('no computador, o botão direito abre o menu junto do rato', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'inc1': 'inconclusivo'});
    await a.abrir(t, altura: 900);
    final onde = t.getTopLeft(find.byType(LinhaGestor).first) + const Offset(200, 20);
    await t.tapAt(onde, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await assentar(t);
    final menu = t.getRect(find.byKey(const Key('menu-junto')));
    expect((menu.topLeft - onde).distance < 24 || (menu.bottomLeft - onde).distance < 24, isTrue, reason: '$menu $onde');
    expect(find.descendant(of: find.byType(ListTile), matching: find.text('Guardar em ficheiro')), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await assentar(t);
    expect(find.byKey(const Key('menu-junto')), findsNothing);
  });

  testWidgets('cada linha tem «Mais ações», e o menu abre junto do botão', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    await a.abrir(t, altura: 900);
    final mais = find.byTooltip('Mais ações');
    final onde = t.getRect(mais);
    await t.tap(mais);
    await assentar(t);
    final menu = t.getRect(find.byKey(const Key('menu-junto')));
    expect(menu.inflate(16).overlaps(onde), isTrue);
    expect(menu.right, lessThanOrEqualTo(1200));
  });

  testWidgets('com o teclado, o menu abre junto da linha', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    await a.abrir(t, altura: 900);
    t.widget<LinhaGestor>(find.byType(LinhaGestor)).focusNode.requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await assentar(t);
    final menu = t.getRect(find.byKey(const Key('menu-junto')));
    expect(menu.inflate(8).overlaps(t.getRect(find.byType(LinhaGestor))), isTrue);
  });

  testWidgets('no telemóvel o menu continua a subir de baixo', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    await a.abrir(t, largura: 400, altura: 900);
    await t.ensureVisible(find.byType(LinhaGestor));
    await t.longPress(find.byType(LinhaGestor));
    await assentar(t);
    expect(find.byKey(const Key('menu-junto')), findsNothing);
    expect(find.byType(Janela), findsOneWidget);
  });

  testWidgets('«Atualizar tudo» transforma-se na barra de progresso', (t) async {
    final a = await ApoioGestor.criar(t, fontes: {siteA: ['presa1'], siteB: []});
    await a.abrir(t, altura: 900);
    expect(find.byType(NasceDe), findsNothing);
    final botao = t.getRect(find.byKey(const ValueKey(AcaoRotina.atualizar)));
    await t.tap(find.byKey(const ValueKey(AcaoRotina.atualizar)));
    await t.pump();
    await t.pump();
    final nasce = t.widget<NasceDe>(find.byType(NasceDe));
    expect(nasce.origem!.center, within(distance: 1.0, from: botao.center));
    a.verificador.soltar();
    await esperar(t, () => !a.rotina.aCorrer);
  });
}
