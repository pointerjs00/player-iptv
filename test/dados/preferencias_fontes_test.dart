import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/preferencias.dart';

void main() {
  late Directory pasta;
  setUp(() => pasta = Directory.systemTemp.createTempSync('prefs_fontes'));
  tearDown(() => pasta.deleteSync(recursive: true));

  Preferencias comFontes() => Preferencias.omissao()
    ..juntarSiteListas('https://a.pt/')
    ..juntarSiteListas('https://b.pt/')
    ..juntarCanalTelegram('canal_a');

  test('sem escolha, as fontes são os favoritos; sem favoritos, todas as guardadas', () {
    final p = comFontes();
    expect(p.sitesDaRotina, p.sitesListas);
    expect(p.canaisDaRotina, p.canaisTelegram);
    p.alternarFavoritoSite('https://b.pt/');
    expect(p.sitesDaRotina, ['https://b.pt/']);
    expect(p.canaisDaRotina, isEmpty, reason: 'há um favorito: só valem os favoritos');
    expect(p.fontesVerTv, isTrue);
  });

  test('a escolha fica guardada e segue os sites que se editam ou removem', () async {
    final p = await Preferencias.abrir(pasta);
    p
      ..juntarSiteListas('https://a.pt/')
      ..juntarSiteListas('https://b.pt/')
      ..juntarCanalTelegram('canal_a')
      ..escolherFontes(sites: {'https://a.pt/', 'https://b.pt/'}, canais: {}, verTv: false)
      ..periodoFontes = PeriodoFontes.seteDias
      ..enviarInconclusivas = false
      ..pausarAoVer = false
      ..videoNoDestaque = false
      ..comecarPelasBoas = false
      ..retestarInconclusivas = false
      ..metaListas = 50
      ..saltarFalhadas = false
      ..editarSiteListas('https://a.pt/', 'https://novo.pt/')
      ..removerSiteListas('https://b.pt/');
    await p.guardar();
    final q = await Preferencias.abrir(pasta);
    expect(q.sitesDaRotina, ['https://novo.pt/']);
    expect(q.canaisDaRotina, isEmpty);
    expect((q.fontesVerTv, q.periodoFontes, q.enviarInconclusivas), (false, PeriodoFontes.seteDias, false));
    expect((q.pausarAoVer, q.comecarPelasBoas, q.retestarInconclusivas), (false, false, false));
    expect((q.metaListas, q.saltarFalhadas), (50, false));
    q.metaListas = 77;
    expect(q.metaListas, Preferencias.padraoMetaListas, reason: 'só os valores que se podem escolher');
    q.aplicar({'metaListas': 200, 'saltarFalhadas': true});
    expect((q.metaListas, q.saltarFalhadas), (200, true));
    expect(q.videoNoDestaque, isFalse);
    // e vai na cópia de segurança
    final r = Preferencias.omissao()..aplicar(q.paraJson());
    expect(r.sitesDaRotina, ['https://novo.pt/']);
    expect((r.fontesVerTv, r.periodoFontes), (false, PeriodoFontes.seteDias));
  });

  test('o período é uma regra: as datas contam a partir de hoje', () {
    final agora = DateTime(2026, 3, 1, 22, 15);
    expect(PeriodoFontes.hoje.datas(agora), (DateTime(2026, 3, 1), DateTime(2026, 3, 1)));
    expect(PeriodoFontes.ontemEHoje.datas(agora), (DateTime(2026, 2, 28), DateTime(2026, 3, 1)));
    expect(PeriodoFontes.seteDias.datas(agora), (DateTime(2026, 2, 23), DateTime(2026, 3, 1)));
    expect(Preferencias.omissao().periodoFontes, PeriodoFontes.hoje);
  });
}
