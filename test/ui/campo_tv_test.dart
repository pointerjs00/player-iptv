import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/campo_tv.dart';

import 'ajuda_dpad.dart';

/// O ✓ do teclado da TV (a ação «Concluído»/«Pesquisar»): o foco tem de continuar no campo, senão a
/// seta seguinte começa outra vez no topo do ecrã.
void main() {
  for (final acao in [TextInputAction.done, TextInputAction.search]) {
    testWidgets('confirmar com o teclado no ecrã ($acao) mantém o foco no campo', (t) async {
      final foco = FocusNode();
      addTearDown(foco.dispose);
      final confirmados = <String>[];
      await t.pumpWidget(appTeste(Scaffold(
        body: Column(children: [
          TextButton(onPressed: () {}, child: const Text('topo')),
          CampoTv(
            focusNode: foco,
            decoration: const InputDecoration(),
            textInputAction: acao,
            onSubmitted: confirmados.add,
          ),
        ]),
      )));
      await t.tap(find.byType(TextField));
      await t.pump();
      await t.pump();
      await t.enterText(find.byType(TextField), 'abc');
      await t.testTextInput.receiveAction(acao);
      await t.pumpAndSettle();
      expect(confirmados, ['abc']);
      expect(foco.hasPrimaryFocus, isTrue);
      expect(t.widget<TextField>(find.byType(TextField)).readOnly, isTrue, reason: 'já não está a escrever');
    });
  }

  testWidgets('«Seguinte» passa ao campo seguinte', (t) async {
    final a = FocusNode(), b = FocusNode();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    await t.pumpWidget(appTeste(Scaffold(
      body: Column(children: [
        CampoTv(focusNode: a, decoration: const InputDecoration(), textInputAction: TextInputAction.next),
        CampoTv(focusNode: b, decoration: const InputDecoration()),
      ]),
    )));
    await t.tap(find.byType(TextField).first);
    await t.pump();
    await t.pump();
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pumpAndSettle();
    expect(b.hasPrimaryFocus, isTrue);
  });
}
