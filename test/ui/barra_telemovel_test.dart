import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/ui/definicoes/tela_definicoes.dart';
import 'package:player_iptv/ui/inicio/cartao_lista.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';
import 'package:player_iptv/ui/jogos/linha_jogo.dart';
import 'package:player_iptv/ui/principal/barra_telemovel.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

import 'ajuda_dpad.dart';
import 'apoio_gestor.dart';
import 'jogos_apoio.dart' hide FontesFalsas;

/// A barra das secções no telemóvel: uma cápsula a flutuar, com o conteúdo a passar por trás.

void _telemovel(WidgetTester t, {double l = 360, double a = 740, double sistema = 0}) {
  t.view.physicalSize = Size(l, a);
  t.view.devicePixelRatio = 1;
  t.view.padding = FakeViewPadding(bottom: sistema);
  t.view.viewPadding = FakeViewPadding(bottom: sistema);
  addTearDown(t.view.reset);
}

Widget _casca({Widget? verTv}) => TelaPrincipal(
      verTv: verTv ?? const Text('ECRÃ VER TV'),
      jogos: const Text('ECRÃ JOGOS'),
      gestor: const Text('ECRÃ GESTOR'),
      definicoes: const Text('ECRÃ DEFINIÇÕES'),
      sair: () {},
    );

final _capsula = find.byKey(const Key('capsula-seccoes'));
final _destaque = find.byKey(const Key('destaque-seccao'));

