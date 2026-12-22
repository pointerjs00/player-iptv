import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/guia/programa.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/ui/design/ecra.dart';
import 'package:player_iptv/ui/player/lista_canais.dart';
import 'package:player_iptv/ui/player/player_canais.dart';

import '../ajuda_dpad.dart';
import '../motor_falso.dart';

/// A lista de canais dentro do player e o telemóvel ao alto, com os canais por baixo do vídeo.
void main() {
  final canais = [
    for (var i = 0; i < 300; i++)
      Canal(id: '$i', nome: i == 101 ? '#### SEPARADOR ####' : 'Canal $i', grupo: 'PT', numero: i + 1),
  ];
  late MotorFalso motor;
  late List<String> abertos;
  late List<bool> rodou;

  Future<void> montar(WidgetTester t, Size ecra, {int indice = 100, bool toque = false}) async {
    t.view.physicalSize = ecra;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Preferencias.atual = Preferencias.omissao();
    motor = MotorFalso();
    abertos = [];
    rodou = [];
    await t.pumpWidget(appTeste(Scaffold(
      body: PlayerCanais(
        canais: canais,
        indice: indice,
        nomeLista: 'Lista A',
        aoSair: () {},
        aoRodar: toque ? rodou.add : null,
        programaGuardado: (c) => c.id == '99' ? const Programa(0, 4102444800, 'Telejornal') : null,
        resolver: (c, {continuar = false}) async {
          abertos.add(c.id);
          return FonteVideo('http://x/${c.id}');
        },
        criarMotor: (modo, hardware) => motor,
      ),
    )));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> passar(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> tecla(WidgetTester t, LogicalKeyboardKey k) async {
    await t.sendKeyEvent(k);
    await passar(t);
  }

  Future<void> sair(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  }

  final painel = find.byType(PainelCanais);
  String focado() {
    final c = FocusManager.instance.primaryFocus!.context!;
    final textos = find.descendant(of: find.byElementPredicate((e) => identical(e, c)), matching: find.byType(Text));
    return (textos.evaluate().first.widget as Text).data ?? '';
  }

  testWidgets('L abre a lista no canal que está a dar; as setas e Enter mudam de canal', (t) async {
    ecraTvTeste(t);
    await montar(t, const Size(1280, 720));
    await tecla(t, LogicalKeyboardKey.keyL);
    expect(painel, findsOneWidget);
    expect(focado(), 'Canal 100');
    expect(find.text('299 canais'), findsOneWidget);
    expect(find.text('Telejornal'), findsOneWidget, reason: 'o que está a dar no canal de cima, do guia já lido');
    // para os lados não acontece nada; BAIXO salta o separador
    await tecla(t, LogicalKeyboardKey.arrowRight);
    expect(focado(), 'Canal 100');
    await tecla(t, LogicalKeyboardKey.arrowDown);
    expect(focado(), 'Canal 102');
    expect(abertos, ['100'], reason: 'andar na lista não muda de canal');
    await tecla(t, LogicalKeyboardKey.enter);
    expect(abertos, ['100', '102']);
    expect(painel, findsNothing);
    // as setas voltam a ser do player
    await tecla(t, LogicalKeyboardKey.arrowUp);
    expect(abertos.last, isNot('102'));
    await sair(t);
  });

  testWidgets('Voltar fecha a lista, depois a barra', (t) async {
    ecraTvTeste(t);
    await montar(t, const Size(1280, 720));
    await tecla(t, LogicalKeyboardKey.enter);
    await t.tap(find.byKey(const Key('player-lista')));
    await passar(t);
    expect(painel, findsOneWidget);
    await tecla(t, LogicalKeyboardKey.escape);
    expect(painel, findsNothing);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'lista de canais');
    await sair(t);
  });

  testWidgets('ao alto: o vídeo em cima, os canais por baixo; rodar não reabre o canal', (t) async {
    await montar(t, const Size(400, 860), toque: true);
    final lista = find.byType(ListaCanais);
    expect(lista, findsOneWidget);
    expect(find.byKey(const Key('player-titulo')), findsOneWidget);
    expect(t.getRect(lista).top, greaterThan(225));
    expect(find.descendant(of: lista, matching: find.text('Canal 100')), findsOneWidget, reason: 'o atual à vista');
    await t.tap(find.descendant(of: lista, matching: find.text('Canal 102')));
    await passar(t);
    expect(abertos, ['100', '102']);
    // toca no vídeo: a barra pequena, com o botão do ecrã inteiro
    await t.tapAt(const Offset(200, 60));
    await passar(t);
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('Ecrã inteiro'));
    expect(rodou, [true]);
    t.view.physicalSize = const Size(860, 400);
    await passar(t);
    expect(lista, findsNothing);
    expect(abertos, ['100', '102']);
    expect(motor.descartado, isFalse);
    expect(motor.aberturas, hasLength(2));
    await t.tap(find.byTooltip('Ao alto, com os canais por baixo'));
    expect(rodou, [true, false]);
    await sair(t);
  });

  testWidgets('deitado, os botões de baixo ficam numa linha: velocidade, canais e ⚙ sobem', (t) async {
    for (final ecra in const [Size(892, 412), Size(780, 360)]) {
      await montar(t, ecra, toque: true);
      await t.tapAt(const Offset(300, 100));
      await passar(t);
      expect(t.takeException(), isNull);
      final baixo = t.getCenter(find.byTooltip('Canal anterior')).dy;
      for (final b in ['Canal seguinte', 'Canal visto antes']) {
        expect(t.getCenter(find.byTooltip(b)).dy, moreOrLessEquals(baixo, epsilon: 4), reason: '$b $ecra');
      }
      for (final b in ['Definições', 'Canais', 'Velocidade']) {
        expect(t.getCenter(find.byTooltip(b)).dy, lessThan(80), reason: '$b $ecra');
      }
      await sair(t);
    }
  });

  testWidgets('a barra pequena cabe em 360 com a letra a 1,3', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await montar(t, const Size(360, 740), toque: true);
    await t.tapAt(const Offset(180, 60));
    await passar(t);
    expect(t.takeException(), isNull);
    await sair(t);
  });

  testWidgets('na TV (sem rodar) o vídeo ocupa sempre o ecrã todo', (t) async {
    EcraTv.nativo = true;
    addTearDown(() => EcraTv.nativo = false);
    await montar(t, const Size(400, 860));
    expect(find.byType(PorBaixoDoVideo), findsNothing);
    await sair(t);
  });
}
