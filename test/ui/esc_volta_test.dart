import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/esc_volta.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/tema.dart';

/// Esc faz o que o Voltar do comando faz, em todos os ecrãs.
void main() {
  Widget app(Widget casa) => MaterialApp(theme: temaApp(), builder: (_, w) => EscVolta(child: w!), home: casa);

  Widget ecra(String nome, {void Function(BuildContext)? aoIr}) => Scaffold(
        body: Center(
          child: Builder(
            builder: (c) =>
                TextButton(autofocus: true, onPressed: () => aoIr?.call(c), child: Text(nome)),
          ),
        ),
      );

  Future<void> esc(WidgetTester t) async {
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
  }

  testWidgets('num ecrã aberto por cima, Esc volta ao anterior; no primeiro não faz nada', (t) async {
    await t.pumpWidget(app(ecra('Primeiro',
        aoIr: (c) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => ecra('Segundo'))))));
    await t.tap(find.text('Primeiro'));
    await t.pumpAndSettle();
    expect(find.text('Segundo'), findsOneWidget);
    await esc(t);
    expect(find.text('Segundo'), findsNothing);
    await esc(t);
    expect(find.text('Primeiro'), findsOneWidget);
  });

  testWidgets('um ecrã sem nada focado também volta com Esc', (t) async {
    await t.pumpWidget(app(ecra('Primeiro',
        aoIr: (c) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Só texto')))))));
    await t.tap(find.text('Primeiro'));
    await t.pumpAndSettle();
    await esc(t);
    expect(find.text('Só texto'), findsNothing);
  });

  testWidgets('na casca, Ctrl+1, 2, 3 abrem as secções pela ordem da barra', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(TelaPrincipal(
      verTv: ecra('ECRÃ VER TV'),
      gestor: ecra('ECRÃ GESTOR'),
      definicoes: ecra('ECRÃ DEFINIÇÕES'),
      sair: () {},
    )));
    await t.pumpAndSettle();
    Future<void> ctrl(LogicalKeyboardKey k) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(k);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
    }

    await ctrl(LogicalKeyboardKey.digit2);
    expect(find.text('ECRÃ GESTOR').hitTestable(), findsOneWidget);
    await ctrl(LogicalKeyboardKey.digit3);
    expect(find.text('ECRÃ DEFINIÇÕES').hitTestable(), findsOneWidget);
    await ctrl(LogicalKeyboardKey.digit4);
    expect(find.text('ECRÃ DEFINIÇÕES').hitTestable(), findsOneWidget, reason: 'não há 4.ª secção');
    await ctrl(LogicalKeyboardKey.digit1);
    expect(find.text('ECRÃ VER TV').hitTestable(), findsOneWidget);
  });

  testWidgets('na casca, Esc numa secção faz o Voltar dela e depois vai para Ver TV', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var passos = 1;
    await t.pumpWidget(app(TelaPrincipal(
      verTv: ecra('ECRÃ VER TV'),
      gestor: Builder(builder: (c) {
        TelaPrincipal.aoVoltar(c, () => passos-- > 0);
        return ecra('ECRÃ GESTOR');
      }),
      definicoes: ecra('ECRÃ DEFINIÇÕES'),
      inicial: Seccao.gestor,
      sair: () {},
    )));
    await t.pumpAndSettle();
    await esc(t);
    expect(find.text('ECRÃ GESTOR').hitTestable(), findsOneWidget, reason: 'o Gestor tratou o primeiro');
    await esc(t);
    expect(find.text('ECRÃ VER TV').hitTestable(), findsOneWidget);
  });

  testWidgets('um diálogo que não se pode fechar fica aberto; um normal fecha só ele', (t) async {
    var fecha = false;
    await t.pumpWidget(app(ecra('Abrir',
        aoIr: (c) => showDialog<void>(
            context: c, barrierDismissible: fecha, builder: (_) => const AlertDialog(content: Text('Diálogo'))))));
    await t.tap(find.text('Abrir'));
    await t.pumpAndSettle();
    await esc(t);
    expect(find.text('Diálogo'), findsOneWidget);
    Navigator.of(t.element(find.text('Diálogo'))).pop();
    await t.pumpAndSettle();
    fecha = true;
    await t.tap(find.text('Abrir'));
    await t.pumpAndSettle();
    await esc(t);
    expect(find.text('Diálogo'), findsNothing);
    expect(find.text('Abrir'), findsOneWidget);
  });
}
