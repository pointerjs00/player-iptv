import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/nova_versao.dart';
import 'package:player_iptv/dados/novidades.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/edicao.dart';
import 'package:player_iptv/idioma/ingles.dart';
import 'package:player_iptv/tarefas/servico_tarefas.dart';
import 'package:player_iptv/ui/definicoes/tela_definicoes.dart';
import 'package:player_iptv/ui/design/componentes.dart';
import 'package:player_iptv/ui/gestor/indicador_atividade.dart';
import 'package:player_iptv/ui/gestor/tela_gestor.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/verificar/servico.dart';

/// A edição de partilha não traz nada pessoal: nem o leitor do blog do stbstalker, nem sites ou canais
/// do Telegram por omissão (as listas de um site e do Telegram existem, vazias). Estes testes só
/// correm com `flutter test --dart-define=PARTILHA=true test/edicao` (o empacotar.py fá-lo antes
/// de construir essa edição); na edição completa o stbstalker é testado nos outros testes.
void main() {
  const soNaPartilha = edicaoPartilha ? null : 'só na edição de partilha (--dart-define=PARTILHA=true)';

  test('a edição completa é a omissão', () {
    expect(edicaoPartilha, const bool.fromEnvironment('PARTILHA'));
  });

  group('edição de partilha', () {
    late Directory pasta;
    setUp(() => pasta = Directory.systemTemp.createTempSync('partilha'));
    tearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });

    testWidgets('o Gestor tem as listas de um site e do Telegram, vazias e sem o stbstalker', (t) async {
      t.view.physicalSize = const Size(1200, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      late Biblioteca bib;
      late AreaGestor area;
      await t.runAsync(() async {
        bib = await Biblioteca.abrir(pasta);
        area = await AreaGestor.abrir(pasta);
      });
      final tarefas = ServicoTarefas();
      addTearDown(tarefas.dispose);
      await t.pumpWidget(MaterialApp(
          theme: temaApp(),
          home: Scaffold(
              body: TelaGestor(biblioteca: bib, area: area, servico: ServicoVerificacao(bib, colecao: area), tarefas: tarefas))));
      await t.pump();
      expect(find.textContaining('stbstalker'), findsNothing);
      expect(find.text('Ficheiros, texto, sites, Telegram ou de Ver TV'), findsOneWidget);

      await t.tap(find.descendant(of: find.byType(CartaoModerno), matching: find.text('Importar')));
      await t.pumpAndSettle();
      expect(find.text('Ficheiros'), findsWidgets);
      expect(find.text('Adicionar lista'), findsWidgets);
      expect(find.text('De Ver TV'), findsWidgets);
      expect(find.text('Listas de um site'), findsWidgets);
      expect(find.text('Listas do Telegram'), findsWidgets);
      expect(find.textContaining('stbstalker'), findsNothing);

      // os sites e os canais começam vazios: cada um junta os seus
      await t.tap(find.text('Listas de um site').first);
      await t.pumpAndSettle();
      expect(find.text('Ainda não há sites guardados: junte um em baixo.'), findsOneWidget);
      expect(find.textContaining('stbstalker'), findsNothing);
      await t.tap(find.text('Listas do Telegram').first);
      await t.pumpAndSettle();
      expect(find.text('Ainda não há canais guardados: junte um em baixo.'), findsOneWidget);
      expect(find.textContaining('michelstv4'), findsNothing);
    }, skip: soNaPartilha != null);

    test('as preferências de uma instalação nova não têm sites nem canais', () async {
      final p = await Preferencias.abrir(pasta);
      expect(p.sitesListas, isEmpty);
      expect(p.canaisTelegram, isEmpty);
      expect(sitesListasOmissao, isEmpty);
      expect(canaisTelegramOmissao, isEmpty);
    }, skip: soNaPartilha);

    test('os canais e os sites que o utilizador junta ficam guardados', () async {
      final p = await Preferencias.abrir(pasta);
      p
        ..juntarCanalTelegram('um_canal')
        ..alternarFavoritoTelegram('um_canal')
        ..juntarSiteListas('https://blog.exemplo.pt/');
      await p.guardar();
      final outra = await Preferencias.abrir(pasta);
      expect(outra.canaisTelegram, ['um_canal']);
      expect(outra.favoritosTelegram, {'um_canal'});
      expect(outra.sitesListas, ['https://blog.exemplo.pt/']);
    }, skip: soNaPartilha);

    test('o indicador da atividade ignora uma tarefa com o título do stbstalker', () async {
      final bib = await Biblioteca.abrir(pasta);
      final tarefas = ServicoTarefas();
      addTearDown(tarefas.dispose);
      tarefas.iniciar('$tituloTarefaStb · hoje', (p) => Future<String>.delayed(const Duration(days: 1), () => ''));
      final texto = IndicadorAtividade.texto(ServicoVerificacao(bib), tarefas);
      expect(texto, isNot(contains('stbstalker')));
      expect(texto, '1 tarefa a decorrer');
    }, skip: soNaPartilha);

    test('as traduções do stbstalker e do canal por omissão não estão no pacote; as do Telegram sim', () {
      expect(textosIngles.keys.where((k) => k.contains('stbstalker') || k.contains('michelstv4')), isEmpty);
      expect(textosIngles.keys, contains('Listas do Telegram'));
      expect(textosIngles.keys, contains('Listas de um site'));
    }, skip: soNaPartilha);

    testWidgets('não há «Jogos» nas Definições, mesmo com as preferências dos jogos', (t) async {
      t.view.physicalSize = const Size(1200, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      late Biblioteca bib;
      late AreaGestor area;
      late Preferencias prefs;
      late PreferenciasJogos jogos;
      await t.runAsync(() async {
        bib = await Biblioteca.abrir(pasta);
        area = await AreaGestor.abrir(pasta);
        prefs = await Preferencias.abrir(pasta);
        jogos = await PreferenciasJogos.abrir(pasta);
      });
      await t.pumpWidget(MaterialApp(
          theme: temaApp(),
          home: Scaffold(body: TelaDefinicoes(biblioteca: bib, area: area, preferencias: prefs, jogos: jogos))));
      await t.pump();
      expect(find.text('Ligação'), findsOneWidget);
      expect(find.text('Jogos'), findsNothing);
    }, skip: soNaPartilha != null);

    testWidgets('não procura versões novas: sem «Procurar atualizações» nas Definições', (t) async {
      t.view.physicalSize = const Size(1200, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      late Biblioteca bib;
      late AreaGestor area;
      late Preferencias prefs;
      await t.runAsync(() async {
        bib = await Biblioteca.abrir(pasta);
        area = await AreaGestor.abrir(pasta);
        prefs = await Preferencias.abrir(pasta);
      });
      await t.pumpWidget(MaterialApp(
          theme: temaApp(), home: Scaffold(body: TelaDefinicoes(biblioteca: bib, area: area, preferencias: prefs))));
      await t.pump();
      await t.tap(find.text('Sobre e licenças'));
      await t.pump();
      expect(find.text('Ver novidades'), findsOneWidget);
      expect(find.text('Procurar atualizações'), findsNothing);
    }, skip: soNaPartilha != null);

    test('sem o endereço das versões novas, nem procura nem avisa', () async {
      expect(enderecoReleases, isEmpty);
      var pedidos = 0;
      Future<String> obter(Uri _) async {
        pedidos++;
        return '[]';
      }

      expect(await procurarVersao(atual: '1.0.0', obter: obter), isA<SemResposta>());
      expect(await novaVersaoPorAvisar(pasta, atual: '1.0.0', obter: obter), isNull);
      expect(pedidos, 0);
    }, skip: soNaPartilha);

    test('as novidades não falam de atualizar dentro da app', () {
      final textos = [for (final n in historicoNovidades) ...n.itens];
      expect(textos.where((s) => s.contains('Procurar atualizações') || s.contains('versão nova')), isEmpty);
    }, skip: soNaPartilha);
  });
}
