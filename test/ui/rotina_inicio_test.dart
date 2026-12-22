import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/janelas/sinal_player.dart';
import 'package:player_iptv/ui/design/mensagens.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/verificar/pausa_player.dart';

import 'apoio_gestor.dart';
import 'apoio_telemovel.dart' show carregarRoboto;

void main() {
  setUpAll(carregarRoboto);

  Future<void> abrirInicio(WidgetTester t, ApoioGestor a, {Size tamanho = const Size(1280, 900)}) async {
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        theme: temaApp(),
        builder: (_, c) => TemaConformeRealce(child: AnfitriaoMensagens(child: c!)),
        home: a.casca(inicial: Seccao.verTv, verTv: TelaInicio(biblioteca: a.bib, area: a.area, rotina: a.rotina))));
    await t.pump();
  }

  testWidgets('Ver TV mostra a rotina a correr e as acabadas de verificar; OK na pastilha vai ao Gestor', (t) async {
    final a = await ApoioGestor.criar(t, verTv: {'antiga': 'funciona'}, fontes: {
      siteA: ['boa1', 'boa2', 'presa1'],
    });
    await abrirInicio(t, a);
    expect(find.byKey(const Key('pastilha-rotina')), findsNothing);
    expect(find.byKey(const Key('acabadas')), findsNothing);
    a.rotina.atualizarTudo().ignore();
    await esperar(t, () => a.rotina.feitas == 3 && a.rotina.boasEmVerTv == 2);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('A verificar 3 de 4 · 2 funcionam'), findsOneWidget);
    expect(find.text('Acabadas de verificar · 2'), findsOneWidget);
    a.servico.pausar();
    await t.pump();
    expect(find.text('A verificar 3 de 4 · 2 funcionam · em pausa'), findsOneWidget);
    a.servico.retomar();
    await t.tap(find.byKey(const Key('pastilha-rotina')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('alvo')), findsWidgets, reason: 'abriu o Gestor');
    a.verificador.soltar();
    await esperar(t, () => a.rotina.fase == FaseRotina.fim);
    await t.pump();
    await t.pump(const Duration(seconds: 10));
    expect(find.byKey(const Key('pastilha-rotina')), findsNothing);
  });

  testWidgets('no telemóvel e sem listas, a pastilha aparece por cima da ajuda e cabe', (t) async {
    final a = await ApoioGestor.criar(t, fontes: {
      siteA: ['presa1'],
    });
    await abrirInicio(t, a, tamanho: const Size(360, 780));
    a.rotina.atualizarTudo().ignore();
    await esperar(t, () => a.rotina.total == 1);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('A verificar 0 de 1'), findsOneWidget);
    expect(find.text('Ainda não há listas para ver'), findsOneWidget);
  });

  testWidgets('abrir um canal com a verificação a meio deixa o aviso da pausa; sem nada a correr, não', (t) async {
    final a = await ApoioGestor.criar(t, fontes: {
      siteA: ['presa1', 'boa1'],
    });
    final sinal = SinalPlayer();
    final p = PausaDuranteOPlayer(a.servico, sinal, preferencias: a.prefs);
    addTearDown(p.dispose);
    final dono = Object();
    sinal.abrir(dono);
    expect(sinal.aviso, isNull);
    sinal.fechar(dono);
    a.servico.retomar();
    a.rotina.atualizarTudo().ignore();
    await esperar(t, () => a.rotina.feitas == 1);
    sinal.abrir(dono);
    expect(sinal.aviso, 'Verificação em pausa enquanto vês · 1 por verificar');
    sinal.fechar(dono);
    expect(sinal.aviso, isNull);
    await t.pump(const Duration(seconds: 11));
  });
}
