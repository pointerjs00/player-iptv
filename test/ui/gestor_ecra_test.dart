import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/modelo/origem.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart';
import 'package:player_iptv/ui/gestor/juntar.dart';
import 'package:player_iptv/ui/gestor/linha_gestor.dart';
import 'package:player_iptv/ui/gestor/painel_atividade.dart';
import 'package:player_iptv/ui/gestor/placar.dart';
import 'package:player_iptv/ui/gestor/textos_gestor.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

import 'ajuda_dpad.dart';
import 'apoio_gestor.dart';
import 'apoio_telemovel.dart' show carregarRoboto;

Finder acao(AcaoRotina a) => find.byKey(ValueKey(a));
Finder linhaDe(String host) => find.ancestor(of: find.textContaining('$host.tv'), matching: find.byType(LinhaGestor));
Finder filtro(String nome) => find.byKey(ValueKey('filtro-$nome'));
Finder caixaDe(String nome) => find.byKey(ValueKey('marcar-$nome'));
Finder barra(String acao) => find.byKey(ValueKey('acao-$acao'));
String alvo(WidgetTester t) => t.widget<Text>(find.byKey(const Key('alvo'))).data!;
Future<void> tecla(WidgetTester t, LogicalKeyboardKey k) => teclaDpad(t, k);

/// O placar: (a funcionar, verificadas, por verificar) e a linha do tempo.
(int, int, int) placar(WidgetTester t) {
  final p = t.widget<Placar>(find.byType(Placar));
  return (p.funcionam, p.feitas, p.porVerificar);
}

/// O cartão do fim: o título e quantas funcionam.
(String, String) fim(WidgetTester t) => (
      t.widget<Text>(find.byKey(const Key('titulo-fim'))).data!,
      t.widget<Text>(find.byKey(const Key('resumo-fim'))).data!.split('.').first,
    );

String tempo(WidgetTester t) => t.widget<Text>(find.byKey(const Key('linha-tempo'))).textSpan!.toPlainText();

