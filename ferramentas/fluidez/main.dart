/// O medidor de fluidez: abre a app verdadeira com dados inventados, faz os movimentos sozinho e
/// escreve os tempos de cada imagem. Só para medir (não entra nos pacotes).
///
///   python ferramentas/fluidez/servidor.py CAMINHO_DO_FFMPEG
///   flutter run --profile -t ferramentas/fluidez/main.dart [--dart-define=FORMATO=tv] [--dart-define=SO=lista]
///
/// Uma linha `FLUIDEZ` por movimento: imagens, imagens perdidas, e os tempos (ms) na construção e no
/// desenho: mediana, 99% e pior.
// ignore_for_file: invalid_use_of_visible_for_testing_member, depend_on_referenced_packages, avoid_print
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/estatisticas.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/desporto/armazem_desporto.dart';
import 'package:player_iptv/desporto/cliente_desporto.dart';
import 'package:player_iptv/desporto/indice_canais.dart';
import 'package:player_iptv/desporto/modelo.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/desporto/servico_jogos.dart';
import 'package:player_iptv/idioma/idioma.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/main.dart' show AppPlayerIptv, Jogos;
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/design/ecra.dart';
import 'package:player_iptv/ui/design/revelar_topo.dart';
import 'package:player_iptv/ui/player/player_canais.dart';
import 'package:player_iptv/ui/realce_foco.dart';

const _formato = String.fromEnvironment('FORMATO');
const _so = String.fromEnvironment('SO');
final _servidor = Platform.isAndroid ? 'http://10.0.2.2:8123' : 'http://127.0.0.1:8123';

/// Todas as pastas da app numa pasta temporária: nunca se toca nos dados de quem corre isto.
class _Pastas extends PathProviderPlatform {
  _Pastas(this.raiz);
  final String raiz;
  Future<String> _de(String n) async => (await Directory('$raiz/$n').create(recursive: true)).path;
  @override
  Future<String?> getTemporaryPath() => _de('tmp');
  @override
  Future<String?> getApplicationSupportPath() => _de('dados');
  @override
  Future<String?> getApplicationDocumentsPath() => _de('doc');
  @override
  Future<String?> getApplicationCachePath() => _de('cache');
  @override
  Future<String?> getExternalStoragePath() => _de('ext');
  @override
  Future<String?> getDownloadsPath() => _de('down');
}

