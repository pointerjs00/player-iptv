import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/barra_teclas.dart';
import 'package:player_iptv/ui/design/ecra.dart';
import 'package:player_iptv/ui/design/mensagens.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';

/// Um ecrã com um botão (que tem o foco) e um botão que dispara a mensagem.
class _Ecra extends StatelessWidget {
  const _Ecra(this.dizer);
  final void Function(BuildContext) dizer;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          TextButton(key: const Key('foco'), autofocus: true, onPressed: () {}, child: const Text('A')),
          Builder(builder: (c) => TextButton(key: const Key('dizer'), onPressed: () => dizer(c), child: const Text('B'))),
        ]),
      );
}

Widget _casca(void Function(BuildContext) dizer) => MaterialApp(
      home: TelaPrincipal(verTv: _Ecra(dizer), gestor: const SizedBox(), definicoes: const SizedBox()),
    );

void main() {
  testWidgets('mostra o texto; a segunda substitui a primeira; desaparece após a duração', (t) async {
    await t.pumpWidget(_casca((c) => mostrarMensagem(c, 'Primeira', duracao: const Duration(seconds: 2))));
    await t.tap(find.byKey(const Key('dizer')));
    await t.pump();
    expect(find.text('Primeira'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(
        t.getSemantics(find.text('Primeira')).getSemanticsData().flagsCollection.isLiveRegion ||
            find.byWidgetPredicate((w) => w is Semantics && w.properties.liveRegion == true).evaluate().isNotEmpty,
        isTrue);

    mostrarMensagem(t.element(find.byKey(const Key('dizer'))), 'Segunda');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Primeira'), findsNothing);
    expect(find.text('Segunda'), findsOneWidget);

    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Segunda'), findsNothing);
  });

  testWidgets('a tecla Menu ativa a ação e o foco não muda', (t) async {
    var feito = 0;
    await t.pumpWidget(_casca((c) =>
        mostrarMensagem(c, 'Apagado', acao: 'Desfazer', aoAcao: () => feito++)));
    await t.pump();
    final foco = FocusManager.instance.primaryFocus;
    await t.tap(find.byKey(const Key('dizer')), warnIfMissed: false);
    await t.pump();
    // o toque no botão mudou o foco para ele; fixa o foco de agora
    final antes = FocusManager.instance.primaryFocus;
    expect(find.text('Desfazer'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(feito, 1);
    expect(FocusManager.instance.primaryFocus, antes);
    expect(foco, isNotNull);
    expect(find.text('Apagado'), findsNothing);
    // sem mensagem, a tecla Menu já não faz nada
    await t.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    expect(feito, 1);
  });

  testWidgets('um toque na mensagem ativa a ação; com ação dura 8 s', (t) async {
    var feito = 0;
    await t.pumpWidget(_casca((c) => mostrarMensagem(c, 'Apagado', acao: 'Desfazer', aoAcao: () => feito++)));
    await t.tap(find.byKey(const Key('dizer')));
    await t.pump(); // a pílula entra
    await t.pump(const Duration(seconds: 6));
    expect(find.text('Apagado'), findsOneWidget);
    await t.tap(find.text('Apagado'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(feito, 1);
    expect(find.text('Apagado'), findsNothing);
  });

  testWidgets('com ação, some aos 8 s', (t) async {
    await t.pumpWidget(_casca((c) => mostrarMensagem(c, 'Apagado', acao: 'Desfazer', aoAcao: () {})));
    await t.tap(find.byKey(const Key('dizer')));
    await t.pump();
    await t.pump(const Duration(seconds: 9));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Apagado'), findsNothing);
  });

  testWidgets('fora da TelaPrincipal cai numa SnackBar', (t) async {
    var feito = 0;
    await t.pumpWidget(MaterialApp(
        home: _Ecra((c) => mostrarMensagem(c, 'Sozinha', acao: 'Desfazer', aoAcao: () => feito++))));
    await t.tap(find.byKey(const Key('dizer')));
    await t.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Sozinha'), findsOneWidget);
    await t.pump(const Duration(seconds: 1)); // a SnackBar acaba de entrar
    await t.tap(find.text('Desfazer'));
    await t.pump();
    expect(feito, 1);
  });

  testWidgets('BarraTeclas mostra a tecla e a ação (no computador)', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: BarraTeclas([('OK', 'ver')]))));
    debugDefaultTargetPlatformOverride = null;
    expect(find.text('Enter'), findsOneWidget, reason: 'no computador não há OK');
    expect(find.text('ver'), findsOneWidget);
  });

  testWidgets('BarraTeclas na TV mostra as teclas do comando', (t) async {
    t.view
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(size: Size(1280, 720), navigationMode: NavigationMode.directional),
            child: const Scaffold(
                body: BarraTeclas([('OK', 'ver')], computador: [('Ctrl+F', 'pesquisar')])))));
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Ctrl+F'), findsNothing);
  });

  testWidgets('no computador a tecla Menu não dispara a ação do aviso (abre as opções do que tem o foco)', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    var feito = 0;
    await t.pumpWidget(const MaterialApp(home: AnfitriaoMensagens(child: Scaffold(body: SizedBox.expand()))));
    mostrarMensagem(t.element(find.byType(Scaffold)), 'Tirado', acao: 'Desfazer', aoAcao: () => feito++);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await t.pump();
    expect(feito, 0);
    await t.pumpAndSettle();
    await t.tap(find.text('Desfazer'));
    await t.pump();
    debugDefaultTargetPlatformOverride = null;
    expect(feito, 1);
  });

  testWidgets('uma mensagem sem ação não tapa os cliques no que está por baixo', (t) async {
    var cliques = 0;
    await t.pumpWidget(MaterialApp(
        home: AnfitriaoMensagens(
            child: Scaffold(
                body: GestureDetector(
                    behavior: HitTestBehavior.opaque, onTap: () => cliques++, child: const SizedBox.expand())))));
    mostrarMensagem(t.element(find.byType(Scaffold)), 'Guardado');
    await t.pump();
    await t.tapAt(t.getCenter(find.text('Guardado')));
    expect(cliques, 1);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('uma mensagem com ação fecha-se no × sem a executar', (t) async {
    var feito = 0;
    await t.pumpWidget(MaterialApp(home: AnfitriaoMensagens(child: Scaffold(body: Container()))));
    mostrarMensagem(t.element(find.byType(Scaffold)), 'Apagado', acao: 'Desfazer', aoAcao: () => feito++);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('fechar-mensagem')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Apagado'), findsNothing);
    expect(feito, 0);
  });

  group('avisos que não se perdem', () {
    Future<BuildContext> app(WidgetTester t, {Size? ecra, bool semAnimacoes = false}) async {
      if (ecra != null) {
        t.view
          ..physicalSize = ecra
          ..devicePixelRatio = 1;
        addTearDown(t.view.reset);
      }
      await t.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: MediaQueryData(size: ecra ?? const Size(1280, 800), disableAnimations: semAnimacoes),
              child: const AnfitriaoMensagens(child: Scaffold(body: SizedBox.expand())))));
      return t.element(find.byType(Scaffold));
    }

    testWidgets('um aviso simples não apaga o «Desfazer» que ainda está à vista', (t) async {
      final c = await app(t);
      var feito = 0;
      mostrarMensagem(c, 'Tirado', acao: 'Desfazer', aoAcao: () => feito++);
      await t.pumpAndSettle();
      mostrarMensagem(c, 'Guardado');
      await t.pumpAndSettle();
      expect(find.text('Tirado'), findsOneWidget);
      expect(find.text('Guardado'), findsOneWidget);
      expect(t.getRect(find.text('Guardado')).top, greaterThan(t.getRect(find.text('Tirado')).bottom));
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(feito, 1);
      expect(find.text('Guardado'), findsOneWidget);
    });

    testWidgets('um aviso com ação fica com o canto só para ele', (t) async {
      final c = await app(t);
      mostrarMensagem(c, 'A verificar…', tipo: MensagemTipo.progresso, duracao: const Duration(minutes: 2));
      await t.pump(const Duration(milliseconds: 400));
      mostrarMensagem(c, 'Terminou', acao: 'Ver', aoAcao: () {});
      await t.pumpAndSettle();
      expect(find.text('A verificar…'), findsNothing);
      expect(find.text('Terminou'), findsOneWidget);
    });

    testWidgets('um erro fica mais tempo do que um «Guardado», e fecha-se no ×', (t) async {
      final c = await app(t);
      mostrarMensagem(c, 'Não deu', tipo: MensagemTipo.erro);
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 5));
      expect(find.text('Não deu'), findsOneWidget);
      await t.tap(find.byKey(const Key('fechar-mensagem')));
      await t.pumpAndSettle();
      expect(find.text('Não deu'), findsNothing);
    });

    test('o tempo cresce com o texto, com um máximo', () {
      Duration d(int n, [MensagemTipo t = MensagemTipo.info]) => ControladorMensagens.tempoPara('a' * n, t);
      expect(d(8), const Duration(seconds: 4));
      expect(d(90), greaterThan(const Duration(seconds: 6)));
      expect(d(5000), const Duration(seconds: 12));
      expect(d(8, MensagemTipo.erro), const Duration(seconds: 7));
    });

    testWidgets('com o rato em cima o aviso espera', (t) async {
      final c = await app(t);
      mostrarMensagem(c, 'Tirado', acao: 'Desfazer', aoAcao: () {});
      await t.pumpAndSettle();
      final rato = await t.createGesture(kind: PointerDeviceKind.mouse);
      await rato.addPointer(location: Offset.zero);
      addTearDown(rato.removePointer);
      await rato.moveTo(t.getCenter(find.text('Tirado')));
      await t.pump(const Duration(seconds: 20));
      expect(find.text('Tirado'), findsOneWidget);
      await rato.moveTo(const Offset(5, 700));
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
      expect(find.text('Tirado'), findsNothing);
    });

    testWidgets('cai de cima; sem animações aparece e some logo', (t) async {
      var c = await app(t);
      mostrarMensagem(c, 'Olá');
      await t.pump();
      await t.pump(const Duration(milliseconds: 20));
      final meio = t.getTopLeft(find.text('Olá')).dy;
      await t.pumpAndSettle();
      expect(meio, lessThan(t.getTopLeft(find.text('Olá')).dy), reason: 'cai de cima');
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      c = await app(t, semAnimacoes: true);
      mostrarMensagem(c, 'Adeus');
      await t.pump();
      final x = t.getTopLeft(find.text('Adeus')).dx;
      await t.pump(const Duration(milliseconds: 300));
      expect(t.getTopLeft(find.text('Adeus')).dx, x);
    });

    testWidgets('a mesma mensagem outra vez não volta a entrar: só fica mais tempo', (t) async {
      final c = await app(t);
      mostrarMensagem(c, 'Guardado');
      await t.pump(const Duration(seconds: 3));
      mostrarMensagem(c, 'Guardado');
      await t.pump();
      expect(find.text('Guardado'), findsOneWidget, reason: 'não há uma a sair e outra a entrar');
      await t.pump(const Duration(seconds: 3));
      expect(find.text('Guardado'), findsOneWidget);
    });

    testWidgets('no telemóvel cabe no ecrã, ao centro, e deita-se fora com o dedo', (t) async {
      final c = await app(t, ecra: const Size(400, 800));
      mostrarMensagem(c, 'Tirado', acao: 'Desfazer', aoAcao: () {});
      await t.pumpAndSettle();
      final r = t.getRect(find.byKey(const Key('mensagem')));
      expect(r.left, greaterThanOrEqualTo(16));
      expect(r.center.dx, closeTo(200, 1));
      // um arrasto pequeno volta ao sítio
      await t.timedDrag(find.text('Tirado'), const Offset(0, -36), const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(const Key('mensagem'))), r);
      await t.fling(find.text('Tirado'), const Offset(0, -60), 800);
      await t.pumpAndSettle();
      expect(find.text('Tirado'), findsNothing);
    });

    testWidgets('o progresso passa ao resultado na mesma pílula, que muda de tamanho', (t) async {
      final c = await app(t);
      mostrarMensagem(c, 'A verificar a lista…', tipo: MensagemTipo.progresso, duracao: const Duration(minutes: 2));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final pilula = find.byKey(const Key('mensagem'));
      final e = t.element(pilula), antes = t.getSize(pilula).width;
      mostrarMensagem(c, 'Terminou', tipo: MensagemTipo.sucesso);
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      expect(t.element(pilula), same(e));
      final meio = t.getSize(pilula).width;
      await t.pumpAndSettle();
      expect(meio, inExclusiveRange(t.getSize(pilula).width, antes));
      mostrarMensagem(c, 'Terminou tudo', acao: 'Ver', aoAcao: () {});
      await t.pumpAndSettle();
      expect(t.element(pilula), same(e), reason: 'também quando a nova traz uma ação');
    });

    testWidgets('um texto comprido com botão cabe no telemóvel', (t) async {
      final c = await app(t, ecra: const Size(360, 720));
      mostrarMensagem(c, 'Não foi possível atualizar a lista da sala: o servidor demorou demasiado a responder',
          tipo: MensagemTipo.erro, acao: 'Tentar outra vez', aoAcao: () {});
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.getRect(find.byKey(const Key('mensagem'))).right, lessThanOrEqualTo(344));
    });

    testWidgets('na TV mostra a tecla Menu e a ação, sem ×', (t) async {
      EcraTv.nativo = true;
      addTearDown(() => EcraTv.nativo = false);
      final c = await app(t, ecra: const Size(960, 540));
      mostrarMensagem(c, 'Tirado', acao: 'Desfazer', aoAcao: () {});
      await t.pumpAndSettle();
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);
      expect(find.byKey(const Key('fechar-mensagem')), findsNothing);
    });
  });
}
