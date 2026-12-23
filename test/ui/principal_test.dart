import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';
import 'package:player_iptv/ui/principal/barra_seccoes.dart';
import 'package:player_iptv/ui/principal/barra_telemovel.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

import 'ajuda_dpad.dart';

/// A casca: três secções fixas (Ver TV, Gestor, Definições) que guardam o estado.

void _tamanho(WidgetTester t, double l, double a) {
  t.view.physicalSize = Size(l, a);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Uma secção com um campo (o texto escrito é estado da secção).
class _ComCampo extends StatelessWidget {
  const _ComCampo(this.nome);
  final String nome;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Text('ECRÃ $nome'),
          TextField(key: Key('campo-$nome')),
        ]),
      );
}

Widget _casca({Seccao inicial = Seccao.verTv, VoidCallback? sair, Widget? verTv}) => TelaPrincipal(
      verTv: verTv ?? const _ComCampo('VER TV'),
      gestor: const _ComCampo('GESTOR'),
      definicoes: const _ComCampo('DEFINIÇÕES'),
      inicial: inicial,
      sair: sair ?? () {},
    );

void main() {
  testWidgets('largura 1280: barra lateral com as 3 secções', (t) async {
    _tamanho(t, 1280, 800);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    final barra = find.byType(BarraSeccoes);
    expect(barra, findsOneWidget);
    expect(t.getSize(barra).width, 112, reason: "a barra estreita do redesenho");
    for (final r in ['Ver TV', 'Gestor', 'Definições']) {
      expect(find.descendant(of: barra, matching: find.text(r)), findsOneWidget, reason: r);
    }
    expect(find.byType(BarraTelemovel), findsNothing);
    expect(find.text('ECRÃ VER TV'), findsOneWidget);
    expect(find.text('ECRÃ GESTOR'), findsNothing, reason: 'só a secção ativa está à vista');
  });

  testWidgets('largura 400: barra em baixo', (t) async {
    _tamanho(t, 400, 800);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.byType(BarraSeccoes), findsNothing);
    final nav = find.byType(BarraTelemovel);
    expect(nav, findsOneWidget);
    expect(t.getRect(nav).bottom, 800, reason: 'em baixo');
    for (final r in ['Ver TV', 'Gestor', 'Definições']) {
      expect(find.descendant(of: nav, matching: find.text(r)), findsOneWidget, reason: r);
    }
    await t.tap(find.descendant(of: nav, matching: find.text('Definições')));
    await t.pumpAndSettle();
    expect(find.text('ECRÃ DEFINIÇÕES').hitTestable(), findsOneWidget);
  });

  testWidgets('largura 800 (tablet ao alto, janela média): barra lateral só com os ícones', (t) async {
    _tamanho(t, 800, 1000);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    final barra = find.byType(BarraSeccoes);
    expect(t.getSize(barra).width, BarraSeccoes.larguraSoIcones);
    expect(find.byType(BarraTelemovel), findsNothing);
    expect(find.descendant(of: barra, matching: find.text('Definições')), findsNothing);
    await t.tap(find.descendant(of: barra, matching: find.byTooltip('Definições')));
    await t.pumpAndSettle();
    expect(find.text('ECRÃ DEFINIÇÕES').hitTestable(), findsOneWidget);
  });

  testWidgets('telemóvel deitado (740×360): as secções cabem na barra', (t) async {
    _tamanho(t, 740, 360);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.byTooltip('Definições').hitTestable(), findsOneWidget);
  });

  for (final (lado, folga) in const [
    ('esquerda', FakeViewPadding(left: 40, top: 20, bottom: 16)),
    ('direita', FakeViewPadding(right: 40, top: 20, bottom: 16)),
  ]) {
    testWidgets('deitado com a câmara à $lado: a barra vai até às bordas e nada fica tapado', (t) async {
      _tamanho(t, 740, 360);
      t.view.padding = folga;
      t.view.viewPadding = folga;
      await t.pumpWidget(appTeste(_casca()));
      await t.pump();
      expect(t.takeException(), isNull);
      final barra = t.getRect(find.byType(BarraSeccoes));
      expect(barra, Rect.fromLTRB(0, 0, BarraSeccoes.larguraSoIcones + folga.left, 360));
      expect(t.getRect(find.byTooltip('Ver TV')).left, greaterThanOrEqualTo(folga.left));
      final conteudo = t.getRect(find.byType(_ComCampo).hitTestable().first);
      expect(conteudo, Rect.fromLTRB(barra.right, 20, 740 - folga.right, 344));
    });
  }

  testWidgets('largura 960 (Android TV): barra lateral', (t) async {
    ecraTvTeste(t);
    await t.pumpWidget(appTeste(_casca()));
    await t.pump();
    expect(find.byType(BarraSeccoes), findsOneWidget);
    expect(find.byType(BarraTelemovel), findsNothing);
  });

  testWidgets('trocar de secção guarda o estado', (t) async {
    _tamanho(t, 1280, 800);
    await t.pumpWidget(appTeste(_casca(inicial: Seccao.gestor)));
    await t.pump();
    expect(find.text('ECRÃ GESTOR'), findsOneWidget);
    await t.enterText(find.byKey(const Key('campo-GESTOR')), 'escrito no Gestor');
    await t.pump();
    final barra = find.byType(BarraSeccoes);
    await t.tap(find.descendant(of: barra, matching: find.text('Ver TV')));
    await t.pumpAndSettle();
    expect(find.text('ECRÃ VER TV').hitTestable(), findsOneWidget);
    expect(find.text('escrito no Gestor'), findsNothing, reason: 'o Gestor está escondido');
    await t.tap(find.descendant(of: barra, matching: find.text('Gestor')));
    await t.pumpAndSettle();
    expect(find.text('escrito no Gestor'), findsOneWidget, reason: 'o texto continua');
  });

  testWidgets('irPara muda de secção a partir do conteúdo', (t) async {
    _tamanho(t, 1280, 800);
    final botao = Builder(
      builder: (c) => Scaffold(
        body: Center(
          child: FilledButton(onPressed: () => TelaPrincipal.irPara(c, Seccao.definicoes), child: const Text('Ir')),
        ),
      ),
    );
    await t.pumpWidget(appTeste(_casca(verTv: botao)));
    await t.pump();
    await t.tap(find.text('Ir'));
    await t.pumpAndSettle();
    expect(find.text('ECRÃ DEFINIÇÕES').hitTestable(), findsOneWidget);
  });

  testWidgets('Voltar em Gestor vai para Ver TV', (t) async {
    _tamanho(t, 1280, 800);
    var saidas = 0;
    await t.pumpWidget(appTeste(_casca(inicial: Seccao.gestor, sair: () => saidas++)));
    await t.pump();
    expect(find.text('ECRÃ GESTOR').hitTestable(), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('ECRÃ VER TV').hitTestable(), findsOneWidget);
    expect(find.textContaining('Carrega outra vez'), findsNothing);
    expect(saidas, 0);
  });

  testWidgets('Voltar em Ver TV chama sair', (t) async {
    _tamanho(t, 1280, 800);
    var saidas = 0;
    await t.pumpWidget(appTeste(_casca(sair: () => saidas++)));
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pump();
    expect(saidas, 1);
  });

  group('D-pad', () {
    late Directory pasta;
    late Biblioteca bib;

    setUp(() async {
      pasta = Directory.systemTemp.createTempSync('principal');
      bib = await Biblioteca.abrir(pasta);
    });
    tearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });

    testWidgets('D-pad: BAIXO na última lista fica nela (não salta para a barra)', (t) async {
      ecraTvTeste(t);
      await t.runAsync(() => bib.adicionar([Importada(contaDeLinha('http://a.com/l.m3u')!)]));
      await t.pumpWidget(appTeste(_casca(verTv: TelaInicio(biblioteca: bib))));
      await t.pump();
      await t.pump();
      expect(textosFocados(), contains('a.com'));
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), contains('a.com'));
    });

    testWidgets('a primeira entrada em Ver TV põe o foco na primeira lista, não nos filtros', (t) async {
      ecraTvTeste(t);
      await t.runAsync(() => bib.adicionar([Importada(contaDeLinha('http://a.com/l.m3u')!)]));
      await t.pumpWidget(appTeste(_casca(verTv: TelaInicio(biblioteca: bib), inicial: Seccao.gestor)));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute(); // Voltar no Gestor: Ver TV
      await t.pumpAndSettle();
      expect(textosFocados(), contains('a.com'));
    });

    testWidgets('D-pad: ESQUERDA no conteúdo chega à barra; DIREITA volta ao conteúdo', (t) async {
      ecraTvTeste(t);
      await t.runAsync(() => bib.adicionar([
            Importada(contaDeLinha('http://a.com/l.m3u')!),
            Importada(contaDeLinha('http://b.com/l.m3u')!),
          ]));
      await t.pumpWidget(appTeste(_casca(verTv: TelaInicio(biblioteca: bib))));
      await t.pump();
      await t.pump();
      expect(textosFocados(), contains('a.com'));
      // do 2.º cartão, ESQUERDA vai ao 1.º (e não à barra)
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), contains('b.com'));
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), contains('a.com'));
      // do 1.º cartão, ESQUERDA chega à secção ativa na barra
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), 'Ver TV');
      // na barra, ESQUERDA não sai dela
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), 'Ver TV');
      // DIREITA volta ao controlo onde se estava
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), contains('a.com'));
      // CIMA no topo do conteúdo também chega à barra
      for (var i = 0; i < 6 && textosFocados() != 'Ver TV'; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowUp);
      }
      expect(textosFocados(), 'Ver TV');
      // BAIXO na barra anda entre as secções e pára na última
      final descer = <String>[];
      for (var i = 0; i < 3; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
        descer.add(textosFocados());
      }
      expect(descer, ['Gestor', 'Definições', 'Definições']);
      await teclaDpad(t, LogicalKeyboardKey.arrowUp);
      expect(textosFocados(), 'Gestor');
      // OK mostra o Gestor e o foco fica na barra; DIREITA entra no conteúdo dele
      await teclaDpad(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(find.text('ECRÃ GESTOR').hitTestable(), findsOneWidget);
      expect(textosFocados(), 'Gestor');
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      final campo = FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>();
      expect(campo?.key, const Key('campo-GESTOR'), reason: 'o campo do Gestor; foco em: ${textosFocados()}');
      // Voltar no Gestor: Ver TV, com o foco onde estava (a pesquisa, de onde CIMA foi à barra)
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('ECRÃ GESTOR').hitTestable(), findsNothing);
      final pesquisa = FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>();
      expect(pesquisa?.decoration?.hintText, 'Pesquisar listas e canais', reason: 'foco em: ${textosFocados()}');
    });
  });
}
