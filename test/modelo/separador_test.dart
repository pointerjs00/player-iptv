import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/modelo/canal.dart';

/// As linhas de título que as listas põem no meio dos canais (nomes reais).
void main() {
  Canal canal(String nome) => Canal(id: nome, nome: nome, grupo: 'G');

  test('títulos entre símbolos são separadores, e o título fica limpo', () {
    const casos = {
      '########## Portugal ##########': 'Portugal',
      '========== Desporto ==========': 'Desporto',
      '##### PUERTO RICO ######': 'PUERTO RICO',
      '#####  FRANCE CINEMA  SD #####': 'FRANCE CINEMA  SD',
      '▬▬ GUADELOUPE ▬▬': 'GUADELOUPE',
      '•●★★--PORTUGAL KIDS | OTT--★★●•': 'PORTUGAL KIDS | OTT',
      '•●★★CANAL+ SPORTS •●★★': 'CANAL+ SPORTS',
      '✮► ♣  PORTUGAL Desporto ♣ ◄✮': 'PORTUGAL Desporto',
      '✦ ✦ TURK SİNEMA ✦ ✦': 'TURK SİNEMA',
      'TR| ----- HABER -----': 'HABER',
      'AF|  ----- AFRICA -----': 'AFRICA',
      'SOM: ----- SOMALIA -----': 'SOMALIA',
      '##### |AR| JORDAN #####': '|AR| JORDAN',
      '•●| ★ RUSSIAN ★ |●•': 'RUSSIAN',
      '------------': '',
      '#### DESPORTO': 'DESPORTO',
    };
    casos.forEach((nome, titulo) {
      expect(canal(nome).separador, isTrue, reason: nome);
      expect(tituloSeparador(nome), titulo, reason: nome);
    });
  });

  test('canais a sério com símbolos no nome não são separadores', () {
    for (final nome in [
      'RTP 1', 'PT: SPORT TV 1', 'PT| SIC HD', '(TR) Bein Sports 1 4K++', 'AF|  |SENEGAL| WALF TV**', '#Vamos HD ES',
      '#0 ES', '&flix HD', '⚽ BEIN SPORTS 1 HD', '¡Buen Viaje!', '▶️ |EN| Legacies ▶️', '🇵🇹 RTP 1 🇵🇹', '[PT] TVI',
      '**RTP 1**', '- RTP 2 -', 'CANAL+', 'IT| || Primafila Live ||', '', '24/7 Friends', '--', 'A&E', '...',
    ]) {
      expect(canal(nome).separador, isFalse, reason: nome);
    }
  });

  test('as contagens dos grupos não contam os separadores', () {
    final c = ConteudoLista(['G'], [canal('##### PT #####'), canal('RTP 1'), canal('RTP 2')]);
    expect(c.contagens(), {'G': 2});
    expect(c.totalCanais, 2);
  });
}
