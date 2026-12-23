import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/copia_seguranca.dart';
import 'package:player_iptv/dados/guardar_ficheiro.dart';
import 'package:player_iptv/dados/novidades.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/desporto/preferencias_jogos.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/protocolos/protocolo.dart';
import 'package:player_iptv/rede/http.dart';
import 'package:player_iptv/ui/definicoes/linha_opcao.dart';
import 'package:player_iptv/ui/definicoes/miniatura_formato.dart';
import 'package:player_iptv/ui/definicoes/opcao.dart';
import 'package:player_iptv/ui/definicoes/opcoes.dart';
import 'package:player_iptv/ui/definicoes/tela_definicoes.dart';
import 'package:player_iptv/ui/design/design.dart';
import 'package:player_iptv/ui/design/escala_interface.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/verificar/estado.dart';
import 'package:player_iptv/verificar/servico.dart';
import 'package:player_iptv/verificar/verificador.dart';

import 'ajuda_dpad.dart';

/// A linha de uma opção.
Finder _op(String chave) => find.byKey(ValueKey(chave));

/// Uma categoria na lista, pelo nome.
Finder _cat(String nome) =>
    find.byKey(ValueKey('categoria-${CategoriaDefinicoes.values.firstWhere((c) => c.titulo == nome).name}'));

/// A app na TV: a casca, a 80 %.
Widget _naCasca(Preferencias p, Widget definicoes) => MaterialApp(
    theme: temaApp(),
    builder: (_, c) => TemaConformeRealce(child: EscalaInterface(escala: escalaCompacto, child: c!)),
    home: TelaPrincipal(
        inicial: Seccao.definicoes, verTv: const SizedBox(), gestor: const SizedBox(), definicoes: definicoes));

/// Fica preso até ao fim do teste: o serviço continua ocupado.
class _Preso extends Verificador {
  final _nunca = Completer<void>();

  @override
  Future<ResultadoVerificacao> verificarComLimite(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso, Duration? limite}) async {
    await _nunca.future;
    return const ResultadoVerificacao(EstadoV.funciona, 'ok');
  }
}

