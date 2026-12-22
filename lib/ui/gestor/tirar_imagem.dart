/// Uma imagem pequena do canal que a verificação abriu, tirada dos bytes que ela já leu: não abre
/// mais ligação nenhuma ao servidor.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';

import '../inicio/video_destaque.dart' show imagemPreta;
import '../realce_foco.dart' show aparelhoFraco;

/// A largura da imagem guardada: chega para um cartão numa TV e ocupa pouca memória.
const _largura = 448, _altura = 252;

var _n = 0;

/// Null se não der: vídeo cifrado ou cortado, imagem preta, demora a mais, ou um aparelho fraco
/// (onde a verificação e o ecrã precisam do processador). Nunca lança.
Future<Uint8List?> tirarImagem(Uint8List video, {Duration limite = const Duration(seconds: 5)}) async {
  if (await aparelhoFraco()) return null;
  File? f;
  Player? p;
  try {
    final pasta = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}verificacao');
    await pasta.create(recursive: true);
    f = File('${pasta.path}${Platform.pathSeparator}$pid-${_n++}.ts');
    await f.writeAsBytes(video);
    p = Player(configuration: const PlayerConfiguration(muted: true, bufferSize: 2 * 1024 * 1024));
    return await _tirar(p, f.path).timeout(limite);
  } catch (e) {
    debugPrint('verificação: sem imagem do canal ($e)');
    return null;
  } finally {
    await p?.dispose().catchError((Object _) {});
    await f?.delete().then((_) {}, onError: (Object _) {});
  }
}

Future<Uint8List?> _tirar(Player p, String ficheiro) async {
  final mpv = p.platform as NativePlayer;
  // já reduzida no mpv: a imagem inteira de um canal HD são 8 MB a passar de um lado para o outro
  for (final (k, v) in const [
    ('vid', 'auto'), ('aid', 'no'), ('sid', 'no'), ('hwdec', 'no'), ('cache', 'no'), ('vf', 'format:convert=yes:w=$_largura:h=$_altura'),
  ]) {
    await mpv.setProperty(k, v);
  }
  final comImagem = p.stream.width.firstWhere((w) => (w ?? 0) > 0);
  await p.open(Media(ficheiro), play: false);
  await comImagem;
  // o tamanho sabe-se um instante antes de haver imagem
  Uint8List? bgra;
  for (var i = 0; i < 25 && bgra == null; i++) {
    if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 40));
    bgra = await p.screenshot(format: null);
  }
  if (bgra == null || bgra.length < _largura * _altura * 4 || bgra.length > _largura * _altura * 5) return null;
  // o mpv deixa a transparência a zero
  for (var i = 3; i < bgra.length; i += 4) {
    bgra[i] = 255;
  }
  final passo = bgra.length ~/ _altura;
  final pronta = Completer<ui.Image>();
  ui.decodeImageFromPixels(bgra, _largura, _altura, ui.PixelFormat.bgra8888, pronta.complete, rowBytes: passo);
  final img = await pronta.future;
  try {
    final cores = await img.toByteData();
    if (cores == null || imagemPreta(cores)) return null;
    return (await img.toByteData(format: ui.ImageByteFormat.png))?.buffer.asUint8List();
  } finally {
    img.dispose();
  }
}
