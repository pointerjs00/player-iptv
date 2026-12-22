import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart';
import 'package:player_iptv/ui/gestor/juntar.dart';
import 'package:player_iptv/ui/gestor/linha_gestor.dart';
import 'package:player_iptv/ui/gestor/placar.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

import 'ajuda_dpad.dart';
import 'apoio_gestor.dart';
import 'apoio_telemovel.dart' show carregarRoboto;

Finder acao(AcaoRotina a) => find.byKey(ValueKey(a));
Finder linhaDe(String host) => find.ancestor(of: find.textContaining('$host.tv'), matching: find.byType(LinhaGestor));
Finder filtro(String nome) => find.byKey(ValueKey('filtro-$nome'));
Finder barra(String acao) => find.byKey(ValueKey('acao-$acao'));
String alvo(WidgetTester t) => t.widget<Text>(find.byKey(const Key('alvo'))).data!;
Future<void> tecla(WidgetTester t, LogicalKeyboardKey k) => teclaDpad(t, k);

/// O placar: (a funcionar, verificadas, por verificar) e a linha do tempo.
(int, int, int) placar(WidgetTester t) {
  final p = t.widget<Placar>(find.byType(Placar));
  return (p.funcionam, p.feitas, p.porVerificar);
}

String tempo(WidgetTester t) => t.widget<Text>(find.byKey(const Key('linha-tempo'))).textSpan!.toPlainText();

const quatro = {'boa1': 'funciona', 'inc1': 'inconclusivo', 'ma1': 'nao_funciona', 'nova1': ''};

