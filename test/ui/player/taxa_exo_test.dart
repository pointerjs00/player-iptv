import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Na TV, o modo de ecrã (50/60 Hz) só o pede a app (canal `player_iptv/ecra`, preferredDisplayModeId,
/// que fica de um player para o seguinte). O ExoPlayer não pede taxa nenhuma à Surface: ele mede o
/// fps nas primeiras imagens (~1 s) e o pedido dele durava só enquanto o player estava aberto. A TV
/// mudava de modo por cima da imagem (preto e sem som 2–3 s) no 1.º canal de cada lista.
void main() {
  test('o ExoPlayer não pede taxa à Surface (o modo é só da app)', () {
    final fonte = File('android/app/src/main/kotlin/pt/playeriptv/player_iptv/ReprodutorExo.kt').readAsStringSync();
    expect(fonte, contains('setVideoChangeFrameRateStrategy(C.VIDEO_CHANGE_FRAME_RATE_STRATEGY_OFF)'));
    expect(fonte, isNot(contains('VIDEO_CHANGE_FRAME_RATE_STRATEGY_ONLY_IF_SEAMLESS')));
  });
}
