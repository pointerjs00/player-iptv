/// Uma imagem pequena do canal que a verificação abriu, tirada dos bytes que ela já leu: não abre
/// mais ligação nenhuma ao servidor.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';

import '../inicio/video_destaque.dart' show imagemPreta;

/// A largura da imagem guardada: chega para um cartão numa TV e ocupa pouca memória.
const _largura = 448, _altura = 252;

var _n = 0;

/// Quantas demoraram de mais seguidas: à terceira descansa-se [_descanso] antes de tentar outra vez
/// (o aparelho pode só estar ocupado com a verificação).
var _demoradas = 0;
DateTime? _ate;
const _descanso = Duration(minutes: 1);

/// Numa box com o processador ocupado a verificar, uma imagem Full HD passa bem dos 5 s que chegam no PC.
/// Ninguém espera por ela: a verificação segue, e tira-se uma de cada vez.
final limiteImagem = Duration(seconds: Platform.isAndroid ? 30 : 5);

/// Null se não der: vídeo cifrado ou cortado, imagem preta ou demora a mais. Nunca lança.
/// `tirar` e `agora`: só para os testes.
Future<Uint8List?> tirarImagem(Uint8List video,
    {Duration? limite, Future<Uint8List?> Function(String ficheiro, Duration limite) tirar = _comMpv, DateTime Function() agora = DateTime.now}) async {
  if (_ate case final ate? when agora().isBefore(ate)) return null;
  File? f;
  try {
    final pasta = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}verificacao');
    await pasta.create(recursive: true);
    f = File('${pasta.path}${Platform.pathSeparator}$pid-${_n++}.ts');
    await f.writeAsBytes(video);
    final img = await tirar(f.path, limite ?? limiteImagem);
    _demoradas = 0;
    return img;
  } catch (e) {
    if (e is TimeoutException && ++_demoradas >= 3) {
      _demoradas = 0;
      _ate = agora().add(_descanso);
    }
    debugPrint('verificação: sem imagem do canal ($e)');
    return null;
  } finally {
    await f?.delete().then((_) {}, onError: (Object _) {});
  }
}

Future<Uint8List?> _comMpv(String ficheiro, Duration limite) async {
  final p = Player(configuration: const PlayerConfiguration(muted: true, bufferSize: 2 * 1024 * 1024));
  try {
    return await _tirar(p, ficheiro).timeout(limite);
  } finally {
    // um mpv preso não pode parar as imagens seguintes
    await p.dispose().timeout(limite).catchError((Object _) {});
  }
}

Future<Uint8List?> _tirar(Player p, String ficheiro) async {
  final mpv = p.platform as NativePlayer;
  // já reduzida no mpv: a imagem inteira de um canal HD são 8 MB a passar de um lado para o outro
  for (final (k, v) in const [
    ('vid', 'auto'), ('aid', 'no'), ('sid', 'no'), ('hwdec', 'no'), ('cache', 'no'),
    // só se quer a primeira imagem, e pequena: um fio e sem o filtro dos blocos poupa processador e memória
    ('vd-lavc-threads', '1'), ('vd-lavc-skiploopfilter', 'all'),
    ('vf', 'format:convert=yes:w=$_largura:h=$_altura'),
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
  if (bgra == null || bgra.length < _largura * _altura * 4 || bgra.length % _altura != 0) return null;
  return imagemDosPixeis(bgra, _largura, _altura);
}

/// Os píxeis (BGRA) como um ficheiro de imagem que a app sabe mostrar (BMP, sem comprimir: são 440 KB),
/// ou null se for quase toda preta. Sem a placa gráfica, que pode estar parada com a janela escondida.
Uint8List? imagemDosPixeis(Uint8List bgra, int largura, int altura) {
  final passo = bgra.length ~/ altura, linha = largura * 4;
  final bmp = Uint8List(54 + linha * altura);
  ByteData.sublistView(bmp)
    ..setUint16(0, 0x424D)
    ..setUint32(2, bmp.length, Endian.little)
    ..setUint32(10, 54, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setInt32(18, largura, Endian.little)
    ..setInt32(22, -altura, Endian.little) // de cima para baixo
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 32, Endian.little);
  for (var y = 0; y < altura; y++) {
    bmp.setRange(54 + y * linha, 54 + (y + 1) * linha, bgra, y * passo);
  }
  // o mpv deixa a transparência a zero
  for (var i = 57; i < bmp.length; i += 4) {
    bmp[i] = 255;
  }
  return imagemPreta(ByteData.sublistView(bmp, 54)) ? null : bmp;
}