void main() {
  setUpAll(carregarRoboto);

  group('Cartão', () {
    testWidgets('parada: diz onde procura e «Atualizar tudo» faz o resto, até estarem em Ver TV', (t) async {
      final a =
          await ApoioGestor.criar(t, verTv: {'boa0': 'funciona'}, fontes: {siteA: ['boa1', 'ma1'], siteB: ['inc1']});
      await a.abrir(t);
      expect(find.text('Arranjar listas para hoje'), findsOneWidget);
      expect(
          find.text('Procura listas de hoje em 2 sites, verifica-as com a de Ver TV e envia as boas.'), findsOneWidget);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim && !a.rotina.aInsistir);
      expect(a.emVerTv, ['boa0', 'boa1', 'inc1']);
      expect((placar(t), tempo(t)), ((2, 4, 0), 'Pronto'));
      expect(find.text('1 é nova. Há mais 1 inconclusiva.'), findsOneWidget);
    });

    testWidgets('sem fontes: só «Escolher fontes»', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {});
      await a.abrir(t);
      expect(find.text('Escolhe onde procurar'), findsOneWidget);
      expect(acao(AcaoRotina.atualizar), findsNothing);
      await tocar(t, acao(AcaoRotina.fontes));
      expect(find.text('Onde procurar'), findsOneWidget);
    });

    testWidgets('a verificar: o placar conta-as e «Ver já» abre as que já dão; fora do Gestor, avisa no fim', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1', 'presa1']});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.boasEmVerTv == 1);
      expect(placar(t), (1, 1, 1));
      expect(find.byKey(ValueKey('ver-${a.bib.listas.single.id}')), findsOneWidget);
      await tocar(t, find.text('Ver TV').hitTestable().first);
      expect(find.text('ecrã ver tv').hitTestable(), findsOneWidget);
      a.verificador.soltar();
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(find.text('Pronto: 2 listas a funcionar em Ver TV').hitTestable(), findsOneWidget);
      expect(find.textContaining('Verificação terminada'), findsNothing, reason: 'um aviso só');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('«Parar» não pede confirmação e «Continuar» segue com as que faltam', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1', 'presa1']});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.boasEmVerTv == 1);
      await tocar(t, acao(AcaoRotina.parar));
      expect(a.rotina.fase, FaseRotina.interrompida);
      expect((placar(t), tempo(t)), ((1, 1, 1), 'Parada'));
      expect(find.text('Continuar (1)'), findsOneWidget);
      a.verificador.soltar();
      await tocar(t, acao(AcaoRotina.continuar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect((placar(t), tempo(t)), ((2, 2, 0), 'Pronto'));
    });

    testWidgets('em pausa enquanto se vê um canal; «Continuar já» retoma', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1', 'presa1']});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.boasEmVerTv == 1);
      a.servico.pausar();
      await assentar(t);
      expect(find.text('Em pausa enquanto vês'), findsOneWidget);
      a.verificador.soltar();
      await tocar(t, acao(AcaoRotina.continuarJa));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
    });

    testWidgets('«Ver já»: vazia ao começar, as novas à direita, e tocar abre essa lista', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['presa1', 'boa1', 'boa2']});
      await a.abrir(t);
      expect(find.text('Ver já'), findsNothing, reason: 'parada, não aparece');
      a.fontes.porta = Completer();
      await t.tap(acao(AcaoRotina.atualizar));
      await assentar(t);
      a.fontes.porta!.complete();
      await esperar(t, () => a.rotina.boasEmVerTv == 2);
      a.verificador.soltar();
      await esperar(t, () => a.rotina.boasEmVerTv == 3);
      final x = [
        for (final h in ['boa1', 'boa2', 'presa1'])
          t.getTopLeft(find.byKey(ValueKey('ver-${a.bib.listas.firstWhere((l) => hostDaLista(l) == h).id}'))).dx,
      ];
      expect(x, [...x]..sort(), reason: 'pela ordem em que apareceram');
      await tocar(t, find.byKey(ValueKey('ver-${a.bib.listas.firstWhere((l) => hostDaLista(l) == 'boa2').id}')));
      expect(a.abertos.single.$1, 'boa2');
    });

    testWidgets('«Ver já»: a imagem do canal no cartão; sem ela, o logótipo', (t) async {
      final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
      final a = await ApoioGestor.criar(t,
          fontes: {siteA: ['boa1', 'boa2']},
          tirarImagem: (v) async => String.fromCharCodes(v).startsWith('boa1') ? png : null);
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.boasEmVerTv == 2 && a.rotina.fase == FaseRotina.fim);
      Finder no(String h) => find.descendant(
          of: find.byKey(ValueKey('ver-${a.bib.listas.firstWhere((l) => hostDaLista(l) == h).id}')),
          matching: find.byKey(const Key('imagem-canal')));
      expect(no('boa1'), findsOneWidget);
      expect(no('boa2'), findsNothing);
    });

    testWidgets('com muitas listas: a meta à vista, pára nela e «Verificar o resto» continua', (t) async {
      final a = await ApoioGestor.criar(t, muitas: 55, fontes: {siteA: [for (var i = 0; i < 70; i++) 'boa$i']});
      a.prefs.metaListas = 50;
      await a.abrir(t);
      expect(find.byKey(const ValueKey('meta-50')), findsNothing);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.naMeta && a.rotina.fase == FaseRotina.fim && !a.servico.ocupado,
          voltas: 1500);
      expect(placar(t).$1, greaterThanOrEqualTo(50));
      expect(tempo(t), 'Pronto, as outras ficam guardadas');
      expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('meta-50'))).selected, isTrue);
      await tocar(t, acao(AcaoRotina.resto));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim && a.rotina.porVerificar == 0, voltas: 1500);
      expect(placar(t), (70, 70, 0));
    });

    testWidgets('no fim: as que deixaram de funcionar tiram-se com caixas, e «Desfazer» repõe', (t) async {
      final a = await ApoioGestor.criar(t, verTv: {'boa0': 'funciona', 'ma0': 'funciona', 'ma9': 'funciona'});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      await tocar(t, find.text('Tirar as 2 que falharam'));
      expect(find.text('Tirar 2 listas'), findsOneWidget);
      await tocar(t, find.byType(ListTile).first);
      expect(find.text('Tirar 1 lista'), findsOneWidget);
      await t.tap(find.text('Tirar 1 lista'));
      await esperar(t, () => find.text('1 lista saiu de Ver TV').evaluate().isNotEmpty);
      expect(a.bib.listas.length, 2);
      await t.tap(find.textContaining('Desfazer'));
      await esperar(t, () => a.bib.listas.length == 3);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('nenhuma serviu: sugere outras fontes', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['ma1']});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(find.text('Nenhuma lista funcionou'), findsOneWidget);
      expect(acao(AcaoRotina.fontes), findsOneWidget);
    });

    testWidgets('uma fonte que falha está em Detalhes, com «Tentar outra vez»', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1'], siteB: null});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(find.text('1 fonte falhou. Em Detalhes podes tentar outra vez.'), findsOneWidget);
      a.fontes.dao[siteB] = ['boa2'];
      await tocar(t, acao(AcaoRotina.detalhes));
      expect(find.text('b.pt'), findsOneWidget);
      expect(find.text('sem rede'), findsOneWidget);
      await t.tap(find.byKey(const Key('repetir-fontes')));
      await esperar(t, () => a.emVerTv.length == 2 && a.rotina.fase == FaseRotina.fim);
      expect(a.rotina.fontesFalhadas, isEmpty);
    });
  });

  group('Listas', () {
    testWidgets('os filtros têm os totais e a barra diz a que se aplica', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro, verTv: {'boa1': 'funciona'});
      await a.abrir(t);
      for (final n in ['Todas 4', 'Funcionam 1', 'Inconclusivas 1', 'Não funcionam 1', 'Por verificar 1']) {
        expect(find.descendant(of: find.byType(ChoiceChip), matching: find.text(n)), findsOneWidget, reason: n);
      }
      expect(alvo(t), 'Todas as 4 listas');
      expect(find.descendant(of: linhaDe('boa1'), matching: find.text('Em Ver TV')), findsOneWidget);
      expect(find.descendant(of: linhaDe('ma1'), matching: find.textContaining('há 5 min', findRichText: true)),
          findsOneWidget);
      await tocar(t, filtro('Funcionam'));
      expect(find.byType(LinhaGestor), findsOneWidget);
      expect(alvo(t), '1 lista: funcionam');
    });

    testWidgets('mudar de filtro não desmarca, e a barra diz quantas estão fora dele', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      await tocar(t, linhaDe('boa1'));
      await tocar(t, linhaDe('inc1'));
      expect(alvo(t), '2 listas marcadas');
      await tocar(t, filtro('Funcionam'));
      expect(alvo(t), '2 marcadas, 1 fora deste filtro');
      await tocar(t, filtro('Todas'));
      expect(alvo(t), '2 listas marcadas');
    });

    testWidgets('«Marcar todas» marca as do filtro; outra vez desmarca tudo', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      await tocar(t, filtro('Funcionam'));
      await tocar(t, find.byKey(const Key('marcar-todas')));
      expect(alvo(t), '1 lista marcada');
      await tocar(t, find.byKey(const Key('marcar-todas')));
      expect(alvo(t), '1 lista: funcionam');
    });

    testWidgets('a pesquisa filtra pelo nome', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      await tocar(t, find.byType(TextField));
      await t.enterText(find.byType(TextField), 'INC');
      await assentar(t);
      expect(find.byType(LinhaGestor), findsOneWidget);
      expect(alvo(t), '1 lista encontrada');
      await tocar(t, find.byTooltip('Limpar a pesquisa'));
      expect(find.byType(LinhaGestor), findsNWidgets(4));
    });

    testWidgets('sem marcadas, Verificar aplica-se às do filtro', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'boa2': '', 'ma2': ''});
      await a.abrir(t);
      await tocar(t, filtro('Por verificar'));
      await t.tap(barra('verificar'));
      await esperar(t, () => !a.servico.ocupado && a.servico.concluidas.length == 2);
      expect(a.area.listas.first.ultima!.data, hojeTeste.subtract(const Duration(minutes: 5)),
          reason: 'a outra não se tocou');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('Enviar: adicionar (por omissão) e o resultado; avisa das que não funcionam', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro, verTv: {'boa9': 'funciona'});
      await a.abrir(t);
      await tocar(t, barra('enviar'));
      expect(find.text('Enviar 4 listas para Ver TV'), findsOneWidget);
      expect(find.textContaining('Uma destas não funciona'), findsOneWidget);
      await t.tap(find.text('Enviar 4 listas'));
      await esperar(t, () => find.text('4 listas enviadas para Ver TV · 4 novas').evaluate().isNotEmpty);
      expect(a.bib.listas.length, 5);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Enviar com Ver TV vazio e nenhuma a falhar: vai logo, sem perguntar', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'boa2': 'funciona'});
      await a.abrir(t);
      await t.tap(barra('enviar'));
      await esperar(t, () => a.emVerTv.length == 2);
      expect(find.text('Adicionar às listas de Ver TV'), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Enviar: substituir mantém as favoritas por omissão', (t) async {
      final a = await ApoioGestor.criar(t,
          gestor: {'boa1': 'funciona'}, verTv: {'fav': 'funciona', 'outra': 'funciona'});
      await t.runAsync(() => a.bib.alternarFavorita(a.bib.listas.first.id));
      await a.abrir(t);
      await tocar(t, barra('enviar'));
      await tocar(t, find.text('Substituir as listas de Ver TV'));
      expect(find.text('Ver TV fica com estas e com as favoritas.'), findsOneWidget);
      await t.tap(find.text('Enviar 1 lista'));
      await esperar(t, () => a.emVerTv.contains('boa1'));
      expect(a.emVerTv, unorderedEquals(['fav', 'boa1']));
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Guardar em ficheiro: escolhe o formato; se falhar pode repetir', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      a.falharGuardar = true;
      await a.abrir(t);
      await tocar(t, barra('guardar'));
      expect(find.textContaining('leva os dados de acesso'), findsOneWidget);
      await t.tap(find.text('Escolher onde guardar'));
      await esperar(t, () => a.guardados.length == 1);
      expect(find.text('Sem espaço'), findsWidgets);
      a.falharGuardar = false;
      await t.tap(find.textContaining('Tentar de novo'));
      await esperar(t, () => a.guardados.length == 2);
      expect(find.text('4 listas guardadas. Estão em Pasta/Accounts.json'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Remover pede confirmação; Ver TV só muda se se pedir', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro, verTv: {'boa1': 'funciona', 'boa9': 'funciona'});
      await a.abrir(t);
      await tocar(t, linhaDe('boa1'));
      await tocar(t, barra('remover'));
      await tocar(t, find.text('Cancelar'));
      expect(a.area.listas.length, 4);
      await tocar(t, barra('remover'));
      expect(find.text('1 destas está em Ver TV'), findsOneWidget);
      await tocar(t, find.byKey(const Key('tirar-de-ver-tv')));
      await t.tap(find.byKey(const Key('confirmar-remover')));
      await esperar(t, () => a.area.listas.length == 3 && a.bib.listas.length == 1);
      expect(a.emVerTv, ['boa9']);
      expect(alvo(t), 'Todas as 3 listas');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('a verificar: a linha mostra o canal, cancela-se só essa, e no fim oferece enviar as boas', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': '', 'presa1': ''});
      await a.abrir(t);
      await t.tap(barra('verificar'));
      await esperar(t, () => a.servico.concluidas.length == 1);
      expect(placar(t), (1, 1, 1));
      expect(find.descendant(of: linhaDe('presa1'), matching: find.text('A testar canal 2 de 3')), findsOneWidget);
      await t.tap(find.byTooltip('Cancelar esta verificação'));
      a.verificador.soltar();
      await esperar(t, () => !a.servico.ocupado);
      // o próximo passo fica no cartão, depois de o aviso passar
      await t.pump(const Duration(seconds: 20));
      await assentar(t);
      expect(find.text('1 de 1 funciona'), findsOneWidget);
      await t.tap(find.text('Enviar 1 lista para Ver TV'));
      await esperar(t, () => a.emVerTv.isNotEmpty);
      expect(a.emVerTv, ['boa1']);
      await assentar(t);
      expect(find.text('Arranjar listas para hoje'), findsOneWidget, reason: 'nada por enviar');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('300 listas: só se constroem as que se veem', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {for (var i = 0; i < 300; i++) 'boa$i': 'funciona'});
      await a.abrir(t, altura: 800);
      expect(find.byType(LinhaGestor).evaluate().length, lessThan(40));
    });

    testWidgets('sem listas nenhumas: diz o que fazer, sem pesquisa, filtros nem barra', (t) async {
      final a = await ApoioGestor.criar(t);
      await a.abrir(t);
      expect(find.textContaining('Ainda não há listas aqui'), findsOneWidget);
      expect(barra('enviar'), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byKey(const Key('marcar-todas')), findsNothing);
      // ↓ nas origens não salta para o cimo
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pump();
      expect(t.takeException(), isNull);
    });
  });

  group('Teclado (Windows)', () {
    testWidgets('Ctrl+F, Ctrl+A, Del e F5', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      Future<void> ctrl(LogicalKeyboardKey k) async {
        await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await t.sendKeyEvent(k);
        await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await assentar(t);
      }

      await tecla(t, LogicalKeyboardKey.tab);
      await ctrl(LogicalKeyboardKey.keyA);
      expect(alvo(t), '4 listas marcadas');
      await tecla(t, LogicalKeyboardKey.delete);
      await assentar(t);
      expect(find.text('Remover 4 listas do Gestor?'), findsOneWidget);
      await tocar(t, find.text('Cancelar'));
      await ctrl(LogicalKeyboardKey.keyF);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Procurar nas listas');
      await tecla(t, LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.f5);
      await esperar(t, () => a.rotina.fase != FaseRotina.parada && !a.rotina.aCorrer);
      expect(a.fontes.lidas, [siteA, siteB]);
    });
  });

  group('Comando (TV)', () {
    Future<ApoioGestor> tv(WidgetTester t, Map<String, String> gestor) async {
      ecraTvTeste(t);
      final a = await ApoioGestor.criar(t, gestor: gestor);
      await t.pumpWidget(appTeste(a.casca(inicial: Seccao.verTv)));
      await t.pump();
      TelaPrincipal.irPara(t.element(find.text('ecrã ver tv')), Seccao.gestor);
      await assentar(t);
      return a;
    }

    Future<void> baixo(WidgetTester t, int n) async {
      for (var i = 0; i < n; i++) {
        await tecla(t, LogicalKeyboardKey.arrowDown);
      }
    }

    testWidgets('entra em «Atualizar tudo»; BAIXO percorre as zonas, OK marca, → e ← vão e vêm da barra', (t) async {
      await tv(t, quatro);
      expect(textosFocados(), 'Atualizar tudo');
      await baixo(t, 1);
      expect(textosFocados(), OrigemJuntar.ficheiro.rotulo);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), OrigemJuntar.escrever.rotulo);
      await baixo(t, 1);
      expect(textosFocados(), 'Todas 4', reason: 'salta o cabeçalho: a pesquisa fica a um CIMA');
      await baixo(t, 1);
      expect(textosFocados(), contains('boa1.tv'));
      await baixo(t, 1);
      expect(textosFocados(), contains('inc1.tv'));
      await tecla(t, LogicalKeyboardKey.select);
      expect(alvo(t), '1 lista marcada');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Verificar');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Enviar para Ver TV');
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), contains('inc1.tv'), reason: 'volta à mesma linha');
      await tecla(t, LogicalKeyboardKey.arrowUp);
      await tecla(t, LogicalKeyboardKey.arrowUp);
      expect(textosFocados(), 'Todas 4');
      expect(t.takeException(), isNull);
    });

    testWidgets('Voltar sobe um nível de cada vez: barra, linha, cartão, Ver TV', (t) async {
      await tv(t, quatro);
      await baixo(t, 3);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Verificar');
      Future<void> voltar() async {
        await t.binding.handlePopRoute();
        await assentar(t);
      }

      await voltar();
      expect(textosFocados(), contains('boa1.tv'));
      await voltar();
      expect(textosFocados(), 'Atualizar tudo');
      await voltar();
      expect(find.text('ecrã ver tv').hitTestable(), findsOneWidget);
    });

    testWidgets('Menu numa linha abre as ações dessa lista', (t) async {
      await tv(t, quatro);
      await baixo(t, 3);
      await tecla(t, LogicalKeyboardKey.contextMenu);
      await assentar(t);
      expect(textosFocados(), 'Verificar');
      for (final r in ['Enviar para Ver TV', 'Guardar em ficheiro', 'Remover']) {
        expect(find.descendant(of: find.byType(ListTile), matching: find.text(r)), findsOneWidget);
      }
      await tecla(t, LogicalKeyboardKey.escape);
      await assentar(t);
      expect(textosFocados(), contains('boa1.tv'));
    });

    testWidgets('a linha com o foco não sai do sítio quando chega o resultado', (t) async {
      final a = await tv(t, {'nova1': '', 'boa1': ''});
      await baixo(t, 2);
      for (var i = 0; i < 4; i++) {
        await tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(textosFocados(), 'Por verificar 2');
      await tecla(t, LogicalKeyboardKey.select);
      await baixo(t, 1);
      expect(textosFocados(), contains('nova1.tv'));
      a.servico.verificarVarias(a.area.listas);
      await esperar(t, () => !a.servico.ocupado);
      expect(textosFocados(), contains('nova1.tv'));
      await baixo(t, 1);
      expect(textosFocados(), contains('boa1.tv'), reason: 'a outra também ficou');
      await tecla(t, LogicalKeyboardKey.arrowUp);
      await tecla(t, LogicalKeyboardKey.arrowUp);
      expect(find.byType(LinhaGestor), findsNothing, reason: 'fora das linhas, a lista volta a seguir o filtro');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('remover a linha com o foco passa-o à seguinte; sem nenhuma, ao cartão', (t) async {
      final a = await tv(t, {'boa1': 'funciona', 'boa2': 'funciona'});
      await baixo(t, 3);
      expect(textosFocados(), contains('boa1.tv'));
      await t.runAsync(() => a.area.remover([a.area.listas.first.id]));
      await assentar(t);
      expect(textosFocados(), contains('boa2.tv'));
      await t.runAsync(() => a.area.remover([a.area.listas.first.id]));
      await assentar(t);
      expect(textosFocados(), 'Atualizar tudo');
    });

    testWidgets('a rotina a mudar de momento nunca deixa o foco perdido', (t) async {
      final a = await tv(t, const {});
      a.fontes.dao[siteA] = ['boa1', 'presa1'];
      await tecla(t, LogicalKeyboardKey.select);
      await esperar(t, () => a.rotina.boasEmVerTv == 1);
      expect(textosFocados(), isNotEmpty);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      a.verificador.soltar();
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(textosFocados(), 'Detalhes', reason: 'o botão em que se estava continua lá');
    });
  });
}
