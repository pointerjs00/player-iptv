import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/tela_conteudo.dart';
import 'package:player_iptv/ui/design/barra_teclas.dart';
import 'package:player_iptv/ui/design/design.dart';

import 'ajuda_dpad.dart';

/// A pesquisa da lista aberta: um campo só, na lista inteira (canais, programas e grupos).

// 20 + 11 canais com "Desp" no nome, e dois que não têm
final _conteudo = ConteudoLista(['Desporto', 'Desporto Internacional', 'Notícias'], [
  for (var i = 1; i <= 20; i++) Canal(id: 'd$i', nome: 'Desporto $i', grupo: 'Desporto', numero: 200 + i),
  for (var i = 1; i <= 11; i++)
    Canal(id: 'i$i', nome: 'Desp. Mundo $i', grupo: 'Desporto Internacional', numero: 300 + i),
  const Canal(id: 'n1', nome: 'Notícias 1', grupo: 'Notícias', numero: 401),
  const Canal(id: 'n2', nome: 'Notícias 2', grupo: 'Notícias', numero: 402),
]);

final _pesquisa = find.byKey(const Key('pesquisa-canais'));
final _achados = find.byKey(const Key('grupos-encontrados'));
final _grupos = find.byKey(const Key('lista-grupos'));
final _canais = find.byKey(const Key('lista-canais'));
final _fila = find.byKey(const Key('fila-grupos'));

/// O texto do ListTile (canal ou grupo) com o foco.
String? _focado() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  final tile = ctx?.widget is ListTile ? ctx!.widget as ListTile : ctx?.findAncestorWidgetOfExactType<ListTile>();
  final t = tile?.title;
  return t is Text ? (t.data ?? t.textSpan?.toPlainText()) : null;
}

/// Os nomes nos ListTiles de uma coluna (os construídos).
List<String> _nomes(WidgetTester t, Finder coluna) => [
      for (final e in find.descendant(of: coluna, matching: find.byType(ListTile)).evaluate())
        if ((e.widget as ListTile).title case final Text x) x.data ?? x.textSpan!.toPlainText(),
    ];

bool _noCampo(WidgetTester t, Finder campo) =>
    t.widget<EditableText>(find.descendant(of: campo, matching: find.byType(EditableText))).focusNode.hasPrimaryFocus;

bool _naPesquisa(WidgetTester t) => _noCampo(t, _pesquisa);

String _texto(WidgetTester t, Finder campo) =>
    t.widget<TextField>(find.descendant(of: campo, matching: find.byType(TextField))).controller!.text;

