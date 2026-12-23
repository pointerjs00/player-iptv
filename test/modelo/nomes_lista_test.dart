import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/idioma/ingles.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/nomes_lista.dart';

void main() {
  (String?, String) g(String s) {
    final n = lerGrupo(s);
    return (n.pais, n.nome);
  }

  test('o país à frente do grupo sai do nome', () {
    expect(g('[PT] DESPORTO'), ('Portugal', 'Desporto'));
    expect(g('PT | Desporto'), ('Portugal', 'Desporto'));
    expect(g('USA - MUSIC'), ('Estados Unidos', 'Music'));
    expect(g('US ▎OD PLUTO TV'), ('Estados Unidos', 'OD Pluto TV'));
    expect(g('USA┃ CBS NETWORK'), ('Estados Unidos', 'CBS Network'));
    expect(g('UK • SKY SPORT'), ('Reino Unido', 'Sky Sport'));
    expect(g('ᴛʀ • EXXEN | NETFLIX'), ('Turquia', 'Exxen | Netflix'));
    expect(g('|EN|  SERIES play'), (null, '|EN|  SERIES play'));
  });

  test('o continente dá lugar ao país que vem a seguir', () {
    expect(g('EU | BULGARIA DOCUMENTARY'), ('Bulgária', 'Documentary'));
    expect(g('EU- ES TIVIFY'), ('Espanha', 'Tivify'));
    expect(g('AM | USA | MILB'), ('Estados Unidos', 'MILB'));
    expect(g('AM | USA FOX'), ('Estados Unidos', 'Fox'));
    expect(g('EU | UK | ENTERTAINMENT'), ('Reino Unido', 'Entertainment'));
    expect(g('UK SCOTTISH SPFL'), ('Reino Unido', 'Scottish SPFL'));
    expect(g('EUROPE | SWEDEN'), ('Suécia', 'Suécia'));
    expect(g('LA- ECUADOR (claro)'), ('Equador', '(claro)'));
    expect(g('EU | EUROSPORT'), ('Europa', 'Eurosport'));
    expect(g('ASIA| 24/7 TELEGU'), ('Ásia', '24/7 Telegu'));
  });

  test('o que distingue o grupo não se perde', () {
    expect(g('VIP US- ESPN PLUS EVENT'), ('Estados Unidos', 'VIP ESPN Plus Event'));
    expect(g('SE| SWEDEN ⱽᴵᴾ'), ('Suécia', 'VIP'));
    expect(g('FR| FRANCE FHD HD'), ('França', 'FHD HD'));
    expect(g('IT| GENERALE HD/4K'), ('Itália', 'Generale HD/4K'));
    expect(g('US - United States'), ('Estados Unidos', 'Estados Unidos'));
    expect(g('CA FR┃ SPORTS'), (null, 'CA FR┃ SPORTS'));
  });

  test('só o nome do país é o país', () {
    expect(g('MEXICO'), ('México', 'México'));
    expect(g('ⓣⓥ ║  FRANCE HEVC'), ('França', 'HEVC'));
    expect(g('BRAZIL  | TV'), ('Brasil', 'TV'));
  });

  test('sem certeza, fica como vem', () {
    for (final s in ['AL-JAZEERA', 'FRANCE 24', 'SW - X', 'Desporto', 'Todos | Filmes', '', '  ',
        'Indiana Jones', 'Noticias - PT', 'SPORTS | EPL EFL', 'PT', 'NO SIGNAL', 'DE TUDO UM POUCO']) {
      expect(g(s), (null, s), reason: s);
    }
  });

  test('as maiúsculas só mudam quando o nome é todo em maiúsculas', () {
    expect(nomeSemGritar('FILMES E SÉRIES'), 'Filmes e Séries');
    expect(nomeSemGritar('SPORT TV'), 'Sport TV');
    expect(nomeSemGritar('NBA'), 'NBA');
    expect(nomeSemGritar('DAZN PPV'), 'DAZN PPV');
    expect(nomeSemGritar('M+ ESTRENOS'), 'M+ Estrenos');
    expect(nomeSemGritar('beIN Sports'), 'beIN Sports');
    expect(nomeSemGritar('ΑΘΛΗΤΙΚΑ'), 'ΑΘΛΗΤΙΚΑ');
    expect(nomeSemGritar('DAZN LA LIGA'), 'DAZN La Liga');
    expect(nomeSemGritar(letrasNormais('COMEDY ⁶⁰ᶠᵖˢ')), 'Comedy 60FPS');
  });

  Canal c(String nome, {String logo = ''}) => Canal(id: nome, nome: nome, grupo: 'g', logo: logo);

  group('o começo repetido', () {
    test('sai quando é igual em todos', () {
      expect(comecoRepetido([c('PT: RTP 1'), c('##### PORTUGAL #####'), c('PT: SIC')]), 'PT: ');
      expect(comecoRepetido([c('|PT| RTP 1'), c('|PT| SIC')]), '|PT| ');
      expect(comecoRepetido([c('PT ▎RTP 1'), c('PT ▎SIC')]), 'PT ▎');
    });
    test('fica quando algum não o tem, ou quando é o nome do canal', () {
      expect(comecoRepetido([c('PT: RTP 1'), c('ES: La 1')]), '');
      expect(comecoRepetido([c('SIC Notícias'), c('SIC Mulher')]), '');
      expect(comecoRepetido([c('PT: RTP 1')]), '');
      expect(comecoRepetido([c('PT: '), c('PT: SIC')]), '');
      expect(comecoRepetido(const []), '');
    });
  });

  test('a qualidade no fim do nome vira etiqueta', () {
    void q(String de, String nome, List<String> etiquetas) {
      final (n, e) = lerQualidade(de);
      expect(n, nome);
      expect(e, etiquetas, reason: de);
    }

    q('Sport TV 1 FHD', 'Sport TV 1', ['FHD']);
    q('RTP 1 ᴴᴰ', 'RTP 1', ['HD']);
    q('SIC UHD', 'SIC', ['4K']);
    q('SIC [HD]', 'SIC', ['HD']);
    q('SIC (4K) HEVC', 'SIC', ['4K', 'HEVC']);
    q('SIC 4K+', 'SIC', ['4K+']);
    q('HD', 'HD', []);
    q('Cinema HD 2', 'Cinema HD 2', []);
    q('SIC', 'SIC', []);
  });

  test('diz se o nome promete HD', () {
    for (final s in ['SIC HD', 'SIC ᴴᴰ', 'SIC FHD PT', '4K+ Filmes', 'SIC (1080p)']) {
      expect(dizHd(s), isTrue, reason: s);
    }
    for (final s in ['SIC', 'SHD TV', 'SIC SD']) {
      expect(dizHd(s), isFalse, reason: s);
    }
  });

  test('o logótipo de quase todos é uma bandeira', () {
    final b = [for (var i = 0; i < 9; i++) c('$i', logo: 'http://b')];
    expect(logotipoRepetido([...b, c('x', logo: 'http://x')]), 'http://b');
    expect(logotipoRepetido([...b.take(4), for (var i = 0; i < 4; i++) c('x$i', logo: 'http://$i')]), '');
    expect(logotipoRepetido(b.take(3).toList()), '');
    expect(logotipoRepetido([for (var i = 0; i < 9; i++) c('$i')]), '');
  });

  group('os grupos arrumados', () {
    List<String> desc(List<EntradaGrupo> l) => [
          for (final e in l)
            switch (e) {
              UmGrupo() => '${e.dentro ? '  ' : ''}${e.nome}',
              UmPais() => '> ${e.pais} ${e.quantos}${e.aberto ? ' aberto' : ''}',
            },
        ];
    test('os do mesmo país juntam-se onde está o primeiro; um só fica solto', () {
      final gs = ['Desporto', 'US | NEWS', 'PT | FILMES', 'US | KIDS', 'UK | NEWS', 'Uk | Kids'];
      expect(desc(arrumarGrupos(gs, abertos: {})),
          ['Desporto', '> Estados Unidos 2', 'Filmes, Portugal', '> Reino Unido 2']);
      expect(desc(arrumarGrupos(gs, abertos: {'Estados Unidos'})),
          ['Desporto', '> Estados Unidos 2 aberto', '  News', '  Kids', 'Filmes, Portugal', '> Reino Unido 2']);
    });
    test('uma lista de um só país não fica fechada numa linha', () {
      expect(desc(arrumarGrupos(['PT | FILMES', 'PT | DESPORTO', 'Rádios'], abertos: {})), ['Filmes', 'Desporto', 'Rádios']);
    });
    test('dois grupos nunca ficam com o mesmo nome', () {
      expect(desc(arrumarGrupos(['US | NEWS', 'USA - NEWS', 'UK | NEWS', 'UK | KIDS'], abertos: {'Estados Unidos'})),
          ['> Estados Unidos 2 aberto', '  US | News', '  USA - News', '> Reino Unido 2']);
    });
  });

  test('todos os países têm inglês', () {
    for (final p in nomesDePaises) {
      expect(textosIngles.keys, contains(p));
    }
  });
}