void main() {
  testWidgets('flutua: margem dos lados e por cima da barra do sistema', (t) async {
    _telemovel(t, sistema: 48);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    final r = t.getRect(_capsula);
    expect(r.left, 16);
    expect(r.right, 360 - 16);
    expect(r.bottom, lessThan(740 - 48));
    expect(r.height, greaterThanOrEqualTo(56));
  });

  testWidgets('o destaque desliza para a secção escolhida', (t) async {
    _telemovel(t);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    final barra = find.byType(BarraTelemovel);
    final antes = t.getCenter(_destaque).dx;
    final alvo = t.getCenter(find.descendant(of: barra, matching: find.text('Gestor'))).dx;
    await t.tap(find.descendant(of: barra, matching: find.text('Gestor')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    expect(t.getCenter(_destaque).dx, inExclusiveRange(antes, alvo));
    await t.pumpAndSettle();
    expect(t.getCenter(_destaque).dx, moreOrLessEquals(alvo, epsilon: 1));
    expect(find.text('ECRÃ GESTOR').hitTestable(), findsOneWidget);
  });

  testWidgets('com «reduzir movimento» o destaque salta logo', (t) async {
    _telemovel(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    final definicoes = find.descendant(of: find.byType(BarraTelemovel), matching: find.text('Definições'));
    await t.tap(definicoes);
    await t.pump();
    await t.pump();
    expect(t.getCenter(_destaque).dx, moreOrLessEquals(t.getCenter(definicoes).dx, epsilon: 1));
  });

  testWidgets('o conteúdo passa por trás, sabe quanto a barra ocupa e toca-se ao lado dela', (t) async {
    _telemovel(t);
    late double fundo;
    var toques = 0;
    await t.pumpWidget(appTeste(_casca(
      verTv: Builder(builder: (c) {
        fundo = MediaQuery.paddingOf(c).bottom;
        return GestureDetector(
            behavior: HitTestBehavior.opaque, onTap: () => toques++, child: const SizedBox.expand(key: Key('conteudo')));
      }),
    )));
    await t.pump();
    expect(t.getRect(find.byKey(const Key('conteudo'))).bottom, 740);
    expect(fundo, greaterThanOrEqualTo(740 - t.getRect(_capsula).top));
    await t.tapAt(Offset(4, t.getCenter(_capsula).dy));
    expect(toques, 1);
  });

  testWidgets('letra do sistema a dobrar num ecrã de 320: cabe', (t) async {
    _telemovel(t, l: 320, a: 640);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('Definições').hitTestable(), findsOneWidget);
  });

  testWidgets('leitor de ecrã: botão, com a secção à vista marcada', (t) async {
    _telemovel(t);
    final h = t.ensureSemantics();
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    SemanticsData de(String s) => t
        .getSemantics(find.descendant(of: find.byType(BarraTelemovel), matching: find.text(s)))
        .getSemanticsData();
    expect(de('Ver TV').flagsCollection.isSelected, Tristate.isTrue);
    expect(de('Jogos').flagsCollection.isSelected, Tristate.isFalse);
    expect(de('Jogos').flagsCollection.isButton, isTrue);
    expect(de('Jogos').hasAction(SemanticsAction.tap), isTrue);
    h.dispose();
  });

  group('no fim da lista, nada fica tapado pela barra:', () {
    Future<void> aoFim(WidgetTester t, Finder dentro) async {
      final rolavel = find.ancestor(of: dentro.first, matching: find.byType(Scrollable)).first;
      for (var i = 0; i < 15; i++) {
        await t.drag(rolavel, const Offset(0, -600), warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    double topo(WidgetTester t) => t.getRect(_capsula).top;

    testWidgets('Ver TV', (t) async {
      final a = await ApoioGestor.criar(t, verTv: {for (var i = 0; i < 12; i++) 'boa$i': 'funciona'});
      _telemovel(t);
      await t.pumpWidget(appTeste(a.casca(inicial: Seccao.verTv, verTv: TelaInicio(biblioteca: a.bib))));
      await t.pump(const Duration(seconds: 2));
      await aoFim(t, find.byType(CartaoLista));
      expect(t.getRect(find.byType(CartaoLista).last).bottom, lessThanOrEqualTo(topo(t)));
    });

    testWidgets('Gestor: as ações ficam por cima da barra', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {for (var i = 0; i < 12; i++) 'boa$i': 'funciona'});
      await a.abrir(t, largura: 360, altura: 740);
      // no telemóvel as ações só aparecem com listas marcadas
      await t.scrollUntilVisible(find.byKey(const Key('marcar-todas')), 200, scrollable: find.byType(Scrollable).first);
      await tocar(t, find.byKey(const Key('marcar-todas')));
      await assentar(t);
      expect(t.getRect(find.byKey(const ValueKey('acao-verificar'))).bottom, lessThanOrEqualTo(topo(t)));
    });

    testWidgets('Gestor vazio: chega-se à última origem', (t) async {
      final a = await ApoioGestor.criar(t);
      await a.abrir(t, largura: 360, altura: 480);
      final origens = find.byType(OutlinedButton);
      await aoFim(t, origens);
      expect(t.getRect(origens.last).bottom, lessThanOrEqualTo(topo(t)));
    });

    testWidgets('Jogos', (t) async {
      _telemovel(t);
      final m = (await t.runAsync(prepararJogos))!;
      addTearDown(() => arrumarJogos(m));
      m.prefs.mostrarSemCanal = true;
      await t.pumpWidget(appTeste(TelaPrincipal(
          verTv: const SizedBox(), jogos: m.tela(), gestor: const SizedBox(), definicoes: const SizedBox(), inicial: Seccao.jogos)));
      await t.pump();
      await aoFim(t, find.byType(LinhaJogo));
      expect(t.getRect(find.byType(LinhaJogo).last).bottom, lessThanOrEqualTo(topo(t)));
    });

    testWidgets('Definições', (t) async {
      final a = await ApoioGestor.criar(t);
      _telemovel(t, a: 420);
      await t.pumpWidget(appTeste(TelaPrincipal(
          verTv: const SizedBox(),
          gestor: const SizedBox(),
          definicoes: TelaDefinicoes(biblioteca: a.bib, area: a.area, preferencias: Preferencias.omissao(), android: true),
          inicial: Seccao.definicoes)));
      await t.pump();
      await aoFim(t, find.byKey(const ValueKey('categoria-geral')));
      final ultima = find.byKey(const ValueKey('categoria-avancado'));
      expect(t.getRect(ultima).bottom, lessThanOrEqualTo(topo(t)));
      // e dentro de uma categoria
      await t.tap(ultima);
      await t.pump(const Duration(milliseconds: 400));
      final lista = t.widget<ListView>(find.byType(ListView).last);
      expect(lista.padding!.resolve(TextDirection.ltr).bottom, greaterThanOrEqualTo(420 - topo(t)));
    });
  });
}
