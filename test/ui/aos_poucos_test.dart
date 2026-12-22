import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/gestor/aos_poucos.dart';

void main() {
  Widget filas(int n, bool adiar, List<int> feitas) => MaterialApp(
        home: Column(children: [
          for (var i = 0; i < n; i++)
            AosPoucos(
              key: ValueKey(i),
              altura: 20,
              adiar: () => adiar,
              construir: (_) {
                feitas.add(i);
                return SizedBox(height: 20, child: Text('fila $i'));
              },
            ),
        ]),
      );

  testWidgets('constrói uma fila por frame, de cima para baixo, sem mudar a altura', (t) async {
    final feitas = <int>[];
    await t.pumpWidget(filas(4, true, feitas));
    expect(feitas, isEmpty);
    expect(t.getSize(find.byKey(const ValueKey(3))).height, 20);
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 16));
      expect(feitas, [for (var j = 0; j <= i; j++) j]);
    }
    await t.pump(const Duration(milliseconds: 16));
    expect(feitas, hasLength(4));
  });

  testWidgets('sem adiar aparece logo, e uma fila que sai a meio não estraga as outras', (t) async {
    final feitas = <int>[];
    await t.pumpWidget(filas(3, false, feitas));
    expect(feitas, [0, 1, 2]);
    await t.pumpWidget(const SizedBox());
    feitas.clear();
    await t.pumpWidget(filas(3, true, feitas));
    await t.pumpWidget(filas(1, true, feitas));
    await t.pumpAndSettle();
    expect(find.text('fila 0'), findsOneWidget);
    expect(find.text('fila 2'), findsNothing);
  });
}
