import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/player/rota_player.dart';

import '../ajuda_dpad.dart';

/// O player cresce a partir da imagem do destaque e volta para lá ao sair.
void main() {
  final chave = GlobalKey();
  final imagem = find.byKey(const Key('player-a-crescer'));

  Future<(NavigatorState, OrigemPlayer?)> montar(WidgetTester t, {bool semAnimacoes = false}) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    late BuildContext ctx;
    await t.pumpWidget(appTeste(Builder(builder: (c) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: semAnimacoes),
        child: Builder(builder: (c) {
          ctx = c;
          return Stack(children: [
            Positioned(
                left: 0, top: 100, width: 400, height: 200,
                child: RepaintBoundary(key: chave, child: const ColoredBox(color: Colors.red))),
          ]);
        })))));
    final o = await t.runAsync(() => OrigemPlayer.de(ctx, chave));
    // ignore: use_build_context_synchronously
    return (Navigator.of(ctx), o);
  }

  const pagina = Scaffold(key: Key('player'), backgroundColor: Colors.transparent, body: Text('vídeo'));
  double opacidade(WidgetTester t) =>
      t.widget<Opacity>(find.ancestor(of: find.byKey(const Key('player')), matching: find.byType(Opacity)).first).opacity;

  testWidgets('cresce até à caixa do vídeo e só então mostra o player; ao sair volta ao lugar', (t) async {
    final (nav, o) = await montar(t);
    expect(o!.lugar, const Rect.fromLTWH(0, 100, 400, 200));
    nav.push(RotaPlayer(pagina: pagina, origem: o));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    expect(t.getRect(imagem).top, closeTo(100, 2));
    expect(opacidade(t), 0);
    expect(FundoCinema.emTransicao.value, 1);
    await t.pump(const Duration(milliseconds: 370));
    expect(t.getRect(imagem).top, closeTo(0, 2));
    expect(t.getRect(imagem).height, closeTo(225, 2));
    await t.pumpAndSettle();
    expect(imagem, findsNothing);
    expect(opacidade(t), 1);
    expect(FundoCinema.emTransicao.value, 0);
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 280));
    expect(t.getRect(imagem).top, closeTo(100, 3));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('player')), findsNothing);
    expect(FundoCinema.emTransicao.value, 0);
  });

  testWidgets('depois de mudar de canal ou de rodar, sai sem a imagem', (t) async {
    final (nav, o) = await montar(t);
    nav.push(RotaPlayer(pagina: pagina, origem: o!..vale = () => false));
    await t.pumpAndSettle();
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(imagem, findsNothing);
    await t.pumpAndSettle();
    o.vale = () => true;
    nav.push(RotaPlayer(pagina: pagina, origem: o));
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(800, 400);
    await t.pumpAndSettle();
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(imagem, findsNothing);
    await t.pumpAndSettle();
  });

  testWidgets('sem animações, ou sem origem, abre logo', (t) async {
    final (nav, o) = await montar(t, semAnimacoes: true);
    expect(o, isNull);
    nav.push(RotaPlayer(pagina: pagina));
    await t.pump();
    await t.pump();
    expect(find.text('vídeo'), findsOneWidget);
    expect(find.ancestor(of: find.byKey(const Key('player')), matching: find.byType(ColoredBox)), findsNothing);
    nav.pop();
    await t.pump();
    await t.pump();
    expect(find.text('vídeo'), findsNothing);
  });
}
