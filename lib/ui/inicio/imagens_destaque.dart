import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// A última imagem de cada canal que passou no destaque de Ver TV: aparece logo, antes do vídeo (e
/// em vez dele quando não há). Fica na cache da app, no máximo [maximo] imagens.
class ImagensDestaque {
  ImagensDestaque(this._pasta, {this.maximo = 40});

  /// A da app (null sem pasta de cache: em testes, por exemplo).
  static Future<ImagensDestaque?> doAparelho() async {
    try {
      final cache = await getApplicationCacheDirectory();
      return ImagensDestaque(Directory('${cache.path}${Platform.pathSeparator}destaque'));
    } catch (_) {
      return null;
    }
  }

  final Directory _pasta;
  final int maximo;

  /// O nome do ficheiro não diz o canal nem a lista: num M3U o id pode ser o link, com as credenciais.
  File ficheiro(String chave) =>
      File('${_pasta.path}${Platform.pathSeparator}${sha1.convert(utf8.encode(chave))}.png');

  Future<Uint8List?> ler(String chave) async {
    try {
      final f = ficheiro(chave);
      return await f.exists() ? await f.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  /// Guarda a imagem e apaga as mais antigas. Nunca lança: é só uma imagem.
  Future<void> guardar(String chave, Uint8List png) async {
    try {
      await _pasta.create(recursive: true);
      await ficheiro(chave).writeAsBytes(png, flush: true);
      final todas = <(File, DateTime)>[
        await for (final f in _pasta.list())
          if (f is File) (f, (await f.stat()).modified),
      ]..sort((a, b) => b.$2.compareTo(a.$2));
      for (final (f, _) in todas.skip(maximo)) {
        await f.delete();
      }
    } catch (_) {/* fica sem imagem guardada */}
  }
}