void main() {
  late Directory pasta;
  late Biblioteca bib;
  late AreaGestor area;
  late Preferencias prefs;
  late PreferenciasJogos jogos;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('defs');
    bib = await Biblioteca.abrir(pasta);
    area = await AreaGestor.abrir(pasta);
    prefs = await Preferencias.abrir(pasta);
    jogos = await PreferenciasJogos.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  TelaDefinicoes tela(
          {bool android = false,
          EscolherCopia? escolher,
          Future<ResultadoGuardar> Function(String, List<int>)? guardar,
          ServicoVerificacao? servico}) =>
      TelaDefinicoes(
          biblioteca: bib, area: area, preferencias: prefs, jogos: jogos, android: android, escolherCopia: escolher,
          guardarCopia: guardar, servico: servico);

  Future<void> abrir(WidgetTester t,
      {bool android = false,
      EscolherCopia? escolher,
      Future<ResultadoGuardar> Function(String, List<int>)? guardar,
      ServicoVerificacao? servico}) async {
    t.view.physicalSize = const Size(1200, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // no computador há «Tamanho da interface»
    debugDefaultTargetPlatformOverride = android ? null : TargetPlatform.windows;
    await t.pumpWidget(appTeste(tela(android: android, escolher: escolher, guardar: guardar, servico: servico)));
    await t.pump(const Duration(milliseconds: 400));
    debugDefaultTargetPlatformOverride = null;
  }

  Future<void> categoria(WidgetTester t, String nome) async {
    await t.tap(_cat(nome));
    await t.pumpAndSettle();
  }

  Future<void> carregar(WidgetTester t, String chave) async {
    await t.ensureVisible(_op(chave));
    await t.tapAt(t.getTopLeft(_op(chave)) + const Offset(40, 24));
    await t.pumpAndSettle();
  }

  Future<void> procurar(WidgetTester t, String texto) async {
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.enterText(find.byType(TextField), texto);
    await t.pumpAndSettle();
  }

  /// Os títulos das opções à vista, de cima para baixo.
  List<String> titulos(WidgetTester t) => [for (final l in t.widgetList<LinhaOpcao>(find.byType(LinhaOpcao))) l.opcao.titulo];
  Finder valor(String chave, String texto) => find.descendant(of: _op(chave), matching: find.text(texto));

  /// O que uma categoria deve mostrar neste ecrã.
  List<Opcao> opcoes(BuildContext context, CategoriaDefinicoes c) => OpcoesDefinicoes(
      p: prefs, b: bib, jogos: jogos, android: true, mudar: (f) => f(), avisoPlayer: () => null,
      avisoListas: () => null, acoes: const AcoesDefinicoes()).de(context, c);

  /// O texto de uma cópia de segurança com uma lista.
  Future<String> copiaDeOutra(WidgetTester t) async => (await t.runAsync(() async {
        final o = await Biblioteca.abrir(Directory.systemTemp.createTempSync('defs2'));
        await o.adicionar([Importada(contaDeLinha('http://outro.com/c/ 00:1A:79:00:00:02')!)]);
        return utf8.decode(codificarCopia(o, area, prefs));
      }))!;

  testWidgets('as categorias, com o resumo do que está escolhido, e nenhuma opção se perde', (t) async {
    await abrir(t);
    for (final (nome, resumo) in [
      ('Geral', 'Português, vídeo no destaque'),
      ('Imagem e som', 'Ajustar, recua no direto'),
      ('Verificação', '8 ao mesmo tempo, para às 100'),
      ('Jogos', 'FHD'),
      ('Dados guardados', 'Cópia e estatísticas'),
      ('Ajuda e sobre', 'Versão $versaoApp'),
      ('Avançado', 'Para quando algo falha'),
    ]) {
      expect(find.descendant(of: _cat(nome), matching: find.text(resumo)), findsOneWidget, reason: nome);
    }
    const opcoes = {
      'Geral': ['Idioma · Language', 'Tamanho da interface', 'Vídeo no destaque'],
      'Imagem e som': ['Formato da imagem', 'Volume ao abrir', 'Recuar no direto', 'Espaço para recuar'],
      'Verificação': [
        'Parar quando houver', 'Começar pelas mais prováveis', 'Saltar as que falharam há pouco',
        'Voltar a testar as inconclusivas', 'Canais de teste', 'Tempo por canal', 'Tempo limite por lista',
        'Listas ao mesmo tempo', 'Dar prioridade ao canal que vês',
      ],
      'Jogos': [
        'Equipas favoritas', 'Competições', 'Mostrar jogos sem canal', 'Esconder resultados', 'Qualidade preferida',
        'Canais que corrigiste à mão',
      ],
      'Dados guardados': [
        'Exportar cópia', 'Importar cópia', 'Contar o tempo de visualização', 'Apagar as estatísticas',
      ],
      'Ajuda e sobre': ['Aprender a usar', 'Dicas na primeira vez', 'Novidades', 'Atualizações', 'Licenças'],
      'Avançado': ['Desentrelaçamento', 'Descodificação por hardware', 'User-agent', 'Repor o Avançado'],
    };
    for (final e in opcoes.entries) {
      await categoria(t, e.key);
      expect(titulos(t), e.value, reason: e.key);
      expect(t.takeException(), isNull, reason: e.key);
    }
  });

  testWidgets('só no Android: motor, túnel e descodificação; só na TV: ajustar o ecrã; só no telemóvel: poupar dados',
      (t) async {
    await abrir(t, android: true);
    await categoria(t, 'Avançado');
    expect(titulos(t), containsAll(['Motor do player', 'Modo túnel', 'Descodificação no Android']));
    await categoria(t, 'Geral');
    expect(titulos(t), contains('Poupar dados móveis'));
    await categoria(t, 'Imagem e som');
    expect(titulos(t), isNot(contains('Ajustar o ecrã ao canal')));
    expect(titulos(t), isNot(contains('Volume ao abrir')), reason: 'no telemóvel o volume é o do sistema');

    EcraTv.nativo = true;
    addTearDown(() => EcraTv.nativo = false);
    await t.pumpWidget(const SizedBox());
    await abrir(t, android: true);
    await categoria(t, 'Imagem e som');
    expect(titulos(t), containsAll(['Ajustar o ecrã ao canal', 'Volume ao abrir']));
    await categoria(t, 'Geral');
    expect(titulos(t), isNot(contains('Poupar dados móveis')));
  });

  testWidgets('escolher: o menu abre ao pé da linha, muda, fecha e diz quando vale', (t) async {
    await abrir(t);
    await categoria(t, 'Avançado');
    expect(valor('desentrelacamento', 'Automático'), findsOneWidget);
    await carregar(t, 'desentrelacamento');
    final linha = t.getRect(_op('desentrelacamento'));
    final resposta = t.getRect(find.text('Desligado'));
    expect(resposta.left, greaterThan(linha.center.dx), reason: 'ao pé da linha, à direita');
    await t.tap(find.text('Desligado'));
    await t.pumpAndSettle();
    expect(prefs.modoDesentrelacamento, ModoDesentrelacamento.desligado);
    expect(valor('desentrelacamento', 'Desligado'), findsOneWidget);
    expect(find.text('Sempre, mesmo sem ser preciso'), findsNothing, reason: 'o menu fechou');
    expect(find.text('Guardado · vale a partir do próximo canal'), findsOneWidget);
    // escolher o que já estava não diz nada; Esc fecha sem mudar
    await t.pump(const Duration(seconds: 10));
    await carregar(t, 'desentrelacamento');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(prefs.modoDesentrelacamento, ModoDesentrelacamento.desligado);
    expect(find.textContaining('Guardado'), findsNothing);
  });

  testWidgets('os formatos da imagem mostram o que cada um faz', (t) async {
    await abrir(t);
    await categoria(t, 'Imagem e som');
    await carregar(t, 'formato');
    expect(find.byType(MiniaturaFormato), findsNWidgets(FormatoImagem.values.length));
    await t.tap(find.text('Enche o ecrã e deforma'));
    await t.pumpAndSettle();
    expect(prefs.formato, FormatoImagem.esticar);
  });

  testWidgets('com o ExoPlayer, o que só o mpv tem não muda e diz porquê', (t) async {
    prefs.motorAndroid = MotorAndroid.exoplayer;
    await abrir(t, android: true);
    await categoria(t, 'Avançado');
    expect(find.text('Só com o motor mpv'), findsNWidgets(3));
    await carregar(t, 'hardware');
    await carregar(t, 'desentrelacamento');
    expect((prefs.hardware, prefs.modoDesentrelacamento), (true, ModoDesentrelacamento.automatico));
    expect(find.text('Só o liga quando é preciso'), findsNothing, reason: 'não abre o menu');
    await carregar(t, 'motor');
    await t.tap(find.text('Abre formatos que o outro não abre'));
    await t.pumpAndSettle();
    expect(prefs.motorAndroid, MotorAndroid.mpv);
    await t.pump(const Duration(seconds: 10));
    expect(find.text('Só com o motor mpv'), findsNothing);
    await carregar(t, 'hardware');
    expect(prefs.hardware, isFalse);
  });

  testWidgets('«Espaço para recuar» só aparece com o Armazenamento', (t) async {
    await abrir(t);
    await categoria(t, 'Imagem e som');
    expect(_op('espaco-recuar'), findsOneWidget);
    await carregar(t, 'recuar');
    await t.tap(find.text('Memória'));
    await t.pumpAndSettle();
    expect(prefs.recuoDireto, RecuoDireto.memoria);
    expect(_op('espaco-recuar'), findsNothing);
  });

  testWidgets('um deslizador muda com o rato e fica gravado', (t) async {
    await abrir(t);
    await categoria(t, 'Verificação');
    final barra = find.descendant(of: _op('tempo-canal'), matching: find.byType(Slider));
    final r = t.getRect(barra);
    await t.tapAt(Offset(r.right - 13, r.center.dy));
    await t.pump();
    expect(prefs.timeoutVerificacao, Preferencias.maxTimeoutVerificacao);
    // a gravação é IO real com continuações na zona do teste: alterna-se entre as duas
    for (var i = 0; i < 25; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump();
    }
    final m = jsonDecode(File('${pasta.path}${Platform.pathSeparator}preferencias.json').readAsStringSync()) as Map;
    expect(m['timeoutVerificacao'], Preferencias.maxTimeoutVerificacao);
  });

  testWidgets('os canais de teste: vários, mas pelo menos um; a verificar, valem para as próximas', (t) async {
    await t.runAsync(() => area.adicionar([Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!)]));
    final s = ServicoVerificacao(bib, colecao: area, verificador: _Preso());
    await abrir(t, servico: s);
    await categoria(t, 'Verificação');
    s.verificar(area.listas.first); // o verificador fica preso: o serviço está ocupado
    await t.pump();
    await carregar(t, 'canais-teste');
    await t.tap(find.text('RTP 1').last);
    await t.pump();
    expect(bib.canaisTeste, ['rtp1'], reason: 'o último não se tira');
    expect(find.text('Escolhe pelo menos um canal.'), findsOneWidget);
    await t.tap(find.text('DAZN 1'));
    await t.pump();
    expect(find.text('Feito'), findsOneWidget, reason: 'o menu fica aberto');
    await t.tap(find.text('Feito'));
    await t.pumpAndSettle();
    expect(bib.canaisTeste, ['rtp1', 'dazn1']);
    expect(valor('canais-teste', 'RTP 1, DAZN 1'), findsOneWidget);
    expect(find.text('Guardado · vale para as próximas listas'), findsOneWidget);
  });

  testWidgets('o user-agent guarda-se, e «Repor o Avançado» volta tudo ao início (e só isso)', (t) async {
    prefs.volume = 40;
    await abrir(t);
    await categoria(t, 'Avançado');
    await carregar(t, 'user-agent');
    await t.tap(find.byType(TextField).last); // no Android, só depois de tocado é que se escreve
    await t.pump();
    await t.enterText(find.byType(TextField).last, 'Teste/3');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(prefs.userAgent, 'Teste/3');
    expect(valor('user-agent', 'Teste/3'), findsOneWidget);
    prefs.hardware = false;
    await carregar(t, 'repor-avancado');
    expect((prefs.userAgent, prefs.hardware, prefs.volume), ('', true, 40));
    expect(find.text('Avançado reposto'), findsOneWidget);
  });

  testWidgets('Jogos: as competições, a qualidade e as equipas', (t) async {
    await abrir(t);
    await categoria(t, 'Jogos');
    await carregar(t, 'competicoes');
    expect(find.text('Ligas'), findsOneWidget);
    await t.tap(find.text('Liga Portugal Betclic'));
    await t.pump();
    expect(jogos.competicoes, isNot(contains('liga-portugal')));
    await t.tap(find.text('Feito'));
    await t.pumpAndSettle();
    await carregar(t, 'qualidade');
    await t.tap(find.text('4K'));
    await t.pumpAndSettle();
    expect(jogos.qualidade.name, 'uhd');
    await carregar(t, 'equipas');
    await t.tap(find.widgetWithText(TextField, 'Nome da equipa'));
    await t.pump();
    await t.enterText(find.widgetWithText(TextField, 'Nome da equipa'), 'Benfica');
    await t.tap(find.text('Adicionar'));
    await t.pumpAndSettle();
    expect(jogos.equipasFavoritas, ['Benfica']);
    await t.tap(find.text('Tirar'));
    await t.pumpAndSettle();
    expect(jogos.equipasFavoritas, isEmpty);
  });

  group('pesquisa', () {
    testWidgets('mostra as opções por categoria, com o que se procurou realçado, e mudam-se logo ali', (t) async {
      await abrir(t);
      await procurar(t, 'mostrar jogos');
      expect(titulos(t), ['Mostrar jogos sem canal']);
      final titulo = t.widgetList<Text>(find.descendant(of: _op('jogos-sem-canal'), matching: find.byType(Text))).first;
      final realce = (titulo.textSpan! as TextSpan).children!.cast<TextSpan>()[1];
      expect((realce.text, realce.style!.color), ('Mostrar jogos', Tokens.anelFoco));
      await carregar(t, 'jogos-sem-canal');
      expect(jogos.mostrarSemCanal, isFalse);
      // sem acentos e pela explicação também
      await procurar(t, 'desentrelacamento');
      expect(titulos(t), ['Desentrelaçamento']);
      await procurar(t, 'language');
      expect(titulos(t), ['Idioma · Language']);
    });

    testWidgets('nada encontrado diz o que experimentar; escolher uma categoria limpa a pesquisa', (t) async {
      await abrir(t);
      await procurar(t, 'xyz');
      expect(find.textContaining('Nada com esse nome'), findsOneWidget);
      await categoria(t, 'Geral');
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(titulos(t), contains('Vídeo no destaque'));
    });
  });

  testWidgets('Ajuda e sobre: as novidades abrem o histórico e Voltar fecha-o', (t) async {
    await abrir(t);
    await categoria(t, 'Ajuda e sobre');
    await carregar(t, 'novidades');
    expect(find.text('Versão ${versoesComNovidades().first.versao}'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(_op('novidades'), findsOneWidget);
  });

  testWidgets('exportar guarda um .json com a biblioteca', (t) async {
    await t.runAsync(() => bib.adicionar([Importada(contaDeLinha('http://nxtbox.uk/c/ 00:1A:79:00:00:01')!)]));
    String? nome;
    String? texto;
    await abrir(t, guardar: (n, b) async {
      nome = n;
      texto = utf8.decode(b);
      return const ResultadoGuardar('Transferências/x.json');
    });
    await categoria(t, 'Dados guardados');
    await t.tap(_op('exportar'));
    await t.pump();
    expect(nome, endsWith('.json'));
    expect(texto, contains('nxtbox.uk'));
    expect(find.textContaining('Cópia guardada em Transferências/x.json'), findsOneWidget);
  });

  testWidgets('importar um ficheiro inválido mostra o erro e não muda nada', (t) async {
    await t.runAsync(() => bib.adicionar([Importada(contaDeLinha('http://nxtbox.uk/c/ 00:1A:79:00:00:01')!)]));
    await abrir(t, escolher: () async => 'isto não é uma cópia');
    await categoria(t, 'Dados guardados');
    await t.tap(_op('importar'));
    await t.pump();
    await t.pump();
    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
    expect(bib.listas, hasLength(1));
  });

  testWidgets('importar pede confirmação e Cancelar não muda nada', (t) async {
    final texto = await copiaDeOutra(t);
    await abrir(t, escolher: () async => texto);
    await categoria(t, 'Dados guardados');
    await carregar(t, 'importar');
    expect(find.text('Importar cópia de segurança'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(bib.listas, isEmpty);
    await carregar(t, 'importar');
    await t.tap(find.widgetWithText(FilledButton, 'Juntar'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(bib.listas, hasLength(1));
  });

  testWidgets('leitor de ecrã: o interruptor diz se está ligado e o número muda-se', (t) async {
    final h = t.ensureSemantics();
    await abrir(t);
    await categoria(t, 'Verificação');
    final s = t.getSemantics(find.descendant(of: _op('pausar-ao-ver'), matching: find.byType(Semantics)).first);
    expect(s.getSemanticsData().flagsCollection.isToggled, Tristate.isTrue);
    final n = t.getSemantics(find.descendant(of: _op('listas-ao-mesmo-tempo'), matching: find.byType(Semantics)).first);
    expect(n.getSemanticsData().value, '8');
    n.owner!.performAction(n.id, SemanticsAction.increase);
    await t.pump();
    expect(prefs.listasEmSimultaneo, 9);
    h.dispose();
  });

  group('comando da TV', () {
    Future<void> abrirTv(WidgetTester t, {EscolherCopia? escolher}) async {
      ecraTvTeste(t);
      await t.pumpWidget(_naCasca(prefs, tela(android: true, escolher: escolher)));
      await t.pump(const Duration(milliseconds: 400));
    }

    /// Da barra para a categoria à vista.
    Future<void> entrar(WidgetTester t) async {
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      for (var i = 0; i < 6 && textosFocados() != 'Definições'; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      }
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), startsWith('Geral'));
    }

    testWidgets('entra-se na categoria, e não na pesquisa; ▼ mostra as outras; ▶ e ◀ vão e voltam', (t) async {
      await abrirTv(t);
      await entrar(t);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), startsWith('Imagem e som'));
      expect(titulos(t), contains('Formato da imagem'), reason: 'basta o foco para se ver');
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), startsWith('Formato da imagem'));
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(textosFocados(), startsWith('Imagem e som'));
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), startsWith('Ajustar o ecrã ao canal'), reason: 'volta à opção de onde saiu');
    });

    for (final c in CategoriaDefinicoes.values) {
      testWidgets('${c.name}: ▼ passa por todas as opções, sem buracos, e ▲ volta ao topo', (t) async {
        prefs.motorAndroid = MotorAndroid.exoplayer; // com opções desativadas pelo meio
        await abrirTv(t);
        await entrar(t);
        for (var i = 0; i < c.index; i++) {
          await teclaDpad(t, LogicalKeyboardKey.arrowDown);
        }
        await teclaDpad(t, LogicalKeyboardKey.arrowRight);
        final vistas = <String>[textosFocados().split(' | ').first];
        for (var i = 0; i < 20; i++) {
          await teclaDpad(t, LogicalKeyboardKey.arrowDown);
          final f = textosFocados().split(' | ').first;
          if (f == vistas.last) break;
          vistas.add(f);
          final foco = FocusManager.instance.primaryFocus!.rect;
          expect(foco.top >= 0 && foco.bottom <= 540, isTrue, reason: '$f à vista: $foco');
        }
        final contexto = t.element(find.byType(TelaDefinicoes));
        expect(vistas, [for (final o in opcoes(contexto, c)) o.titulo]);
        for (var i = 1; i < vistas.length; i++) {
          await teclaDpad(t, LogicalKeyboardKey.arrowUp);
        }
        expect(textosFocados(), startsWith(vistas.first));
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('um número: OK abre o painel, ◀ ▶ mudam-no até aos limites e OK volta à linha', (t) async {
      await abrirTv(t);
      await entrar(t);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      for (var i = 0; i < 6; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      }
      expect(textosFocados(), startsWith('Tempo limite por lista'));
      expect(find.byType(Slider), findsNothing);
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(find.text('◀ ▶ mudam o valor. OK fecha.'), findsOneWidget);
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(prefs.tempoLimiteLista, 40);
      for (var i = 0; i < 6; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      }
      expect(prefs.tempoLimiteLista, Preferencias.minTempoLimiteLista);
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(find.text('◀ ▶ mudam o valor. OK fecha.'), findsNothing);
      expect(textosFocados(), startsWith('Tempo limite por lista'));
      expect(textosFocados(), contains('10 s'));
    });

    testWidgets('escolher: o foco está na resposta atual, OK escolhe e volta à linha; Voltar não muda', (t) async {
      await abrirTv(t);
      await entrar(t);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      for (var i = 0; i < 3; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      }
      expect(textosFocados(), startsWith('Recuar no direto'));
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(textosFocados(), startsWith('Armazenamento'));
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(prefs.recuoDireto, RecuoDireto.armazenamento);
      expect(textosFocados(), startsWith('Recuar no direto'));
      await teclaDpad(t, LogicalKeyboardKey.select);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(prefs.recuoDireto, RecuoDireto.memoria);
      expect(textosFocados(), startsWith('Recuar no direto'), reason: 'o foco não se perde');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('pesquisa: ▼ vai ao primeiro resultado, ◀ volta à pesquisa e Voltar limpa-a', (t) async {
      await abrirTv(t);
      await entrar(t);
      await teclaDpad(t, LogicalKeyboardKey.arrowUp);
      await teclaDpad(t, LogicalKeyboardKey.select); // começa a escrever
      await t.enterText(find.byType(TextField), 'copia');
      await t.pump(const Duration(milliseconds: 300));
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), startsWith('Exportar cópia'));
      await teclaDpad(t, LogicalKeyboardKey.arrowLeft);
      expect(FocusManager.instance.primaryFocus!.debugLabel, 'Procurar nas definições');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(titulos(t), contains('Vídeo no destaque'));
    });

    testWidgets('as equipas: o campo só escreve com OK, e tirar uma não perde o foco', (t) async {
      jogos.equipasFavoritas = ['Porto'];
      await abrirTv(t);
      await entrar(t);
      for (var i = 0; i < 3; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      }
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      await teclaDpad(t, LogicalKeyboardKey.select);
      EditableText campo() => t.widget<EditableText>(
          find.descendant(of: find.widgetWithText(TextField, 'Nome da equipa'), matching: find.byType(EditableText)));
      expect(campo().focusNode.hasPrimaryFocus, isTrue);
      expect(campo().readOnly, isTrue, reason: 'só com o foco o teclado não aparece');
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(campo().readOnly, isFalse);
      await t.enterText(find.widgetWithText(TextField, 'Nome da equipa'), 'Benfica');
      await teclaDpad(t, LogicalKeyboardKey.enter); // Enter físico junta-a
      expect(jogos.equipasFavoritas, ['Porto', 'Benfica']);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), startsWith('Porto'));
      await teclaDpad(t, LogicalKeyboardKey.select);
      expect(jogos.equipasFavoritas, ['Benfica']);
      expect(campo().focusNode.hasPrimaryFocus, isTrue);
    });

    testWidgets('importar uma cópia só com o comando; no fim o foco está na linha', (t) async {
      final texto = await copiaDeOutra(t);
      await abrirTv(t, escolher: () async => texto);
      await entrar(t);
      for (var i = 0; i < 4; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      }
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      expect(textosFocados(), startsWith('Importar cópia'));
      await teclaDpad(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(textosFocados(), 'Cancelar', reason: 'o mais seguro');
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      await teclaDpad(t, LogicalKeyboardKey.arrowRight);
      expect(textosFocados(), 'Juntar');
      await teclaDpad(t, LogicalKeyboardKey.select);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await t.pumpAndSettle();
      expect(bib.listas, hasLength(1));
      expect(textosFocados(), startsWith('Importar cópia'));
    });
  });

  testWidgets('na TV (960×540, a 80 %), com a letra do sistema a 1,5x, nada transborda', (t) async {
    ecraTvTeste(t);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(_naCasca(prefs, tela(android: true)));
    await t.pump();
    for (final c in CategoriaDefinicoes.values) {
      await t.ensureVisible(_cat(c.titulo));
      await categoria(t, c.titulo);
      expect(t.takeException(), isNull, reason: c.name);
    }
  });

  group('no telemóvel', () {
    Future<void> abrirTelemovel(WidgetTester t, {double letra = 1}) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await t.pumpWidget(appTeste(tela(android: true)));
      await t.pump();
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('uma lista de categorias; cada uma abre a sua página e Voltar volta', (t) async {
      await abrirTelemovel(t);
      expect(titulos(t), isEmpty);
      await categoria(t, 'Verificação');
      expect(titulos(t), contains('Parar quando houver'));
      expect(_cat('Geral'), findsNothing);
      await t.tap(find.byTooltip('Voltar'));
      await t.pumpAndSettle();
      expect(titulos(t), isEmpty);
      expect(_cat('Geral'), findsOneWidget);
    });

    testWidgets('escolher abre uma folha de baixo', (t) async {
      await abrirTelemovel(t);
      await categoria(t, 'Imagem e som');
      await carregar(t, 'recuar');
      expect(find.byKey(const Key('pega-folha')), findsOneWidget);
      await t.tap(find.text('Memória'));
      await t.pumpAndSettle();
      expect(prefs.recuoDireto, RecuoDireto.memoria);
      expect(find.byKey(const Key('pega-folha')), findsNothing);
    });

    testWidgets('sem o tamanho da interface (não faria nada)', (t) async {
      await abrirTelemovel(t);
      await categoria(t, 'Geral');
      expect(titulos(t), isNot(contains('Tamanho da interface')));
    });

    for (final letra in [1.0, 1.3, 2.0]) {
      testWidgets('letra a $letra: nada transborda em nenhuma página nem painel', (t) async {
        await abrirTelemovel(t, letra: letra);
        for (final c in CategoriaDefinicoes.values) {
          await t.scrollUntilVisible(_cat(c.titulo), 150, scrollable: find.byType(Scrollable).first);
          await t.ensureVisible(_cat(c.titulo));
          await t.pumpAndSettle();
          await categoria(t, c.titulo);
          final contexto = t.element(find.byType(TelaDefinicoes));
          for (final o in opcoes(contexto, c)) {
            await t.scrollUntilVisible(_op(o.chave), 200, scrollable: find.byType(Scrollable).first);
            await t.pump();
            expect(t.getSize(_op(o.chave)).height, greaterThanOrEqualTo(48));
            if (o is OpcaoInterruptor || o is OpcaoAcao) continue;
            await t.ensureVisible(_op(o.chave));
            await t.pumpAndSettle();
            await t.tapAt(t.getTopLeft(_op(o.chave)) + const Offset(40, 24));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: o.chave);
            await t.binding.handlePopRoute();
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull, reason: c.name);
          await t.tap(find.byTooltip('Voltar'));
          await t.pumpAndSettle();
        }
      });
    }
  });
}
