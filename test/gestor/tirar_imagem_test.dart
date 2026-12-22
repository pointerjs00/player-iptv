import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/ui/gestor/tirar_imagem.dart';

void main() {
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
