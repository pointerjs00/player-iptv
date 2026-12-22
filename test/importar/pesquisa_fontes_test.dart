import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/importar/pesquisa_fontes.dart';
import 'package:player_iptv/modelo/origem.dart';
import 'package:player_iptv/rede/http.dart';

import '../apoio/servidor_falso.dart';

const _m3u = 'http://a.tv/get.php?username=u&password=p&type=m3u';
const _outra = 'http://b.tv/get.php?username=x&password=y&type=m3u';

String _pagina(List<String> listas) => '<html><body>${[for (final l in listas) '<p>$l</p>'].join()}</body></html>';

String _telegram(String lista) => '<div class="tgme_widget_message_wrap"><div class="tgme_widget_message" data-post="c/1">'
    '<div class="tgme_widget_message_text js-message_text" dir="auto">$lista</div>'
    '<div class="tgme_widget_message_footer"><time datetime="2026-03-10T12:00:00+00:00"></time></div></div></div>';

void main() {
  final dia = DateTime(2026, 3, 10);
  late ServidorFalso srv;
  late PesquisaFontes p;

  setUp(() async {
    srv = ServidorFalso((r) => switch (r.uri.path) {
          '/um.html' => (200, _pagina([_m3u])),
          '/dois.html' => (200, _pagina([_m3u, _outra])),
          '/vazio.html' => (200, _pagina([])),
          '/s/canal' => (200, _telegram(_outra)),
          _ => (404, 'nada'),
        });
    await srv.iniciar();
    p = PesquisaFontes(baseTelegram: '${srv.url}/s/');
  });
  tearDown(() => srv.parar());

  test('lê um site e um canal, com a origem de cada um', () async {
    final site = await p.ler(Fonte.site('${srv.url}/um.html'), dia, dia);
    expect([for (final l in site.listas) l.conta.endereco], ['http://a.tv']);
    expect(site.listas.single.origem!.tipo, TipoOrigem.site);
    final canal = await p.ler(const Fonte.telegram('canal'), dia, dia);
    expect([for (final l in canal.listas) l.conta.endereco], ['http://b.tv']);
    expect((canal.listas.single.origem!.tipo, canal.listas.single.origem!.nome), (TipoOrigem.telegram, '@canal'));
    expect((site.falhou, canal.falhou, site.aviso, canal.aviso), (false, false, null, null));
  });

  test('sem listas não é uma falha; uma página que não abre é', () async {
    final vazio = await p.ler(Fonte.site('${srv.url}/vazio.html'), dia, dia);
    expect((vazio.falhou, vazio.listas.length), (false, 0));
    expect(vazio.aviso, contains('não tem listas'));
    final mau = await p.ler(Fonte.site('${srv.url}/nada.html'), dia, dia);
    expect((mau.falhou, mau.listas.length), (true, 0));
    expect(mau.aviso, isNotEmpty);
  });

  test('várias: uma que falha não pára as outras e nada vem repetido', () async {
    final vistas = <(int, int)>[];
    final r = await p.procurar([
      Fonte.site('${srv.url}/um.html'),
      Fonte.site('${srv.url}/nada.html'),
      Fonte.site('${srv.url}/dois.html'),
      const Fonte.telegram('canal'),
    ], dia, dia, aoProgresso: (i, fonte, encontradas) => vistas.add((i, encontradas)));
    expect([for (final x in r) (x.falhou, x.listas.length)], [(false, 1), (true, 0), (false, 1), (false, 0)]);
    expect(vistas.toSet(), containsAll([(0, 0), (1, 1), (2, 1), (3, 2)]));
  });

  test('parar a meio lança Cancelado e não lê as seguintes', () async {
    var parar = false;
    await expectLater(
        p.procurar([Fonte.site('${srv.url}/um.html'), Fonte.site('${srv.url}/dois.html')], dia, dia,
            aoProgresso: (i, _, _) => parar = i == 1, cancelado: () => parar),
        throwsA(isA<Cancelado>()));
    expect([for (final r in srv.pedidos) r.uri.path], ['/um.html']);
  });

  test('o nome de uma fonte', () {
    expect(const Fonte.telegram('canal').nome, '@canal');
    expect(const Fonte.site('https://blog.exemplo.pt/').nome, 'blog.exemplo.pt');
    expect(const Fonte.site('https://blog.exemplo.pt/a/b.html').nome, 'blog.exemplo.pt/a/b.html');
  });
}