void main() {
  late Directory pasta;
  late Biblioteca bib;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('conteudo-pesquisa');
    bib = await Biblioteca.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  /// Espera (em tempo real, até 60 s) que `pronto` seja verdade. Ler 100 mil canais do disco
  /// demora bem mais com todos os testes em paralelo do que sozinho: um tempo fixo falhava.
  Future<void> esperar(WidgetTester t, bool Function() pronto) async {
    for (var i = 0; i < 600 && !pronto(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
  }

  bool comCanais() => find.descendant(of: _canais, matching: find.byType(ListTile)).evaluate().isNotEmpty;

  /// A lista aberta por cima de um ecrã "base" (para o Voltar ter para onde ir).
  Future<Lista> abrir(WidgetTester t,
      {ConteudoLista? conteudo, double largura = 960, double altura = 540, List<String> favoritos = const [], String? esconder}) async {
    ecraTvTeste(t, largura: largura, altura: altura);
    await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, conteudo ?? _conteudo);
      for (final f in favoritos) {
        await bib.alternarFavorito(bib.listas.single.id, f);
      }
      if (esconder != null) await bib.esconderGrupo(bib.listas.single.id, esconder, true);
    });
    final l = bib.listas.single;
    await t.runAsync(() async {
      await t.pumpWidget(appTeste(const Scaffold(body: Text('base'))));
      Navigator.of(t.element(find.text('base'))).push(MaterialPageRoute<void>(
          builder: (_) => TelaConteudo(biblioteca: bib, lista: l, abrir: (c, i) => null)));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    // sem carregador duas vezes seguidas, com meio segundo entre elas: com a máquina carregada há
    // um instante, antes de o carregador aparecer, em que nenhum dos dois está no ecrã
    bool semCarregador() => find.byType(EsqueletoBrilho).evaluate().isEmpty && find.byType(CarregadorCanais).evaluate().isEmpty;
    for (var vez = 0; vez < 2; vez++) {
      await esperar(t, semCarregador);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await t.pump();
    }
    await esperar(t, semCarregador);
    await t.pumpAndSettle();
    return l;
  }

  Future<void> escrever(WidgetTester t, String texto) async {
    await t.tap(_pesquisa);
    await t.pump();
    await t.enterText(_pesquisa, texto);
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
  }

  /// A pesquisa encontrou `n` canais (0 = o aviso no lugar da lista).
  void resultados(WidgetTester t, int n) {
    expect(t.widget<Text>(find.byKey(const Key('titulo-canais'))).data, 'Resultados');
    if (n == 0) {
      expect(_canais, findsNothing);
    } else {
      expect(find.textContaining(RegExp('(^| de )$n( canais)?\$')).hitTestable(), findsWidgets);
    }
  }

  void semPesquisa(WidgetTester t) {
    expect(_texto(t, _pesquisa), '');
    expect(find.text('Resultados'), findsNothing);
  }

  /// A tecla Voltar do comando (o simulador não tem tecla física para o goBack: usa-se a do Esc).
  Future<void> voltar(WidgetTester t) async {
    await t.sendKeyEvent(LogicalKeyboardKey.goBack, physicalKey: PhysicalKeyboardKey.escape);
    await t.pumpAndSettle();
  }

  /// Põe o foco na linha (grupo ou canal) com este texto.
  Future<void> focar(WidgetTester t, String texto) async {
    final noGrupo = find.descendant(of: _grupos, matching: find.text(texto));
    final f = noGrupo.evaluate().isNotEmpty ? noGrupo : find.descendant(of: _canais, matching: find.text(texto));
    Focus.of(t.element(f.first)).requestFocus();
    await t.pumpAndSettle();
    expect(_focado(), texto);
  }

  for (final largura in [1100.0, 1800.0]) {
    testWidgets('a $largura px, a pesquisa e o ⋮ ficam por cima dos canais, à esquerda da imagem', (t) async {
      await abrir(t, largura: largura, altura: 900);
      final menu = t.getRect(find.byKey(const Key('menu-lista-aberta')));
      final canais = t.getRect(_canais);
      expect(t.getRect(_pesquisa).right, lessThanOrEqualTo(menu.left));
      expect(menu.right, closeTo(canais.right, 1));
      expect(menu.right, lessThanOrEqualTo(t.getRect(find.byKey(const Key('destaque-lista'))).left + 1));
    });
  }

  testWidgets('um campo só: canal, programa ou grupo', (t) async {
    await abrir(t);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Procurar canal, programa ou grupo'), findsOneWidget);
    expect(t.getRect(_pesquisa).bottom, lessThanOrEqualTo(t.getRect(_canais).top + 1));
    expect(t.getRect(_grupos).right, lessThanOrEqualTo(t.getRect(_pesquisa).left + 1));
  });

  testWidgets('os grupos encontrados aparecem em botões, com a parte encontrada realçada; escolher um abre-o', (t) async {
    await abrir(t);
    expect(_achados, findsNothing);
    await escrever(t, 'desp');
    final internacional = find.descendant(of: _achados, matching: find.text('Desporto Internacional'));
    expect(find.descendant(of: _achados, matching: find.text('Desporto')), findsOneWidget);
    expect(find.descendant(of: _achados, matching: find.text('Notícias')), findsNothing);
    final partes = (t.widget<Text>(internacional).textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(partes.firstWhere((p) => p.text == 'Desp').style?.color, Tokens.anelFoco);
    await t.tap(internacional);
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(_achados, findsNothing);
    expect(t.widget<Text>(find.byKey(const Key('titulo-canais'))).data, 'Desporto Internacional');
    expect(_nomes(t, _canais).first, 'Desp. Mundo 1');
  });

  testWidgets('com grupos e canais encontrados, os canais têm um título; só com canais, não', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    expect(find.descendant(of: _canais, matching: find.text('Canais')), findsOneWidget);
    await escrever(t, 'mundo');
    expect(_achados, findsNothing);
    expect(find.descendant(of: _canais, matching: find.text('Canais')), findsNothing);
    resultados(t, 11);
  });

  testWidgets('só com grupos encontrados, ↓ vai ao primeiro e o texto não diz que não há nada', (t) async {
    await abrir(t);
    await escrever(t, 'internac');
    resultados(t, 0);
    expect(find.text('Nenhum canal.'), findsOneWidget);
    await voltar(t); // acaba de escrever
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    expect(textosFocados(), contains('Desporto Internacional'));
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(_nomes(t, _canais).first, 'Desp. Mundo 1');
  });

  testWidgets('pesquisar canais procura em todos os grupos e não mexe nos grupos', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    resultados(t, 31);
    expect(_nomes(t, _grupos), ['Todos os canais', 'Desporto', 'Desporto Internacional', 'Notícias']);
    // o resultado todo, com scroll: o último canal encontrado alcança-se
    await t.scrollUntilVisible(find.text('Desp. Mundo 11'), 300, scrollable: find.descendant(
        of: _canais, matching: find.byType(Scrollable)));
    expect(find.text('Desp. Mundo 11'), findsOneWidget);
    expect(find.text('Notícias 1'), findsNothing);
    // o número do canal também encontra
    await escrever(t, '402');
    resultados(t, 1);
    expect(find.descendant(of: _canais, matching: find.text('Notícias 2')), findsOneWidget);
  });

  testWidgets('OK num grupo com a pesquisa de canais ativa limpa a pesquisa e abre o grupo', (t) async {
    await abrir(t);
    await escrever(t, 'internac');
    await voltar(t); // acaba de escrever
    await focar(t, 'Desporto Internacional');
    await teclaDpad(t, LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(find.descendant(of: _canais, matching: find.text('Desp. Mundo 1')), findsOneWidget);
    expect(find.text('Desporto 1'), findsNothing);
    expect(_focado(), 'Desporto Internacional');
  });

  testWidgets('Voltar com texto limpa a pesquisa dos canais; sem texto sai', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    // a escrever, o primeiro Voltar só fecha o teclado (no Android TV chega como "voltar" do sistema)
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    resultados(t, 31);
    // a barra de teclas diz o que fazem as teclas com texto na pesquisa
    expect(t.widget<BarraTeclas>(find.byType(BarraTeclas)).itens,
        [('↑', 'pesquisa'), ('OK', 'abrir'), ('Voltar', 'limpar')]);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(_texto(t, _pesquisa), '');
    expect(find.byType(TelaConteudo), findsOneWidget);
    // também com a tecla Voltar, e com o foco nos canais
    await escrever(t, 'desp');
    await voltar(t);
    await focar(t, 'Desporto 1');
    await voltar(t);
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(find.byType(TelaConteudo), findsOneWidget);
    // sem texto, sai
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(TelaConteudo), findsNothing);
    expect(find.text('base'), findsOneWidget);
  });

  testWidgets('Voltar com o foco num canal encontrado leva o foco ao 1.º canal do que fica à vista', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    await voltar(t); // acaba de escrever
    await focar(t, 'Desporto 3');
    await voltar(t); // limpa a pesquisa
    semPesquisa(t);
    // o foco não fica numa linha qualquer (outro canal na mesma posição): vai ao 1.º de «Todos os canais»
    expect(_focado(), 'Desporto 1', reason: textosFocados());
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '1 de 33');
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Desporto 2');
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '2 de 33');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Desporto 1');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(textosFocados(), contains('Ordem e filtros'));
  });

  testWidgets('Voltar com o foco num canal encontrado lá em baixo não perde o foco', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    await voltar(t);
    // a 25.ª linha dos resultados (a pesquisa só procura no grupo escolhido: os resultados nunca
    // têm mais linhas do que o que fica à vista depois de limpar)
    await t.scrollUntilVisible(find.text('Desp. Mundo 5'), 300,
        scrollable: find.descendant(of: _canais, matching: find.byType(Scrollable)));
    await focar(t, 'Desp. Mundo 5');
    await voltar(t);
    expect(_focado(), 'Desporto 1', reason: textosFocados());
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '1 de 33');
  });

  testWidgets('↑ no primeiro grupo vai à pesquisa; no primeiro canal, a «Ordem e filtros» e daí à pesquisa', (t) async {
    await abrir(t);
    // o foco começa no escolhido: «Todos os canais», a 1.ª linha
    expect(_focado(), 'Todos os canais');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_naPesquisa(t), isTrue, reason: 'da 1.ª linha: ${textosFocados()}');
    await focar(t, 'Desporto 1');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(textosFocados(), contains('Ordem e filtros'));
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_naPesquisa(t), isTrue, reason: 'do 1.º canal: ${textosFocados()}');
    // e ↓ volta ao canal
    await teclaDpad(t, LogicalKeyboardKey.arrowDown);
    expect(_focado(), 'Desporto 1', reason: textosFocados());
    // de um grupo que não é o primeiro, ↑ vai ao de cima (do 1.º grupo, a «Todos os canais»)
    await focar(t, 'Desporto Internacional');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Desporto');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Todos os canais');
    // com grupos encontrados, ↑ no 1.º canal passa por eles
    await escrever(t, 'desp');
    await voltar(t);
    await focar(t, 'Desporto 1');
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(find.descendant(of: _achados, matching: find.byWidget(FocusManager.instance.primaryFocus!.context!.widget)),
        findsOneWidget, reason: textosFocados());
  });

  testWidgets('no ecrã estreito os grupos vão numa fila, por baixo da pesquisa', (t) async {
    await abrir(t, largura: 400, altura: 800);
    expect(_pesquisa, findsOneWidget);
    expect(find.descendant(of: _fila, matching: find.text('Desporto')), findsOneWidget);
    final internacional = find.descendant(of: _fila, matching: find.text('Desporto Internacional'));
    await t.dragUntilVisible(internacional, _fila, const Offset(-60, 0));
    await escrever(t, 'desp');
    resultados(t, 31);
    // os chips continuam (a pesquisa é só dos canais) e ficam por cima dos canais
    expect(find.descendant(of: _fila, matching: find.text('Desporto Internacional')), findsOneWidget);
    expect(t.getRect(internacional).bottom,
        lessThanOrEqualTo(t.getRect(find.byKey(const Key('titulo-canais'))).top));
  });

  testWidgets('largo → estreito com pesquisa: o texto fica e o Voltar limpa-o', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    await voltar(t); // acaba de escrever
    t.view.physicalSize = const Size(400, 800);
    await t.pumpAndSettle();
    expect(_texto(t, _pesquisa), 'desp');
    resultados(t, 31);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    semPesquisa(t);
    expect(find.byType(TelaConteudo), findsOneWidget);
  });

  testWidgets('pesquisa numa lista de 100 mil canais (e 5000 grupos)', (t) async {
    // 1 em cada 10 no Desporto; os outros por 4999 grupos "Filmes N"
    final grande = ConteudoLista(['Desporto', for (var g = 0; g < 4999; g++) 'Filmes $g'], [
      for (var i = 0; i < 100000; i++)
        Canal(id: '$i', nome: i % 10 == 0 ? 'Desporto $i' : 'Filme $i',
            grupo: i % 10 == 0 ? 'Desporto' : 'Filmes ${i % 4999}'),
    ]);
    await abrir(t, conteudo: grande);
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 2))); // os nomes indexados
    await t.pump();
    await escrever(t, 'desp');
    // a indexação corre noutro isolate: com a máquina carregada (o conjunto todo) pode passar dos 2 s
    for (var i = 0; i < 60 && find.textContaining(' de 10000').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await t.pump();
    }
    resultados(t, 10000);
    // continua virtualizada: só se constroem as linhas à vista
    final lista = t.widget<ListView>(_canais);
    expect(lista.itemExtent, isNotNull);
    expect(find.descendant(of: _canais, matching: find.byType(ListTile)).evaluate().length, lessThan(40));
    // cada rebuild com pesquisa (aqui, pôr/tirar favoritos) não volta a percorrer os nomes
    for (var k = 0; k < 5; k++) {
      await t.tap(find.byTooltip(k.isEven ? 'Pôr nos favoritos' : 'Tirar dos favoritos').first);
      await t.pump();
    }
    expect(find.byTooltip('Tirar dos favoritos'), findsOneWidget);
    resultados(t, 10000);
    // entre 5000 grupos, os botões são só os quatro primeiros encontrados
    await escrever(t, 'filmes 12');
    expect(find.descendant(of: _achados, matching: find.text('Filmes 12')), findsOneWidget);
    expect(find.descendant(of: _achados, matching: find.byType(InkWell)), findsNWidgets(4));
    // Desporto 10, 100–190, 1000–1990 e 10000–19990
    await escrever(t, 'desporto 1');
    resultados(t, 1111);
    expect(find.descendant(of: _canais, matching: find.byType(ListTile)).evaluate().length, lessThan(40));
  });

  testWidgets('a ordem A–Z que chega com o foco num canal: o foco fica nesse canal, na nova posição', (t) async {
    // 6000 (indexados à parte); os nomes ao contrário: na ordem da lista o 3.º é «Canal 05997»
    final conteudo = ConteudoLista(['G'], [
      for (var i = 0; i < 6000; i++) Canal(id: '$i', nome: 'Canal ${(5999 - i).toString().padLeft(5, '0')}', grupo: 'G'),
    ]);
    final l = await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, conteudo);
      await bib.definirOrdem(bib.listas.single.id, OrdemCanais.az);
      return bib.listas.single;
    });
    // a ordem só chega quando o teste quiser
    final pronto = Completer<IndiceNomes>();
    List<String>? pedidos;
    ecraTvTeste(t, largura: 960, altura: 540);
    await t.runAsync(() async {
      await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: l!, abrir: (c, i) => null, indexar: (n) {
        pedidos = n;
        return pronto.future;
      })));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(find.text('A ordenar…'), findsOneWidget);
    expect(_nomes(t, _canais).take(3), ['Canal 05999', 'Canal 05998', 'Canal 05997']);
    await focar(t, 'Canal 05997');
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '3 de 6000');

    pronto.complete(indexarNomes(pedidos!));
    await t.pumpAndSettle();
    expect(find.text('A ordenar…'), findsNothing);
    expect(_focado(), 'Canal 05997', reason: textosFocados());
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '5998 de 6000');
    // o ↑ sobe uma linha (não vai à pesquisa)
    await teclaDpad(t, LogicalKeyboardKey.arrowUp);
    expect(_focado(), 'Canal 05996');
    expect(t.widget<Text>(find.byKey(const Key('contador-canais'))).data, '5997 de 6000');
  });

  testWidgets('a ordem A–Z que chega sem o foco nos canais não mexe no foco', (t) async {
    final conteudo = ConteudoLista(['G'], [
      for (var i = 0; i < 6000; i++) Canal(id: '$i', nome: 'Canal ${(5999 - i).toString().padLeft(5, '0')}', grupo: 'G'),
    ]);
    final l = await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, conteudo);
      await bib.definirOrdem(bib.listas.single.id, OrdemCanais.az);
      return bib.listas.single;
    });
    final pronto = Completer<IndiceNomes>();
    List<String>? pedidos;
    ecraTvTeste(t, largura: 960, altura: 540);
    await t.runAsync(() async {
      await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: l!, abrir: (c, i) => null, indexar: (n) {
        pedidos = n;
        return pronto.future;
      })));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(_focado(), 'Todos os canais');
    pronto.complete(indexarNomes(pedidos!));
    await t.pumpAndSettle();
    expect(_focado(), 'Todos os canais');
    expect(_nomes(t, _canais).first, 'Canal 00000');
  });

  testWidgets('100 mil canais em A–Z: o 1.º frame mostra os canais e, já ordenados, ficam A–Z', (t) async {
    // os nomes ao contrário: na ordem da lista o primeiro é «Canal 99999»
    final grande = ConteudoLista(['G'], [
      for (var i = 0; i < 100000; i++)
        Canal(id: '$i', nome: 'Canal ${(99999 - i).toString().padLeft(5, '0')}', grupo: 'G'),
    ]);
    final l = await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, grande);
      await bib.definirOrdem(bib.listas.single.id, OrdemCanais.az);
      return bib.listas.single;
    });
    ecraTvTeste(t, largura: 960, altura: 540);
    await t.runAsync(() async {
      await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: l!, abrir: (c, i) => null)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    await esperar(t, comCanais);
    // o primeiro frame com canais já tem a lista (ordenada ou ainda pela ordem original)
    expect(find.descendant(of: _canais, matching: find.byType(ListTile)), findsWidgets);
    // a ordem é feita num isolate: espera-se por ela (com todos os testes em paralelo pode
    // demorar mais do que sozinho), até 20 s
    for (var i = 0; i < 40; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await t.pump();
      if (find.text('A ordenar…').evaluate().isEmpty && _nomes(t, _canais).first == 'Canal 00000') break;
    }
    await t.pumpAndSettle();
    expect(_nomes(t, _canais).take(3), ['Canal 00000', 'Canal 00001', 'Canal 00002']);
    expect(find.text('A ordenar…'), findsNothing);
    // o grupo também (com as posições já ordenadas)
    await t.tap(find.descendant(of: _grupos, matching: find.text('G')));
    await t.pumpAndSettle();
    expect(_nomes(t, _canais).first, 'Canal 00000');
  });

  testWidgets('na TV, «A ordenar…» e «1 de 100000» cabem no cabeçalho', (t) async {
    final grande = ConteudoLista(['G'], [
      for (var i = 0; i < 100000; i++) Canal(id: '$i', nome: 'Canal $i', grupo: 'G'),
    ]);
    final l = await t.runAsync(() async {
      await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
      await bib.guardarCanais(bib.listas.single.id, grande);
      await bib.definirOrdem(bib.listas.single.id, OrdemCanais.az);
      return bib.listas.single;
    });
    ecraTvTeste(t, largura: 960, altura: 540);
    // a ordem A–Z nunca fica pronta: o cabeçalho fica com «A ordenar…»
    final nunca = Completer<IndiceNomes>();
    await t.runAsync(() async {
      await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: l!, abrir: (c, i) => null,
          indexar: (_) => nunca.future)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    await esperar(t, comCanais);
    expect(find.text('A ordenar…'), findsOneWidget);
    expect(find.text('1 de 100000'), findsOneWidget);
    expect(t.takeException(), isNull, reason: 'nada transborda');
  });

  Finder naFila(String texto) => find.descendant(of: _fila, matching: find.text(texto));

  bool chipEscolhido(WidgetTester t, String texto) =>
      t
          .widget<Semantics>(find
              .ancestor(of: naFila(texto), matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.button == true))
              .first)
          .properties
          .selected ==
      true;

  group('a pesquisa é na lista inteira, com qualquer grupo escolhido', () {
    testWidgets('ao abrir, «Todos os canais» está escolhido (com o foco)', (t) async {
      await abrir(t);
      expect(_nomes(t, _grupos).first, 'Todos os canais');
      expect(_focado(), 'Todos os canais', reason: textosFocados());
      final todos = t.widget<ListTile>(find.ancestor(
          of: find.descendant(of: _grupos, matching: find.text('Todos os canais')), matching: find.byType(ListTile)));
      expect(todos.selected, isTrue);
      expect(todos.trailing, isA<Row>());
      expect(find.descendant(of: _grupos, matching: find.text('33')), findsOneWidget, reason: 'o total dos canais');
      // os canais de todos os grupos
      expect(find.descendant(of: _canais, matching: find.text('Desporto 1')), findsOneWidget);
    });

    testWidgets('com «Desporto» escolhido encontra também nos outros; ao limpar, volta a «Desporto»', (t) async {
      await abrir(t);
      await t.tap(find.descendant(of: _grupos, matching: find.text('Desporto')));
      await t.pumpAndSettle();
      await escrever(t, '1');
      // Desporto 1, 10–19; Desp. Mundo 1, 10, 11; Notícias 1
      resultados(t, 15);
      // nenhum grupo fica marcado: os resultados não são de nenhum
      expect(t.widgetList<ListTile>(find.descendant(of: _grupos, matching: find.byType(ListTile))).where((l) => l.selected),
          isEmpty);
      await escrever(t, '401');
      resultados(t, 1);
      await voltar(t);
      await voltar(t);
      semPesquisa(t);
      expect(t.widget<Text>(find.byKey(const Key('titulo-canais'))).data, 'Desporto');
      expect(find.text('1 de 20'), findsOneWidget);
    });

    testWidgets('com Favoritos escolhido encontra também os que não são favoritos', (t) async {
      await abrir(t, favoritos: ['d1', 'd12', 'i1', 'n2']);
      // abre em «Todos os canais», mesmo com favoritos
      expect(_focado(), 'Todos os canais');
      await t.tap(find.descendant(of: _grupos, matching: find.text('Favoritos')));
      await t.pumpAndSettle();
      expect(find.text('1 de 4'), findsOneWidget);
      await escrever(t, '1');
      resultados(t, 15);
    });

    testWidgets('no ecrã estreito o 1.º da fila é «Todos» e tira a escolha do grupo', (t) async {
      await abrir(t, largura: 400, altura: 800);
      expect(t.widget<Text>(find.descendant(of: _fila, matching: find.byType(Text)).first).data, 'Todos');
      expect(chipEscolhido(t, 'Todos'), isTrue);
      await t.tap(naFila('Desporto'));
      await t.pumpAndSettle();
      expect(chipEscolhido(t, 'Todos'), isFalse);
      expect(chipEscolhido(t, 'Desporto'), isTrue);
      await escrever(t, '1');
      resultados(t, 15);
      expect(chipEscolhido(t, 'Desporto'), isFalse, reason: 'a pesquisa é em toda a lista');
      await t.dragUntilVisible(naFila('Todos'), _fila, const Offset(60, 0));
      await t.pumpAndSettle();
      await t.tap(naFila('Todos'));
      await t.pumpAndSettle();
      expect(chipEscolhido(t, 'Todos'), isTrue);
      await escrever(t, '1');
      resultados(t, 15);
    });

    testWidgets('atualizar a lista sem o grupo escolhido volta a «Todos os canais»', (t) async {
      ecraTvTeste(t, largura: 960, altura: 540);
      await t.runAsync(() async {
        await bib.adicionar([Importada(contaDeLinha('http://x.com/l.m3u')!)]);
        await bib.guardarCanais(bib.listas.single.id, _conteudo);
      });
      final novo = ConteudoLista(['Desporto'], [
        for (var i = 1; i <= 3; i++) Canal(id: 'd$i', nome: 'Desporto $i', grupo: 'Desporto'),
      ]);
      await t.runAsync(() async {
        await t.pumpWidget(appTeste(TelaConteudo(biblioteca: bib, lista: bib.listas.single, abrir: (c, i) => null,
            abrirLista: (c, {cancelamento, aviso}) async => novo)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: _grupos, matching: find.text('Notícias')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('menu-lista-aberta')));
      await t.pumpAndSettle();
      await t.tap(find.text('Atualizar canais'));
      await t.pump();
      // a gravação da cache é IO real: pumps pelo meio até o loader fechar
      for (var i = 0; i < 40 && find.text('A atualizar os canais').evaluate().isNotEmpty || i == 0; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pumpAndSettle();
      expect(find.descendant(of: _grupos, matching: find.text('Notícias')), findsNothing);
      // a linha e o cabeçalho
      expect(find.text('Todos os canais'), findsNWidgets(2));
      expect(find.text('1 de 3'), findsOneWidget);
    });

    testWidgets('tirar o último favorito com Favoritos escolhido e pesquisa: ao limpar fica «Todos os canais»', (t) async {
      await abrir(t, favoritos: ['d1']);
      await t.tap(find.descendant(of: _grupos, matching: find.text('Favoritos')));
      await t.pumpAndSettle();
      await escrever(t, 'desporto');
      resultados(t, 20);
      await t.tap(find.byTooltip('Tirar dos favoritos'));
      await t.pumpAndSettle();
      expect(find.descendant(of: _grupos, matching: find.text('Favoritos')), findsNothing);
      resultados(t, 20);
      await voltar(t);
      if (_texto(t, _pesquisa).isNotEmpty) await voltar(t);
      semPesquisa(t);
      expect(find.text('1 de 33'), findsOneWidget);
    });
  });

  testWidgets('← sai logo, mesmo com texto na pesquisa', (t) async {
    await abrir(t);
    await escrever(t, 'desp');
    await t.tap(find.byTooltip('Voltar ao Início'));
    await t.pumpAndSettle();
    expect(find.byType(TelaConteudo), findsNothing);
    expect(find.text('base'), findsOneWidget);
  });

  group('confirmar a pesquisa leva o foco ao 1.º resultado', () {
    // a ação «Concluído/Pesquisar» do teclado no ecrã chega por testTextInput.receiveAction
    Future<void> escreverSem(WidgetTester t, Finder campo, String texto) async {
      await t.tap(campo);
      await t.pump();
      await t.enterText(campo, texto);
      await t.pump();
    }

    testWidgets('confirmar com resultados foca o 1.º canal; sem, fica no campo', (t) async {
      await abrir(t);
      await escreverSem(t, _pesquisa, 'desp. mundo');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(_focado(), 'Desp. Mundo 1', reason: textosFocados());
      await escreverSem(t, _pesquisa, 'zzz');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(_naPesquisa(t), isTrue);
    });

    testWidgets('confirmar logo a seguir a escrever (antes dos 150 ms) já usa o texto todo', (t) async {
      await abrir(t);
      await escreverSem(t, _pesquisa, '402');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(_focado(), 'Notícias 2', reason: textosFocados());
    });

    testWidgets('escrever letra a letra não move o foco', (t) async {
      await abrir(t);
      await escrever(t, 'desp');
      expect(_naPesquisa(t), isTrue);
    });

    testWidgets('Enter físico, já a escrever, confirma', (t) async {
      await abrir(t);
      await escreverSem(t, _pesquisa, 'desp. mundo');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(_focado(), 'Desp. Mundo 1', reason: textosFocados());
      await escreverSem(t, _pesquisa, 'zzz');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(_naPesquisa(t), isTrue);
    });

    testWidgets('no ecrã estreito, confirmar a pesquisa foca o 1.º canal', (t) async {
      await abrir(t, largura: 400, altura: 800);
      await escreverSem(t, _pesquisa, 'notic');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(_focado(), 'Notícias 1', reason: textosFocados());
    });

    testWidgets('← na pesquisa (só de leitura) vai ao grupo escolhido', (t) async {
      await abrir(t);
      await teclaDpad(t, LogicalKeyboardKey.arrowUp); // de «Todos os canais» à pesquisa
      expect(_naPesquisa(t), isTrue);
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(_focado(), 'Todos os canais', reason: textosFocados());
    });

    testWidgets('a escrever, ← só sai do campo com o cursor no início', (t) async {
      await abrir(t);
      await escreverSem(t, _pesquisa, 'abc');
      for (var i = 0; i < 3; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pumpAndSettle();
        expect(_naPesquisa(t), isTrue);
      }
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(_naPesquisa(t), isFalse, reason: textosFocados());
    });

    testWidgets('no ecrã estreito, ← na pesquisa não salta para lado nenhum', (t) async {
      await abrir(t, largura: 400, altura: 800);
      await t.tap(_pesquisa);
      await t.pumpAndSettle();
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(_naPesquisa(t), isTrue, reason: textosFocados());
    });
  });
}
