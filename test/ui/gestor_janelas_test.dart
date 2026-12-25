import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/idioma/ingles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/ui/adicionar.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart';
import 'package:player_iptv/ui/gestor/juntar.dart';
import 'package:player_iptv/ui/gestor/painel_atividade.dart';

import 'ajuda_dpad.dart';
import 'apoio_gestor.dart';
import 'apoio_telemovel.dart' show carregarRoboto;

Finder _k(String k) => find.byKey(Key(k));

Future<void> _escrever(WidgetTester t, String rotulo, String texto) async {
  final campo = find.widgetWithText(TextField, rotulo);
  await tocar(t, campo);
  await t.enterText(campo, texto);
  await t.pump();
}

Future<void> _abrirOrigem(WidgetTester t, OrigemJuntar o) => tocar(t, find.byKey(ValueKey(o)));

void main() {
  setUpAll(carregarRoboto);

  group('Onde procurar', () {
    testWidgets('o que se marca fica guardado; tudo desmarcado não deixa atualizar', (t) async {
      final a = await ApoioGestor.criar(t, verTv: {'boa0': 'funciona'});
      await a.abrir(t);
      await tocar(t, find.byKey(const ValueKey(AcaoRotina.fontes)));
      await tocar(t, _k('fonte-site-$siteA'));
      expect(a.prefs.sitesDaRotina, [siteB]);
      await tocar(t, _k('fonte-site-$siteB'));
      await tocar(t, _k('fonte-ver-tv'));
      expect(a.rotina.semFontes, isTrue);
      await tocar(t, find.widgetWithText(FilledButton, 'Atualizar tudo').last);
      expect(find.text('Onde procurar'), findsOneWidget, reason: 'sem fontes, a janela não fecha');
      await tocar(t, _k('fonte-ver-tv'));
      expect(a.prefs.fontesVerTv, isTrue);
    });

    testWidgets('juntar um site e um canal escolhe-os; um endereço que não serve avisa', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {});
      await a.abrir(t);
      await tocar(t, find.byKey(const ValueKey(AcaoRotina.fontes)));
      await _escrever(t, 'Juntar um site', 'não é um site');
      await tocar(t, _k('juntar-site'));
      expect(find.textContaining('Escreve o endereço do site'), findsOneWidget);
      await _escrever(t, 'Juntar um site', 'https://c.pt/');
      await tocar(t, _k('juntar-site'));
      await _escrever(t, 'Juntar um canal', 'https://t.me/um_canal');
      await tocar(t, _k('juntar-canal-tg'));
      expect([...a.prefs.sitesDaRotina, ...a.prefs.canaisDaRotina], ['https://c.pt/', 'um_canal']);
      expect(find.text('@um_canal'), findsOneWidget);
    });

    testWidgets('favorito, editar e remover (com «Desfazer»)', (t) async {
      final a = await ApoioGestor.criar(t);
      await a.abrir(t);
      await tocar(t, find.byKey(const ValueKey(AcaoRotina.fontes)));
      await tocar(t, _k('favorito-site-$siteB'));
      expect(a.prefs.favoritosSites, {siteB});
      expect(t.getTopLeft(_k('fonte-site-$siteB')).dy, lessThan(t.getTopLeft(_k('fonte-site-$siteA')).dy));
      await tocar(t, _k('editar-site-$siteA'));
      await _escrever(t, 'Endereço do site', siteB);
      await tocar(t, find.text('Guardar'));
      expect(find.text('Esse site já está guardado.'), findsOneWidget);
      await _escrever(t, 'Endereço do site', 'https://novo.pt/');
      await tocar(t, find.text('Guardar'));
      expect(a.prefs.sitesDaRotina.toSet(), {siteB, 'https://novo.pt/'}, reason: 'editado, continua escolhido');
      await tocar(t, _k('remover-site-$siteB'));
      expect(a.prefs.sitesListas, ['https://novo.pt/']);
      await t.tap(find.textContaining('Desfazer'));
      await assentar(t);
      expect(a.prefs.sitesListas.toSet(), {siteB, 'https://novo.pt/'});
      expect(a.prefs.favoritosSites, {siteB});
      expect(a.prefs.sitesDaRotina, contains(siteB));
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('o período, as inconclusivas e «Atualizar tudo» dali', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1', 'inc1']});
      await a.abrir(t);
      await tocar(t, find.byKey(const ValueKey(AcaoRotina.fontes)));
      await tocar(t, find.text(PeriodoFontes.seteDias.rotulo));
      await tocar(t, _k('enviar-inconclusivas'));
      expect((a.prefs.periodoFontes, a.prefs.enviarInconclusivas), (PeriodoFontes.seteDias, false));
      await t.tap(find.widgetWithText(FilledButton, 'Atualizar tudo').last);
      await esperar(t, () => a.rotina.fase == FaseRotina.fim);
      expect(a.emVerTv, ['boa1']);
    });

    test('os botões das janelas de juntar estão em inglês', () {
      for (final b in ['Juntar', 'Juntar e verificar', 'Procurar', 'Procurar e verificar', 'Escolher e juntar',
          'Escolher e verificar', 'procurar e verificar', 'atualizar tudo', 'favorito ou remover']) {
        expect(textosIngles, contains(b));
      }
    });

    testWidgets('na TV: de qualquer fonte, → vai logo ao botão principal e ← volta', (t) async {
      ecraTvTeste(t);
      final a = await ApoioGestor.criar(t, fontes: {for (var i = 0; i < 20; i++) 'https://s$i.pt/': []});
      await t.pumpWidget(appTeste(a.casca()));
      await t.pump();
      for (final (abrir, principal) in [('Site', 'Procurar e verificar'), ('Mudar fontes', 'Atualizar tudo')]) {
        await tocar(t, find.text(abrir));
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
        final fonte = textosFocados();
        expect(fonte, startsWith('s'));
        await teclaDpad(t, LogicalKeyboardKey.arrowRight);
        expect(textosFocados(), principal);
        await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
        await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
        expect(textosFocados(), fonte);
        // o campo tem «Juntar» ao lado: primeiro esse
        for (var i = 0; i < 25 && textosFocados().startsWith('s'); i++) {
          await teclaDpad(t, LogicalKeyboardKey.arrowDown);
        }
        await teclaDpad(t, LogicalKeyboardKey.arrowRight);
        expect(textosFocados(), 'Juntar');
        await teclaDpad(t, LogicalKeyboardKey.escape);
        await assentar(t);
      }
    });

    testWidgets('na TV: OK marca, OK mantido abre as ações da fonte e Voltar fecha', (t) async {
      ecraTvTeste(t);
      final a = await ApoioGestor.criar(t);
      await t.pumpWidget(appTeste(a.casca()));
      await t.pump();
      for (var i = 0; i < 20 && textosFocados() != 'Mudar fontes'; i++) {
        await teclaDpad(t, LogicalKeyboardKey.tab);
      }
      await teclaDpad(t, LogicalKeyboardKey.select);
      await assentar(t);
      expect(textosFocados(), startsWith('a.pt'));
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(a.prefs.sitesDaRotina, [siteB]);
      await t.sendKeyDownEvent(LogicalKeyboardKey.select);
      for (var i = 0; i < 12; i++) {
        await t.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await t.pump(const Duration(milliseconds: 60));
      }
      await t.sendKeyUpEvent(LogicalKeyboardKey.select);
      await assentar(t);
      expect(find.text('Pôr nos favoritos'), findsOneWidget);
      expect(a.prefs.sitesDaRotina, [siteB], reason: 'manter não marca');
      await teclaDpad(t, LogicalKeyboardKey.escape);
      await assentar(t);
      expect(textosFocados(), startsWith('a.pt'));
      await teclaDpad(t, LogicalKeyboardKey.escape);
      await assentar(t);
      expect(textosFocados(), 'Mudar fontes');
    });
  });

  group('Juntar listas', () {
    testWidgets('escrever um portal MAC: o que falta diz-se, e «Juntar» oferece verificar as novas', (t) async {
      final a = await ApoioGestor.criar(t);
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.escrever);
      await tocar(t, _k('juntar'));
      expect(find.textContaining('portal'), findsWidgets);
      expect(a.area.listas, isEmpty);
      await _escrever(t, 'Endereço do portal', 'http://boa.tv/c/');
      await _escrever(t, 'Endereço MAC', '00:1A:79:00:00:01');
      await t.tap(_k('juntar'));
      await esperar(t, () => find.textContaining('1 lista nova.').evaluate().isNotEmpty);
      await t.tap(find.textContaining('Verificar as novas'));
      await esperar(t, () => a.area.listas.single.ultima != null);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('colar várias e «Juntar e verificar»: também as que já lá estavam', (t) async {
      final a = await ApoioGestor.criar(t, gestor: {'ma1': 'funciona'});
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.escrever);
      await tocar(t, find.text(FormaLista.varias.nome));
      await _escrever(t, 'Uma lista por linha',
          [for (final h in ['ma1', 'boa2']) 'http://$h.tv/get.php?username=u&password=p&type=m3u'].join('\n'));
      await t.tap(_k('juntar-e-verificar'));
      await esperar(t, () => a.servico.concluidas.length == 2 && !a.servico.ocupado);
      expect([for (final l in a.area.listas) l.ultima!.estado], ['nao_funciona', 'funciona']);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('Site: um endereço escrito e ainda não junto também se procura; sem repetir listas', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: ['boa1']});
      a.fontes.dao['https://c.pt/'] = ['boa1', 'boa2'];
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.site);
      await _escrever(t, 'Juntar um site', 'https://c.pt/');
      await t.tap(_k('juntar'));
      await esperar(t, () => a.area.listas.length == 2);
      expect(a.fontes.lidas, [siteA, 'https://c.pt/']);
      expect(a.prefs.sitesListas, [siteA, 'https://c.pt/']);
      expect(a.area.listas.first.origem!.nome, 'a.pt');
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('Site que falha: a tarefa diz porquê e deixa tentar de novo', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: null});
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.site);
      await t.tap(_k('juntar'));
      await esperar(t, () => find.textContaining('Tentar de novo').evaluate().isNotEmpty);
      expect(find.textContaining('a.pt: sem rede'), findsWidgets);
      await t.pump(const Duration(seconds: 20));
    });

    testWidgets('Site sem nenhum marcado: diz que falta marcar', (t) async {
      final a = await ApoioGestor.criar(t, fontes: {siteA: []});
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.site);
      await tocar(t, _k('fonte-site-$siteA'));
      await tocar(t, _k('juntar'));
      expect(find.text('Marca pelo menos um site.'), findsOneWidget);
    });

    testWidgets('De Ver TV: copia sem mexer em Ver TV; sem listas lá, avisa', (t) async {
      final a = await ApoioGestor.criar(t, verTv: {'boa1': 'funciona', 'boa2': ''});
      await a.abrir(t);
      await _abrirOrigem(t, OrigemJuntar.verTv);
      await t.tap(_k('juntar'));
      await esperar(t, () => a.area.listas.length == 2);
      expect(a.bib.listas.length, 2);
      await t.pump(const Duration(seconds: 20));
      await t.runAsync(() => a.bib.tirar([for (final l in a.bib.listas) l.id]));
      await _abrirOrigem(t, OrigemJuntar.verTv);
      expect(find.text('Ainda não há listas em Ver TV.'), findsOneWidget);
      await t.pump(const Duration(seconds: 20));
    });
  });

  testWidgets('«Como verificar»: muda e guarda, com as mesmas opções das Definições', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona'});
    await a.abrir(t);
    await tocar(t, _k('como-verificar'));
    for (final k in ['pausar-ao-ver', 'comecar-pelas-boas', 'retestar-inconclusivas']) {
      await tocar(t, _k(k));
    }
    expect((a.prefs.pausarAoVer, a.prefs.comecarPelasBoas, a.prefs.retestarInconclusivas), (false, false, false));
    expect(find.text('Listas ao mesmo tempo'), findsOneWidget);
    await tocar(t, find.text('O que é testado'));
    expect(find.text('O que a verificação quer saber'), findsOneWidget);
  });

  testWidgets('Detalhes: cada lista a correr com o passo, quantas esperam e «Parar»', (t) async {
    final a = await ApoioGestor.criar(t, gestor: {'presa1': '', 'presa2': '', 'presa3': ''});
    a.prefs.listasEmSimultaneo = 2;
    await a.abrir(t);
    a.servico.verificarVarias(a.area.listas);
    await assentar(t);
    await tocar(t, find.byKey(const ValueKey(AcaoRotina.detalhes)));
    final painel = find.byType(PainelAtividade);
    Finder no(String s) => find.descendant(of: painel, matching: find.text(s));
    expect(no('A ver se dá imagem'), findsNWidgets(2));
    expect(no('Mais 1 à espera'), findsOneWidget);
    await t.tap(no('Parar'));
    a.verificador.soltar();
    await esperar(t, () => !a.servico.ocupado);
    expect(a.area.listas.every((l) => l.ultima == null), isTrue);
    await t.pump(const Duration(seconds: 20));
  });

  testWidgets('no Windows, Ctrl+F deixa logo escrever e Esc devolve as teclas ao ecrã', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final a = await ApoioGestor.criar(t, gestor: {'boa1': 'funciona', 'ma1': 'nao_funciona'});
      await a.abrir(t);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await assentar(t);
      expect(t.widget<TextField>(find.byType(TextField)).readOnly, isFalse);
      await t.sendKeyEvent(LogicalKeyboardKey.delete);
      await assentar(t);
      expect(find.textContaining('do Gestor?'), findsNothing, reason: 'a escrever, Del é do campo');
      await t.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
