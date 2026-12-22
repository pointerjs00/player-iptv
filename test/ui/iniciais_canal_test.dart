import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/ui/conteudo/painel_canal.dart';

void main() {
  test('as iniciais são do canal, não do país à frente do nome', () {
    expect(LogoCanal.iniciais('PT: RTP 1 HD'), 'R1');
    expect(LogoCanal.iniciais('|PT| SPORT TV 1'), 'ST');
    expect(LogoCanal.iniciais('[UK] DAZN 1'), 'D1');
    expect(LogoCanal.iniciais('PT - SIC'), 'SI');
    expect(LogoCanal.iniciais('RTP 1'), 'R1');
    expect(LogoCanal.iniciais('SIC: Notícias'), 'SN', reason: 'três letras já podem ser o canal');
    expect(LogoCanal.iniciais('PT:'), 'PT', reason: 'sem mais nada, fica o que há');
    expect(LogoCanal.iniciais('TV 5'), 'T5');
  });
}
