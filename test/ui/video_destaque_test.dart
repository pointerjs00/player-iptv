import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/janelas/ligacao_destaque.dart';
import 'package:player_iptv/janelas/sinal_player.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/ui/inicio/imagens_destaque.dart';
import 'package:player_iptv/ui/inicio/video_destaque.dart';

import 'ajuda_dpad.dart';
import 'motor_falso.dart';

/// O vídeo do destaque de Ver TV: quando começa e, sobretudo, quando larga a ligação.
void main() {
  final emMovimento = ValueNotifier(false);
  late List<MotorFalso> motores;
  late int links;
  Object? falha;
  Future<void>? linkDemora;
  var limitada = false, fraco = false;

  setUp(() {
    motores = [];
    emMovimento.value = false;
    links = 0;
    falha = null;
    linkDemora = null;
    limitada = fraco = false;
    Preferencias.atual = Preferencias.omissao();
  });


  Widget pagina({String chave = 'l|a', bool visivel = true, bool semAnimacoes = false}) => appTeste(Builder(
      builder: (c) => MediaQuery(
            data: MediaQuery.of(c).copyWith(disableAnimations: semAnimacoes),
            child: TickerMode(
              enabled: visivel,
              child: ListView(children: [
                SizedBox(
                  height: 300,
                  child: VideoDestaque(
                    key: ValueKey(chave),
                    chave: chave,
                    fonte: () async {
                      links++;
                      if (falha != null) throw falha!;
                      await linkDemora;
                      return const FonteVideo('http://x.com/1.ts', {'User-Agent': 'u'});
                    },
                    emMovimento: emMovimento,
                    semImagem: const Text('sem imagem'),
                    imagens: () async => null,
                    redeLimitada: () async => limitada,
                    aparelhoFraco: () async => fraco,
                    criarMotor: () {
                      final m = MotorFalso();
                      motores.add(m);
                      return m;
                    },
                  ),
                ),
                const SizedBox(height: 3000),
              ]),
            ),
          )));

  Future<void> esperar(WidgetTester t, [Duration d = const Duration(milliseconds: 1600)]) async {
    await t.pump(d);
    await t.pump();
    await t.pump();
  }

  final video = find.byKey(const Key('destaque-video'));
  double opacidade(WidgetTester t) =>
      t.widget<AnimatedOpacity>(find.ancestor(of: video, matching: find.byType(AnimatedOpacity)).first).opacity;

  Future<void> aDar(WidgetTester t) async {
    await t.pumpWidget(pagina());
    await esperar(t);
    expect(motores, hasLength(1));
    motores.single.tempo(const Duration(milliseconds: 200));
    await esperar(t, const Duration(milliseconds: 600));
    expect(opacidade(t), 1);
  }

  testWidgets('começa ao fim de 1,5 s parado, sem som, e só aparece com a primeira imagem', (t) async {
    await t.pumpWidget(pagina());
    await t.pump(const Duration(milliseconds: 1400));
    expect(links, 0, reason: 'ainda não pediu nada ao servidor');
    await esperar(t, const Duration(milliseconds: 200));
    final m = motores.single;
    expect(m.aberturas.single.url, 'http://x.com/1.ts');
    expect(m.aberturas.single.cabecalhos, {'User-Agent': 'u'});
    expect(m.pedidos.where((p) => p.startsWith('volume')), ['volume 0.0']);
    expect(opacidade(t), 0);
    expect(find.text('sem imagem'), findsOneWidget);
    m.tempo(const Duration(milliseconds: 40));
    await esperar(t, const Duration(milliseconds: 600));
    expect(opacidade(t), 1);
  });

  testWidgets('sair do ecrã larga o vídeo; voltar recomeça', (t) async {
    await aDar(t);
    await t.pumpWidget(pagina(visivel: false));
    await t.pump();
    expect(motores.single.descartado, isTrue);
    expect(video, findsNothing);
    await t.pumpWidget(pagina());
    await esperar(t);
    expect(motores, hasLength(2));
  });

  testWidgets('com a lista a andar o vídeo pára na imagem em que ia, e continua quando ela pára', (t) async {
    await aDar(t);
    final m = motores.single;
    emMovimento.value = true;
    await t.pump();
    expect(m.pedidos.last, 'pausar');
    expect(opacidade(t), 1, reason: 'fica a última imagem');
    expect(m.descartado, isFalse);
    emMovimento.value = false;
    await t.pump();
    expect(m.pedidos.last, 'play');
  });

  testWidgets('com a lista a andar o vídeo não começa; e se já estava a abrir, pára na 1.ª imagem', (t) async {
    await t.pumpWidget(pagina());
    emMovimento.value = true;
    await esperar(t, const Duration(seconds: 4));
    expect(links, 0);
    emMovimento.value = false;
    await esperar(t);
    final m = motores.single;
    emMovimento.value = true;
    m.tempo(const Duration(milliseconds: 40));
    await esperar(t, const Duration(milliseconds: 600));
    expect(m.pedidos.last, 'pausar');
    emMovimento.value = false;
    await t.pump();
    expect(m.pedidos.last, 'play');
  });

  testWidgets('a página a rolar também pára o vídeo (ainda à vista)', (t) async {
    await aDar(t);
    final m = motores.single;
    final dedo = await t.startGesture(const Offset(400, 200));
    await dedo.moveBy(const Offset(0, -30));
    await dedo.moveBy(const Offset(0, -30));
    await t.pump();
    expect(m.pedidos.last, 'pausar');
    await dedo.up();
    await t.pumpAndSettle();
    expect(m.descartado, isFalse);
    expect(m.pedidos.last, 'play');
  });

  testWidgets('descer na página larga o vídeo; subir volta a dar', (t) async {
    await aDar(t);
    await t.drag(find.byType(ListView), const Offset(0, -220));
    await t.pump();
    expect(motores.single.descartado, isTrue);
    await t.drag(find.byType(ListView), const Offset(0, 400));
    await t.pumpAndSettle();
    await esperar(t);
    expect(motores, hasLength(2));
  });

  testWidgets('minimizar a app larga o vídeo', (t) async {
    await aDar(t);
    addTearDown(() {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
    });
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump();
    expect(motores.single.descartado, isTrue);
  });

  testWidgets('com um player aberto não há vídeo; quando fecha, volta', (t) async {
    await aDar(t);
    final dono = Object();
    SinalPlayer.instancia.abrir(dono);
    await t.pump();
    expect(motores.single.descartado, isTrue);
    await esperar(t, const Duration(seconds: 5));
    expect(motores, hasLength(1));
    SinalPlayer.instancia.fechar(dono);
    await esperar(t);
    expect(motores, hasLength(2));
  });

  testWidgets('quem vai abrir um canal espera que a ligação fique livre', (t) async {
    await aDar(t);
    expect(LigacaoDestaque.instancia.ocupada, isTrue);
    var livre = false;
    unawaited(LigacaoDestaque.instancia.largar().then((_) => livre = true));
    expect(motores.single.descartado, isTrue);
    await t.pump();
    expect(livre, isTrue);
    expect(LigacaoDestaque.instancia.ocupada, isFalse);
  });

  test('um vídeo que não fecha não impede o canal de abrir', () async {
    final l = LigacaoDestaque(limite: const Duration(milliseconds: 50));
    final dono = Object();
    l.ocupar(dono, () => l.deixar(dono, Completer<void>().future));
    await l.largar().timeout(const Duration(seconds: 2));
  });

  testWidgets('largar a meio de pedir o link não abre nada', (t) async {
    final link = Completer<void>();
    linkDemora = link.future;
    await t.pumpWidget(pagina());
    await esperar(t);
    expect(links, 1);
    await LigacaoDestaque.instancia.largar();
    link.complete();
    await t.pump();
    expect(motores, isEmpty);
  });

  testWidgets('o servidor falha à primeira (404 de um canal a acordar): larga, pede outro link e dá', (t) async {
    await t.pumpWidget(pagina());
    await esperar(t);
    // a mesma falha chega como vários erros: conta uma vez
    motores.single
      ..erro('tcp: ligação recusada')
      ..erro('Failed to open');
    await t.pump();
    await t.pump();
    expect(motores.single.descartado, isTrue, reason: 'uma só ligação de cada vez');
    expect(find.text('sem imagem'), findsOneWidget);
    await esperar(t, VideoDestaque.novasTentativas.first);
    expect(motores, hasLength(2));
    expect(links, 2, reason: 'o link de um portal só serve uma vez');
    motores.last.tempo(const Duration(milliseconds: 40));
    await esperar(t, const Duration(milliseconds: 600));
    expect(opacidade(t), 1);
  });

  testWidgets('o portal falha a dar o link: também tenta outra vez', (t) async {
    falha = Exception('portal em baixo');
    await t.pumpWidget(pagina());
    await esperar(t);
    expect(motores, isEmpty);
    falha = null;
    await esperar(t, VideoDestaque.novasTentativas.first);
    expect(motores, hasLength(1));
  });

  testWidgets('o servidor recusa sempre: fica a imagem, sem erro e sem insistir para sempre', (t) async {
    await t.pumpWidget(pagina());
    await esperar(t);
    for (final d in VideoDestaque.novasTentativas) {
      motores.last.erro('HTTP 403');
      await esperar(t, d);
    }
    final total = 1 + VideoDestaque.novasTentativas.length;
    expect(motores, hasLength(total));
    motores.last.erro('HTTP 403');
    await esperar(t, const Duration(minutes: 1));
    expect(motores, hasLength(total));
    expect(motores.every((m) => m.descartado), isTrue);
    expect(find.text('sem imagem'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('sair do ecrã à espera de tentar outra vez não abre nada', (t) async {
    await t.pumpWidget(pagina());
    await esperar(t);
    motores.single.erro('Failed to open');
    await t.pump();
    await t.pumpWidget(pagina(visivel: false));
    await esperar(t, const Duration(minutes: 1));
    expect(motores, hasLength(1));
  });

  testWidgets('um erro que não pára o canal (um pacote estragado) não tira o vídeo', (t) async {
    await aDar(t);
    motores.single.erro('Error decoding video');
    await t.pump();
    expect(motores.single.descartado, isFalse);
    expect(opacidade(t), 1);
  });

  testWidgets('sem link, com dados móveis ou num aparelho fraco: só a imagem', (t) async {
    falha = Exception('portal em baixo');
    await t.pumpWidget(pagina(chave: 'a'));
    await esperar(t);
    falha = null;
    limitada = true;
    await t.pumpWidget(pagina(chave: 'b'));
    await esperar(t);
    limitada = false;
    fraco = true;
    await t.pumpWidget(pagina(chave: 'c'));
    await esperar(t);
    expect(motores, isEmpty);
    expect(links, 1, reason: 'nos outros dois nem o link se pede');
  });

  testWidgets('desligado nas Definições ou sem animações: só a imagem', (t) async {
    Preferencias.atual.videoNoDestaque = false;
    await t.pumpWidget(pagina());
    await esperar(t);
    expect(links, 0);
    Preferencias.atual.videoNoDestaque = true;
    await esperar(t);
    expect(motores, hasLength(1), reason: 'ligar vale logo');
    await t.pumpWidget(pagina(chave: 'b', semAnimacoes: true));
    await esperar(t);
    expect(motores, hasLength(1));
  });

  testWidgets('sem imagem no prazo desiste', (t) async {
    await t.pumpWidget(pagina());
    await esperar(t);
    await esperar(t, VideoDestaque.prazoImagem);
    expect(motores.single.descartado, isTrue);
  });

  testWidgets('ao fim de 3 minutos pára e fica a imagem', (t) async {
    await aDar(t);
    await t.pump(const Duration(minutes: 2));
    expect(motores.single.descartado, isFalse);
    await t.pump(const Duration(minutes: 1));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(motores.single.descartado, isTrue);
  });

  test('as imagens guardadas: as mais novas ficam e o nome não diz o canal', () async {
    final pasta = Directory.systemTemp.createTempSync('imgs');
    addTearDown(() => pasta.deleteSync(recursive: true));
    final i = ImagensDestaque(pasta, maximo: 2);
    const link = 'l|http://x.com/live/nome/segredo/1.ts';
    await i.guardar(link, Uint8List.fromList([1]));
    expect(i.ficheiro(link).path, isNot(contains('segredo')));
    expect(await i.ler(link), [1]);
    i.ficheiro(link).setLastModifiedSync(DateTime(2020));
    await i.guardar('b', Uint8List.fromList([2]));
    await i.guardar('c', Uint8List.fromList([3]));
    expect(await i.ler(link), isNull);
    expect(await i.ler('b'), [2]);
    expect(pasta.listSync(), hasLength(2));
  });

  test('uma imagem preta não se guarda', () {
    expect(imagemPreta(ByteData(4000)), isTrue);
    final b = ByteData(4000);
    for (var i = 0; i < 4000; i++) {
      b.setUint8(i, 90);
    }
    expect(imagemPreta(b), isFalse);
  });
}
