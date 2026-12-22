import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/campo_tv.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/tema.dart';

Widget _app(Widget w, {bool reduzir = false}) => MaterialApp(
      theme: temaApp(),
      builder: (c, f) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reduzir), child: f!),
      home: Scaffold(body: Center(child: w)),
    );

void _telemovel(WidgetTester t) {
  t.view.physicalSize = const Size(400, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _abrirFolha(WidgetTester t, {bool podeFechar = true}) async {
  _telemovel(t);
  await t.pumpWidget(_app(Builder(
      builder: (c) => TextButton(
          onPressed: () => abrirJanela<void>(
              c,
              (_) => PopScope(
                  canPop: podeFechar,
                  child: const Janela(titulo: 'Folha', child: SizedBox(height: 300, child: Text('dentro'))))),
          child: const Text('abrir')))));
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

void main() {
  group('a folha do telemóvel', () {
    testWidgets('segue o dedo e, arrastada menos de 40%, volta ao sítio', (t) async {
      await _abrirFolha(t);
      final antes = t.getTopLeft(find.text('Folha')).dy;
      final g = await t.startGesture(t.getCenter(find.text('Folha')));
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, 60));
      await t.pump();
      expect(t.getTopLeft(find.text('Folha')).dy, greaterThan(antes + 50));
      await t.pump(const Duration(seconds: 1));
      await g.up();
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Folha')).dy, moreOrLessEquals(antes, epsilon: .5));
    });

    testWidgets('arrastada mais de 40%, fecha', (t) async {
      await _abrirFolha(t);
      await t.timedDrag(find.text('Folha'), const Offset(0, 260), const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Folha'), findsNothing);
    });

    testWidgets('um gesto curto e rápido fecha', (t) async {
      await _abrirFolha(t);
      await t.fling(find.text('Folha'), const Offset(0, 80), 1500);
      await t.pumpAndSettle();
      expect(find.text('Folha'), findsNothing);
    });

    testWidgets('se não pode fechar, volta ao sítio', (t) async {
      await _abrirFolha(t, podeFechar: false);
      final antes = t.getTopLeft(find.text('Folha')).dy;
      await t.fling(find.text('Folha'), const Offset(0, 80), 1500);
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Folha')).dy, moreOrLessEquals(antes, epsilon: .5));
    });

    testWidgets('fecha mais depressa do que abre', (t) async {
      await _abrirFolha(t);
      Navigator.pop(t.element(find.text('Folha')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 180));
      await t.pump();
      expect(find.text('Folha'), findsNothing);
    });
  });

  group('campo com erro', () {
    double x(WidgetTester t) => t.getTopLeft(find.byType(TextField)).dx;

    testWidgets('abana uma vez quando o erro aparece e acaba no sítio', (t) async {
      Widget campo(String? erro) => _app(CampoTv(decoration: InputDecoration(errorText: erro)));
      await t.pumpWidget(campo(null));
      final antes = x(t);
      await t.pumpWidget(campo('Não serve'));
      var mexeu = 0.0;
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 16));
        mexeu = (x(t) - antes).abs() > mexeu ? (x(t) - antes).abs() : mexeu;
      }
      expect(mexeu, inInclusiveRange(3, 10));
      await t.pumpAndSettle();
      expect(x(t), antes);
    });

    testWidgets('com «reduzir movimento» não abana', (t) async {
      Widget campo(String? erro) =>
          _app(CampoTv(decoration: InputDecoration(errorText: erro)), reduzir: true);
      await t.pumpWidget(campo(null));
      final antes = x(t);
      await t.pumpWidget(campo('Não serve'));
      await t.pump(const Duration(milliseconds: 60));
      expect(x(t), antes);
    });
  });

  group('estrela', () {
    double escala(WidgetTester t) =>
        t.widget<ScaleTransition>(find.descendant(of: find.byType(Estrela), matching: find.byType(ScaleTransition))).scale.value;
    Widget estrela(bool m, [String de = 'a']) => _app(Estrela(marcada: m, de: de));

    testWidgets('ao marcar salta e fica do tamanho normal', (t) async {
      await t.pumpWidget(estrela(false));
      await t.pumpWidget(estrela(true));
      expect(escala(t), lessThan(.7));
      await t.pump(const Duration(milliseconds: 160));
      expect(escala(t), greaterThan(1.15));
      await t.pumpAndSettle();
      expect(escala(t), 1);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    });

    testWidgets('ao tirar, ou ao passar a ser a de outro canal, não salta', (t) async {
      await t.pumpWidget(estrela(true));
      await t.pumpWidget(estrela(false));
      expect(escala(t), 1);
      await t.pumpWidget(estrela(true, 'b'));
      expect(escala(t), 1);
    });
  });
}
