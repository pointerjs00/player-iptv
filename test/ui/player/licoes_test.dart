import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/idioma/idioma.dart';
import 'package:player_iptv/ui/definicoes/aprender.dart';
import 'package:player_iptv/ui/design/mensagens.dart';
import 'package:player_iptv/ui/player/ajuste_toque.dart';
import 'package:player_iptv/ui/player/controlos_player.dart';
import 'package:player_iptv/ui/player/licoes.dart';
import 'package:player_iptv/ui/player/maquina_controlos.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';

/// As lições da primeira vez no player: cada uma sai quando se faz o gesto dela.
void main() {
  final acoes = <AcaoPlayer>[];
  final chave = GlobalKey<ControlosPlayerState>();

  Future<void> passar(WidgetTester t, [int ms = 500]) async {
    await t.pump();
    await t.pump(Duration(milliseconds: ms));
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> montar(WidgetTester t, ModoUso modo,
      {Size tamanho = const Size(1280, 720), double letra = 1, bool erro = false}) async {
    acoes.clear();
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    AjusteToque? ajuste;
    if (modo == ModoUso.toque) {
      ajuste = AjusteToque();
      addTearDown(ajuste.dispose);
    }
    await t.pumpWidget(MaterialApp(
      theme: temaApp(),
      builder: (_, w) => TemaConformeRealce(child: AnfitriaoMensagens(child: w!)),
      home: Scaffold(
        body: ControlosPlayer(
          key: chave,
          estado: EstadoControlos(canal: 'RTP 1', subtitulo: 'Lista', aTocar: true, velocidade: 1, erro: erro),
          atraso: () => Duration.zero,
          aoAgir: acoes.add,
          aoMudarVelocidade: (_) {},
          definicoes: () => const [],
          canais: (_, _) => const Text('os canais'),
          ajusteToque: ajuste,
          modo: modo,
          licoes: Licao.de(modo, varios: true, comLista: true),
          child: const SizedBox.expand(),
        ),
      ),
    ));
    await passar(t, 1000);
  }

  testWidgets('computador: rato, seta e L; a barra sai entre lições e no fim diz onde está o resto', (t) async {
    await montar(t, ModoUso.teclado);
    expect(find.text('Mexe o rato'), findsOneWidget);
    // a seta ainda não é a lição
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(find.text('Isso mesmo'), findsNothing);

    final rato = await t.createGesture(kind: PointerDeviceKind.mouse);
    await rato.addPointer(location: const Offset(300, 200));
    addTearDown(rato.removePointer);
    await rato.moveTo(const Offset(340, 220));
    await t.pump();
    expect(find.text('Isso mesmo'), findsOneWidget);
    await passar(t, 1000);
    expect(find.text('Carrega na seta para cima'), findsOneWidget);
    expect(chave.currentState!.vista, VistaPlayer.escondida, reason: 'com a barra, a seta andava nos botões');

    await t.pump(const Duration(milliseconds: 900));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await passar(t, 1000);
    expect(acoes, [AcaoPlayer.canalSeguinte, AcaoPlayer.canalSeguinte]);
    expect(find.text('Carrega em L'), findsOneWidget);

    await t.pump(const Duration(milliseconds: 900));
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await passar(t, 1000);
    expect(find.text('os canais'), findsOneWidget);
    expect(find.text('Carrega em L'), findsNothing);
    expect(find.text('O resto está em Definições, Ajuda e sobre.'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('computador: a seta serve também com a barra à vista', (t) async {
    await montar(t, ModoUso.teclado);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await passar(t, 1000);
    await t.pump(const Duration(milliseconds: 900));
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await passar(t);
    expect(chave.currentState!.vista, VistaPlayer.controlos);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(acoes, [AcaoPlayer.canalSeguinte]);
    expect(find.text('Isso mesmo'), findsOneWidget);
    await passar(t, 1000);
    await t.pump(const Duration(seconds: 50));
  });

  testWidgets('telemóvel: tocar, deslizar ao meio (por cima do cartão também) e à direita', (t) async {
    await montar(t, ModoUso.toque, tamanho: const Size(800, 360));
    expect(find.text('Toca no vídeo'), findsOneWidget);
    await t.tapAt(const Offset(400, 60));
    await passar(t, 1000);
    expect(find.text('Desliza para cima no meio'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 900));
    await t.dragFrom(t.getCenter(find.text('Desliza para cima no meio')), const Offset(0, -150));
    await passar(t, 1000);
    expect(acoes, [AcaoPlayer.canalSeguinte]);
    expect(find.text('Desliza à direita'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 900));
    await t.dragFrom(const Offset(740, 250), const Offset(0, -120));
    await passar(t, 1000);
    expect(find.text('Desliza à direita'), findsNothing);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('«Saltar» tira-as; na TV não há botão e saem sozinhas', (t) async {
    await montar(t, ModoUso.toque, tamanho: const Size(800, 360));
    await t.tap(find.text('Saltar'));
    await passar(t);
    expect(find.text('Toca no vídeo'), findsNothing);
    expect(acoes, isEmpty);
    await t.pumpWidget(const SizedBox());

    await montar(t, ModoUso.comando, tamanho: const Size(960, 540));
    expect(find.text('Carrega em OK'), findsOneWidget);
    expect(find.text('Saltar'), findsNothing);
    await t.pump(const Duration(seconds: 46));
    await passar(t);
    expect(find.text('Carrega em OK'), findsNothing);
  });

  testWidgets('com um erro à vista, espera', (t) async {
    await montar(t, ModoUso.teclado, erro: true);
    expect(find.text('Mexe o rato'), findsNothing);
    await t.pump(const Duration(seconds: 50));
  });

  for (final (m, s) in [
    (ModoUso.toque, const Size(360, 720)),
    (ModoUso.toque, const Size(720, 340)),
    (ModoUso.comando, const Size(960, 540)),
  ]) {
    testWidgets('letra a 200 % nos dois idiomas: cabe (${m.name}, ${s.width.round()})', (t) async {
      addTearDown(() => idiomaApp.value = Idioma.values.first);
      for (final i in Idioma.values) {
        idiomaApp.value = i;
        await t.pumpWidget(const SizedBox());
        await montar(t, m, tamanho: s, letra: 2);
        expect(find.text(tr('Aparecem os comandos.')), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pump(const Duration(seconds: 50));
      }
    });
  }

  test('sem outros canais não se ensina a mudar nem a abrir a lista', () {
    expect(Licao.de(ModoUso.teclado, varios: false, comLista: false), [Licao.comandos]);
    expect(Licao.de(ModoUso.comando, varios: false, comLista: false), [Licao.comandos, Licao.sair]);
  });
}
