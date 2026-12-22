import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/principal/barra_seccoes.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/tema.dart';

Widget _app(Widget w, {bool reduzir = false}) => MaterialApp(
      theme: temaApp(),
      home: Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: reduzir),
          child: Scaffold(body: Center(child: w)),
        ),
      ),
    );

double _escala(WidgetTester t, Finder f) {
  final r = t.renderObject<RenderBox>(f);
  return (r.localToGlobal(Offset(r.size.width, 0)) - r.localToGlobal(Offset.zero)).dx / r.size.width;
}

void main() {
  group('premir', () {
    testWidgets('um cartão encolhe enquanto está premido e volta ao soltar', (t) async {
      await t.pumpWidget(_app(CartaoModerno(onTap: () {}, child: const Text('cartão'))));
      final g = await t.startGesture(t.getCenter(find.text('cartão')));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 200));
      expect(_escala(t, find.text('cartão')), moreOrLessEquals(.97, epsilon: .002));
      await g.up();
      await t.pumpAndSettle();
      expect(_escala(t, find.text('cartão')), 1);
    });

    testWidgets('premir um botão de dentro não encolhe o cartão', (t) async {
      await t.pumpWidget(_app(CartaoModerno(
        onTap: () {},
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('cartão'),
          IconButton(onPressed: () {}, icon: const Icon(Icons.star)),
        ]),
      )));
      final g = await t.startGesture(t.getCenter(find.byIcon(Icons.star)));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 200));
      expect(_escala(t, find.text('cartão')), 1);
      await g.up();
      await t.pumpAndSettle();
    });

    testWidgets('o OK do comando também encolhe o cartão', (t) async {
      final no = FocusNode();
      addTearDown(no.dispose);
      await t.pumpWidget(_app(CartaoModerno(
          focusNode: no, escalaFoco: 1, onTap: () {}, onLongPress: () {}, child: const Text('cartão'))));
      no.requestFocus();
      await t.pumpAndSettle();
      await t.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(_escala(t, find.text('cartão')), moreOrLessEquals(.97, epsilon: .002));
      await t.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(_escala(t, find.text('cartão')), 1);
    });

    testWidgets('um botão cheio encolhe; com «reduzir movimento» não', (t) async {
      for (final reduzir in [false, true]) {
        await t.pumpWidget(_app(FilledButton(onPressed: () {}, child: const Text('Ver')), reduzir: reduzir));
        final g = await t.startGesture(t.getCenter(find.text('Ver')));
        await t.pump(const Duration(milliseconds: 150));
        await t.pump(const Duration(milliseconds: 200));
        expect(_escala(t, find.text('Ver')), reduzir ? 1 : lessThan(.99));
        await g.up();
        await t.pumpAndSettle();
      }
    });
  });

  group('destaque deslizante', () {
    const destaque = Key('destaque');
    Widget grupo(int i) => DestaqueDeslizante(
          chave: destaque,
          escolhido: i,
          decoracao: decoracaoFiltroEscolhido,
          dispor: (f) => Row(mainAxisSize: MainAxisSize.min, children: f),
          itens: [
            for (final (j, n) in const ['Todas', 'As que funcionam', 'Não'].indexed)
              ChoiceChip(label: Text(n), selected: i == j, onSelected: (_) {}),
          ],
        );
    Finder material(int j) => find.descendant(of: find.byType(ChoiceChip).at(j), matching: find.byType(Material)).first;

    testWidgets('fica à medida do escolhido e desliza até ao novo', (t) async {
      await t.pumpWidget(_app(grupo(0)));
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(destaque)), rectMoreOrLessEquals(t.getRect(material(0)), epsilon: 1));
      await t.pumpWidget(_app(grupo(1)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      final x = t.getRect(find.byKey(destaque)).left;
      expect(x, inExclusiveRange(t.getRect(material(0)).left, t.getRect(material(1)).left));
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(destaque)), rectMoreOrLessEquals(t.getRect(material(1)), epsilon: 1));
    });

    testWidgets('com «reduzir movimento» salta logo', (t) async {
      await t.pumpWidget(_app(grupo(0), reduzir: true));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(grupo(2), reduzir: true));
      await t.pump();
      await t.pump();
      expect(t.getRect(find.byKey(destaque)), rectMoreOrLessEquals(t.getRect(material(2)), epsilon: 1));
    });
  });

  testWidgets('o fundo azul do filtro escolhido vê-se por baixo do chip', (t) async {
    final chave = GlobalKey();
    await t.pumpWidget(_app(RepaintBoundary(
      key: chave,
      child: FiltrosDeslizantes(escolhido: 0, chips: [
        ChoiceChip(label: const Text('     '), selected: true, onSelected: (_) {}),
        ChoiceChip(label: const Text('     '), selected: false, onSelected: (_) {}),
      ]),
    )));
    await t.pumpAndSettle();
    final cor = await t.runAsync(() async {
      final i = await (chave.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final d = (await i.toByteData())!;
      final p = ((i.height ~/ 2) * i.width + 6) * 4;
      return Color.fromARGB(255, d.getUint8(p), d.getUint8(p + 1), d.getUint8(p + 2));
    });
    expect(cor, Tokens.filtroEscolhido);
  });

  group('fila esbatida', () {
    Widget fila(double largura) => SizedBox(
          width: 300,
          height: 40,
          child: FilaEsbatida(
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: largura, height: 40)),
          ),
        );

    testWidgets('esbate só o lado onde há mais', (t) async {
      await t.pumpWidget(_app(fila(900)));
      await t.pumpAndSettle();
      final e = t.state<FilaEsbatidaState>(find.byType(FilaEsbatida));
      expect((e.antes, e.depois), (0, 1));
      await t.drag(find.byType(FilaEsbatida), const Offset(-200, 0));
      await t.pumpAndSettle();
      expect((e.antes, e.depois), (1, 1));
      await t.drag(find.byType(FilaEsbatida), const Offset(-900, 0));
      await t.pumpAndSettle();
      expect((e.antes, e.depois), (1, 0));
    });

    testWidgets('sem nada por ver, não esbate', (t) async {
      await t.pumpWidget(_app(fila(200)));
      await t.pumpAndSettle();
      final e = t.state<FilaEsbatidaState>(find.byType(FilaEsbatida));
      expect((e.antes, e.depois), (0, 0));
    });

    testWidgets('na TV não esbate (o item em foco fica na ponta)', (t) async {
      EcraTv.nativo = true;
      addTearDown(() => EcraTv.nativo = false);
      await t.pumpWidget(_app(fila(900)));
      await t.pumpAndSettle();
      expect(find.byType(ShaderMask), findsNothing);
    });
  });

  testWidgets('na barra lateral o cartão branco desliza até à secção escolhida', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Widget barra(Seccao s) => _app(SizedBox(height: 700, child: BarraSeccoes(atual: s, aoEscolher: (_) {})));
    final branco = find.byKey(const Key('destaque-seccao'));
    await t.pumpWidget(barra(Seccao.verTv));
    await t.pumpAndSettle();
    final antes = t.getCenter(branco).dy;
    expect(t.getRect(branco).contains(t.getCenter(find.text('Ver TV'))), isTrue);
    await t.pumpWidget(barra(Seccao.definicoes));
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(t.getCenter(branco).dy, inExclusiveRange(antes, t.getCenter(find.text('Definições')).dy - 20));
    await t.pumpAndSettle();
    expect(t.getRect(branco).contains(t.getCenter(find.text('Definições'))), isTrue);
  });

  testWidgets('o selo do direto: vermelho cheio, texto branco e o que se ouve por extenso', (t) async {
    await t.pumpWidget(_app(const SeloDireto("67'", lido: "Ao vivo, 67'")));
    await t.pumpAndSettle();
    final d = t.widget<Container>(find.descendant(of: find.byType(SeloDireto), matching: find.byType(Container)).first);
    expect((d.decoration! as BoxDecoration).color, Tokens.direto);
    expect(t.widget<Text>(find.text("67'")).style!.color, Colors.white);
    expect(find.bySemanticsLabel("Ao vivo, 67'"), findsOneWidget);
  });

  test('o texto lê-se bem sobre o filtro escolhido e sobre o vermelho do direto', () {
    expect(contraste(Tokens.texto, Tokens.filtroEscolhido), greaterThanOrEqualTo(4.5));
    expect(contraste(Colors.white, Tokens.direto), greaterThanOrEqualTo(4.5));
  });
}
