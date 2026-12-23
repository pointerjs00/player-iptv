import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/definicoes/aprender.dart';
import 'package:player_iptv/ui/definicoes/tela_definicoes.dart';
import 'package:player_iptv/ui/design/dica_ecra.dart';
import 'package:player_iptv/ui/player/maquina_controlos.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

import 'ajuda_dpad.dart';

/// «Aprender a usar», nas Definições.
void main() {
  late Directory pasta;
  late Biblioteca bib;
  late AreaGestor area;
  late Preferencias prefs;
  late PreferenciasJogos jogos;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('aprender');
    bib = await Biblioteca.abrir(pasta);
    area = await AreaGestor.abrir(pasta);
    prefs = await Preferencias.abrir(pasta);
    jogos = await PreferenciasJogos.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  Widget tela({bool comJogos = true}) => TelaDefinicoes(
      biblioteca: bib, area: area, preferencias: prefs, jogos: comJogos ? jogos : null, android: true);

  Finder tema(TemaAprender t) => find.byKey(ValueKey('tema-${t.name}'));
  List<String> teclas(WidgetTester t) => [for (final x in t.widgetList<Tecla>(find.byType(Tecla))) x.texto];

  Future<void> telemovel(WidgetTester t, {double letra = 1, bool comJogos = true}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(appTeste(tela(comJogos: comJogos)));
    await t.pumpAndSettle();
  }

  testWidgets('«Experimentar num canal» abre o último visto com as lições; sem nenhum, não aparece', (t) async {
    final abertos = <String?>[];
    Future<void> irAoPlayer() async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(appTeste(TelaDefinicoes(
          biblioteca: bib,
          area: area,
          preferencias: prefs,
          jogos: jogos,
          android: true,
          verCanal: (_, _, _, l, c) async => abertos.add(c?.nome))));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cartao-aprender')));
      await t.pumpAndSettle();
      await t.tap(tema(TemaAprender.player));
      await t.pumpAndSettle();
    }

    await irAoPlayer();
    expect(find.text('Experimentar num canal'), findsNothing);
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://boa.tv/get.php?username=u&password=p&type=m3u')!, null)]);
      await bib.registarVisto(bib.listas.single.id, const Canal(id: '7', nome: 'RTP 1', grupo: 'PT'));
    });
    await irAoPlayer();
    await t.ensureVisible(find.text('Experimentar num canal'));
    await t.tap(find.text('Experimentar num canal'));
    await t.pumpAndSettle();
    expect(abertos, ['RTP 1']);
    expect(prefs.faltaDica(Dica.player), isTrue);
  });

  testWidgets('dica de um ecrã: só depois de armada, e «Percebi» tira-a de vez', (t) async {
    Widget w() => appTeste(Scaffold(
        body: DicaEcra(Dica.gestor, titulo: 'Título.', texto: 'texto', preferencias: prefs)));
    await t.pumpWidget(w());
    expect(find.text('Percebi'), findsNothing);
    prefs.armarDicas([Dica.gestor]);
    await t.pumpAndSettle();
    expect(find.textContaining('Título.'), findsOneWidget);
    prefs.dicas = false; // «Dicas na primeira vez» desligado
    await t.pumpAndSettle();
    expect(find.text('Percebi'), findsNothing);
    prefs.dicas = true;
    await t.pumpAndSettle();
    await t.tap(find.text('Percebi'));
    await t.pumpAndSettle();
    expect(find.text('Percebi'), findsNothing);
    expect(prefs.faltaDica(Dica.gestor), isFalse);
  });

  testWidgets('telemóvel: do cartão no topo aos temas, a um tema, e Voltar desfaz passo a passo', (t) async {
    await telemovel(t);
    await t.tap(find.byKey(const ValueKey('cartao-aprender')));
    await t.pumpAndSettle();
    expect(find.text('Com os gestos do telemóvel.'), findsOneWidget);
    for (final x in TemaAprender.values) {
      expect(tema(x), findsOneWidget);
    }
    await t.tap(tema(TemaAprender.player));
    await t.pumpAndSettle();
    expect(teclas(t), ['Tocar', 'Deslizar no meio', 'Deslizar à direita', 'Deslizar à esquerda']);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(tema(TemaAprender.player), findsOneWidget);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cartao-aprender')), findsOneWidget);
    expect(find.byKey(const ValueKey('categoria-geral')), findsOneWidget);
  });

  testWidgets('telemóvel: aberto em «Ajuda e sobre», Voltar regressa a ela', (t) async {
    await telemovel(t);
    await t.tap(find.byKey(const ValueKey('categoria-ajuda')));
    await t.pumpAndSettle();
    await t.tap(find.text('Aprender a usar'));
    await t.pumpAndSettle();
    expect(tema(TemaAprender.verTv), findsOneWidget);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('novidades')), findsOneWidget);
  });

  testWidgets('sem a secção Jogos (partilha), o tema dela não aparece', (t) async {
    await telemovel(t, comJogos: false);
    await t.tap(find.byKey(const ValueKey('cartao-aprender')));
    await t.pumpAndSettle();
    expect(tema(TemaAprender.jogos), findsNothing);
    expect(tema(TemaAprender.outro), findsOneWidget);
  });

  testWidgets('telemóvel com a letra a 200 %: nada transborda em nenhum tema', (t) async {
    await telemovel(t, letra: 2);
    await t.tap(find.byKey(const ValueKey('cartao-aprender')));
    await t.pumpAndSettle();
    for (final x in TemaAprender.values) {
      await t.scrollUntilVisible(tema(x), 120, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(tema(x));
      await t.pumpAndSettle();
      await t.tap(tema(x));
      await t.pumpAndSettle();
      expect(find.byType(PassosTema), findsOneWidget);
      expect(t.takeException(), isNull, reason: x.name);
      await t.tap(find.byTooltip('Voltar'));
      await t.pumpAndSettle();
    }
  });

  testWidgets('procurar encontra-o, e abre-o sem a pesquisa', (t) async {
    t.view.physicalSize = const Size(1200, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(appTeste(tela()));
    await t.pumpAndSettle();
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.enterText(find.byType(TextField), 'gestos');
    await t.pumpAndSettle();
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('aprender'))) + const Offset(40, 24));
    await t.pumpAndSettle();
    expect(tema(TemaAprender.verTv), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
    // clicar na categoria volta às opções dela
    await t.tap(find.byKey(const ValueKey('categoria-ajuda')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('novidades')), findsOneWidget);
  });

  testWidgets('na TV, tudo com o comando: os temas lado a lado, um tema e Voltar ao sítio', (t) async {
    ecraTvTeste(t);
    await t.pumpWidget(appTeste(TelaPrincipal(
        inicial: Seccao.definicoes, verTv: const SizedBox(), gestor: const SizedBox(), definicoes: tela())));
    await t.pumpAndSettle();
    Focus.of(t.element(find.descendant(of: find.byKey(const ValueKey('categoria-ajuda')), matching: find.text('Ajuda e sobre'))))
        .requestFocus();
    await t.pumpAndSettle();
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    expect(textosFocados(), startsWith('Aprender a usar'));
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(textosFocados(), startsWith('Ver TV'));
    expect(find.text('Com os botões do comando.'), findsOneWidget);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    expect(textosFocados(), startsWith('No player'));
    await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
    expect(textosFocados(), startsWith('Ver TV'), reason: 'ao cartão do lado, não às categorias');
    await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'Categoria ajuda');
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await teclaDpad(t, LogicalKeyboardKey.arrowRight);
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(teclas(t), ['OK', '▲ ▼', '◀ ▶', '0 a 9']);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(textosFocados(), startsWith('No player'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(textosFocados(), startsWith('Aprender a usar'));
    expect(t.takeException(), isNull);
  });

  test('o que se ensina das teclas do player é o que elas fazem', () {
    AcaoPlayer faz(LogicalKeyboardKey k) => MaquinaControlos().tecla(k);
    expect(faz(LogicalKeyboardKey.arrowUp), AcaoPlayer.canalSeguinte);
    expect(faz(LogicalKeyboardKey.arrowDown), AcaoPlayer.canalAnterior);
    expect(faz(LogicalKeyboardKey.arrowLeft), AcaoPlayer.recuar);
    expect(faz(LogicalKeyboardKey.arrowRight), AcaoPlayer.avancar);
    expect(faz(LogicalKeyboardKey.keyL), AcaoPlayer.alternarLista);
    expect(faz(LogicalKeyboardKey.f11), AcaoPlayer.ecraInteiro);
    expect(faz(LogicalKeyboardKey.select), AcaoPlayer.mostrarControlos);
    expect(faz(LogicalKeyboardKey.digit7), AcaoPlayer.algarismo);
  });

  test('cada tema tem o que fazer em todos os aparelhos', () {
    for (final x in TemaAprender.values) {
      for (final m in ModoUso.values) {
        expect(x.passos(m).length, greaterThanOrEqualTo(2), reason: '${x.name} ${m.name}');
      }
    }
  });
}
