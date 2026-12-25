// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:player_iptv/ui/gestor/tirar_imagem.dart';

class _Pastas extends PathProviderPlatform {
  _Pastas(this.pasta);
  final String pasta;
  @override
  Future<String?> getTemporaryPath() async => pasta;
}

void main() {
  test('três demoras seguidas só fazem descansar um minuto: depois volta a haver imagens', () async {
    final pasta = Directory.systemTemp.createTempSync('imagem');
    addTearDown(() => pasta.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Pastas(pasta.path);
    var agora = DateTime(2026, 12, 25), tentativas = 0, lento = true;
    final boa = Uint8List.fromList([1]);
    Future<Uint8List?> tirar() => tirarImagem(Uint8List(8), agora: () => agora, tirar: (_, _) async {
          tentativas++;
          return lento ? throw TimeoutException('demorou') : boa;
        });
    for (var i = 0; i < 4; i++) {
      expect(await tirar(), isNull);
    }
    expect(tentativas, 3);
    lento = false;
    agora = agora.add(const Duration(seconds: 61));
    expect(await tirar(), boa);
    expect(Directory('${pasta.path}/verificacao').listSync(), isEmpty);
  });

  testWidgets('os píxeis do mpv dão uma imagem opaca, direita e com as cores certas; preta não conta', (t) async {
    // 4×2, com 8 bytes a mais no fim de cada linha: em cima vermelho, em baixo azul, transparência a zero
    final p = Uint8List.fromList([
      for (var x = 0; x < 4; x++) ...[0, 0, 250, 0], ...List.filled(8, 9),
      for (var x = 0; x < 4; x++) ...[250, 0, 0, 0], ...List.filled(8, 9),
    ]);
    final bytes = imagemDosPixeis(p, 4, 2)!;
    await t.runAsync(() async {
      final img = (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;
      final cores = (await img.toByteData())!;
      expect((img.width, img.height), (4, 2));
      expect(cores.getUint32(0), 0xFA0000FF);
      expect(cores.getUint32(4 * 4), 0x0000FAFF);
    });
    expect(imagemDosPixeis(Uint8List(4 * 2 * 4), 4, 2), isNull);
  });
}
