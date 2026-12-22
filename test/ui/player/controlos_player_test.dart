import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/ui/design/ecra.dart';
import 'package:player_iptv/ui/player/controlo_volume.dart';
import 'package:player_iptv/ui/player/controlos_player.dart';
import 'package:player_iptv/ui/player/maquina_controlos.dart';
import 'package:player_iptv/ui/player/numero_canal.dart';
import 'package:player_iptv/ui/design/componentes.dart';
import 'package:player_iptv/ui/player/barra_progresso.dart';
import 'package:player_iptv/ui/player/painel_definicoes.dart';
import 'package:player_iptv/ui/player/progresso.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';

class _Ensaio {
  final acoes = <AcaoPlayer>[];
  final numeros = <int>[];
  bool podeAlternar = false;
  final velocidades = <double>[];
  Duration atraso = Duration.zero;
  bool aTocar = true;
  double velocidade = 1;
  bool erro = false;
  bool ecraInteiro = false;
  bool alto = false;
  String canal = 'RTP 1';
  var silencio = false;
  double volume = 80;
  StateSetter? reconstruir;
  var leiturasInfo = 0;

  /// A barra de progresso (com `comProgresso`): a janela que o "player" devolve.
  JanelaProgresso? janela;

  /// Se não for null, a leitura da janela fica à espera dele (uma leitura a caminho).
  Completer<JanelaProgresso?>? leituraPresa;

  /// Se não for null, o seek fica à espera dele.
  Completer<void>? procuraPresa;
  var leiturasProgresso = 0;
  final procuras = <double>[];
  Map<String, String> infoStream = const {
    'width': '1280',
    'height': '720',
    'container-fps': '50.000000',
    'video-bitrate': '3100000',
  };
}

final _chave = GlobalKey<ControlosPlayerState>();

