import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:player_iptv/ui/design/componentes.dart';
import 'package:player_iptv/ui/player/controlo_volume.dart';

import '../apoio/arvore_acessibilidade.dart';
import 'ajuda_dpad.dart';
import 'jogos_apoio.dart';

/// Com um cliente de acessibilidade ligado (leitor de ecrã, automação), a árvore que segue para o
/// motor tem de ser válida em cada atualização: no Windows, uma árvore inválida fecha a app.
void main() {
  final binding = BindingAcessibilidade.garantir();
  setUp(() => binding.arvore = ArvoreAcessibilidade());

  testWidgets('Jogos: abrir e fechar os Filtros não deixa nós sem pai', (t) async {
    t.view.physicalSize = const Size(1280, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = (await t.runAsync(prepararJogos))!;
    addTearDown(() => arrumarJogos(m));
    await t.pumpWidget(appTeste(Scaffold(body: m.tela())));
    await t.pump();
    expect(binding.arvore.erros, isEmpty, reason: 'ao abrir');
    await t.tap(find.text('Filtros'));
    await t.pumpAndSettle();
    expect(binding.arvore.erros, isEmpty, reason: 'com os Filtros abertos');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(binding.arvore.erros, isEmpty, reason: 'depois de fechar');
    expect(binding.arvore.atualizacoes, greaterThan(1));
  });

  testWidgets('um deslizador numa secção escondida não deixa a camada do valor sem pai', (t) async {
    await t.pumpWidget(appTeste(Scaffold(
      body: IndexedStack(index: 0, children: [
        const Text('à vista'),
        Row(children: [Expanded(child: DeslizadorTv(value: .5, onChanged: (_) {}))]),
      ]),
    )));
    await t.pump();
    expect(binding.arvore.erros, isEmpty);
  });

  testWidgets('o volume do player (fora da árvore de acessibilidade) não deixa nós sem pai', (t) async {
    await t.pumpWidget(appTeste(Scaffold(
      body: Center(child: ControloVolume(volume: 40, silencio: false, aoMudar: (_) {}, aoSilencio: (_) {})),
    )));
    await t.pump();
    expect(binding.arvore.erros, isEmpty);
  });
}