class _ServicoJogos extends ServicoJogos {
  _ServicoJogos(super.cliente, super.preferencias);
  @override
  Future<void> carregar(DateTime dia, {bool forcar = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    definir(dia, _jogos(dia));
  }

  @override
  Future<void> atualizarAoVivo(DateTime dia) async {}
}

List<JogoComCanais> _jogos(DateTime dia) => [
      for (var i = 0; i < 40; i++)
        () {
          final id = 'fotmob:${dia.day}$i';
          return JogoComCanais(
            Jogo(
              id: id,
              desporto: Desporto.futebol,
              competicaoId: const ['liga-portugal', 'eredivisie', 'premier-league'][i % 3],
              casa: 'Casa $i',
              fora: 'Fora $i',
              inicio: DateTime.utc(dia.year, dia.month, dia.day, 12 + i ~/ 5, i % 4 * 15),
              estado: i < 3 ? EstadoJogo.aoVivo : EstadoJogo.agendado,
              resultado: i < 3 ? '1–0' : null,
              minuto: i < 3 ? "67'" : null,
              ronda: '12',
            ),
            [Transmissao(jogoId: id, canal: 'sporttv1', confianca: Confianca.confirmado, origem: 'teste')],
          );
        }(),
    ];

Conta _conta(int i) => Conta('Lista $i', Tipo.xtream, _servidor, utilizador: 'u$i', password: 'p');

ConteudoLista _canais(int n) {
  final grupos = [for (var g = 0; g < 40; g++) 'Grupo ${g + 1}'];
  return ConteudoLista(grupos, [
    for (var i = 0; i < n; i++)
      Canal(id: '$i', nome: 'PT: Canal número $i', grupo: grupos[i * 40 ~/ n], numero: i + 1, epg: 'c$i',
          url: '$_servidor/live/u/p/$i.ts'),
  ]);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  final raiz = await Directory.systemTemp.createTemp('fluidez');
  PathProviderPlatform.instance = _Pastas(raiz.path);
  final pasta = await Directory('${raiz.path}/dados').create();
  await configurarRealceFoco();
  if (_formato == 'tv') {
    EcraTv.nativo = true;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  }
  instalarRevelarTopo();
  final bib = await Biblioteca.abrir(pasta);
  final area = await AreaGestor.abrir(pasta);
  final boa = UltimaVerificacao(estado: 'funciona', data: DateTime.now(), validade: '14/03/2027');
  final ma = UltimaVerificacao(estado: 'nao_funciona', motivo: 'acesso recusado', data: DateTime.now());
  await bib.adicionar([for (var i = 0; i < 24; i++) Importada(_conta(i), i % 5 == 4 ? ma : boa)]);
  await area.adicionar([for (var i = 0; i < 120; i++) Importada(_conta(100 + i), i % 3 == 0 ? ma : boa)]);
  for (final (i, l) in [...bib.listas].indexed) {
    await bib.guardarCanais(l.id, _canais(i == 0 ? 5000 : 300));
    for (var k = 0; k < (i < 3 ? 6 : 0); k++) {
      await bib.alternarFavorito(l.id, '$k');
    }
  }
  final c0 = (await bib.canaisEmCache(bib.listas.first.id))!.canais;
  await bib.registarVisto(bib.listas.first.id, c0[2]);
  Preferencias.atual = await Preferencias.abrir(pasta, tv: EcraTv.nativo);
  Estatisticas.atual = await Estatisticas.abrir(pasta);
  idiomaApp.value = Idioma.values.first;
  final pd = await Directory('${pasta.path}/desporto').create();
  final pj = await PreferenciasJogos.abrir(pd);
  final jogos = Jogos(
      pj,
      _ServicoJogos(ClienteDesporto(await ArmazemDesporto.abrir(Directory('${pd.path}/cache'))), pj),
      IndiceCanais(bib, pd, pj));
  SchedulerBindingTempos.ligar();
  runApp(RepaintBoundary(key: _raiz, child: AppPlayerIptv(biblioteca: bib, area: area, jogos: jogos)));
  try {
    await _guiao(bib);
  } catch (e, s) {
    _linha('ERRO $e\n$s');
  }
  _linha('FIM');
  if (!Platform.isAndroid) exit(0);
}

final _raiz = GlobalKey();

/// Uma imagem do que está no ecrã, ao lado do ficheiro dos tempos.
Future<void> _foto(String nome) async {
  final b = _raiz.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final img = await b.toImage(pixelRatio: 1);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  await File('$_ficheiro.$nome.png').writeAsBytes(png!.buffer.asUint8List());
}

final _ficheiro = Platform.environment['FLUIDEZ_SAIDA'];
void _linha(String s) {
  print('FLUIDEZ $s');
  if (_ficheiro != null) File(_ficheiro!).writeAsStringSync('$s\n', mode: FileMode.append, flush: true);
}

abstract final class SchedulerBindingTempos {
  static final _t = <ui.FrameTiming>[];
  static void ligar() => WidgetsBinding.instance.addTimingsCallback(_t.addAll);
}

var _intervalo = 1000 / 60;
Future<void> _ms(int n) => Future<void>.delayed(Duration(milliseconds: n));

/// Corre um movimento e escreve os tempos das imagens dele.
Future<void> _medir(String nome, Future<void> Function() f, {int depois = 500}) async {
  if (_so.isNotEmpty && !nome.contains(_so)) return f();
  await _ms(1100); // os tempos chegam em lotes, até 1 s depois
  SchedulerBindingTempos._t.clear();
  await f();
  await _ms(depois);
  await _ms(1100);
  final t = [...SchedulerBindingTempos._t];
  if (t.isEmpty) return _linha('$nome: sem imagens');
  // o intervalo verdadeiro entre imagens (o que o ecrã diz ter nem sempre é o que tem)
  final vs = [for (final x in t) x.timestampInMicroseconds(ui.FramePhase.vsyncStart) / 1000];
  final gs = [for (var i = 1; i < vs.length; i++) if (vs[i] - vs[i - 1] < 40) vs[i] - vs[i - 1]]..sort();
  if (gs.length > 20) _intervalo = math.min(_intervalo, gs[gs.length ~/ 2]);
  final orc = _intervalo;
  List<double> ord(Duration Function(ui.FrameTiming) q) => [for (final x in t) q(x).inMicroseconds / 1000]..sort();
  String r(List<double> l) =>
      '${l[l.length ~/ 2].toStringAsFixed(1)}/${l[((l.length - 1) * .99).floor()].toStringAsFixed(1)}/${l.last.toStringAsFixed(1)}';
  final c = ord((x) => x.buildDuration), d = ord((x) => x.rasterDuration);
  final fora = t.where((x) => math.max(x.buildDuration.inMicroseconds, x.rasterDuration.inMicroseconds) / 1000 > orc).length;
  // o buraco entre imagens seguidas: >1,6 intervalos e <120 ms conta como imagens perdidas
  var perdidas = 0;
  for (var i = 1; i < t.length; i++) {
    final g = vs[i] - vs[i - 1];
    if (g > orc * 1.6 && g < 120) perdidas += (g / orc).round() - 1;
  }
  _linha('${nome.padRight(30)} ${orc.toStringAsFixed(1)}ms n=${'${t.length}'.padLeft(4)} fora=${'$fora'.padLeft(3)} perdidas=${'$perdidas'.padLeft(3)} '
      'construir=${r(c)} desenhar=${r(d)}');
}

/* --- entradas --- */
Future<void> _tecla(LogicalKeyboardKey k, {bool repetir = false, bool soltar = true, bool ctrl = false}) async {
  final f = PhysicalKeyboardKey(0x700000000 + (k.keyId & 0xffff));
  final agora = Duration(microseconds: DateTime.now().microsecondsSinceEpoch);
  void mandar(KeyEvent e) {
    HardwareKeyboard.instance.handleKeyEvent(e);
    // ignore: deprecated_member_use
    ServicesBinding.instance.keyEventManager.keyMessageHandler?.call(KeyMessage([e], null));
  }

  const fc = PhysicalKeyboardKey.controlLeft, lc = LogicalKeyboardKey.controlLeft;
  if (ctrl) mandar(KeyDownEvent(physicalKey: fc, logicalKey: lc, timeStamp: agora));
  mandar(repetir
      ? KeyRepeatEvent(physicalKey: f, logicalKey: k, timeStamp: agora)
      : KeyDownEvent(physicalKey: f, logicalKey: k, timeStamp: agora));
  if (soltar) mandar(KeyUpEvent(physicalKey: f, logicalKey: k, timeStamp: agora));
  if (ctrl) mandar(KeyUpEvent(physicalKey: fc, logicalKey: lc, timeStamp: agora));
}

/// A tecla presa: 400 ms até repetir e depois uma vez a cada 50 ms, como um comando.
Future<void> _presa(LogicalKeyboardKey k, int ms, {int passo = 50}) async {
  await _tecla(k, soltar: false);
  await _ms(400);
  for (var t = 0; t < ms; t += passo) {
    await _tecla(k, repetir: true, soltar: false);
    await _ms(passo);
  }
  await _tecla(k, repetir: true);
}

/// O primeiro à vista (abaixo de [desde], que tapa o que rola por baixo dele).
Element? _acha(bool Function(Widget w) f, {Element? em, double desde = 0}) {
  Element? r;
  void ver(Element e) {
    if (r != null || e.widget is Offstage && (e.widget as Offstage).offstage) return;
    if (e.widget is TickerMode && !(e.widget as TickerMode).enabled) return;
    if (f(e.widget)) {
      final b = e.findRenderObject();
      if (b is RenderBox && b.hasSize && b.size.width > 0) {
        final c = b.localToGlobal(b.size.center(Offset.zero));
        final v = ui.PlatformDispatcher.instance.views.first;
        if (c.dy >= desde && (Offset.zero & v.physicalSize / v.devicePixelRatio).contains(c)) {
          r = e;
          return;
        }
      }
    }
    e.visitChildren(ver);
  }

  (em ?? WidgetsBinding.instance.rootElement!).visitChildren(ver);
  return r;
}

Element? _chave(String k) => _acha((w) => w.key == Key(k));
Element? _texto(String t) => _acha((w) => w is Text && (w.data ?? '').contains(t));
Offset _centro(Element e) {
  final b = e.findRenderObject()! as RenderBox;
  return b.localToGlobal(b.size.center(Offset.zero));
}

var _p = 100;
Future<bool> _tocar(Element? e, {int manter = 40}) async {
  if (e == null) {
    _linha('  (não encontrei o que tocar)');
    return false;
  }
  await _toque(_centro(e), manter: manter);
  return true;
}

Future<void> _toque(Offset o, {int manter = 40}) async {
  final n = ++_p, b = GestureBinding.instance;
  Duration t() => Duration(microseconds: DateTime.now().microsecondsSinceEpoch);
  b.handlePointerEvent(PointerAddedEvent(pointer: n, device: n, position: o, timeStamp: t()));
  b.handlePointerEvent(PointerDownEvent(pointer: n, device: n, position: o, timeStamp: t()));
  await _ms(manter);
  b.handlePointerEvent(PointerUpEvent(pointer: n, device: n, position: o, timeStamp: t()));
  b.handlePointerEvent(PointerRemovedEvent(pointer: n, device: n, position: o, timeStamp: t()));
}

Future<void> _arrastar(Offset de, Offset por, {int ms = 220}) async {
  final n = ++_p, b = GestureBinding.instance, s = Stopwatch()..start();
  Duration t() => Duration(microseconds: DateTime.now().microsecondsSinceEpoch);
  b.handlePointerEvent(PointerAddedEvent(pointer: n, device: n, position: de, timeStamp: t()));
  b.handlePointerEvent(PointerDownEvent(pointer: n, device: n, position: de, timeStamp: t()));
  var antes = de;
  while (s.elapsedMilliseconds < ms) {
    await _ms(8);
    final o = de + por * math.min(1, s.elapsedMilliseconds / ms);
    b.handlePointerEvent(PointerMoveEvent(pointer: n, device: n, position: o, delta: o - antes, timeStamp: t()));
    antes = o;
  }
  b.handlePointerEvent(PointerUpEvent(pointer: n, device: n, position: antes, timeStamp: t()));
  b.handlePointerEvent(PointerRemovedEvent(pointer: n, device: n, position: antes, timeStamp: t()));
}

Future<void> _roda(Offset o, int vezes, {double passo = 100, int cada = 70}) async {
  for (var i = 0; i < vezes; i++) {
    GestureBinding.instance.handlePointerEvent(PointerScrollEvent(position: o, scrollDelta: Offset(0, passo)));
    await _ms(cada);
  }
}

/// Rolar como nesta plataforma: a roda no computador, o dedo no telemóvel, o comando na TV.
Future<void> _rolar(Offset o, {bool cima = false}) async {
  if (EcraTv.nativo) return _presa(cima ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowDown, 2200, passo: 90);
  if (Platform.isAndroid) {
    for (var i = 0; i < 4; i++) {
      await _arrastar(o, Offset(0, cima ? 360 : -360));
      await _ms(350);
    }
    return;
  }
  return _roda(o, 22, passo: cima ? -100 : 100);
}

Future<void> _guiao(Biblioteca bib) async {
  final v = ui.PlatformDispatcher.instance.views.first;
  final ecra = v.physicalSize / v.devicePixelRatio;
  final tv = EcraTv.nativo, movel = Platform.isAndroid && !tv;
  final meio = Offset(ecra.width * .6, ecra.height * .55);
  _linha('ecrã ${ecra.width.round()}x${ecra.height.round()} ${v.display.refreshRate.round()} Hz ${tv ? 'TV' : movel ? 'telemóvel' : 'Windows'}');
  await _ms(5000);
  Future<void> voltar() async {
    final n = _acha((w) => w is Navigator)! as StatefulElement;
    await (n.state as NavigatorState).maybePop();
    await _ms(700);
  }

  Future<void> seccao(String s, int i) async {
    if (Platform.isAndroid) {
      await _tocar(_acha((w) => w is Text && w.data == s, em: _chave('capsula-seccoes')));
    } else {
      await _tecla([LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, LogicalKeyboardKey.digit4][i], ctrl: true);
    }
  }

  // só imagens da lista aberta, para ver o ecrã
  if (_so == 'fotos') {
    await _tocar(_chave('destaque-lista'));
    await _ms(300);
    await _foto('0');
    await _ms(1500);
    await _foto('1');
    if (tv) await _tecla(LogicalKeyboardKey.arrowRight);
    await _ms(2500);
    await _foto('2');
    for (var i = 0; i < 12; i++) {
      tv ? await _tecla(LogicalKeyboardKey.arrowDown) : await _roda(meio, i == 0 ? 1 : 0, passo: 60);
      await _ms(60);
      if (i == 0 || i == 6 || i == 7) await _foto('3-$i');
    }
    await _ms(900);
    await _foto('4');
    await _tocar(_chave('menu-lista-aberta'));
    await _ms(600);
    await _foto('5');
    await voltar();
    return;
  }
  // Ver TV
  await _medir('ver tv: descer', () => _rolar(meio));
  await _medir('ver tv: subir', () => _rolar(meio, cima: true));
  await _ms(2500); // o vídeo do destaque começa
  await _medir('ver tv: vídeo do destaque', () => _ms(2500));
  if (_so == 'ver') return;
  if (_so.isEmpty) {
  // secções (a primeira ida constrói o ecrã; a segunda só troca)
  for (final volta in ['1.ª', '2.ª']) {
    for (final (i, s) in ['Jogos', 'Gestor', 'Definições', 'Ver TV'].indexed) {
      await _medir('secção $s ($volta)', () => seccao(s, (i + 1) % 4));
    }
  }
  Future<void> entrar() async {
    if (tv) await _tecla(LogicalKeyboardKey.arrowRight);
  }

  await seccao('Jogos', 1);
  await _ms(900);
  await entrar();
  await _medir('jogos: descer', () => _rolar(meio));
  await _medir('jogos: subir', () => _rolar(meio, cima: true));
  if (!tv) await _medir('jogos: outro dia', () => _arrastar(meio, const Offset(-260, 0), ms: 160));
  await seccao('Gestor', 2);
  await _ms(900);
  await entrar();
  await _medir('gestor: descer', () => _rolar(meio));
  await _medir('gestor: subir', () => _rolar(meio, cima: true));
  await _medir('gestor: marcar', () => _tocar(_acha((w) => w is Checkbox)));
  await _medir('gestor: desmarcar', () => _tocar(_acha((w) => w is Checkbox)));
  await _medir('gestor: abrir menu', () async => _tocar(_acha((w) => w is Tooltip && w.message == 'Mais ações')));
  await _medir('gestor: fechar menu', voltar);
  await seccao('Definições', 3);
  await _ms(900);
  await entrar();
  await _medir('definições: descer', () => _rolar(meio));
  await _medir('definições: subir', () => _rolar(meio, cima: true));
  await seccao('Ver TV', 0);
  await _ms(2500);
  }
  // a lista aberta
  await _medir('lista: abrir', () => _tocar(_chave('destaque-lista')), depois: 900);
  await _ms(2500);
  // a primeira linha construída pode estar tapada pelo cabeçalho
  Element? linha() => _acha((w) => w is ListTile && w.leading != null, desde: meio.dy);
  await _medir('lista: descer', () => _rolar(meio));
  await _medir('lista: subir', () => _rolar(meio, cima: true));
  if (!movel) {
    // o foco a um canal (no computador, um clique abria-o)
    if (!tv) await _tecla(LogicalKeyboardKey.arrowRight);
    await _medir('lista: BAIXO preso', () => _presa(LogicalKeyboardKey.arrowDown, 5000));
    await _medir('lista: CIMA preso', () => _presa(LogicalKeyboardKey.arrowUp, 5500));
    await _medir('lista: 8 passos', () async {
      for (var i = 0; i < 8; i++) {
        await _tecla(LogicalKeyboardKey.arrowDown);
        await _ms(260);
      }
    });
    await _medir('lista: outro grupo', () => _tocar(_texto('Grupo 3')));
  } else if (linha() != null) {
    await _medir('lista: detalhes', () => _tocar(linha(), manter: 700));
    await _medir('lista: fechar detalhes', voltar);
    await _medir('lista: outro grupo', () => _tocar(_texto('Grupo 2')));
    await _medir('lista: abrir grupos', () => _tocar(_chave('botao-grupo')));
    await voltar();
  }
  await _medir('lista: voltar', voltar);
  if (_so.isNotEmpty) return;
  // o player com a lista de canais por cima
  final nav = (_acha((w) => w is Navigator)! as StatefulElement).state as NavigatorState;
  final c = _canais(300).canais;
  await _medir('ver canal: abrir', () async {
    unawaited(nav.push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
            backgroundColor: Colors.transparent,
            body: PlayerCanais(canais: c, indice: 0, nomeLista: 'Lista', resolver: (x, {continuar = false}) async => FonteVideo(x.url),
                aoSair: nav.pop)))));
  }, depois: 2500);
  await _ms(4500);
  await _medir('ver canal: mostrar controlos', () async => movel ? _toque(meio) : _tecla(LogicalKeyboardKey.enter));
  await _ms(4500);
  await _medir('ver canal: outro canal', () => _tecla(LogicalKeyboardKey.pageUp), depois: 1500);
  await _medir('ver canal: lista por cima', () => _tecla(LogicalKeyboardKey.keyL));
  await _medir('ver canal: andar na lista', () => _presa(LogicalKeyboardKey.arrowDown, 2000, passo: 90));
}