Future<_Ensaio> _montar(WidgetTester t,
    {bool ecraInteiro = false,
    bool semAnimacoes = false,
    bool tv = false,
    bool botaoNoVideo = true,
    bool comProgresso = false,
    bool comVolume = false,
    JanelaProgresso? janela}) async {
  EcraTv.nativo = tv;
  addTearDown(() => EcraTv.nativo = false);
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
  t.view.physicalSize = const Size(1920, 1080);
  t.view.devicePixelRatio = tv ? 2 : 1;
  addTearDown(t.view.reset);
  final e = _Ensaio()
    ..ecraInteiro = ecraInteiro
    ..janela = janela;
  await t.pumpWidget(
    MaterialApp(
      theme: temaApp(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: semAnimacoes),
        child: TemaConformeRealce(child: w!),
      ),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: StatefulBuilder(
          builder: (_, setState) {
            e.reconstruir = setState;
            return ControlosPlayer(
              key: _chave,
              estado: EstadoControlos(
                canal: e.canal,
                subtitulo: 'Generalistas · 3/120 · Lista A',
                aTocar: e.aTocar,
                velocidade: e.velocidade,
                erro: e.erro,
                podeAlternar: e.podeAlternar,
              ),
              aoNumero: e.numeros.add,
              volume: comVolume
                  ? (
                      valor: e.volume,
                      silencio: e.silencio,
                      aoMudar: (v) => setState(() => e.volume = v),
                      aoSilencio: (v) => setState(() => e.silencio = v),
                    )
                  : null,
              atraso: () => e.atraso,
              lerInfoStream: () async {
                e.leiturasInfo++;
                return e.infoStream;
              },
              lerProgresso: comProgresso
                  ? () async {
                      e.leiturasProgresso++;
                      final presa = e.leituraPresa;
                      return presa != null ? presa.future : e.janela;
                    }
                  : null,
              // o "mpv": vai para o alvo (a leitura seguinte já o mostra)
              aoProcurar: (j, alvo) async {
                e.procuras.add(alvo);
                e.janela = JanelaProgresso(
                    inicio: j.inicio, fim: j.fim, posicao: alvo, direto: j.direto, bufferAte: j.bufferAte);
                await e.procuraPresa?.future;
              },
              aoAgir: (a) => setState(() => e.acoes.add(a)),
              aoMudarVelocidade: (v) => setState(() {
                e.velocidades.add(v);
                e.velocidade = v;
              }),
              comEcraInteiro: e.ecraInteiro,
              aoAlto: e.alto ? (topo: 0, altura: 500, baixo: const SizedBox.expand()) : null,
              definicoes: () => [
                DefinicaoInterruptor('Silêncio', valor: e.silencio, aoMudar: (v) => setState(() => e.silencio = v)),
                DefinicaoEscolha('Formato de imagem', opcoes: const ['Ajustar', 'Zoom'], atual: 0, aoMudar: (_) {}),
              ],
              // (o vídeo; com botaoNoVideo, um botão no meio como o do cartão de erro)
              child: botaoNoVideo
                  ? Center(
                      child: TextButton(
                        onPressed: () => e.acoes.add(AcaoPlayer.tentarDeNovo),
                        child: const Text('Tentar de novo'),
                      ),
                    )
                  : const SizedBox.expand(),
            );
          },
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return e;
}

/// O "voltar" do sistema (Android: a tecla BACK, o gesto).
Future<void> _voltarSistema(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

Future<void> _tecla(WidgetTester t, LogicalKeyboardKey k) async {
  // o simulador não tem tecla física para o goBack: usa-se a do Esc
  await t.sendKeyEvent(k, physicalKey: k == LogicalKeyboardKey.goBack ? PhysicalKeyboardKey.escape : null);
  await t.pumpAndSettle();
}

/// O texto/tooltip do controlo com o foco.
String? _focado() {
  final foco = FocusManager.instance.primaryFocus;
  if (foco?.debugLabel == 'progresso') return 'Progresso';
  final ctx = foco?.context;
  if (ctx == null) return null;
  final linha = ctx.findAncestorWidgetOfExactType<LinhaDefinicao>();
  if (linha != null) return linha.item.titulo;
  final t = ctx.findAncestorWidgetOfExactType<Tooltip>();
  return t?.message;
}

/// O foco está na barra do volume (não no botão do silêncio).
bool _noVolume() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  return ctx?.findAncestorWidgetOfExactType<ControloVolume>() != null && _focado() == null;
}

bool _barraVisivel(WidgetTester t) => find.byTooltip('Definições').hitTestable().evaluate().isNotEmpty;

void main() {
  group('volume', () {
    testWidgets('na barra: o silêncio alterna e a barra arrasta-se', (t) async {
      final e = await _montar(t, comVolume: true);
      await _tecla(t, LogicalKeyboardKey.select);
      expect(find.text('80 %'), findsOneWidget);
      await t.tap(find.byTooltip('Silêncio'));
      await t.pumpAndSettle();
      expect(e.silencio, isTrue);
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      expect(find.text('0 %'), findsOneWidget);
      await t.tap(find.byTooltip('Ligar o som'));
      await t.pumpAndSettle();
      expect(e.silencio, isFalse);
      // um toque no início da barra baixa o volume
      final barra = t.getRect(find.byKey(const ValueKey('volumeBarra')));
      await t.tapAt(Offset(barra.left + 16, barra.center.dy));
      await t.pumpAndSettle();
      expect(e.volume, lessThan(30));
    });

    testWidgets('com o comando: OK entra na edição; sem ela as setas andam pela barra', (t) async {
      final e = await _montar(t, comVolume: true, tv: true);
      await _tecla(t, LogicalKeyboardKey.select);
      for (var i = 0; i < 10 && !_noVolume(); i++) {
        await _tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(_noVolume(), isTrue);
      // sem OK, → passa ao controlo seguinte e o volume fica
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      expect(_noVolume(), isFalse);
      expect(e.volume, 80);
      await _tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(_noVolume(), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.select);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      // o OK vê-se: a barra dá um pulo e aparecem as setas
      final pulo = t.widget<ScaleTransition>(find.byKey(const ValueKey('volumePulo')));
      expect(pulo.scale.value, greaterThan(1));
      await t.pumpAndSettle();
      expect(pulo.scale.value, 1);
      expect(find.byKey(const ValueKey('volumeAEditar')), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      expect(e.volume, 90);
      for (var i = 0; i < 25; i++) {
        await _tecla(t, LogicalKeyboardKey.arrowLeft);
      }
      expect(e.volume, 0);
      expect(_noVolume(), isTrue, reason: 'a editar, as setas não saem');
      // Voltar sai da edição (a barra fica)
      await _tecla(t, LogicalKeyboardKey.escape);
      expect(find.byKey(const ValueKey('volumeAEditar')), findsNothing);
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.chevron_left_rounded), findsNothing);
      expect(_barraVisivel(t), isTrue);
      expect(e.acoes, isEmpty);
    });

    testWidgets('no telemóvel ao alto, o volume fica por baixo dos botões', (t) async {
      await _montar(t, comVolume: true);
      t.view.physicalSize = const Size(400, 860);
      await t.pumpAndSettle();
      await t.tapAt(const Offset(200, 300));
      await t.pumpAndSettle();
      final volume = t.getRect(find.byType(ControloVolume));
      final play = t.getRect(find.byTooltip('Pausa'));
      expect(volume.top, greaterThan(play.bottom - 1));
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('escondidos: cima/baixo mudam de canal, esquerda/direita recuam/avançam; a barra não aparece', (t) async {
    final e = await _montar(t);
    expect(_barraVisivel(t), isFalse);
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    await _tecla(t, LogicalKeyboardKey.arrowLeft);
    await _tecla(t, LogicalKeyboardKey.arrowRight);
    expect(e.acoes, [AcaoPlayer.canalSeguinte, AcaoPlayer.canalAnterior, AcaoPlayer.recuar, AcaoPlayer.avancar]);
    expect(_barraVisivel(t), isFalse);
  });

  testWidgets('OK mostra a barra com o foco no play/pausa; as setas andam na barra (sem mudar de canal)', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    expect(_barraVisivel(t), isTrue);
    expect(_focado(), 'Pausa');
    await _tecla(t, LogicalKeyboardKey.arrowRight);
    expect(_focado(), 'Avançar 10 s');
    await _tecla(t, LogicalKeyboardKey.arrowLeft);
    await _tecla(t, LogicalKeyboardKey.arrowLeft);
    expect(_focado(), 'Recuar 10 s');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Recuar 10 s');
    expect(e.acoes, isEmpty);
    // OK no botão focado carrega nele
    await _tecla(t, LogicalKeyboardKey.select);
    expect(e.acoes.last, AcaoPlayer.recuar);
  });

  testWidgets('os botões da barra fazem o que dizem', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    for (final (dica, acao) in [
      ('Pausa', AcaoPlayer.playPausa),
      ('Canal anterior', AcaoPlayer.canalAnterior),
      ('Canal seguinte', AcaoPlayer.canalSeguinte),
      ('Recuar 10 s', AcaoPlayer.recuar),
      ('Avançar 10 s', AcaoPlayer.avancar),
    ]) {
      await t.tap(find.byTooltip(dica));
      await t.pumpAndSettle();
      expect(e.acoes.last, acao, reason: dica);
    }
  });

  testWidgets('teclas multimédia funcionam com a barra visível', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await _tecla(t, LogicalKeyboardKey.mediaPlayPause);
    await _tecla(t, LogicalKeyboardKey.channelDown);
    await _tecla(t, LogicalKeyboardKey.mediaRewind);
    expect(e.acoes, [AcaoPlayer.playPausa, AcaoPlayer.canalAnterior, AcaoPlayer.recuar]);
  });

  testWidgets('esconde-se após 5 s sem atividade; uma tecla adia', (t) async {
    await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.pump(const Duration(seconds: 4));
    await _tecla(t, LogicalKeyboardKey.arrowRight);
    await t.pump(const Duration(seconds: 4));
    expect(_barraVisivel(t), isTrue);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
    // depois de esconder, as setas voltam a mudar de canal
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<Tooltip>(), isNull);
  });

  testWidgets('com um diálogo por cima («Outras fontes»), a barra não se esconde nem tira o foco ao diálogo',
      (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    unawaited(showDialog<void>(
      context: _chave.currentContext!,
      builder: (_) => SimpleDialog(children: [
        ListTile(autofocus: true, title: const Text('Fonte A'), onTap: () {}),
        ListTile(title: const Text('Fonte B'), onTap: () {}),
      ]),
    ));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 8)); // mais do que os 5 s da barra
    await t.pumpAndSettle();
    final foco = FocusManager.instance.primaryFocus?.context;
    expect(foco?.findAncestorWidgetOfExactType<SimpleDialog>(), isNotNull, reason: 'o foco continua no diálogo');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    expect(e.acoes, isNot(contains(AcaoPlayer.canalSeguinte)));
    expect(e.acoes, isNot(contains(AcaoPlayer.canalAnterior)));
    // fechado o diálogo, a barra volta a esconder-se sozinha
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
  });

  testWidgets('o rato a mexer mostra a barra', (t) async {
    await _montar(t);
    final rato = await t.createGesture(kind: PointerDeviceKind.mouse);
    await rato.addPointer(location: const Offset(500, 500));
    addTearDown(rato.removePointer);
    await rato.moveTo(const Offset(600, 520));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isTrue);
  });

  testWidgets('um toque mostra a barra; outro toque no vídeo esconde-a', (t) async {
    await _montar(t);
    await t.tapAt(const Offset(960, 300));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isTrue);
    await t.tapAt(const Offset(960, 300));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
  });

  testWidgets('um toque fora do cartão dos comandos esconde-os, mesmo encostado a ele; no cartão não', (t) async {
    await _montar(t);
    final cartao = find.ancestor(of: find.byTooltip('Canal seguinte'), matching: find.byType(SuperficieVidro)).first;
    Future<void> tocar(Offset p) async {
      await t.tapAt(p);
      await t.pumpAndSettle();
    }

    await tocar(const Offset(960, 300));
    final r = t.getRect(cartao);
    await tocar(r.topLeft + const Offset(30, 6));
    expect(_barraVisivel(t), isTrue, reason: 'o cartão é dos comandos');
    for (final fora in [Offset(r.center.dx, r.top - 20), Offset(r.left - 10, r.center.dy), const Offset(960, 40)]) {
      if (!_barraVisivel(t)) await tocar(const Offset(960, 300));
      await tocar(fora);
      expect(_barraVisivel(t), isFalse, reason: '$fora');
    }
  });

  testWidgets('ao alto, um toque no vídeo esconde os comandos', (t) async {
    final e = await _montar(t);
    e.alto = true;
    e.reconstruir!(() {});
    await t.pumpAndSettle();
    await t.tapAt(const Offset(300, 200));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isTrue);
    await t.tapAt(const Offset(300, 200));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
  });

  testWidgets('o cursor do rato some uns segundos depois dos comandos e volta ao mexer', (t) async {
    final e = await _montar(t, botaoNoVideo: false);
    final rato = await t.createGesture(kind: PointerDeviceKind.mouse, pointer: 1);
    await rato.addPointer(location: const Offset(500, 500));
    addTearDown(rato.removePointer);
    MouseCursor? cursor() => RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    await rato.moveTo(const Offset(600, 420));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
    expect(cursor(), isNot(SystemMouseCursors.none), reason: 'só uns segundos depois');
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(cursor(), SystemMouseCursors.none);
    expect(_barraVisivel(t), isFalse, reason: 'esconder o cursor não conta como mexer');
    await rato.moveTo(const Offset(620, 430));
    await t.pumpAndSettle();
    expect(cursor(), isNot(SystemMouseCursors.none));
    expect(_barraVisivel(t), isTrue);
    // com o cartão de erro há botões para carregar: o cursor fica
    e.erro = true;
    e.reconstruir!(() {});
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    expect(cursor(), isNot(SystemMouseCursors.none));
  });

  testWidgets('Voltar (Esc) por camadas: painel → barra (foco em Definições) → escondida → sair', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Definições'));
    await t.pumpAndSettle();
    expect(find.text('Silêncio'), findsOneWidget);
    expect(_focado(), 'Silêncio');
    // as setas são do painel: não mudam de canal, nem saem para a barra
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Formato de imagem');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Formato de imagem');
    await _tecla(t, LogicalKeyboardKey.escape);
    expect(find.text('Silêncio'), findsNothing);
    expect(_barraVisivel(t), isTrue);
    expect(_focado(), 'Definições');
    await _tecla(t, LogicalKeyboardKey.escape);
    expect(_barraVisivel(t), isFalse);
    expect(e.acoes, isEmpty);
    await _tecla(t, LogicalKeyboardKey.escape);
    expect(e.acoes.last, AcaoPlayer.sair);
  });

  testWidgets('Android: o Voltar do comando conta uma vez só (a tecla segue para o Voltar do sistema)', (t) async {
    // no Android a tecla BACK chega como tecla E como "voltar" do sistema: tratar as duas
    // fechava o painel e a barra de uma vez (e depois saía do player e da lista)
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Definições'));
    await t.pumpAndSettle();
    await _tecla(t, LogicalKeyboardKey.goBack);
    expect(find.text('Silêncio'), findsOneWidget, reason: 'a tecla sozinha não faz nada');
    await _voltarSistema(t);
    expect(find.text('Silêncio'), findsNothing);
    expect(_barraVisivel(t), isTrue);
    expect(_focado(), 'Definições');
    await _voltarSistema(t);
    expect(_barraVisivel(t), isFalse);
    // escondida: o Voltar do sistema já fecha a página do player
    expect(t.widget<PopScope<Object?>>(find.byWidgetPredicate((w) => w is PopScope)).canPop, isTrue);
    expect(e.acoes, isEmpty);
  });

  testWidgets('o painel não se esconde sozinho e muda as definições', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Definições'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 30));
    await _tecla(t, LogicalKeyboardKey.select);
    expect(e.silencio, isTrue);
    expect(find.text('Silêncio'), findsOneWidget);
  });

  testWidgets('o Voltar do sistema (PopScope) segue as mesmas camadas', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    await nav.maybePop();
    await t.pumpAndSettle();
    expect(_barraVisivel(t), isFalse);
    expect(e.acoes, isEmpty);
  });

  testWidgets('velocidade: OK passa à seguinte (1× → 1,25× … 2× → 0,5×)', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Velocidade'));
    await t.pumpAndSettle();
    expect(e.velocidades, [1.25]);
    expect(find.text('1,25×'), findsOneWidget);
    e.reconstruir!(() => e.velocidade = 2);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Velocidade'));
    await t.pumpAndSettle();
    expect(e.velocidades.last, 0.5);
  });

  for (final tv in [false, true]) {
    testWidgets('«Voltar ao direto» e «Canal visto antes» aparecem sem mexer nos outros botões (TV: $tv)', (t) async {
      final e = await _montar(t, tv: tv, comVolume: true, comProgresso: true);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      Map<String, Rect> onde() => {
            for (final d in ['Canal anterior', 'Recuar 10 s', 'Pausa', 'Avançar 10 s', 'Canal seguinte', 'Velocidade',
              'Definições']) d: t.getRect(find.byTooltip(d)),
          };
      final antes = onde();
      e.reconstruir!(() => e.podeAlternar = true);
      await t.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Canal visto antes'), findsOneWidget);
      expect(onde(), antes);
      e.atraso = const Duration(minutes: 3);
      e.reconstruir!(() {});
      await t.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Voltar ao direto'), findsOneWidget);
      expect(onde(), antes);
    });
  }

  testWidgets('"Em direto" quando não há atraso; atrás do direto mostra o atraso e "Voltar ao direto"', (t) async {
    final e = await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    expect(find.text('Em direto'), findsOneWidget);
    expect(find.byTooltip('Voltar ao direto'), findsNothing);
    e.atraso = const Duration(seconds: 20);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('−0:20'), findsOneWidget);
    await t.tap(find.byTooltip('Voltar ao direto'));
    await t.pumpAndSettle();
    expect(e.acoes.last, AcaoPlayer.voltarAoDireto);
  });

  testWidgets('o botão Voltar (fechar) está à vista com a barra; ecrã inteiro só quando há', (t) async {
    final e = await _montar(t, ecraInteiro: true);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(e.acoes.last, AcaoPlayer.sair);
    await _tecla(t, LogicalKeyboardKey.select);
    await t.tap(find.byTooltip('Ecrã inteiro (F11)'));
    await t.pumpAndSettle();
    expect(e.acoes.last, AcaoPlayer.ecraInteiro);
  });

  testWidgets('sem ecrã inteiro (Android) não há esse botão', (t) async {
    await _montar(t);
    await _tecla(t, LogicalKeyboardKey.select);
    expect(find.byTooltip('Ecrã inteiro (F11)'), findsNothing);
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('com o cartão de erro, OK tenta de novo', (t) async {
    final e = await _montar(t);
    e.reconstruir!(() => e.erro = true);
    await t.pumpAndSettle();
    await _tecla(t, LogicalKeyboardKey.select);
    expect(e.acoes.last, AcaoPlayer.tentarDeNovo);
  });

  testWidgets('reduzir movimento: a barra aparece sem animação', (t) async {
    await _montar(t, semAnimacoes: true);
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await t.pump();
    final o = t.widget<AnimatedOpacity>(find.byKey(const ValueKey('barra')));
    expect(o.duration, Duration.zero);
    expect(o.opacity, 1);
  });

  testWidgets('a mudar de canal escondido, aparece o nome do canal (sem tirar as setas ao zapping)', (t) async {
    final e = await _montar(t);
    _chave.currentState!.mostrarInfoCanal();
    await t.pumpAndSettle();
    double opacidade() => t.widget<AnimatedOpacity>(find.byKey(const ValueKey('infoCanal'))).opacity;
    expect(opacidade(), 1);
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(e.acoes, [AcaoPlayer.canalAnterior]);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(opacidade(), 0);
  });

  testWidgets('os botões do vídeo (cartão de erro) recebem o toque; não mostra a barra', (t) async {
    final e = await _montar(t);
    await t.tap(find.text('Tentar de novo'));
    await t.pumpAndSettle();
    expect(e.acoes, [AcaoPlayer.tentarDeNovo]);
    expect(_barraVisivel(t), isFalse);
  });

  for (final tv in [false, true]) {
    testWidgets('com o direto atrasado, as setas chegam a "Voltar ao direto" e às Definições (TV: $tv)', (t) async {
      final e = await _montar(t, tv: tv);
      await _tecla(t, LogicalKeyboardKey.select);
      e.reconstruir!(() => e.atraso = const Duration(seconds: 20));
      await t.pumpAndSettle();
      final vistos = <String?>[];
      for (var i = 0; i < 4; i++) {
        await _tecla(t, LogicalKeyboardKey.arrowRight);
        vistos.add(_focado());
      }
      expect(vistos, ['Avançar 10 s', 'Canal seguinte', 'Velocidade', 'Definições']);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(_focado(), 'Voltar ao direto');
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(_focado(), 'Voltar');
      await _tecla(t, LogicalKeyboardKey.arrowDown);
      expect(_focado(), 'Pausa');
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      await _tecla(t, LogicalKeyboardKey.select);
      expect(e.acoes.last, AcaoPlayer.voltarAoDireto);
      expect(_focado(), 'Pausa', reason: 'o botão vai desaparecer: o foco não se perde');
    });
  }

  testWidgets('auditoria D-pad: CIMA da barra chega ao "Voltar" e BAIXO regressa ao play/pausa; no painel '
      'CIMA/BAIXO não saem do painel', (t) async {
    // só o vídeo por baixo (o cartão de erro é de outra frente)
    final e = await _montar(t, tv: true, botaoNoVideo: false);
    await _tecla(t, LogicalKeyboardKey.select);
    expect(_focado(), 'Pausa');
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Voltar', reason: 'CIMA no play/pausa vai ao "Voltar" de cima');
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Voltar', reason: 'acima não há nada');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Pausa', reason: 'BAIXO no "Voltar" regressa ao play/pausa');
    // de outro botão da barra, CIMA vai ao "Voltar" e BAIXO regressa ao play/pausa
    await _tecla(t, LogicalKeyboardKey.arrowLeft);
    await _tecla(t, LogicalKeyboardKey.arrowLeft);
    expect(_focado(), 'Canal anterior');
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Voltar');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Pausa');
    for (var i = 0; i < 10 && _focado() != 'Definições'; i++) {
      await _tecla(t, LogicalKeyboardKey.arrowRight);
    }
    expect(_focado(), 'Definições');
    await _tecla(t, LogicalKeyboardKey.select);
    expect(_focado(), 'Silêncio');
    await _tecla(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Silêncio', reason: 'CIMA no 1.º item fica no painel');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Formato de imagem');
    await _tecla(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Formato de imagem', reason: 'BAIXO no último item fica no painel');
    expect(e.acoes, isEmpty, reason: 'nenhuma seta mudou de canal');
  });

  testWidgets('a barra mostra resolução, imagens/s e débito; escondida não lê o player', (t) async {
    final e = await _montar(t);
    await t.pump(const Duration(seconds: 3));
    expect(e.leiturasInfo, 0, reason: 'escondida não lê');
    await _tecla(t, LogicalKeyboardKey.select);
    expect(find.text('1280×720 · 50 fps · 3,1 Mb/s'), findsOneWidget);
    e.infoStream = const {
      'width': '',
      'height': '',
      'container-fps': '',
      'estimated-vf-fps': '29.97',
      'video-bitrate': '',
    };
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('— · 29,97 fps · —'), findsOneWidget);
    await _tecla(t, LogicalKeyboardKey.escape);
    final n = e.leiturasInfo;
    await t.pump(const Duration(seconds: 5));
    expect(e.leiturasInfo, n, reason: 'deixa de ler quando a barra se esconde');
  });

  test('texto da informação do stream (vírgula decimal, "—" sem valor)', () {
    expect(
      textoInfoStream(const {'width': '1920', 'height': '1080', 'container-fps': '25', 'video-bitrate': '8000000'}),
      '1920×1080 · 25 fps · 8 Mb/s',
    );
    expect(
      textoInfoStream(const {'width': '720', 'height': '576', 'container-fps': '23.976', 'video-bitrate': '860000'}),
      '720×576 · 23,98 fps · 0,9 Mb/s',
    );
    expect(textoInfoStream(const {}), '— · — · —');
  });

  group('número do canal', () {
    testWidgets('algarismos mostram o número no ecrã e saltam depois de uma pausa curta', (t) async {
      final e = await _montar(t);
      await _tecla(t, LogicalKeyboardKey.digit1);
      await _tecla(t, LogicalKeyboardKey.numpad2);
      expect(find.byKey(const Key('numero-canal')), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(_barraVisivel(t), isFalse);
      expect(e.numeros, isEmpty);
      await t.pump(tempoNumero);
      await t.pumpAndSettle();
      expect(e.numeros, [12]);
      expect(find.text('12'), findsNothing);
      expect(e.acoes, isEmpty, reason: 'não mudou de canal pelas setas nem saiu');
    });

    testWidgets('OK salta já (sem mostrar a barra); Voltar cancela sem sair', (t) async {
      final e = await _montar(t);
      await _tecla(t, LogicalKeyboardKey.digit7);
      await _tecla(t, LogicalKeyboardKey.select);
      expect(e.numeros, [7]);
      expect(_barraVisivel(t), isFalse);

      await _tecla(t, LogicalKeyboardKey.digit3);
      await _tecla(t, LogicalKeyboardKey.escape);
      expect(find.text('3'), findsNothing);
      await t.pump(tempoNumero);
      expect(e.numeros, [7]);
      expect(e.acoes, isNot(contains(AcaoPlayer.sair)));
    });

    testWidgets('com a barra aberta os algarismos também saltam e a barra fica', (t) async {
      final e = await _montar(t);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.digit5);
      expect(find.text('5'), findsOneWidget);
      expect(_focado(), 'Pausa', reason: 'o foco fica onde estava');
      await t.pump(tempoNumero);
      await t.pumpAndSettle();
      expect(e.numeros, [5]);
    });
  });

  group('alternar entre os dois últimos canais', () {
    testWidgets('a tecla "último canal" do comando alterna', (t) async {
      final e = await _montar(t);
      await _tecla(t, LogicalKeyboardKey.mediaLast);
      expect(e.acoes, [AcaoPlayer.alternarCanal]);
    });

    testWidgets('na barra há um botão (só com um canal anterior), ao alcance das setas', (t) async {
      final e = await _montar(t);
      await _tecla(t, LogicalKeyboardKey.select);
      IconButton alternar() => t.widget(find.widgetWithIcon(IconButton, Icons.swap_horiz_rounded));
      expect(alternar().onPressed, isNull, reason: 'apagado: ainda não há canal anterior');
      e.reconstruir!(() => e.podeAlternar = true);
      await t.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await _tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(_focado(), 'Canal visto antes');
      await _tecla(t, LogicalKeyboardKey.select);
      expect(e.acoes.last, AcaoPlayer.alternarCanal);
    });
  });

  group('barra de progresso', () {
    // um filme de 10 min a 1:40
    const filme = JanelaProgresso(inicio: 0, fim: 600, posicao: 100, direto: false, bufferAte: 130);
    // um direto: 40 s para trás no cache, recebido até 103
    const direto = JanelaProgresso(inicio: 60, fim: 103, posicao: 100, direto: true, bufferAte: 103);

    testWidgets('mostra o decorrido e o total em hh:mm:ss; sem janela, traços no mesmo espaço', (t) async {
      final e = await _montar(t, comProgresso: true);
      await _tecla(t, LogicalKeyboardKey.select);
      expect(find.text('--:--:--'), findsNWidgets(2));
      final barra = find.byType(BarraProgresso);
      final antes = t.getRect(barra);
      final painel = t.getRect(find.byType(SuperficieVidro).last);
      e.janela = direto;
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle();
      expect(find.text('00:00:40'), findsOneWidget, reason: 'a posição desde o mais antigo no cache');
      expect(find.text('00:00:43'), findsOneWidget, reason: 'o comprimento da janela');
      expect(t.getRect(barra), antes, reason: 'sem saltos no layout');
      expect(t.getRect(find.byType(SuperficieVidro).last), painel);
    });

    testWidgets('lê poucas vezes por segundo, só com a barra à vista', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await t.pump(const Duration(seconds: 3));
      expect(e.leiturasProgresso, 0, reason: 'escondida não lê');
      await _tecla(t, LogicalKeyboardKey.select);
      final n = e.leiturasProgresso;
      await t.pump(const Duration(seconds: 2));
      expect(e.leiturasProgresso - n, inInclusiveRange(3, 5));
      await _tecla(t, LogicalKeyboardKey.escape);
      final m = e.leiturasProgresso;
      await t.pump(const Duration(seconds: 3));
      expect(e.leiturasProgresso, m);
    });

    for (final tv in [false, true]) {
      testWidgets('D-pad: CIMA do play/pausa chega à barra; esquerda/direita andam 10 s; OK é play/pausa '
          '(TV: $tv)', (t) async {
        final e = await _montar(t, tv: tv, comProgresso: true, janela: filme, botaoNoVideo: false);
        await _tecla(t, LogicalKeyboardKey.select);
        expect(_focado(), 'Pausa');
        await _tecla(t, LogicalKeyboardKey.arrowUp);
        expect(_focado(), 'Progresso');
        await _tecla(t, LogicalKeyboardKey.arrowRight);
        expect(e.procuras, [110]);
        expect(find.text('00:01:50'), findsOneWidget);
        await _tecla(t, LogicalKeyboardKey.arrowLeft);
        await _tecla(t, LogicalKeyboardKey.arrowLeft);
        expect(e.procuras, [110, 100, 90]);
        expect(_focado(), 'Progresso', reason: 'esquerda/direita não saem da barra');
        await _tecla(t, LogicalKeyboardKey.select);
        expect(e.acoes, [AcaoPlayer.playPausa]);
        expect(_focado(), 'Progresso');
      });
    }

    testWidgets('D-pad: CIMA/BAIXO nunca ficam presos na barra (CIMA vai ao "Voltar", BAIXO ao play/pausa)',
        (t) async {
      final e = await _montar(t, tv: true, comProgresso: true, janela: direto, botaoNoVideo: false);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(_focado(), 'Progresso');
      await _tecla(t, LogicalKeyboardKey.arrowDown);
      expect(_focado(), 'Pausa');
      // de outro botão também se chega à barra
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      expect(_focado(), 'Canal seguinte');
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(_focado(), 'Progresso');
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(_focado(), 'Voltar');
      await _tecla(t, LogicalKeyboardKey.arrowDown);
      expect(_focado(), 'Pausa', reason: 'BAIXO no "Voltar" regressa ao play/pausa');
      expect(e.acoes, isEmpty, reason: 'nenhuma seta mudou de canal');
      expect(e.procuras, isEmpty);
    });

    testWidgets('direita presa repete (a cada 250 ms) e não passa do fim da janela', (t) async {
      final e = await _montar(t, comProgresso: true, botaoNoVideo: false,
          janela: const JanelaProgresso(inicio: 60, fim: 103, posicao: 62, direto: true));
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      await t.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      for (var i = 0; i < 10; i++) {
        await t.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(e.procuras, [72, 82, 92, 102, 103]);
      expect(_focado(), 'Progresso');
      expect(e.acoes, isEmpty);
    });

    testWidgets('esquerda recua até ao mais antigo no cache, nunca para lá', (t) async {
      final e = await _montar(t, comProgresso: true, janela: direto, botaoNoVideo: false);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      for (var i = 0; i < 6; i++) {
        await _tecla(t, LogicalKeyboardKey.arrowLeft);
      }
      expect(e.procuras, [90, 80, 70, 63], reason: '3 s para dentro do cache; depois não há seek a fazer');
      expect(find.text('00:00:03'), findsOneWidget);
    });

    testWidgets('arrastar o botão (rato/toque) vai para esse ponto quando se larga', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.select);
      final pista = find.byKey(const ValueKey('pista'));
      final r = t.getRect(pista);
      final g = await t.startGesture(r.centerLeft + const Offset(20, 0), kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(40, 0));
      await t.pump();
      await g.moveTo(r.center);
      await t.pump();
      expect(e.procuras, isEmpty, reason: 'só ao largar');
      await g.up();
      await t.pumpAndSettle();
      expect(e.procuras, hasLength(1));
      expect(e.procuras.single, closeTo(300, 3));
      expect(e.acoes, isEmpty);
    });

    testWidgets('um toque na pista vai para esse ponto', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.select);
      final r = t.getRect(find.byKey(const ValueKey('pista')));
      await t.tapAt(r.center);
      await t.pumpAndSettle();
      expect(e.procuras.single, closeTo(300, 3));
      expect(_barraVisivel(t), isTrue, reason: 'o toque na pista não esconde a barra');
    });

    testWidgets('ao mudar de canal a janela do canal anterior sai logo (traços até à leitura nova)', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.select);
      expect(find.text('00:01:40'), findsOneWidget);
      e.janela = null;
      e.reconstruir!(() => e.canal = 'RTP 2');
      await t.pump();
      expect(find.text('00:01:40'), findsNothing);
      expect(find.text('--:--:--'), findsNWidgets(2));
    });

    testWidgets('zapping com uma leitura do canal anterior a caminho: a janela velha nunca aparece nem dá '
        'seeks', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme, botaoNoVideo: false);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      expect(find.text('00:01:40'), findsOneWidget);
      final presa = e.leituraPresa = Completer();
      final n = e.leiturasProgresso;
      await t.pump(const Duration(milliseconds: 500)); // a leitura do tique fica a caminho
      expect(e.leiturasProgresso, n + 1, reason: 'há uma leitura a caminho'); 
      e.reconstruir!(() => e.canal = 'RTP 2');
      await t.pump();
      presa.complete(filme); // a do canal anterior chega depois do zapping
      e.leituraPresa = null;
      e.janela = null; // o canal novo ainda não diz nada
      await t.pump();
      await t.pump(); // (a leitura acaba entre frames: mais um para se ver o que ela fez)
      expect(find.text('00:01:40'), findsNothing, reason: 'a janela do canal anterior não volta');
      expect(find.text('--:--:--'), findsNWidgets(2));
      await _tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(e.procuras, isEmpty, reason: 'nenhum seek feito com a janela do canal anterior');
      expect(e.acoes, [AcaoPlayer.recuar], reason: 'sem janela: o salto de sempre');
    });

    testWidgets('zapping com um seek a caminho: o alvo do canal anterior não fica na barra nem é reenviado',
        (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme, botaoNoVideo: false);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      final presa = e.procuraPresa = Completer();
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      expect(e.procuras, [110]);
      expect(find.text('00:02:00'), findsOneWidget, reason: 'o botão já mostra o alvo seguinte');
      e.janela = const JanelaProgresso(inicio: 0, fim: 1200, posicao: 5, direto: false);
      e.reconstruir!(() => e.canal = 'RTP 2');
      await t.pump();
      e.procuraPresa = null;
      presa.complete();
      await t.pumpAndSettle();
      expect(e.procuras, [110], reason: 'o alvo do canal anterior não vai para o canal novo');
      expect(find.text('00:02:00'), findsNothing);
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle();
      expect(find.text('00:00:05'), findsOneWidget);
    });

    testWidgets('um gesto cancelado na pista não faz seek', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.select);
      final r = t.getRect(find.byKey(const ValueKey('pista')));
      final g = await t.startGesture(r.center, kind: PointerDeviceKind.touch);
      await t.pump(const Duration(milliseconds: 150));
      await g.cancel();
      await t.pumpAndSettle();
      expect(e.procuras, isEmpty);
      expect(find.text('00:01:40'), findsOneWidget, reason: 'o botão volta à posição');
    });

    testWidgets('leitor de ecrã: aumentar/diminuir mantêm a barra aberta (mesmo sem seek, no início)', (t) async {
      final semantica = t.ensureSemantics();
      final e = await _montar(t,
          comProgresso: true, janela: const JanelaProgresso(inicio: 0, fim: 600, posicao: 0, direto: false));
      await _tecla(t, LogicalKeyboardKey.select);
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(seconds: 4));
        t.semantics.performAction(find.semantics.byLabel('Posição'), SemanticsAction.decrease);
        await t.pump();
      }
      expect(_barraVisivel(t), isTrue, reason: '12 s com ações do leitor de ecrã: não se esconde');
      expect(e.procuras, isEmpty, reason: 'no início não há seek: só a atividade conta');
      semantica.dispose();
    });

    testWidgets('leitor de ecrã: é um deslizador com a posição, e aumentar/diminuir andam 10 s', (t) async {
      final semantica = t.ensureSemantics();
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.select);
      final barra = find.descendant(of: find.byType(BarraProgresso), matching: find.byType(Semantics)).first;
      expect(t.getSemantics(barra), matchesSemantics(
        isSlider: true,
        label: 'Posição',
        value: '00:01:40 de 00:10:00',
        hint: 'Esquerda e direita: 10 s para trás ou para a frente',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ));
      t.semantics.performAction(find.semantics.byLabel('Posição'), SemanticsAction.increase);
      await t.pumpAndSettle();
      expect(e.procuras, [110]);
      semantica.dispose();
    });

    testWidgets('sem janela (a abrir): esquerda/direita fazem os saltos de sempre', (t) async {
      final e = await _montar(t, comProgresso: true, botaoNoVideo: false);
      await _tecla(t, LogicalKeyboardKey.select);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      await _tecla(t, LogicalKeyboardKey.arrowLeft);
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      expect(e.acoes, [AcaoPlayer.recuar, AcaoPlayer.avancar]);
      expect(e.procuras, isEmpty);
    });

    testWidgets('a barra escondida não tem o foco: as setas continuam a mudar de canal', (t) async {
      final e = await _montar(t, comProgresso: true, janela: filme);
      await _tecla(t, LogicalKeyboardKey.arrowUp);
      await _tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(e.acoes, [AcaoPlayer.canalSeguinte, AcaoPlayer.recuar]);
      expect(e.procuras, isEmpty);
    });

    testWidgets('reduzir movimento: o realce do foco na barra aparece sem animação', (t) async {
      await _montar(t, comProgresso: true, janela: filme, semAnimacoes: true);
      await _tecla(t, LogicalKeyboardKey.select);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.pump();
      expect(_focado(), 'Progresso');
      // todas as animações da barra (o realce e a mira do foco) sem duração
      final animados = t.widgetList<TweenAnimationBuilder<double>>(
          find.descendant(of: find.byType(BarraProgresso), matching: find.byType(TweenAnimationBuilder<double>)));
      expect(animados, isNotEmpty);
      for (final a in animados) {
        expect(a.duration, Duration.zero);
      }
    });
  });

  group('o topo: número grande, nome e "<lista> › <grupo> · em direto"', () {
    test('o subtítulo', () {
      expect(subtituloCanal(lista: 'Casa', grupo: 'Desporto'), 'Casa › Desporto · em direto');
      expect(subtituloCanal(lista: 'Casa', grupo: ' '), 'Casa · em direto', reason: 'sem grupo');
    });

    testWidgets('com a barra à vista e ao fazer zapping', (t) async {
      FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
      t.view.physicalSize = const Size(1920, 1080);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final chave = GlobalKey<ControlosPlayerState>();
      await t.pumpWidget(MaterialApp(
        theme: temaApp(),
        home: Scaffold(
          body: ControlosPlayer(
            key: chave,
            estado: EstadoControlos(
                numero: 7, canal: 'Sport TV 1', subtitulo: subtituloCanal(lista: 'Casa', grupo: 'Desporto')),
            atraso: () => Duration.zero,
            aoAgir: (_) {},
            aoMudarVelocidade: (_) {},
            definicoes: () => const [],
            child: const SizedBox.expand(),
          ),
        ),
      ));
      chave.currentState!.mostrarInfoCanal();
      await t.pump();
      // (no nome do zapping e na barra, ainda escondida)
      expect(find.text('7'), findsNWidgets(2));
      expect(find.text('Sport TV 1'), findsNWidgets(2));
      expect(find.text('Casa › Desporto · em direto'), findsNWidgets(2));
      await t.sendKeyEvent(LogicalKeyboardKey.select); // a barra
      await t.pumpAndSettle();
      expect(find.text('Casa › Desporto · em direto').hitTestable(), findsOneWidget);
      expect(find.text('7').hitTestable(), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
    });
  });
}