Future<void> abrirDetalhes(WidgetTester t) async {
  t.widget<CartaoRotina>(find.byType(CartaoRotina)).aoAgir(AcaoRotina.detalhes);
}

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
      expect(fim(t), ('Verificação terminada', '2 listas funcionam, de 4 verificadas'));
      expect(find.byType(Placar), findsNothing, reason: 'não se confunde com o meio');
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
      expect(fim(t), ('Verificação terminada', '2 listas funcionam, de 2 verificadas'));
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
      expect(a.rotina.funcionam, greaterThanOrEqualTo(50));
      expect(fim(t).$1, 'Pronto, as outras ficam guardadas');
      expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('meta-50'))).selected, isTrue);
      await tocar(t, acao(AcaoRotina.resto));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim && a.rotina.porVerificar == 0, voltas: 1500);
      expect(fim(t), ('Verificação terminada', '70 listas funcionam, de 70 verificadas'));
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

    testWidgets('«Mudar fontes» está lá durante, parada e depois de «Atualizar tudo»; a meio, vale para a próxima', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1', 'presa1'], siteB: ['boa2']});
      await a.abrir(t);
      await t.tap(acao(AcaoRotina.atualizar));
      await esperar(t, () => a.rotina.boasEmVerTv == 2);
      await tocar(t, acao(AcaoRotina.fontes));
      expect(find.text('A verificação em curso não muda: o que marcares vale para a próxima.'), findsOneWidget);
      await tocar(t, find.text('Fechar'));
      await tocar(t, acao(AcaoRotina.parar));
      expect(acao(AcaoRotina.fontes), findsOneWidget, reason: 'parada a meio');
      a.verificador.soltar();
      await tocar(t, acao(AcaoRotina.continuar));
      await esperar(t, () => a.rotina.fase == FaseRotina.fim && !a.rotina.aInsistir);
      await tocar(t, acao(AcaoRotina.fontes));
      expect(find.text('O que marcares fica guardado para as próximas vezes.'), findsOneWidget);
      a.prefs.escolherFontes(sites: {siteB}, canais: {}, verTv: false);
      a.fontes.dao[siteB] = ['boa3'];
      await t.tap(find.text('Atualizar tudo').last);
      await esperar(t, () => a.emVerTv.contains('boa3') && a.rotina.fase == FaseRotina.fim);
      expect(a.rotina.ids.length, 1, reason: 'só a fonte nova');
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
      expect(alvo(t), startsWith('Marca as listas que queres'));
      expect(find.descendant(of: linhaDe('boa1'), matching: find.byTooltip('Em Ver TV')), findsOneWidget);
      // há quanto tempo se viu está no menu da lista
      await t.longPress(linhaDe('ma1'));
      await assentar(t);
      expect(find.textContaining('há 5 min'), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await assentar(t);
      await tocar(t, filtro('Funcionam'));
      expect(find.byType(LinhaGestor), findsOneWidget);
      expect(find.text('Enviar a que funciona'), findsOneWidget);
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

    testWidgets('a caixa de cada estado marca as dele, sem mudar o que se vê; outra vez desmarca-as', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      await tocar(t, caixaDe('Funcionam'));
      expect(alvo(t), '1 lista marcada');
      await tocar(t, caixaDe('Inconclusivas'));
      expect(alvo(t), '2 listas marcadas', reason: 'os estados somam-se');
      expect(find.byType(LinhaGestor), findsNWidgets(4));
      expect(find.text('Enviar 2 para Ver TV'), findsOneWidget, reason: 'o botão diz quantas vão');
      // tirar uma à mão
      await tocar(t, linhaDe('inc1'));
      expect(alvo(t), '1 lista marcada');
      await tocar(t, caixaDe('Funcionam'));
      expect(alvo(t), startsWith('Marca as listas'));
      await tocar(t, find.byKey(const Key('marcar-todas')));
      expect(alvo(t), '4 listas marcadas');
      await tocar(t, find.byKey(const Key('limpar-marcas')));
      expect(alvo(t), startsWith('Marca as listas'));
    });

    testWidgets('com uma pesquisa, a caixa do estado marca só as encontradas', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'boa2': 'funciona', 'inc1': 'inconclusivo'});
      await a.abrir(t);
      await tocar(t, find.byType(TextField));
      await t.enterText(find.byType(TextField), 'boa2');
      await assentar(t);
      expect(find.text('Funcionam 1'), findsOneWidget);
      await tocar(t, caixaDe('Funcionam'));
      expect(alvo(t), '1 lista marcada');
    });

    testWidgets('sem nada marcado, só vão as que funcionam', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      expect(barra('remover'), findsNothing, reason: 'nada se apaga sem marcar');
      await tocar(t, find.byKey(const Key('sugestao')));
      await esperar(t, () => a.emVerTv.isNotEmpty);
      expect(a.emVerTv, ['boa1']);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('a pesquisa filtra pelo nome', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      await a.abrir(t);
      await tocar(t, find.byType(TextField));
      await t.enterText(find.byType(TextField), 'INC');
      await assentar(t);
      expect(find.byType(LinhaGestor), findsOneWidget);
      await tocar(t, find.byTooltip('Limpar a pesquisa'));
      expect(find.byType(LinhaGestor), findsNWidgets(4));
    });

    testWidgets('sem marcadas e sem boas à vista, propõe verificar as que faltam', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'boa2': '', 'ma2': ''});
      await a.abrir(t);
      await tocar(t, filtro('Por verificar'));
      expect(find.text('Verificar as 2 que faltam'), findsOneWidget);
      await t.tap(find.byKey(const Key('sugestao')));
      await esperar(t, () => !a.servico.ocupado && a.servico.concluidas.length == 2);
      expect(a.area.listas.first.ultima!.data, hojeTeste.subtract(const Duration(minutes: 5)),
          reason: 'a outra não se tocou');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('Enviar: juntar às que lá estão, com um toque; avisa das que não funcionam', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro, verTv: {'boa9': 'funciona'});
      await a.abrir(t);
      await tocar(t, find.byKey(const Key('marcar-todas')));
      await tocar(t, barra('enviar'));
      expect(find.text('Enviar 4 listas para Ver TV'), findsOneWidget);
      expect(find.text('Atenção: 1 das que marcaste não funciona.'), findsOneWidget);
      expect(find.text('5'), findsOneWidget, reason: 'com quantas Ver TV fica');
      await t.tap(find.text('Juntar às que tenho'));
      await esperar(t, () => find.text('4 listas enviadas para Ver TV · 4 novas').evaluate().isNotEmpty);
      expect(a.bib.listas.length, 5);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Enviar com Ver TV vazio e nenhuma a falhar: vai logo, sem perguntar', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'boa2': 'funciona'});
      await a.abrir(t);
      await t.tap(find.byKey(const Key('sugestao')));
      await esperar(t, () => a.emVerTv.length == 2);
      expect(find.text('Juntar às que tenho'), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Enviar: ficar só com estas mantém as favoritas, e «Desfazer» repõe tudo', (t) async {
      final a = await ApoioGestor.criar(t,
          gestor: {'boa1': 'funciona'}, verTv: {'fav': 'funciona', 'outra': 'funciona'});
      await t.runAsync(() => a.bib.alternarFavorita(a.bib.listas.first.id));
      await a.abrir(t);
      await tocar(t, find.byKey(const Key('sugestao')));
      expect(find.text('Trocar as que falharam'), findsNothing, reason: 'nenhuma falhou');
      await t.tap(find.text('Ficar só com estas'));
      await esperar(t, () => find.text('Desfazer').evaluate().isNotEmpty);
      expect(a.emVerTv, unorderedEquals(['fav', 'boa1']));
      await t.tap(find.text('Desfazer'));
      await esperar(t, () => a.emVerTv.contains('outra'));
      expect(a.emVerTv, ['fav', 'outra']);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Enviar: trocar as que falharam, ou escolher uma a uma as que saem', (t) async {
      final a = await ApoioGestor.criar(t,
          gestor: {'boa1': 'funciona'}, verTv: {'boa8': 'funciona', 'ma8': 'nao_funciona', 'inc8': 'inconclusivo'});
      await a.abrir(t);
      await tocar(t, find.byKey(const Key('sugestao')));
      expect([for (final n in ['4', '3', '1']) find.text(n).evaluate().length], [1, 1, 1]);
      await tocar(t, find.text('Escolher as que saem'));
      await tocar(t, find.byKey(ValueKey('fica-${a.bib.listas.firstWhere((l) => hostDaLista(l) == 'inc8').id}')));
      expect(find.textContaining('Ver TV fica com 3 listas'), findsOneWidget);
      expect(find.text('Enviar 1 e tirar 1'), findsOneWidget);
      await tocar(t, find.text('Voltar atrás'));
      await t.tap(find.text('Trocar as que falharam'));
      await esperar(t, () => a.emVerTv.contains('boa1'));
      expect(a.emVerTv, ['boa8', 'inc8', 'boa1']);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('Guardar em ficheiro: escolhe o formato; se falhar pode repetir', (t) async {
      final a = await ApoioGestor.criar(t, gestor: quatro);
      a.falharGuardar = true;
      await a.abrir(t);
      await tocar(t, find.byKey(const Key('marcar-todas')));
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
      expect(alvo(t), startsWith('Marca as listas'));
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('a verificar: a linha mostra o canal, cancela-se só essa, e no fim oferece enviar as boas', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': '', 'presa1': ''});
      await a.abrir(t);
      await t.tap(find.byKey(const Key('sugestao')));
      await esperar(t, () => a.servico.concluidas.length == 1);
      expect(placar(t), (1, 1, 1));
      expect(find.descendant(of: linhaDe('presa1'), matching: find.text('A testar canal 2 de 3')), findsOneWidget);
      await t.tap(find.byTooltip('Cancelar esta verificação'));
      a.verificador.soltar();
      await esperar(t, () => !a.servico.ocupado);
      await assentar(t);
      expect(fim(t), ('Verificação terminada', '1 lista funciona, de 1 verificadas'));
      expect(find.textContaining('Verificação terminada'), findsOneWidget, reason: 'só o cartão o diz');
      expect(acao(AcaoRotina.fontes), findsOneWidget);
      await tocar(t, find.text('Enviar 1 lista para Ver TV'));
      await esperar(t, () => a.emVerTv.isNotEmpty);
      expect(a.emVerTv, ['boa1']);
      await assentar(t);
      expect(find.textContaining('Já estão em Ver TV.'), findsOneWidget);
      expect(acao(AcaoRotina.enviarBoas), findsNothing, reason: 'nada por enviar');
      expect(acao(AcaoRotina.verTv), findsOneWidget);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('acaba com o cartão fora da vista: um aviso di-lo e leva lá', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {for (var i = 0; i < 30; i++) 'inc$i': 'inconclusivo', 'presa1': ''});
      await a.abrir(t, altura: 700);
      a.rotina.verificarPedidas([a.area.listas.last]);
      await esperar(t, () => a.servico.ocupado);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await assentar(t);
      a.verificador.soltar();
      await esperar(t, () => !a.servico.ocupado);
      expect(find.text('Verificação terminada: 1 lista funciona'), findsOneWidget);
      await t.tap(find.text('Ver resultado'));
      await assentar(t);
      expect(find.byKey(const Key('titulo-fim')).hitTestable(), findsOneWidget);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('a verificar o que se pediu: «Ver já», imagem e meta como em «Atualizar tudo»', (t) async {
      final a = await ApoioGestor.criar(t,
          gestor: {for (var i = 0; i < 4; i++) 'boa$i': '', 'presa1': ''}, muitas: 3, tirarImagem: (v) async => v);
      a.prefs.metaListas = 0;
      await a.abrir(t);
      await tocar(t, find.byKey(const Key('sugestao')));
      await esperar(t, () => a.rotina.funcionam == 4);
      expect(find.text('Ver já'), findsOneWidget);
      expect(find.byKey(const ValueKey('meta-100')), findsOneWidget);
      expect(find.byKey(const Key('imagem-canal')), findsNWidgets(4));
      final boa2 = a.area.listas.firstWhere((l) => hostDaLista(l) == 'boa2');
      await tocar(t, find.byKey(ValueKey('ver-${boa2.id}')));
      expect(a.abertos.single.$1, 'boa2');
      expect(a.emVerTv, isEmpty, reason: 'ver não envia');
      a.verificador.soltar();
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('importadas de Ver TV e verificadas: «Ver já» aparece', (t) async {
      final a = await ApoioGestor.criar(t, verTv: {'boa1': 'funciona', 'presa1': ''});
      await a.abrir(t);
      await tocar(t, find.byKey(const ValueKey(OrigemJuntar.verTv)));
      await tocar(t, find.byKey(const Key('juntar-e-verificar')));
      await esperar(t, () => a.rotina.funcionam == 1);
      expect(find.text('Ver já'), findsOneWidget);
      expect(find.byKey(ValueKey('ver-${a.bib.listas.first.id}')), findsOneWidget);
      a.verificador.soltar();
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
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

  group('Por servidor', () {
    Finder grupo(String s) => find.byKey(ValueKey('g:$s'));
    Finder linhas(String s) => find.byType(LinhaGestor);
    Finder caixa(String s) => find.descendant(of: grupo(s), matching: find.byType(CaixaMarca));

    /// 3 em x.tv (duas boas) e 2 em y.tv, nenhuma boa.
    Future<ApoioGestor> dois(WidgetTester t, {double largura = 1200}) async {
      final a = await ApoioGestor.criar(t, porServidor: true);
      Importada n(String host, String u, String e, [String motivo = '']) => Importada(
          contaDeLinha('http://$host.tv/get.php?username=$u&password=p&type=m3u')!, resultado(e, motivo: motivo));
      await t.runAsync(() => a.area.adicionar([
            n('y', 'a', 'inconclusivo', 'o painel recusa todos os canais (456) — MAC em uso noutro aparelho?'),
            n('y', 'b', 'nao_funciona', 'conta sem canais'),
            n('x', 'a', 'funciona'),
            n('x', 'b', 'funciona'),
            n('x', 'c', 'inconclusivo', 'tempo esgotado'),
          ]));
      await a.abrir(t, largura: largura);
      return a;
    }

    testWidgets('os com mais boas primeiro, com o motivo dito uma vez; abrir mostra as listas dele', (t) async {
      await dois(t);
      expect(linhas('x'), findsNothing);
      expect(t.getTopLeft(grupo('x.tv')).dy, lessThan(t.getTopLeft(grupo('y.tv')).dy));
      Finder em(String s, String texto) => find.descendant(of: grupo(s), matching: find.text(texto));
      expect(em('x.tv', '2 funcionam'), findsOneWidget);
      expect(em('x.tv', '1 sem resposta a tempo'), findsOneWidget);
      expect(em('y.tv', 'Nenhuma funciona'), findsOneWidget);
      await tocar(t, find.text('x.tv'));
      expect(linhas('x'), findsNWidgets(3));
      expect(t.getTopLeft(linhas('x').at(0)).dy, t.getTopLeft(linhas('x').at(1)).dy, reason: 'lado a lado');
      expect(find.descendant(of: linhas('x').at(2), matching: find.text('Sem resposta a tempo')), findsOneWidget);
      await tocar(t, find.text('x.tv'));
      expect(linhas('x'), findsNothing);
    });

    testWidgets('a caixa marca o servidor inteiro, e fica a meio com só algumas', (t) async {
      await dois(t);
      await tocar(t, caixa('x.tv'));
      expect(alvo(t), '3 listas marcadas');
      await tocar(t, find.text('x.tv'));
      await tocar(t, linhas('x').first);
      expect(alvo(t), '2 listas marcadas');
      expect(t.widget<CaixaMarca>(caixa('x.tv')).meio, isTrue);
      await tocar(t, caixa('x.tv'));
      await tocar(t, caixa('x.tv'));
      expect(alvo(t), startsWith('Marca as listas'));
    });

    testWidgets('com uma pesquisa, os servidores vêm abertos', (t) async {
      await dois(t);
      await tocar(t, find.byType(TextField));
      await t.enterText(find.byType(TextField), 'y.tv');
      await assentar(t);
      expect(grupo('x.tv'), findsNothing);
      expect(linhas('y'), findsNWidgets(2));
      await tocar(t, find.descendant(of: grupo('y.tv'), matching: find.text('y.tv')));
      expect(linhas('y'), findsNothing);
      await tocar(t, find.byTooltip('Limpar a pesquisa'));
      expect(linhas('y'), findsNothing);
    });

    testWidgets('botão direito no servidor: as ações para todas as dele', (t) async {
      final a = await dois(t);
      await t.tap(find.text('y.tv'), buttons: kSecondaryButton);
      await assentar(t);
      expect(find.text('y.tv, 2 listas'), findsOneWidget);
      expect(find.textContaining('MAC em uso noutro aparelho: 1'), findsOneWidget);
      await tocar(t, find.descendant(of: find.byType(ListTile), matching: find.text('Remover')));
      await t.tap(find.byKey(const Key('confirmar-remover')));
      await esperar(t, () => a.area.listas.length == 3);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('«Uma a uma» fica escolhido', (t) async {
      final a = await dois(t);
      await tocar(t, find.byKey(const ValueKey('vista-lista')));
      expect(linhas(''), findsNWidgets(5));
      expect(grupo('x.tv'), findsNothing);
      expect(a.prefs.gestorPorServidor, isFalse);
    });

    testWidgets('a verificar, os servidores não trocam de lugar; no fim, os bons sobem', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'ma1': '', 'presa1': '', 'boa1': ''}, porServidor: true);
      await a.abrir(t);
      List<double> y() {
        final v = [for (final h in ['ma1', 'presa1', 'boa1']) t.getTopLeft(grupo('$h.tv')).dy];
        return [for (final x in v) x - v.reduce((a, b) => a < b ? a : b)];
      }

      final antes = y();
      await t.tap(find.byKey(const Key('sugestao')));
      await esperar(t, () => a.servico.concluidas.length == 2);
      expect(find.descendant(of: grupo('presa1.tv'), matching: find.text('A verificar')), findsOneWidget);
      expect(y(), antes);
      a.verificador.soltar();
      await esperar(t, () => !a.servico.ocupado);
      expect(y().first, greaterThan(y().last));
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('comando: OK abre, ESQUERDA vai à caixa, → no fim da linha vai à barra', (t) async {
      ecraTvTeste(t);
      await dois(t, largura: 960);
      primeiraLinha() => FocusManager.instance.primaryFocus!;
      t.widget<CabecalhoGrupo>(find.byType(CabecalhoGrupo).first).focoCorpo.requestFocus();
      await assentar(t);
      await tecla(t, LogicalKeyboardKey.select);
      await assentar(t);
      expect(linhas('x'), findsNWidgets(3));
      await tecla(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), contains('003'));
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), contains('004'));
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), startsWith('Enviar'));
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), contains('004'));
      await tecla(t, LogicalKeyboardKey.arrowUp);
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(primeiraLinha(), t.widget<CabecalhoGrupo>(find.byType(CabecalhoGrupo).first).focoCaixa);
      await tecla(t, LogicalKeyboardKey.select);
      expect(alvo(t), '3 listas marcadas');
      await tecla(t, LogicalKeyboardKey.arrowUp);
      expect(textosFocados(), 'Todas 5');
      await tecla(t, LogicalKeyboardKey.arrowDown);
      expect(primeiraLinha(), t.widget<CabecalhoGrupo>(find.byType(CabecalhoGrupo).first).focoCorpo,
          reason: 'entra-se pelo nome, onde OK abre');
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('1000 listas de 40 servidores: só se constrói o que se vê, também ao abrir um grande', (t) async {
      final a = await ApoioGestor.criar(t, porServidor: true);
      await t.runAsync(() => a.area.adicionar([
            for (var i = 0; i < 1000; i++)
              Importada(contaDeLinha('http://s${i < 500 ? 0 : i % 40}.tv/get.php?username=u$i&password=p&type=m3u')!,
                  resultado('funciona')),
          ]));
      await a.abrir(t, altura: 800);
      await tocar(t, find.text('s0.tv'));
      expect(linhas('').evaluate().length, lessThan(100));
      expect(t.takeException(), isNull);
    });
  });

  group('Detalhes', () {
    Future<ApoioGestor> aberto(WidgetTester t, {double largura = 1200}) async {
      final a = await ApoioGestor.criar(t, porServidor: true);
      Importada n(String host, String u, String e, [String motivo = '']) => Importada(
          contaDeLinha('http://$host.tv/get.php?username=$u&password=p&type=m3u')!,
          resultado(e, motivo: motivo),
          Origem(TipoOrigem.telegram, hojeTeste, nome: host == 's0' ? '@um' : '@dois'));
      await t.runAsync(() => a.area.adicionar([
            for (var i = 0; i < 9; i++) n('s$i', 'a', i < 4 ? 'funciona' : 'nao_funciona', i < 4 ? '' : 'conta sem canais'),
            n('s0', 'b', 'inconclusivo', 'tempo esgotado'),
          ]));
      await a.abrir(t, largura: largura);
      unawaited(abrirDetalhes(t));
      await assentar(t);
      return a;
    }

    testWidgets('quantas funcionam, os motivos por ordem, as pontas dos servidores e as fontes', (t) async {
      await aberto(t);
      expect(t.widget<Text>(find.byKey(const Key('detalhes-boas'))).data, '4');
      expect(find.text('de 10 verificadas funcionam'), findsOneWidget);
      final y = [for (final m in ['semCanais', 'semResposta']) t.getTopLeft(find.byKey(ValueKey('motivo-$m'))).dy];
      expect(y.first, lessThan(y.last));
      expect(find.text('Mais 3 pelo meio'), findsOneWidget);
      expect(find.text('@dois'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('escolher um motivo fecha e filtra as listas; carregar no filtro tira-o', (t) async {
      await aberto(t);
      await tocar(t, find.byKey(const ValueKey('motivo-semCanais')));
      expect(find.byType(PainelAtividade), findsNothing);
      await tocar(t, find.byKey(const Key('marcar-motivo')));
      expect(alvo(t), '5 listas marcadas');
      await tocar(t, find.byKey(const Key('filtro-motivo')));
      expect(alvo(t), '5 listas marcadas', reason: 'as marcas ficam');
      expect(find.byKey(const Key('filtro-motivo')), findsNothing);
    });

    testWidgets('escolher uma fonte procura as listas dela', (t) async {
      await aberto(t);
      await tocar(t, find.text('@um'));
      expect(find.byType(LinhaGestor), findsNWidgets(2), reason: 'já abertas');
    });

    testWidgets('no telemóvel sobem de baixo, à largura toda', (t) async {
      await aberto(t, largura: 390);
      final r = t.getRect(find.byType(PainelAtividade));
      expect((r.width, r.bottom), (390.0, t.view.physicalSize.height));
      expect(r.top, greaterThan(60));
    });

    test('as etapas de um passo, em português e em inglês', () {
      for (final (p, e) in [
        ('a começar', 0), ('canal 1/2 · a resolver o DNS', 0), ('canal 1/2 · a entrar na conta', 0),
        ('a pedir a lista de canais', 1), ('requesting the channels', 1), ('canal 1/2 · RTP 1 · variante 1/3 · RTP 1 HD', 2),
      ]) {
        expect(etapaDoPasso(p), e, reason: p);
      }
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

    Future<void> ate(WidgetTester t, String texto) async {
      for (var i = 0; i < 12 && !textosFocados().contains(texto); i++) {
        await tecla(t, LogicalKeyboardKey.arrowDown);
      }
      expect(textosFocados(), contains(texto));
    }

    /// O foco está mesmo no ecrã (acima da barra das ações, se não for ela).
    void aVista(WidgetTester t) {
      final f = FocusManager.instance.primaryFocus!.rect;
      final fundo = t.getRect(find.byKey(const Key('alvo')));
      expect(f.top, greaterThanOrEqualTo(0));
      expect(f.bottom, lessThanOrEqualTo(textosFocados().startsWith('Enviar') ? 540 : fundo.top), reason: textosFocados());
    }

    testWidgets('entra em «Atualizar tudo»; BAIXO percorre as zonas, OK marca, → e ← vão e vêm da barra', (t) async {
      await tv(t, quatro);
      expect(textosFocados(), 'Atualizar tudo');
      await baixo(t, 1);
      expect(textosFocados(), OrigemJuntar.ficheiro.rotulo);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), OrigemJuntar.escrever.rotulo);
      await baixo(t, 1);
      expect(textosFocados(), 'Por servidor', reason: 'nada do que se vê é saltado');
      await ate(t, 'Todas 4');
      await baixo(t, 1);
      expect(textosFocados(), contains('boa1.tv'));
      await baixo(t, 1);
      expect(textosFocados(), contains('ma1.tv'), reason: 'duas por linha');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), contains('nova1.tv'));
      await tecla(t, LogicalKeyboardKey.select);
      expect(alvo(t), '1 lista marcada');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Verificar');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Enviar 1');
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), contains('nova1.tv'), reason: 'volta à mesma linha');
      await tecla(t, LogicalKeyboardKey.arrowUp);
      await tecla(t, LogicalKeyboardKey.arrowUp);
      expect(textosFocados(), 'Todas 4');
      expect(t.takeException(), isNull);
    });

    testWidgets('Voltar sobe um nível de cada vez: barra, linha, filtros, cartão, Ver TV', (t) async {
      await tv(t, quatro);
      await ate(t, 'boa1.tv');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Enviar a que funciona');
      Future<void> voltar() async {
        await t.binding.handlePopRoute();
        await assentar(t);
      }

      await voltar();
      expect(textosFocados(), contains('inc1.tv'));
      await voltar();
      expect(textosFocados(), 'Todas 4');
      await voltar();
      expect(textosFocados(), 'Atualizar tudo');
      await voltar();
      expect(find.text('ecrã ver tv').hitTestable(), findsOneWidget);
    });

    testWidgets('de qualquer zona, → no fim da linha vai às ações; ← volta ao sítio e CIMA às listas', (t) async {
      await tv(t, quatro);
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Enviar a que funciona');
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), 'Atualizar tudo');
      await tecla(t, LogicalKeyboardKey.arrowRight);
      await tecla(t, LogicalKeyboardKey.arrowUp);
      await assentar(t);
      expect(textosFocados(), contains('boa1.tv'));
      aVista(t);
      await tecla(t, LogicalKeyboardKey.arrowUp);
      // (cada filtro tem a caixa e o nome; a caixa de um estado sem listas não recebe o foco)
      for (var i = 0; i < 9; i++) {
        await tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(textosFocados(), 'Enviar a que funciona', reason: 'depois do último filtro');
      await t.binding.handlePopRoute();
      await assentar(t);
      expect(textosFocados(), startsWith('Por verificar'));
    });

    testWidgets('Menu fora das listas: «Ir para» leva a cada zona', (t) async {
      await tv(t, quatro);
      for (final (destino, chega) in [
        ('As minhas listas', 'boa1.tv'), ('Filtros', 'Todas 4'), ('Ações para as listas', 'Enviar a que funciona'), //
        ('Juntar listas', 'Ficheiro'), ('Atualizar tudo', 'Atualizar tudo'),
      ]) {
        if (textosFocados().contains('boa1.tv')) await tecla(t, LogicalKeyboardKey.arrowUp);
        await tecla(t, LogicalKeyboardKey.contextMenu);
        await assentar(t);
        final linha = find.widgetWithText(ListTile, destino);
        for (var i = 0; i < 8 && textosFocados() != destino; i++) {
          await tecla(t, LogicalKeyboardKey.arrowDown);
        }
        expect(linha, findsOneWidget);
        await tecla(t, LogicalKeyboardKey.select);
        await assentar(t);
        expect(textosFocados(), contains(chega), reason: destino);
        aVista(t);
      }
    });

    testWidgets('com muitas listas, as ações e os filtros ficam a uma tecla de qualquer linha', (t) async {
      await tv(t, {for (var i = 0; i < 60; i++) 'boa$i': 'funciona'});
      await baixo(t, 30);
      expect(textosFocados(), contains('.tv'));
      final linha = textosFocados();
      await t.binding.handlePopRoute();
      await assentar(t);
      expect(textosFocados(), 'Todas 60');
      await tecla(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), isNot(linha));
      expect(t.takeException(), isNull);
    });

    testWidgets('Menu numa linha abre as ações dessa lista', (t) async {
      await tv(t, quatro);
      await ate(t, 'boa1.tv');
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
      await ate(t, 'Todas 2');
      for (var i = 0; i < 8 && textosFocados() != 'Por verificar 2'; i++) {
        await tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(textosFocados(), 'Por verificar 2');
      await tecla(t, LogicalKeyboardKey.select);
      await baixo(t, 1);
      expect(textosFocados(), contains('nova1.tv'));
      a.servico.verificarVarias(a.area.listas);
      await esperar(t, () => !a.servico.ocupado);
      expect(textosFocados(), contains('nova1.tv'));
      await tecla(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), contains('boa1.tv'), reason: 'a outra também ficou');
      await tecla(t, LogicalKeyboardKey.arrowUp);
      expect(find.byType(LinhaGestor), findsNothing, reason: 'fora das linhas, a lista volta a seguir o filtro');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('remover a linha com o foco passa-o à seguinte; sem nenhuma, ao cartão', (t) async {
      final a = await tv(t, {'boa1': 'funciona', 'boa2': 'funciona'});
      await ate(t, 'boa1.tv');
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
      a.verificador.soltar();
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(textosFocados(), 'Detalhes', reason: 'o botão em que se estava continua lá');
    });
  });
}
