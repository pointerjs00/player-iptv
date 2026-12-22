import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/andar_suave.dart';

/// A roda, o foco e os saltos por código deslizam numa mola que nunca pára para voltar a arrancar.
void main() {
  late ScrollController c;
  setUp(() => c = ScrollController());
  tearDown(() => c.dispose());

  Widget app(Widget w, {bool parado = false}) => MaterialApp(
        scrollBehavior: const RolarSuave(),
        builder: (_, f) => FocusTraversalGroup(
            policy: PoliticaSuave(),
            child: Builder(builder: (x) =>
                MediaQuery(data: MediaQuery.of(x).copyWith(disableAnimations: parado), child: f!))),
        home: Scaffold(body: w),
      );
  Widget lista([int n = 100]) => ListView.builder(
      controller: c, itemExtent: 60, itemCount: n,
      itemBuilder: (_, i) => TextButton(autofocus: i == 0, onPressed: () {}, child: Text('linha $i')));

  Future<void> roda(WidgetTester t, double d, {Offset em = const Offset(300, 300)}) async =>
      t.sendEventToBinding(PointerScrollEvent(position: em, scrollDelta: Offset(0, d)));

  testWidgets('um entalhe da roda desliza os 100 px em várias imagens, sem passar do destino', (t) async {
    await t.pumpWidget(app(lista()));
    await roda(t, 100);
    final v = <double>[];
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 16));
      v.add(c.offset);
    }
    expect(v.where((x) => x > 1 && x < 99).length, greaterThan(6));
    for (var i = 1; i < v.length; i++) {
      expect(v[i], greaterThanOrEqualTo(v[i - 1]));
    }
    expect(v.last, 100);
    await t.pumpAndSettle();
  });

  testWidgets('entalhes seguidos somam-se e a lista não pára entre eles', (t) async {
    await t.pumpWidget(app(lista()));
    await t.pump(const Duration(milliseconds: 16));
    final passos = <double>[];
    for (var i = 0; i < 8; i++) {
      await roda(t, 100);
      for (var k = 0; k < 4; k++) {
        final antes = c.offset;
        await t.pump(const Duration(milliseconds: 16));
        passos.add(c.offset - antes);
      }
    }
    expect(passos.skip(2).every((p) => p > 4), isTrue, reason: '$passos');
    await t.pumpAndSettle();
    expect(c.offset, 800);
  });

  testWidgets('no fim da lista fica no limite', (t) async {
    await t.pumpWidget(app(lista(12)));
    await roda(t, 5000);
    await t.pumpAndSettle();
    expect(c.offset, c.position.maxScrollExtent);
  });

  testWidgets('com «reduzir movimento» chega logo', (t) async {
    await t.pumpWidget(app(lista(), parado: true));
    await roda(t, 100);
    await t.pump();
    expect(c.offset, 100);
  });

  testWidgets('uma área dentro de outra: a de dentro primeiro, a de fora quando essa acaba', (t) async {
    final dentro = ScrollController();
    addTearDown(dentro.dispose);
    await t.pumpWidget(app(ListView(controller: c, children: [
      SizedBox(
          height: 400,
          child: ListView(controller: dentro, children: const [SizedBox(height: 480)])),
      const SizedBox(height: 2000),
    ])));
    await roda(t, 100);
    await t.pumpAndSettle();
    expect((dentro.offset, c.offset), (80, 0));
    await roda(t, 100);
    await t.pumpAndSettle();
    expect((dentro.offset, c.offset), (80, 100));
  });

  testWidgets('um campo com várias linhas rola ele próprio', (t) async {
    final texto = TextEditingController(text: List.filled(40, 'x').join('\n'));
    addTearDown(texto.dispose);
    await t.pumpWidget(app(ListView(controller: c, children: [
      SizedBox(height: 200, child: TextField(controller: texto, maxLines: 5)),
      const SizedBox(height: 2000),
    ])));
    await roda(t, 60, em: const Offset(300, 60));
    await t.pumpAndSettle();
    expect(c.offset, 0);
  });

  testWidgets('o dedo agarra a lista a meio do movimento', (t) async {
    await t.pumpWidget(app(lista()));
    await roda(t, 600);
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 60));
    final g = await t.startGesture(const Offset(300, 300));
    await t.pump(const Duration(milliseconds: 16));
    final onde = c.offset;
    await t.pump(const Duration(milliseconds: 200));
    expect(c.offset, onde);
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('tecla presa: a página desliza com o foco, sem parar, e ele nunca sai do ecrã', (t) async {
    await t.pumpWidget(app(lista()));
    await t.pump();
    var paradas = 0, imagens = 0;
    double fora() {
      final r = FocusManager.instance.primaryFocus!.rect;
      return [0.0, -r.top, r.bottom - 600].reduce((a, b) => a > b ? a : b);
    }

    Future<void> andar(LogicalKeyboardKey k, int n) async {
      for (var i = 0; i < n; i++) {
        await t.sendKeyEvent(k);
        for (var q = 0; q < 3; q++) {
          final antes = c.offset;
          await t.pump(const Duration(milliseconds: 16));
          if (i > 14 && i < n - 1) {
            imagens++;
            if (c.offset == antes) paradas++;
            expect(fora(), lessThan(20), reason: 'passo $i');
          }
        }
      }
    }

    await andar(LogicalKeyboardKey.arrowDown, 40);
    expect((paradas, imagens > 60), (0, true));
    await t.pumpAndSettle();
    expect(fora(), 0);
    expect(find.text('linha 40'), findsOneWidget);
    await andar(LogicalKeyboardKey.arrowUp, 40);
    await t.pumpAndSettle();
    expect(c.offset, 0);
  });
}
