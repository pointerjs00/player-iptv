import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/gestor/calendario_intervalo.dart';

import 'apoio_telemovel.dart';

/// O calendário das datas no telemóvel: tudo à vista sem deslizar (o mês e «Procurar e juntar»),
/// ao toque, sem falar do comando.
void main() {
  final hoje = DateTime(2026, 11, 28);
  setUpAll(carregarRoboto);

  /// Abre o calendário como rota; devolve onde fica o que `escolherIntervalo` devolveu.
  Future<List<DateTimeRange?>> abrir(WidgetTester t) async {
    final resultado = <DateTimeRange?>[];
    await t.pumpWidget(appTelemovel(Builder(
      builder: (c) => Center(
        child: TextButton(
          onPressed: () async => resultado
              .add(await escolherIntervalo(c, inicio: DateTime(2026, 11, 20), fim: DateTime(2026, 11, 25), hoje: hoje)),
          child: const Text('abrir'),
        ),
      ),
    )));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    return resultado;
  }

  Finder dia(int n) => find.descendant(of: find.byType(CalendarioIntervalo), matching: find.text('$n'));

  noTelemovel('o mês inteiro e «Procurar e juntar» cabem no ecrã, sem deslizar', (t, ecra) async {
    await abrir(t);
    noEcra(t, dia(1), ecra, motivo: 'o 1.º dia do mês');
    noEcra(t, dia(30), ecra, motivo: 'o último dia do mês');
    final procurar = find.widgetWithText(FilledButton, 'Procurar e juntar');
    noEcra(t, procurar, ecra);
    expect(t.getSize(procurar).height, greaterThanOrEqualTo(48));
    noEcra(t, find.widgetWithText(OutlinedButton, 'Recomeçar'), ecra);
    // os dias são alvos de toque à medida do dedo
    expect(t.getSize(find.ancestor(of: dia(15), matching: find.byType(GestureDetector)).first).height,
        greaterThanOrEqualTo(40));
    // ao toque: nada de «OK» nem das dicas do comando
    expect(find.textContaining('OK'), findsNothing);
    expect(find.textContaining('Toca no dia'), findsOneWidget);
    for (final d in ['20 nov. 2026', '25 nov. 2026']) {
      semReticencias(t, find.text(d));
    }
  });

  noTelemovel('tocar em dois dias marca o intervalo e «Procurar e juntar» devolve-o', (t, ecra) async {
    final r = await abrir(t);
    await t.tap(dia(10));
    await t.pump();
    await t.tap(dia(14));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Procurar e juntar'));
    await t.pumpAndSettle();
    expect(r.single, DateTimeRange(start: DateTime(2026, 11, 10), end: DateTime(2026, 11, 14)));
  }, configs: const [(360.0, 800.0, 1.0)]);

  noTelemovel('o botão de voltar, no topo, sai sem mudar as datas', (t, ecra) async {
    final r = await abrir(t);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(r.single, isNull);
  }, configs: const [(360.0, 800.0, 1.0)]);
}
