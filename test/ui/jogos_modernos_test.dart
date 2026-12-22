import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/desporto/servico_jogos.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/jogos/linha_jogo.dart';
import 'package:player_iptv/ui/jogos/painel_jogo.dart';
import 'package:player_iptv/ui/definicoes/secao_jogos.dart';

import 'ajuda_dpad.dart';
import 'jogos_apoio.dart';

void main() {
  late Montagem m;

  Future<void> montar(WidgetTester t, {Size ecra = const Size(1600, 1000), bool esconder = false, EstadoJogos? estado,
      List<JogoComCanais>? jogos}) async {
    t.view.physicalSize = ecra;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    m = (await t.runAsync(() => prepararJogos(estado: estado, jogos: jogos)))!;
    addTearDown(() => arrumarJogos(m));
    if (esconder) m.prefs.esconderResultados = true;
    await t.pumpWidget(appTeste(Scaffold(body: m.tela())));
    await t.pump();
  }

  final linha = find.byType(LinhaJogo).first;
  Finder naLinha(String x) => find.descendant(of: linha, matching: find.text(x));

  testWidgets('no ecrã largo o jogo lê-se em linha: casa, golos grandes, fora', (t) async {
    await montar(t);
    final casa = t.getRect(naLinha('Marítimo')), fora = t.getRect(naLinha('Nacional'));
    final gc = t.getRect(naLinha('1')), gf = t.getRect(naLinha('0'));
    expect((casa.center.dy - fora.center.dy).abs(), lessThan(2));
    expect(casa.right < gc.left && gc.right < gf.left && gf.right < fora.left, isTrue);
    final estilo = t.widget<Text>(naLinha('1')).style!;
    expect(estilo.fontSize, greaterThanOrEqualTo(28));
    expect(estilo.fontFeatures, contains(const FontFeature.tabularFigures()));
  });

  testWidgets('no telemóvel as equipas ficam uma por cima da outra, com os golos alinhados à direita', (t) async {
    await montar(t, ecra: const Size(360, 800));
    final casa = t.getRect(naLinha('Marítimo')), fora = t.getRect(naLinha('Nacional'));
    expect(casa.bottom, lessThanOrEqualTo(fora.top + 1));
    expect(t.getRect(naLinha('1')).right, moreOrLessEquals(t.getRect(naLinha('0')).right, epsilon: 1));
    expect(t.widget<Text>(naLinha('1')).style!.fontSize, greaterThanOrEqualTo(22));
  });

  testWidgets('«Esconder resultados»: a lista não os mostra e o detalhe só a pedido', (t) async {
    await montar(t, esconder: true);
    expect(naLinha('1'), findsNothing);
    expect(naLinha("67'"), findsOneWidget, reason: 'o minuto não estraga nada');
    final painel = find.byType(PainelJogo);
    expect(find.descendant(of: painel, matching: find.text('0')), findsNothing);
    await t.tap(find.text('Mostrar resultado'));
    await t.pumpAndSettle();
    expect(find.descendant(of: painel, matching: find.text('0')), findsOneWidget);
    expect(naLinha('1'), findsNothing);
  });

  testWidgets('sem resultado ainda, o detalhe não fala em mostrar', (t) async {
    await montar(t, esconder: true, jogos: [jogoTeste(1, 'Benfica', 'Porto', ['btv'])]);
    expect(find.text('Mostrar resultado'), findsNothing);
  });

  test('«Esconder resultados» vem desligado e fica gravado', () async {
    final p = Directory.systemTemp.createTempSync('jogos_prefs');
    addTearDown(() => p.deleteSync(recursive: true));
    final a = await PreferenciasJogos.abrir(p);
    expect(a.esconderResultados, isFalse);
    a.esconderResultados = true;
    await a.guardar();
    expect((await PreferenciasJogos.abrir(p)).esconderResultados, isTrue);
    a.aplicar({});
    expect(a.esconderResultados, isFalse);
    await a.guardar();
  });

  testWidgets('o interruptor está nas Definições dos Jogos', (t) async {
    await montar(t);
    await t.pumpWidget(appTeste(Scaffold(body: SingleChildScrollView(child: SecaoJogos(preferencias: m.prefs)))));
    await t.tap(find.text('Esconder resultados'));
    await t.pump();
    expect(m.prefs.esconderResultados, isTrue);
  });

  testWidgets('mudar de dia: os jogos entram do lado para onde se vai', (t) async {
    await montar(t);
    m.servico.definir(DateTime(2026, 11, 28), [jogoTeste(1, 'Benfica', 'Porto', ['btv'])],
        estado: const EstadoJogos(carga: Carga.pronto));
    m.servico.definir(hojeJogos, jogosTeste(), estado: const EstadoJogos(carga: Carga.pronto));
    await t.pumpAndSettle();
    final parado = t.getTopLeft(linha).dx;
    await t.tap(find.byTooltip('Dia seguinte'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 30));
    expect(t.getTopLeft(linha).dx, greaterThan(parado + 2));
    await t.pumpAndSettle();
    expect(t.getTopLeft(linha).dx, parado);
    await t.tap(find.byTooltip('Dia anterior'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 30));
    expect(t.getTopLeft(linha).dx, lessThan(parado - 2));
    await t.pumpAndSettle();
  });

  testWidgets('no telemóvel, deslizar para o lado muda de dia', (t) async {
    await montar(t, ecra: const Size(360, 800));
    await t.fling(find.byType(LinhaJogo).first, const Offset(-200, 0), 1200);
    await t.pumpAndSettle();
    expect(find.text('Amanhã, 28 nov'), findsOneWidget);
    await t.fling(find.text('Sem dados dos jogos deste dia'), const Offset(200, 0), 1200);
    await t.pumpAndSettle();
    expect(find.text('Hoje, 27 nov'), findsOneWidget);
  });

  testWidgets('a carregar: nada nos primeiros instantes, depois o esqueleto', (t) async {
    await montar(t);
    m.servico.definir(hojeJogos, jogosTeste(), estado: const EstadoJogos(carga: Carga.aCarregar));
    await t.tap(find.byTooltip('Dia seguinte'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(EsqueletoBrilho), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(EsqueletoBrilho), findsOneWidget);
  });
}
