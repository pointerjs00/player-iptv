import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/importar/posts_por_data.dart' show stbBase;
import 'package:player_iptv/tarefas/servico_tarefas.dart';
import 'package:player_iptv/ui/gestor/tela_gestor.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/verificar/servico.dart';

import '../apoio/servidor_falso.dart';
import 'telegram_ui_test.dart' show abrirImportar;

/// Uma página com as listas escritas no texto.
String _pagina(List<String> listas) => '<html><body>${[for (final l in listas) '<p>${l.replaceAll('&', '&amp;')}</p>'].join()}</body></html>';

const _l1 = 'http://a.tv/get.php?username=u&password=p&type=m3u';
const _l2 = 'http://b.tv/get.php?username=x&password=y&type=m3u';

/// Gestor › Importar › «Listas de um site»: os sites guardados (juntar, editar, remover,
/// favoritos e «Todos os favoritos»).
void main() {
  late Directory pasta;
  late AreaGestor area;
  late ServidorFalso srv;
  setUp(() => Preferencias.atual = Preferencias.omissao());
  tearDown(() => Preferencias.atual = Preferencias.omissao());

  String site(String caminho) => '${srv.url}/$caminho';

  Future<void> montar(WidgetTester t) async {
    HttpOverrides.global = null; // o binding de testes bloqueia a rede
    t.view.physicalSize = const Size(1200, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    srv = ServidorFalso((p) => switch (p.uri.path) {
          '/a' => (200, _pagina([_l1])),
          '/b' => (200, _pagina([_l1, _l2])), // a 1.ª também está no outro: não se duplica
          _ => (404, 'nada'),
        });
    pasta = Directory.systemTemp.createTempSync('sites_guardados');
    late Biblioteca bib;
    await t.runAsync(() async {
      bib = await Biblioteca.abrir(pasta);
      area = await AreaGestor.abrir(pasta);
      await srv.iniciar();
    });
    addTearDown(() async {
      await t.runAsync(srv.parar);
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });
    await t.pumpWidget(MaterialApp(
        theme: temaApp(),
        home: Scaffold(
            body: TelaGestor(
                biblioteca: bib, area: area, servico: ServicoVerificacao(bib, colecao: area), tarefas: ServicoTarefas()))));
    await abrirImportar(t);
    await t.tap(find.text('Listas de um site'));
    await t.pump();
  }

  Future<void> juntar(WidgetTester t, String endereco) async {
    final campo = find.widgetWithText(TextField, 'Juntar um site');
    await t.tap(campo);
    await t.pump();
    await t.enterText(campo, endereco);
    await t.tap(find.byKey(const Key('juntar-site')));
    await t.pump();
  }

  Future<void> procurar(WidgetTester t) async {
    await t.runAsync(() async {
      await t.tap(find.text('Procurar e juntar'));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    });
    await t.pump();
    await t.pump();
  }

  testWidgets('o stbstalker vem guardado; juntar um site escolhe-o e não duplica', (t) async {
    await montar(t);
    expect(find.byKey(const Key('site-$stbBase')), findsOneWidget);
    await juntar(t, site('a'));
    expect(Preferencias.atual.sitesListas, [stbBase, site('a')]);
    expect(t.widget<ListTile>(find.byKey(Key('site-${site('a')}'))).selected, isTrue, reason: 'o site junto fica escolhido');
    await juntar(t, site('a'));
    expect(Preferencias.atual.sitesListas, hasLength(2));
  });

  testWidgets('editar um site: troca o endereço no mesmo lugar (e continua favorito)', (t) async {
    await montar(t);
    await juntar(t, site('a'));
    await t.tap(find.byKey(Key('favorito-site-${site('a')}')));
    await t.pump();
    await t.tap(find.byKey(Key('editar-site-${site('a')}')));
    await t.pumpAndSettle();
    final campo = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    expect(t.widget<TextField>(campo).controller!.text, site('a'), reason: 'começa com o endereço atual');
    await t.tap(campo);
    await t.pump();
    await t.enterText(campo, site('b'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(Preferencias.atual.sitesListas, [stbBase, site('b')]);
    expect(Preferencias.atual.favoritosSites, {site('b')});
    expect(find.byKey(Key('site-${site('b')}')), findsOneWidget);
    expect(find.byKey(Key('site-${site('a')}')), findsNothing);
  });

  testWidgets('editar para um endereço inválido ou que já está guardado: avisa e não muda', (t) async {
    await montar(t);
    await juntar(t, site('a'));
    await t.tap(find.byKey(Key('editar-site-${site('a')}')));
    await t.pumpAndSettle();
    final campo = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await t.tap(campo);
    await t.pump();
    await t.enterText(campo, stbBase);
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Esse site já está guardado.'), findsOneWidget);
    await t.enterText(campo, '');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Escreva o endereço do site (por exemplo https://blog.exemplo.pt).'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(Preferencias.atual.sitesListas, [stbBase, site('a')]);
  });

  testWidgets('remover um site, com «Desfazer»', (t) async {
    await montar(t);
    await juntar(t, site('a'));
    await t.tap(find.byKey(Key('favorito-site-${site('a')}')));
    await t.tap(find.byKey(Key('remover-site-${site('a')}')));
    await t.pump();
    expect(find.byKey(Key('site-${site('a')}')), findsNothing);
    expect(Preferencias.atual.sitesListas, [stbBase]);
    expect(Preferencias.atual.favoritosSites, isEmpty);
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('Desfazer'));
    await t.pump(const Duration(milliseconds: 600));
    expect(Preferencias.atual.sitesListas, [stbBase, site('a')]);
    expect(Preferencias.atual.favoritosSites, {site('a')}, reason: 'volta como estava, favorito incluído');
  });

  testWidgets('«Todos os favoritos» lê cada site e junta tudo, sem duplicar', (t) async {
    await montar(t);
    await juntar(t, site('a'));
    await juntar(t, site('b'));
    expect(find.textContaining('Todos os favoritos'), findsNothing, reason: 'só com dois ou mais favoritos');
    await t.tap(find.byKey(Key('favorito-site-${site('a')}')));
    await t.tap(find.byKey(Key('favorito-site-${site('b')}')));
    await t.pump();
    // os favoritos passam para cima
    expect(t.getTopLeft(find.byKey(Key('site-${site('a')}'))).dy,
        lessThan(t.getTopLeft(find.byKey(const Key('site-$stbBase'))).dy));
    await t.tap(find.text('Todos os favoritos (2)'));
    await t.pump();
    await procurar(t);
    expect(srv.pedidos.map((p) => p.uri.path).toSet(), containsAll(['/a', '/b']));
    expect(area.listas.map((l) => l.conta.endereco).toSet(), {'http://a.tv', 'http://b.tv'});
    expect(area.listas, hasLength(2));
    expect({for (final l in area.listas) l.origem?.tipo.name}, {'site'});
  });

  testWidgets('um endereço escrito e ainda não junto: «Procurar e juntar» junta-o e lê-o', (t) async {
    await montar(t);
    final campo = find.widgetWithText(TextField, 'Juntar um site');
    await t.tap(campo);
    await t.pump();
    await t.enterText(campo, site('a'));
    await procurar(t);
    expect(Preferencias.atual.sitesListas, [stbBase, site('a')]);
    expect(area.listas.single.conta.endereco, 'http://a.tv');
  });
}
