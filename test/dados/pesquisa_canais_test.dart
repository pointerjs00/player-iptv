import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/pesquisa_canais.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';

final _l = Lista(id: '1', ordem: 1, conta: Conta('x', Tipo.m3u, 'http://h/l.m3u'));
Canal _c(String id, String nome) => Canal(id: id, nome: nome, grupo: 'g');

void main() {
  test('encontra pelas palavras (também coladas), sem acentos; os exatos primeiro', () {
    final n = NomesCanais.de(ConteudoLista(['g'], [
      _c('a', 'PT: SPORTTV1 FHD'),
      _c('s', '##### SPORT TV 1 #####'),
      _c('b', 'SIC Notícias'),
      _c('c', 'Sport TV 1'),
      _c('d', 'SPORT TV 2'),
    ]));
    expect(procurarNomes(n, _l, 'sport tv 1').map((x) => (x.id, x.nome, x.exato)),
        [('c', 'Sport TV 1', true), ('a', 'PT: SPORTTV1 FHD', false)]);
    expect(procurarNomes(n, _l, 'noticias').map((x) => x.id), ['b']);
    expect(procurarNomes(n, _l, 'sport', maximo: 2).map((x) => x.id), ['a', 'c']);
    expect(procurarNomes(n, _l, 'nada'), isEmpty);
    expect(procurarNomes(n, _l, ' '), isEmpty);
    expect(procurarNomes(NomesCanais.de(ConteudoLista([], [])), _l, 'a'), isEmpty);
  });

  test('em todas as listas: primeiro as que funcionam; um pedido novo cala o anterior', () async {
    final pasta = Directory.systemTemp.createTempSync('pesquisa');
    addTearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });
    final b = await Biblioteca.abrir(pasta);
    UltimaVerificacao u(String e) => UltimaVerificacao(estado: e, validade: '', data: DateTime.now());
    await b.adicionar([
      Importada(contaDeLinha('http://a.com/l.m3u')!, u('nao_funciona')),
      Importada(contaDeLinha('http://b.com/l.m3u')!, u('funciona')),
      Importada(contaDeLinha('http://c.com/l.m3u')!), // sem cache
    ]);
    for (final l in b.listas.take(2)) {
      await b.guardarCanais(l.id, ConteudoLista(['g'], [_c('x${l.id}', 'RTP 1'), _c('y${l.id}', 'SIC')]));
    }
    final p = PesquisaCanais(b);
    final velhos = <int>[], fim = <List<CanalEncontrado>>[];
    final antigo = p.procurar('sic', (r, {required acabou}) => velhos.add(r.length));
    await p.procurar('rtp', (r, {required acabou}) {
      if (acabou) fim.add(r);
    });
    await antigo;
    expect(velhos, isEmpty);
    expect(fim.single.map((x) => x.lista.id), [b.listas[1].id, b.listas[0].id]);
  });
}
