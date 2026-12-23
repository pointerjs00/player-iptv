import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/copia_seguranca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/idioma/idioma.dart';
import 'package:player_iptv/ui/design/mensagens.dart';
import 'package:player_iptv/ui/introducao/introducao.dart';
import 'package:player_iptv/ui/introducao/pecas_introducao.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';

import 'ajuda_dpad.dart';
import 'apoio_gestor.dart';

/// A introdução: da primeira pergunta até um canal a dar.
void main() {
  late ApoioGestor a;
  final abertos = <(String, String?)>[];
  String? copia;

  Future<void> abrir(WidgetTester t, {double largura = 1280, double altura = 800, double letra = 1}) async {
    abertos.clear();
    t.view.physicalSize = Size(largura, altura);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(MaterialApp(
      theme: temaApp(),
      builder: (_, c) => TemaConformeRealce(child: AnfitriaoMensagens(child: c!)),
      home: TelaPrincipal(
        tarefas: a.tarefas,
        verificacao: a.servico,
        rotina: a.rotina,
        introducao: (acabar) => Introducao(
          biblioteca: a.bib,
          area: a.area,
          rotina: a.rotina,
          preferencias: a.prefs,
          aoAcabar: acabar,
          escolherCopia: () async => copia,
          verCanal: (_, _, _, l, c) async => abertos.add((hostDaLista(l), c?.nome)),
        ),
        verTv: Scaffold(body: Center(child: TextButton(onPressed: () {}, child: const Text('ecrã ver tv')))),
        gestor: const Scaffold(body: Text('ecrã gestor')),
        definicoes: const Scaffold(body: Text('ecrã definições')),
      ),
    ));
    await assentar(t);
  }

  Finder cartao(String k) => find.byKey(ValueKey('intro-$k'));

  Future<void> escrever(WidgetTester t, String link) async {
    await tocar(t, cartao('lista'));
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.enterText(find.byType(TextField), link);
    await tocar(t, find.text('Experimentar'));
  }

  String linkDe(String host) => 'http://$host.tv/get.php?username=u&password=p&type=m3u';

  testWidgets('um link que funciona: testa, vai para Ver TV e «Ver agora» abre-a, já com a app por baixo', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    expect(find.text('Vamos pôr TV a dar'), findsOneWidget);
    expect(find.text('ecrã ver tv'), findsNothing);
    expect(Introducao.aVista, isTrue);

    await escrever(t, linkDe('boa1'));
    await esperar(t, () => find.text('Já tens TV').evaluate().isNotEmpty);
    expect(a.emVerTv, ['boa1']);
    expect(find.textContaining('Verificação terminada'), findsNothing, reason: 'a introdução já o disse');

    await t.tap(find.text('Ver agora'));
    await t.pump(esperaDepoisDaIntroducao);
    await assentar(t);
    expect(abertos.single.$1, 'boa1');
    expect(find.text('ecrã ver tv'), findsOneWidget);
    expect(Introducao.aVista, isFalse);
    expect(a.prefs.introducaoVista, isTrue);
    expect(a.prefs.faltaDica(Dica.player), isTrue);
  });

  testWidgets('sem http:// também serve; um texto qualquer diz o que falta', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await escrever(t, '');
    expect(find.text('Escreve primeiro o link.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'olá');
    await t.pump();
    expect(find.text('Escreve primeiro o link.'), findsNothing);
    await tocar(t, find.text('Experimentar'));
    expect(find.textContaining('Isto não parece o link'), findsOneWidget);
    await t.enterText(find.byType(TextField), linkDe('boa1').substring(7));
    await tocar(t, find.text('Experimentar'));
    await esperar(t, () => a.emVerTv.isNotEmpty);
    expect(a.emVerTv, ['boa1']);
  });

  testWidgets('um link que falha: explica, «Corrigir o link» guarda o texto e a lista sai do Gestor', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await escrever(t, linkDe('ma1'));
    await esperar(t, () => find.text('Esta lista não respondeu').evaluate().isNotEmpty);
    expect(a.noGestor, ['ma1']);
    await tocar(t, find.text('Corrigir o link'));
    await esperar(t, () => a.noGestor.isEmpty);
    expect(find.text(linkDe('ma1')), findsOneWidget);
    expect(a.emVerTv, isEmpty);
  });

  testWidgets('respondeu sem imagem: pode ficar-se com ela', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await escrever(t, linkDe('inc1'));
    await esperar(t, () => find.text('Ficar com a lista').evaluate().isNotEmpty);
    await tocar(t, find.text('Ficar com a lista'));
    await esperar(t, () => find.text('ecrã ver tv').evaluate().isNotEmpty);
    expect(a.emVerTv, ['inc1']);
  });

  testWidgets('Voltar a meio do teste cancela-o e volta ao começo', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await escrever(t, linkDe('presa1'));
    await esperar(t, () => a.servico.ocupado);
    expect(find.text('A sintonizar'), findsOneWidget);
    await t.binding.handlePopRoute();
    await assentar(t);
    expect(find.text('Vamos pôr TV a dar'), findsOneWidget);
    a.verificador.soltar();
    await esperar(t, () => !a.servico.ocupado && a.noGestor.isEmpty);
    expect(find.text('Vamos pôr TV a dar'), findsOneWidget, reason: 'o teste que ficou para trás não mexe em nada');
    expect(a.emVerTv, isEmpty);
  });

  testWidgets('procurar por mim: à primeira que dá, já há TV, e a procura continua', (t) async {
    a = await ApoioGestor.criar(t, fontes: {
      siteA: ['boa1', 'presa1'],
      siteB: [],
    });
    await abrir(t);
    await tocar(t, cartao('busca'));
    await esperar(t, () => find.text('Já tens TV').evaluate().isNotEmpty);
    expect(find.textContaining('A procura continua no Gestor.'), findsOneWidget);
    await tocar(t, find.text('Ir para Ver TV'));
    expect(find.text('ecrã ver tv'), findsOneWidget);
    a.verificador.soltar();
    await esperar(t, () => !a.rotina.aCorrer);
  });

  testWidgets('procurar sem nada hoje: repete com 7 dias, uma só vez, e depois diz que não há', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await tocar(t, cartao('busca'));
    await esperar(t, () => find.text('Nenhuma lista deu imagem').evaluate().isNotEmpty);
    expect(a.fontes.lidas.where((x) => x == siteA), hasLength(2));
  });

  testWidgets('os sítios não respondem: diz que é a ligação', (t) async {
    a = await ApoioGestor.criar(t, fontes: {siteA: null, siteB: null});
    await abrir(t);
    await tocar(t, cartao('busca'));
    await esperar(t, () => find.text('Não foi possível procurar').evaluate().isNotEmpty);
    await tocar(t, find.text('Já tenho uma lista'));
    expect(find.text('Cola o link da tua lista'), findsOneWidget);
  });

  testWidgets('«Explorar sem ajuda» entra logo e não deixa dicas à espera', (t) async {
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await tocar(t, cartao('saltar'));
    expect(find.text('ecrã ver tv'), findsOneWidget);
    expect(a.prefs.introducaoVista, isTrue);
    expect([for (final d in Dica.values) a.prefs.faltaDica(d)], everyElement(isFalse));
  });

  testWidgets('espera pela imagem do canal, mas não para sempre', (t) async {
    final porta = Completer<Uint8List?>();
    a = await ApoioGestor.criar(t, tirarImagem: (_) => porta.future);
    await abrir(t);
    await escrever(t, linkDe('boa1'));
    await esperar(t, () => a.emVerTv.isNotEmpty);
    expect(find.text('Já tens TV'), findsNothing);
    // sem imagem, não se espera para sempre
    await esperar(t, () => find.text('Já tens TV').evaluate().isNotEmpty);
    porta.complete(null);
  });

  testWidgets('trazer de outro aparelho: vêm as listas e a que funciona fica pronta a ver', (t) async {
    final b = await ApoioGestor.criar(t, verTv: {'ma1': '', 'boa1': 'funciona'});
    copia = utf8.decode(codificarCopia(b.bib, b.area, b.prefs));
    addTearDown(() => copia = null);
    a = await ApoioGestor.criar(t);
    await abrir(t);
    await tocar(t, cartao('copia'));
    await tocar(t, find.text('Abrir a cópia'));
    await esperar(t, () => find.text('Já tens TV').evaluate().isNotEmpty);
    expect(a.emVerTv.toSet(), {'ma1', 'boa1'});
    expect(find.textContaining('Vieram 2 listas.'), findsOneWidget);
    await tocar(t, find.text('Ir para Ver TV'));
    expect(find.text('ecrã ver tv'), findsOneWidget);
  });

  testWidgets('aberta por cima da app: Voltar fecha-a, e «Explorar sem ajuda» também', (t) async {
    a = await ApoioGestor.criar(t);
    await t.pumpWidget(appTeste(Builder(
        builder: (context) => TextButton(
            onPressed: () => abrirIntroducao(
                context,
                (acabar) => Introducao(
                    biblioteca: a.bib, area: a.area, rotina: a.rotina, preferencias: a.prefs, aoAcabar: acabar)),
            child: const Text('abrir')))));
    for (final sair in [() => t.binding.handlePopRoute(), () => tocar(t, cartao('saltar'))]) {
      await t.tap(find.text('abrir'));
      await assentar(t);
      expect(find.byType(Introducao), findsOneWidget);
      await sair();
      await assentar(t);
      expect(find.byType(Introducao), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    }
  });

  testWidgets('comando: o primeiro cartão tem o foco, BAIXO anda e OK entra', (t) async {
    a = await ApoioGestor.criar(t);
    ecraTvTeste(t);
    await abrir(t, largura: 960, altura: 540);
    expect(textosFocados(), startsWith('Já tenho uma lista'));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(textosFocados(), startsWith('Procurar listas por mim'));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await assentar(t);
    expect(find.text('Escreve o link da tua lista'), findsOneWidget);
    expect(find.text('Colar'), findsNothing);
  });

  for (final (nome, l, h) in [('telemóvel', 360.0, 720.0), ('deitado', 740.0, 340.0), ('TV', 960.0, 540.0)]) {
    testWidgets('$nome, letra a 200 %, nos dois idiomas: nada sai do ecrã em nenhum passo', (t) async {
      addTearDown(() => idiomaApp.value = Idioma.values.first);
      for (final i in Idioma.values) {
        idiomaApp.value = i;
        a = await ApoioGestor.criar(t);
        await t.pumpWidget(const SizedBox());
        await abrir(t, largura: l, altura: h, letra: 2);
        for (final k in ['lista', 'copia']) {
          await tocar(t, cartao(k));
          expect(t.takeException(), isNull);
          await tocar(t, find.text(tr('Voltar')));
        }
        await tocar(t, cartao('busca'));
        await esperar(t, () => find.text(tr('Tentar de novo')).evaluate().isNotEmpty);
        expect(t.takeException(), isNull);
      }
    });
  }

  test('etapaDoPasso segue os passos da verificação', () {
    expect(etapaDoPasso('na fila'), 0);
    expect(etapaDoPasso('a resolver o DNS'), 0);
    expect(etapaDoPasso(tr('a ligar ao portal ({0})', ['x'])), 0);
    expect(etapaDoPasso('a ler a lista'), 1);
    expect(etapaDoPasso('canal 2/3 · RTP 1'), 2);
  });
}
