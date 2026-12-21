import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/guardar_ficheiro.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/protocolos/protocolo.dart';
import 'package:player_iptv/rede/http.dart';
import 'package:player_iptv/tarefas/servico_tarefas.dart';
import 'package:player_iptv/ui/adicionar.dart';
import 'package:player_iptv/ui/design/componentes.dart';
import 'package:player_iptv/ui/design/estado_lista.dart';
import 'package:player_iptv/ui/gestor/passo_verificar.dart';
import 'package:player_iptv/ui/gestor/tela_gestor.dart';
import 'package:player_iptv/ui/inicio/tela_inicio.dart';
import 'package:player_iptv/ui/principal/barra_seccoes.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/ui/verificar/dialogos_gestor.dart';
import 'package:player_iptv/verificar/estado.dart';
import 'package:player_iptv/verificar/servico.dart';
import 'package:player_iptv/verificar/verificador.dart';

import 'ajuda_dpad.dart';

Widget _app(Widget w) =>
    MaterialApp(theme: temaApp(), builder: (_, c) => TemaConformeRealce(child: c!), home: w);

void _tamanho(WidgetTester t, double l, double a) {
  t.view.physicalSize = Size(l, a);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Os textos dentro do widget com o foco (ou a dica, num botão só com ícone).
String _focado() {
  final no = FocusManager.instance.primaryFocus;
  final ctx = no?.context;
  if (ctx == null || no is FocusScopeNode) return '';
  final textos = <String>[];
  void visitar(Element e) {
    if (e.widget case Text(:final data?)) textos.add(data);
    e.visitChildren(visitar);
  }

  (ctx as Element).visitChildren(visitar);
  if (textos.isEmpty) {
    final dica = ctx.findAncestorWidgetOfExactType<Tooltip>()?.message;
    if (dica != null) textos.add(dica);
  }
  return textos.join(' | ');
}

Future<void> _tecla(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyEvent(k);
  await t.pump();
}

/// Tab até ao botão com `texto` (no máximo 60 vezes); com `exato`, só o que tem esse texto
/// (o filtro "Todas · 2" não é o "Todas" de marcar).
Future<void> _irPara(WidgetTester t, String texto, {bool exato = false}) async {
  bool chegou() => exato ? _focado() == texto : _focado().startsWith(texto);
  for (var i = 0; i < 60 && !chegou(); i++) {
    await _tecla(t, LogicalKeyboardKey.tab);
  }
  expect(chegou(), isTrue, reason: 'Tab até "$texto"; foco em ${_focado()}');
}

/// Deixa acabar as escritas em disco (IO real), com um frame entre cada passo.
Future<void> _esperar(WidgetTester t, bool Function() feito) async {
  for (var i = 0; i < 100 && !feito(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
  await t.pumpAndSettle();
}

UltimaVerificacao _u(String estado, {String motivo = ''}) =>
    UltimaVerificacao(estado: estado, data: DateTime(2026, 3, 1), validade: '2027-10-16', motivo: motivo);

/// Verificador que responde logo: "boa" funciona, as outras não.
class _Rapido extends Verificador {
  @override
  Future<ResultadoVerificacao> verificarComLimite(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso, Duration? limite}) async =>
      conta.endereco.contains('boa')
          ? const ResultadoVerificacao(EstadoV.funciona, 'ok')
          : const ResultadoVerificacao(EstadoV.naoFunciona, 'acesso recusado (403)');
}

/// Verificador que fica no "canal 2/3" de cada lista até ao fim do teste (sem relógios: o teste
/// acaba sem tempos pendentes).
class _Preso extends Verificador {
  final _nunca = Completer<void>();

  @override
  Future<ResultadoVerificacao> verificarComLimite(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso, Duration? limite}) async {
    aviso?.call('canal 2/3');
    await _nunca.future;
    return const ResultadoVerificacao(EstadoV.funciona, 'ok');
  }
}

/// Os controlos à vista que estão desligados (o Gestor não tem nenhum "à espera").
List<String> _desligados() {
  final desligados = <String>[];
  var n = 0;
  for (final e in find.byWidgetPredicate((_) => true).evaluate()) {
    final w = e.widget;
    final ligado = switch (w) {
      ButtonStyleButton() => w.onPressed != null,
      IconButton() => w.onPressed != null,
      ChoiceChip() => w.onSelected != null,
      FilterChip() => w.onSelected != null,
      ActionChip() => w.onPressed != null,
      Checkbox() => w.onChanged != null,
      PopupMenuItem() => w.enabled,
      CheckboxListTile() => w.onChanged != null,
      CartaoModerno() => w.onTap != null,
      _ => null,
    };
    if (ligado == null) continue;
    n++;
    if (!ligado) {
      final textos = find.descendant(of: find.byWidget(w), matching: find.byType(Text)).evaluate();
      final rotulo = textos.map((t) => (t.widget as Text).data).join(' ');
      // os chips de marcar por estado sem listas (`Inconclusivas (0)`) não estão à espera de nada
      if (w is FilterChip && rotulo.endsWith(' (0)')) continue;
      desligados.add('${w.runtimeType}: $rotulo');
    }
  }
  expect(n, greaterThanOrEqualTo(3), reason: 'há controlos à vista');
  return desligados;
}

void main() {
  late Directory pasta;
  late Biblioteca bib;
  late AreaGestor area;

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('gestor_ui');
    bib = await Biblioteca.abrir(pasta);
    area = await AreaGestor.abrir(pasta);
  });
  tearDown(() async {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  late ServicoTarefas tarefas;
  final guardados = <String>[];
  var falharGuardar = false;
  setUp(() {
    tarefas = ServicoTarefas();
    guardados.clear();
    falharGuardar = false;
  });
  tearDown(() => tarefas.dispose());

  Future<ResultadoGuardar> guardarFalso(String nome, Uint8List bytes, String mime) async {
    guardados.add(nome);
    if (falharGuardar) throw const ErroGuardar('Sem espaço');
    return ResultadoGuardar('Pasta/$nome');
  }

  Widget telaGestor([ServicoVerificacao? s]) => TelaGestor(
      biblioteca: bib,
      area: area,
      servico: s ?? ServicoVerificacao(bib, colecao: area),
      tarefas: tarefas,
      guardar: guardarFalso);

  Widget inicio({ServicoVerificacao? s, Seccao inicial = Seccao.verTv}) => TelaPrincipal(
        verTv: TelaInicio(biblioteca: bib, area: area),
        gestor: telaGestor(s),
        definicoes: const SizedBox(),
        inicial: inicial,
      );

  Widget gestor([ServicoVerificacao? s]) => Scaffold(body: telaGestor(s));

  /// Abre o passo com este nome (com um toque no seu cartão do resumo).
  Future<void> abrirPasso(WidgetTester t, String passo) async {
    await t.tap(find.descendant(of: find.byType(CartaoModerno), matching: find.text(passo)));
    await t.pumpAndSettle();
  }

  /// O botão "Voltar" de um passo.
  Future<void> voltar(WidgetTester t) async {
    await t.tap(find.widgetWithText(TextButton, 'Voltar'));
    await t.pumpAndSettle();
  }

  Finder linha(String nome) => find.ancestor(of: find.textContaining(nome), matching: find.byType(CheckboxListTile));

  /// No passo 2: marca a linha da lista com este nome.
  Future<void> marcar(WidgetTester t, String nome) async {
    // na TV a tabela desliza: a linha pode estar por baixo
    await t.ensureVisible(find.descendant(
        of: find.byType(PassoVerificar), matching: find.textContaining(nome, skipOffstage: false), skipOffstage: false));
    await t.pumpAndSettle();
    await t.tap(linha(nome));
    await t.pump();
  }

  /// No passo 3: o chip de marcar que começa por `rotulo` ("Funcionam", "Todas"...).
  /// Primeiro à vista: os chips vão numa só fila e, com a letra dos testes (larga), os da
  /// direita deslizam.
  Future<void> marcarChip(WidgetTester t, String rotulo) async {
    final chip = find.ancestor(of: find.textContaining(rotulo), matching: find.byWidgetPredicate((w) => w is FilterChip || w is ActionChip)).first;
    await t.ensureVisible(chip);
    await t.pump();
    await t.tap(chip);
    await t.pump();
  }

  /// No passo 2: liga / desliga o estado com este rótulo (primeiro à vista: com a letra dos
  /// testes, larga, os da direita deslizam).
  Future<void> estado(WidgetTester t, String rotulo) async {
    final chip = find.ancestor(of: find.textContaining(rotulo), matching: find.byType(FilterChip)).first;
    await t.ensureVisible(chip);
    await t.pump();
    await t.tap(chip);
    await t.pump();
  }

  /// No passo 2: abre o menu Ações.
  Future<void> abrirAcoes(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('botaoAcoes')));
    await t.pumpAndSettle();
  }

  /// No passo 2: escolhe `acao` no menu Ações.
  Future<void> acao(WidgetTester t, String acao) async {
    await abrirAcoes(t);
    await t.tap(find.descendant(of: find.byWidgetPredicate((w) => w is PopupMenuItem), matching: find.text(acao)));
    await t.pumpAndSettle();
  }

  /// O botão do diálogo (o passo 3 tem um botão com o mesmo texto).
  Finder doDialogo(String texto) => find.descendant(of: find.byType(AlertDialog), matching: find.text(texto));

  group('Estados no Gestor', () {
    testWidgets('a linha de uma lista inconclusiva diz "Inconclusiva" e o motivo', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://outro.com/c/ 00:1A:79:00:00:02')!, _u('inconclusivo', motivo: 'tempo esgotado')),
          ]));
      _tamanho(t, 1200, 2400);
      await t.pumpWidget(_app(gestor()));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      // a pílula do estado e o motivo, na mesma linha
      expect(find.descendant(of: linha('OUTRO'), matching: find.text('Inconclusiva')), findsOneWidget);
      expect(find.descendant(of: linha('OUTRO'), matching: find.text('tempo esgotado')), findsOneWidget);
      expect(find.textContaining('Inconclusivo'), findsNothing);
    });

    testWidgets('a tabela do passo 2 tem as colunas LISTA, ESTADO, MOTIVO e TESTE, alinhadas com as linhas', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(
                contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!,
                UltimaVerificacao(estado: 'funciona', data: DateTime(2026, 3, 1), validade: '2027-10-16', canais: const [
                  {'id': 'a', 'nome': 'A', 'estado': 'funciona', 'motivo': ''},
                  {'id': 'b', 'nome': 'B', 'estado': 'funciona', 'motivo': ''},
                  {'id': 'c', 'nome': 'C', 'estado': 'nao_funciona', 'motivo': ''},
                ])),
          ]));
      _tamanho(t, 960 - BarraSeccoes.largura, 1200);
      await t.pumpWidget(_app(gestor()));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      for (final c in ['LISTA', 'ESTADO', 'MOTIVO', 'TESTE']) {
        expect(find.text(c), findsOneWidget, reason: c);
      }
      expect(find.descendant(of: linha('001BOA'), matching: find.text('Funciona')), findsOneWidget);
      // as colunas começam onde começa o cabeçalho
      final pilula = find.ancestor(of: find.text('Funciona'), matching: find.byType(PilulaEstado));
      expect((t.getRect(find.text('ESTADO')).left - t.getRect(pilula).left).abs(), lessThan(2));
      expect((t.getRect(find.text('LISTA')).left - t.getRect(find.textContaining('001BOA')).left).abs(), lessThan(2));
    });
  });

  group('Player', () {
    testWidgets('as secções chamam-se Ver TV, Gestor e Definições; "Adicionar listas" só no Gestor', (t) async {
      _tamanho(t, 1200, 900);
      await t.pumpWidget(_app(inicio()));
      await t.pump();
      final barra = find.byType(BarraSeccoes);
      for (final r in ['Ver TV', 'Gestor', 'Definições']) {
        expect(find.descendant(of: barra, matching: find.text(r)), findsOneWidget, reason: r);
      }
      expect(find.text('Player'), findsNothing);
      expect(find.text('Listas'), findsNothing);
      // o Player não verifica: sem botão "Verificar"
      expect(find.widgetWithText(ButtonStyleButton, 'Verificar'), findsNothing);
      expect(find.text('Adicionar lista'), findsNothing);
      await t.tap(find.descendant(of: barra, matching: find.text('Gestor')));
      await t.pumpAndSettle();
      await abrirPasso(t, 'Importar');
      expect(find.text('Adicionar lista').hitTestable(), findsOneWidget);
      await t.tap(find.descendant(of: barra, matching: find.text('Ver TV')));
      await t.pumpAndSettle();
      expect(find.text('Adicionar lista'), findsNothing);
    });

    testWidgets('não gere nada (sem verificar), mas os cartões mostram o estado', (t) async {
      await t.runAsync(() => bib.adicionar([
            Importada(contaDeLinha('http://nxtbox.uk/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://outro.com/c/ 00:1A:79:00:00:02')!,
                _u('inconclusivo', motivo: 'tempo esgotado')),
          ]));
      _tamanho(t, 1200, 900);
      await t.pumpWidget(_app(inicio()));
      await t.pump();
      expect(find.text('001NXTBOX 161027'), findsOneWidget);
      expect(find.textContaining('Funciona'), findsWidgets);
      expect(find.text('até 16/10/2027'), findsNWidgets(2));
      expect(find.text('tempo esgotado'), findsOneWidget);
      expect(find.textContaining('Verificar'), findsNothing);
      expect(find.text('Verificar de novo'), findsNothing);
      expect(find.byTooltip('Adicionar listas'), findsNothing);
      expect(find.text('Adicionar lista'), findsNothing);
      // pesquisa e filtros ficam
      expect(find.widgetWithText(ChoiceChip, 'Funcionam'), findsOneWidget);
    });

    testWidgets('vazio: "Ir para o Gestor" muda de secção, o foco fica no passo 1 e OK leva a "Adicionar listas"',
        (t) async {
      _tamanho(t, 960, 540);
      await t.pumpWidget(_app(inicio()));
      await t.pump();
      expect(find.text('Ainda não há listas para ver'), findsOneWidget);
      expect(_focado(), 'Ir para o Gestor');
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(_focado(), '1 | Importar | Ficheiros, texto, sites, Telegram ou de Ver TV');
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(find.text('Listas de um site').hitTestable(), findsOneWidget);
      expect(_focado(), startsWith('Ficheiros'));
      // o passo não repete a faixa: «1 · Importar» só uma vez (na faixa)
      expect(find.text('1 · Importar'), findsOneWidget);
      expect(find.byKey(const ValueKey('faixa 1')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('faixa 1')), matching: find.text('1 · Importar')),
          findsOneWidget);
      // OK numa origem escolhe-a e mostra o painel dela
      await _tecla(t, LogicalKeyboardKey.arrowRight);
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(find.text('Juntar ao Gestor'), findsOneWidget);
    });
  });

  group('Gestor', () {
    test('textoResultadoEnvio: contagens do ResumoEnvio, com singular e plural', () {
      expect(textoResultadoEnvio(8, const ResumoEnvio(adicionadas: 5, atualizadas: 3, removidas: 2)),
          '8 listas enviadas para Ver TV · 5 novas, 3 atualizadas, 2 removidas');
      expect(textoResultadoEnvio(1, const ResumoEnvio(adicionadas: 1, removidas: 1), aDecorrer: 1),
          '1 lista enviada para Ver TV · 1 nova, 1 removida · 1 ainda a verificar');
      expect(textoResultadoEnvio(2, const ResumoEnvio(atualizadas: 1)),
          '2 listas enviadas para Ver TV · 1 atualizada');
      expect(textoResultadoEnvio(2, const ResumoEnvio(), aDecorrer: 3),
          '2 listas enviadas para Ver TV · já lá estavam iguais · 3 ainda a verificar');
    });

    test('ficheiros/colar entram no Gestor e não no Player', () async {
      expect((await importarTexto(area, 'http://x.com/l.m3u\nhttp://y.com/l.m3u')).texto, '2 listas novas.');
      expect(area.listas, hasLength(2));
      expect(bib.listas, isEmpty);
    });

    testWidgets('Importar de Ver TV copia as listas de Ver TV', (t) async {
      await t.runAsync(() => bib.adicionar([
            Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://b.com/l.m3u')!),
          ]));
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(gestor()));
      await t.pump();
      await abrirPasso(t, 'Importar');
      await t.tap(find.text('De Ver TV'));
      await t.pump();
      await t.runAsync(() async {
        await t.tap(find.text('Importar de Ver TV'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pump();
      await t.pump();
      expect(area.listas.map((l) => l.nomeMostrado), ['001A 161027', '002B']);
      expect(find.text('Novas no Gestor'), findsOneWidget);
      expect(find.text('Verificar as 2 novas'), findsOneWidget);
    });

    Future<void> preparar(WidgetTester t, {Widget? ecra}) async {
      await t.runAsync(() async {
        await bib.adicionar([
          Importada(contaDeLinha('http://velha.com/c/ 00:1A:79:00:00:01')!, _u('nao_funciona')),
          Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
        ]);
        await area.adicionar([
          Importada(contaDeLinha('http://nova.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
          Importada(contaDeLinha('http://outra.com/l.m3u')!),
        ]);
      });
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(ecra ?? gestor()));
      await t.pump();
    }

    List<String> player() => [for (final l in bib.listas) hostDe(l.conta.endereco)];

    /// No passo 3: "Enviar N listas" abre o diálogo.
    Future<void> abrirEnvio(WidgetTester t) async {
      await t.tap(find.ancestor(of: find.textContaining(RegExp(r'^Enviar \d+ lista')), matching: find.byType(FilledButton)));
      await t.pumpAndSettle();
    }

    /// A tarefa mais recente a ter acabado (espera pelo disco).
    Future<Tarefa> acabada(WidgetTester t) async {
      await _esperar(t, () => tarefas.recentes.isNotEmpty);
      return tarefas.recentes.first;
    }

    testWidgets('Enviar para Ver TV mostra as escolhas explicadas; cancelar não muda nada', (t) async {
      await preparar(t);
      await t.runAsync(() => area.adicionar([Importada(contaDeLinha('http://talvez.com/l.m3u')!, _u('inconclusivo'))]));
      await t.pump();
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await abrirEnvio(t);
      for (final texto in [
        'Enviar 3 listas para Ver TV',
        'Adicionar às listas de Ver TV',
        'As que já lá estão ficam. Repetidas não se duplicam.',
        'Substituir as listas de Ver TV',
        'Ver TV fica com estas e com as favoritas.',
        'Cancelar',
      ]) {
        expect(find.text(texto), findsOneWidget, reason: texto);
      }
      expect(doDialogo('Enviar 3 listas'), findsOneWidget);
      // as listas já vêm escolhidas do passo 3: o diálogo só pergunta como
      expect(find.text('Que listas enviar?'), findsNothing);
      expect(find.textContaining('Só as que funcionam'), findsNothing);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(player(), ['velha.com', 'boa.com']);
      expect(tarefas.emCurso, isEmpty);
      expect(tarefas.recentes, isEmpty);
    });

    testWidgets('Enviar: adicionar corre como tarefa e o resultado diz quantas foram', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(doDialogo('Enviar 1 lista'));
      final tarefa = await acabada(t);
      expect(player(), ['velha.com', 'boa.com', 'nova.com']);
      expect(tarefa.estado, EstadoTarefa.terminada);
      expect(tarefa.resultado, '1 lista enviada para Ver TV · 1 nova');
      expect(tarefa.cancelavel, isFalse, reason: 'o envio não se pode parar: o painel não mostra "Parar"');
      expect(tarefa.rotuloAcao, 'Ir para Ver TV');
      expect(tarefa.aoAcao, isNotNull);
    });

    testWidgets('Enviar: substituir deixa o Player só com as enviadas', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(find.text('Substituir as listas de Ver TV'));
      await t.pump();
      await t.tap(doDialogo('Enviar 1 lista'));
      final tarefa = await acabada(t);
      expect(tarefa.estado, EstadoTarefa.terminada);
      expect(player(), ['nova.com'], reason: 'só a marcada vai; as outras saem do Player');
      expect(tarefa.resultado, '1 lista enviada para Ver TV · 1 nova, 2 removidas');
    });

    testWidgets('Enviar: o resultado conta as novas e as atualizadas', (t) async {
      await preparar(t);
      // a boa.com já está no Player, mas com outro resultado: fica atualizada
      await t.runAsync(() => area.adicionar(
          [Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!, _u('funciona', motivo: 'canal 1/3'))]));
      await t.pump();
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(doDialogo('Enviar 2 listas'));
      final tarefa = await acabada(t);
      expect(tarefa.resultado, '2 listas enviadas para Ver TV · 1 nova, 1 atualizada');
    });

    /// Os chips de "manter" ligados, por rótulo.
    Set<String> ligados(WidgetTester t) => {
          // só os chips de manter (os do passo 3, por baixo, não contam)
          for (final c in t.widgetList<FilterChip>(find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(FilterChip))))
            if (c.selected) (c.label as Text).data!
        };

    Future<void> chipManter(WidgetTester t, String rotulo) async {
      await t.tap(find.widgetWithText(FilterChip, rotulo));
      await t.pump();
    }

    for (final (toques, descricao, esperado) in [
      (['Favoritas'], 'Ver TV fica só com estas.', ['nova.com']),
      (['As que funcionam'], 'Ver TV fica com estas e com as favoritas e as que funcionam.', ['boa.com', 'nova.com']),
      (
        ['Nenhuma', 'As que funcionam', 'As inconclusivas'],
        'Ver TV fica com estas e com as que funcionam e as inconclusivas.',
        ['boa.com', 'talvez.com', 'nova.com']
      ),
      (
        ['As que funcionam', 'As inconclusivas'],
        'Ver TV fica com estas e com as favoritas, as que funcionam e as inconclusivas.',
        ['boa.com', 'talvez.com', 'nova.com']
      ),
    ]) {
      testWidgets('Enviar: substituir com $toques (descrição e resultado)', (t) async {
        await preparar(t);
        await t.runAsync(() => bib.adicionar([Importada(contaDeLinha('http://talvez.com/l.m3u')!, _u('inconclusivo'))]));
        await abrirPasso(t, 'Exportar');
        await marcarChip(t, 'Funcionam');
        await abrirEnvio(t);
        expect(find.text('Das listas que já estão em Ver TV, manter:'), findsNothing);
        await t.tap(find.text('Substituir as listas de Ver TV'));
        await t.pump();
        expect(find.text('Das listas que já estão em Ver TV, manter:'), findsOneWidget);
        for (final r in toques) {
          await chipManter(t, r);
        }
        expect(find.text(descricao), findsOneWidget);
        await t.tap(doDialogo('Enviar 1 lista'));
        final tarefa = await acabada(t);
        expect(tarefa.estado, EstadoTarefa.terminada);
        expect(player(), esperado);
      });
    }

    testWidgets('Substituir: "Favoritas" vem ligado e "Nenhuma" é exclusivo', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(find.text('Substituir as listas de Ver TV'));
      await t.pump();
      for (final r in ['Nenhuma', 'Favoritas', 'As que funcionam', 'As inconclusivas']) {
        expect(find.widgetWithText(FilterChip, r), findsOneWidget, reason: r);
      }
      expect(ligados(t), {'Favoritas'});
      await chipManter(t, 'As que funcionam');
      expect(ligados(t), {'Favoritas', 'As que funcionam'});
      await chipManter(t, 'Nenhuma'); // liga e desliga os outros
      expect(ligados(t), {'Nenhuma'});
      await chipManter(t, 'As inconclusivas'); // desliga "Nenhuma"
      expect(ligados(t), {'As inconclusivas'});
      await chipManter(t, 'As inconclusivas'); // desligar o último liga "Nenhuma"
      expect(ligados(t), {'Nenhuma'});
      await chipManter(t, 'Nenhuma'); // "Nenhuma" já ligado: continua (nunca fica tudo desligado)
      expect(ligados(t), {'Nenhuma'});
    });

    testWidgets('Enviar: substituir mantém por omissão as listas favoritas e o resumo conta as removidas',
        (t) async {
      await preparar(t);
      await t.runAsync(() => bib.alternarFavorita(bib.listas.first.id)); // velha.com
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(find.text('Substituir as listas de Ver TV'));
      await t.pump();
      await t.tap(doDialogo('Enviar 1 lista'));
      final tarefa = await acabada(t);
      expect(player(), ['velha.com', 'nova.com'], reason: 'a favorita fica; boa.com sai');
      expect(tarefa.resultado, '1 lista enviada para Ver TV · 1 nova, 1 removida');
    });

    testWidgets('Substituir: os chips de manter alcançam-se com o teclado e o foco não fica preso', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await _tecla(t, LogicalKeyboardKey.arrowDown);
      await _tecla(t, LogicalKeyboardKey.select); // Substituir
      await _irPara(t, 'As que funcionam', exato: true);
      await _tecla(t, LogicalKeyboardKey.select); // OK liga
      expect(ligados(t), {'Favoritas', 'As que funcionam'});
      await _irPara(t, 'Enviar 1 lista');
      await _tecla(t, LogicalKeyboardKey.select);
      await acabada(t);
      expect(player(), ['boa.com', 'nova.com']);
    });

    testWidgets('Enviar com o comando: setas, OK e Voltar', (t) async {
      await preparar(t);
      // OK no cartão 3: o foco fica em "Funcionam"; OK marca-as
      await _irPara(t, '3 | Exportar');
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(_focado(), 'Funcionam (1)');
      await _tecla(t, LogicalKeyboardKey.select);
      await _irPara(t, 'Enviar 1 lista');
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      expect(_focado(), contains('Adicionar às listas de Ver TV'));
      await _tecla(t, LogicalKeyboardKey.arrowDown);
      expect(_focado(), contains('Substituir as listas de Ver TV'));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(player(), ['velha.com', 'boa.com']);
      expect(_focado(), 'Enviar 1 lista', reason: 'o foco volta ao botão');
      await _tecla(t, LogicalKeyboardKey.select);
      await t.pumpAndSettle();
      await _tecla(t, LogicalKeyboardKey.select); // "Adicionar"
      await _irPara(t, 'Enviar 1 lista');
      await _tecla(t, LogicalKeyboardKey.select);
      await acabada(t);
      expect(player(), ['velha.com', 'boa.com', 'nova.com']);
    });

    testWidgets('"Ir para Ver TV" troca de secção', (t) async {
      await preparar(t, ecra: inicio(inicial: Seccao.gestor));
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await abrirEnvio(t);
      await t.tap(doDialogo('Enviar 1 lista'));
      final tarefa = await acabada(t);
      const rodape = '1 marcada';
      expect(find.text(rodape).hitTestable(), findsOneWidget, reason: 'ainda no Gestor');
      tarefa.aoAcao!();
      await t.pumpAndSettle();
      expect(find.text(rodape).hitTestable(), findsNothing, reason: 'o Gestor já não está à vista');
    });

    testWidgets('na TV (960×540) o diálogo de enviar cabe sem deslizar', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await abrirEnvio(t);
      _tamanho(t, 960, 540);
      await t.pumpAndSettle();
      final ecra = Offset.zero & const Size(960, 540);
      for (final o in ['Adicionar às listas de Ver TV', 'Substituir as listas de Ver TV', 'Cancelar']) {
        final r = t.getRect(find.text(o));
        expect(ecra.contains(r.topLeft) && ecra.contains(r.bottomRight), isTrue, reason: '$o em $r');
        expect(find.text(o).hitTestable(), findsOneWidget, reason: o);
      }
      final enviar = t.getRect(doDialogo('Enviar 2 listas'));
      expect(ecra.contains(enviar.topLeft) && ecra.contains(enviar.bottomRight), isTrue, reason: 'Enviar em $enviar');
      final pos = Scrollable.of(t.element(find.text('Substituir as listas de Ver TV'))).position;
      expect(pos.maxScrollExtent, 0, reason: 'sem nada escondido');
    });

    testWidgets('Enviar a meio de uma verificação envia só as que já têm resultado e diz quantas faltam',
        (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://b.com/c/ 00:1A:79:00:00:02')!, _u('funciona')),
            Importada(contaDeLinha('http://c.com/c/ 00:1A:79:00:00:03')!, _u('funciona')),
          ]));
      final s = ServicoVerificacao(bib, colecao: area, verificador: _Preso());
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
      s.verificar(area.listas.last);
      await t.pump();
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await abrirEnvio(t);
      expect(find.text('Enviar 2 listas para Ver TV'), findsOneWidget, reason: 'a que está a ser verificada não conta');
      await t.tap(doDialogo('Enviar 2 listas'));
      final tarefa = await acabada(t);
      expect(tarefa.resultado, '2 listas enviadas para Ver TV · 2 novas · 1 ainda a verificar');
      expect(player(), ['a.com', 'b.com']);
      s.parar();
    });

    testWidgets('Enviar as marcadas leva também as por verificar e as que não funcionam', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://porver.com/l.m3u')!),
            Importada(contaDeLinha('http://morta.com/c/ 00:1A:79:00:00:01')!, _u('nao_funciona')),
          ]));
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(gestor()));
      await t.pump();
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await abrirEnvio(t);
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'não fica pelo "Verifique-as primeiro"');
      expect(find.text('Enviar 2 listas para Ver TV'), findsOneWidget);
      await t.tap(doDialogo('Enviar 2 listas'));
      final tarefa = await acabada(t);
      expect(tarefa.estado, EstadoTarefa.terminada);
      expect(player(), ['porver.com', 'morta.com']);
      expect(tarefa.resultado, '2 listas enviadas para Ver TV · 2 novas');
    });

    testWidgets('Exportar mostra as duas opções e o aviso; sem marcadas fica desligado', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Exportar 0 listas')).onPressed, isNull);
      await t.tap(find.widgetWithText(OutlinedButton, 'Exportar 0 listas'));
      await t.pump();
      expect(find.byType(AlertDialog), findsNothing);
      await marcarChip(t, 'Todas');
      await t.tap(find.widgetWithText(OutlinedButton, 'Exportar 2 listas'));
      await t.pumpAndSettle();
      for (final texto in [
        'Exportar 2 listas',
        'Accounts.json',
        'Para o sfvip player',
        'Ficheiros .ini num zip',
        'Para o Stalker Portal Player',
        'O ficheiro leva os dados de acesso das listas. Guarda-o num sítio seguro.',
        'Cancelar',
        'Escolher onde guardar',
      ]) {
        expect(doDialogo(texto), findsOneWidget, reason: texto);
      }
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(guardados, isEmpty);
      expect(tarefas.recentes, isEmpty);
    });

    testWidgets('Exportar Accounts.json corre como tarefa e guarda o ficheiro', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await t.tap(find.widgetWithText(OutlinedButton, 'Exportar 2 listas'));
      await t.pumpAndSettle();
      await t.tap(find.text('Escolher onde guardar'));
      final tarefa = await acabada(t);
      expect(guardados, ['Accounts.json']);
      expect(tarefa.estado, EstadoTarefa.terminada);
      expect(tarefa.resultado, '2 listas exportadas. Guardado em Pasta/Accounts.json');
    });

    testWidgets('Exportar com erro de escrita falha e "repetir" volta a guardar com a mesma escolha', (t) async {
      await preparar(t);
      falharGuardar = true;
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Todas');
      await t.tap(find.widgetWithText(OutlinedButton, 'Exportar 2 listas'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ficheiros .ini num zip'));
      await t.pump();
      await t.tap(find.text('Escolher onde guardar'));
      final tarefa = await acabada(t);
      expect(tarefa.estado, EstadoTarefa.falhou);
      expect(tarefa.resultado, 'Sem espaço');
      expect(tarefa.repetir, isNotNull);
      falharGuardar = false;
      await t.runAsync(() => tarefa.repetir!());
      await _esperar(t, () => tarefas.recentes.length == 2);
      expect(guardados, ['listas_stalker.zip', 'listas_stalker.zip']);
      expect(tarefas.recentes.first.estado, EstadoTarefa.terminada);
    });

    testWidgets('no passo 2, ao acabar a verificação a seleção fica só com as listas à vista nos filtros', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!),
            Importada(contaDeLinha('http://morta.com/c/ 00:1A:79:00:00:02')!),
            Importada(contaDeLinha('http://boa2.com/c/ 00:1A:79:00:00:03')!, _u('funciona')),
          ]));
      final s = ServicoVerificacao(bib, colecao: area, verificador: _Rapido(), ritmo: RitmoHost(intervalo: Duration.zero));
      _tamanho(t, 1200, 1200);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      // filtro "Funcionam" e "Por verificar": seleciona as três
      await estado(t, 'Funcionam · 1');
      await estado(t, 'Por verificar · 2');
      await t.tap(find.byKey(const ValueKey('caixaCabecalho')));
      await t.pump();
      expect(find.text('Ações (3)'), findsOneWidget);
      s.verificarVarias(area.listas.where((l) => l.ultima == null).toList());
      await _esperar(t, () => !s.ocupado && s.fimRonda != null);
      await t.pumpAndSettle();
      // a "morta" passou a "Não funciona" (fora dos filtros): sai da seleção; a "boa" continua à vista
      expect(find.text('Ações (2)'), findsOneWidget);
      // sem filtros, a seleção não muda
      await estado(t, 'Funcionam · 2');
      await estado(t, 'Por verificar · 0');
      s.verificarVarias(area.listas);
      await _esperar(t, () => !s.ocupado);
      await t.pumpAndSettle();
      expect(find.text('Ações (2)'), findsOneWidget);
    });

    testWidgets('no passo 2, "Parar" no topo (só a decorrer), com confirmação', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!),
            Importada(contaDeLinha('http://b.com/c/ 00:1A:79:00:00:02')!),
          ]));
      final s = ServicoVerificacao(bib, colecao: area, verificador: _Preso());
      _tamanho(t, 1200, 1200);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      final topo = find.byKey(const ValueKey('pararTopo'));
      expect(topo, findsNothing, reason: 'sem verificação a decorrer');
      s.verificar(area.listas.first);
      await t.pump();
      expect(topo, findsOneWidget);
      // o topo pede confirmação e pára
      await t.tap(topo);
      await t.pumpAndSettle();
      expect(find.text('Parar a verificação?'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Parar'));
      await t.pumpAndSettle();
      expect(s.parada, isTrue);
      expect(topo, findsNothing);
    });

    testWidgets('no passo 2, o menu Ações tem "Parar a verificação" enquanto decorre', (t) async {
      await t.runAsync(() => area.adicionar([Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!)]));
      final s = ServicoVerificacao(bib, colecao: area, verificador: _Preso());
      _tamanho(t, 1200, 1200);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      s.verificar(area.listas.first);
      await t.pump();
      await t.tap(find.textContaining('Ações'));
      await t.pumpAndSettle();
      await t.tap(find.text('Parar a verificação'));
      await t.pumpAndSettle();
      expect(find.text('Parar a verificação?'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Parar'));
      await t.pumpAndSettle();
      expect(s.parada, isTrue);
      await t.tap(find.textContaining('Ações'));
      await t.pumpAndSettle();
      expect(find.text('Parar a verificação'), findsNothing, reason: 'parada: o item sai do menu');
    });

    testWidgets('no telemóvel, o "Parar" do topo é um ícone', (t) async {
      await t.runAsync(() => area.adicionar([Importada(contaDeLinha('http://a.com/c/ 00:1A:79:00:00:01')!)]));
      final s = ServicoVerificacao(bib, colecao: area, verificador: _Preso());
      _tamanho(t, 400, 800);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      s.verificar(area.listas.first);
      await t.pump();
      expect(find.descendant(of: find.byKey(const ValueKey('pararTopo')), matching: find.byIcon(Icons.stop_circle_outlined)),
          findsOneWidget);
      s.parar();
    });

    testWidgets('o "i" do passo 2 abre a explicação da verificação e Voltar fecha-a', (t) async {
      _tamanho(t, 1200, 1200);
      await t.pumpWidget(_app(gestor()));
      await t.pump();
      expect(find.byKey(const ValueKey('infoVerificacao')), findsNothing, reason: 'só no passo 2 e no progresso');
      await abrirPasso(t, 'Verificar');
      // no canto direito da barra do topo
      final info = t.getRect(find.byKey(const ValueKey('infoVerificacao')));
      expect(info.right, greaterThan(1200 - 40), reason: '$info');
      await t.tap(find.byKey(const ValueKey('infoVerificacao')));
      await t.pumpAndSettle();
      expect(find.text('Como é feita a verificação'), findsWidgets);
      expect(find.text('O que a verificação quer saber'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('O que a verificação quer saber'), findsNothing);
    });

    testWidgets('Remover e Limpar o Gestor pedem confirmação', (t) async {
      await preparar(t);
      await abrirPasso(t, 'Verificar');
      await estado(t, 'Funcionam · 1');
      await t.tap(find.byKey(const ValueKey('caixaCabecalho')));
      await t.pump();
      await acao(t, 'Remover do gestor');
      expect(find.text('Remover do Gestor?'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(area.listas, hasLength(2));
      await acao(t, 'Remover do gestor');
      await t.runAsync(() async {
        await t.tap(find.widgetWithText(FilledButton, 'Remover'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pumpAndSettle();
      expect(area.listas.map((l) => hostDe(l.conta.endereco)), ['outra.com']);

      await voltar(t);
      await abrirPasso(t, 'Importar');
      await t.tap(find.text('Limpar o Gestor'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(area.listas, hasLength(1));
      await t.tap(find.text('Limpar o Gestor'));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.widgetWithText(FilledButton, 'Limpar'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pumpAndSettle();
      expect(area.listas, isEmpty);
      expect(bib.listas, hasLength(2), reason: 'o Player não muda');
    });
  });

  group('Gestor sem esperas', () {
    late ServicoVerificacao s;

    Future<void> comTres(WidgetTester t, {int workers = 4}) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://meia.com/l.m3u')!),
            Importada(contaDeLinha('http://morta.com/l.m3u')!, _u('nao_funciona')),
          ]));
      s = ServicoVerificacao(bib, colecao: area, verificador: _Preso(), workers: workers);
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(gestor(s)));
      await t.pump();
    }

    testWidgets('com uma verificação a decorrer, nada fica à espera dela (no resumo, nos passos e no progresso)',
        (t) async {
      await comTres(t);
      s.verificar(area.listas.first);
      await t.pump();
      expect(s.ocupado, isTrue);
      expect(_desligados(), isEmpty);
      await abrirPasso(t, 'Importar');
      expect(find.text('Adicionar lista').hitTestable(), findsOneWidget);
      expect(_desligados(), isEmpty);
      await voltar(t);
      // nos passos 2 e 3 só ficam desligadas as ações que pedem listas escolhidas (no passo 2,
      // dentro do menu Ações)
      await abrirPasso(t, 'Verificar');
      expect(_desligados(), isEmpty);
      await abrirAcoes(t);
      expect(_desligados(), unorderedEquals(['PopupMenuItem<_Acao>: Verificar selecionadas', 'PopupMenuItem<_Acao>: Remover do gestor']));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await marcar(t, '001BOA');
      expect(_desligados(), isEmpty, reason: 'com uma selecionada (mesmo a ser verificada) tudo fica ligado');
      await abrirAcoes(t);
      expect(_desligados(), isEmpty);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      // o progresso: pelo indicador do topo
      await t.tap(find.text('A verificar 0/1'));
      await t.pumpAndSettle();
      expect(find.text('Parar').hitTestable(), findsOneWidget);
      expect(_desligados(), isEmpty);
      await voltar(t);
      await voltar(t);
      await abrirPasso(t, 'Exportar');
      expect(_desligados(), isEmpty, reason: 'a selecionada em Verificar já vem marcada');
      await marcarChip(t, 'Nenhuma');
      expect(_desligados(), unorderedEquals(['FilledButton: Enviar 0 listas', 'OutlinedButton: Exportar 0 listas']));
      await marcarChip(t, 'Todas');
      expect(_desligados(), isEmpty);
      s.parar();
    });

    testWidgets('"Verificar (entra na fila)" com seleção junta à fila a meio de uma verificação', (t) async {
      await comTres(t);
      final [boa, meia, morta] = area.listas;
      s.verificar(boa);
      await t.pump();
      await abrirPasso(t, 'Verificar');
      await marcar(t, '002MEIA');
      await marcar(t, '003MORTA');
      expect(find.text('Ações (2)'), findsOneWidget);
      await acao(t, 'Verificar selecionadas');
      expect([s.aVerificar(boa.id), s.aVerificar(meia.id), s.aVerificar(morta.id)], [true, true, true]);
      expect(s.total, 3, reason: 'juntaram-se à fila (não foi ignorado)');
      expect(find.text('2 listas entraram na fila.'), findsOneWidget);
      // outra vez: já lá estão
      await acao(t, 'Verificar selecionadas');
      expect(find.text('As listas selecionadas já estão na fila.'), findsOneWidget);
      expect(s.total, 3);
    });

    testWidgets('uma lista a ser verificada mostra "A verificar · canal 2/3"; a da fila "Na fila"; '
        'o indicador, o resumo e o passo 2 dizem quantas', (t) async {
      await comTres(t, workers: 1);
      expect(find.text('Nada a decorrer'), findsOneWidget);
      s.verificarVarias(area.listas.take(2));
      await t.pump();
      // o indicador de atividade e a barra do resumo
      expect(find.text('A verificar 0/2'), findsNWidgets(2));
      await abrirPasso(t, 'Verificar');
      // no passo 2, o indicador do topo é o da verificação
      expect(find.text('A verificar 0/2'), findsOneWidget);
      expect(find.descendant(of: linha('001BOA'), matching: find.text('A verificar · canal 2/3')), findsOneWidget);
      expect(find.descendant(of: linha('002MEIA'), matching: find.text('Na fila')), findsOneWidget);
      expect(find.descendant(of: linha('003MORTA'), matching: find.text('Não funciona')), findsOneWidget);
      expect(find.text('Nada a decorrer'), findsNothing);
    });

    testWidgets('remover selecionadas com uma a ser verificada pede confirmação e cancela só essa', (t) async {
      await comTres(t);
      final [boa, meia, morta] = area.listas;
      s.verificarVarias([boa, morta]);
      await t.pump();
      await abrirPasso(t, 'Verificar');
      await marcar(t, '001BOA');
      await marcar(t, '002MEIA');
      await acao(t, 'Remover do gestor');
      expect(find.textContaining('Uma delas está a ser verificada: essa verificação é cancelada.'), findsOneWidget);
      // cancelar não muda nada
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect([s.aVerificar(boa.id), s.aVerificar(morta.id)], [true, true]);
      expect(area.listas, hasLength(3));
      await acao(t, 'Remover do gestor');
      await t.runAsync(() async {
        await t.tap(find.widgetWithText(FilledButton, 'Remover'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pumpAndSettle();
      expect(s.aVerificar(boa.id), isFalse, reason: 'a removida deixou de ser verificada');
      expect(s.aVerificar(morta.id), isTrue, reason: 'a outra continua');
      expect(s.total, 1);
      expect(area.listas.map((l) => l.id), [morta.id]);
      expect(area.porId(meia.id), isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('trocar de passo (e para Ver TV) e voltar mantém o filtro, a seleção, as marcadas e o passo', (t) async {
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://outra.com/c/ 00:1A:79:00:00:02')!, _u('funciona')),
            Importada(contaDeLinha('http://morta.com/l.m3u')!, _u('nao_funciona')),
          ]));
      _tamanho(t, 1200, 1800);
      await t.pumpWidget(_app(inicio(inicial: Seccao.gestor)));
      await t.pump();
      await abrirPasso(t, 'Exportar');
      await marcarChip(t, 'Funcionam');
      await t.tap(find.text('2 · Verificar'));
      await t.pumpAndSettle();
      await estado(t, 'Funcionam · 2');
      await estado(t, 'Não funcionam · 1');
      await estado(t, 'Não funcionam · 1');
      await marcar(t, '002OUTRA');
      expect(find.textContaining('003MORTA'), findsNothing);
      await t.tap(find.text('1 · Importar'));
      await t.pumpAndSettle();
      expect(find.text('Adicionar lista').hitTestable(), findsOneWidget);
      // a Ver TV e de volta ao Gestor: continua no sub-ecrã de importar
      final barra = find.byType(BarraSeccoes);
      await t.tap(find.descendant(of: barra, matching: find.text('Ver TV')));
      await t.pumpAndSettle();
      expect(find.text('Adicionar lista'), findsNothing);
      await t.tap(find.descendant(of: barra, matching: find.text('Gestor')));
      await t.pumpAndSettle();
      expect(find.text('Adicionar lista').hitTestable(), findsOneWidget);
      // pelo resumo, de volta ao passo 2
      await voltar(t);
      await abrirPasso(t, 'Verificar');
      final filtro = t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Funcionam · 2'));
      expect(filtro.selected, isTrue, reason: 'o filtro fica');
      expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Não funcionam · 1')).selected, isFalse);
      expect(find.textContaining('003MORTA'), findsNothing);
      expect(t.widget<CheckboxListTile>(linha('002OUTRA')).value, isTrue, reason: 'a seleção fica');
      expect(t.widget<CheckboxListTile>(linha('001BOA')).value, isFalse);
      expect(find.text('Ações (1)'), findsOneWidget);
      await t.tap(find.text('3 · Exportar'));
      await t.pumpAndSettle();
      expect(find.text('2 marcadas'), findsOneWidget, reason: 'as marcadas ficam');
    });

    testWidgets('Voltar num passo regressa ao resumo (foco no cartão do passo); no resumo vai para Ver TV',
        (t) async {
      ecraTvTeste(t);
      await t.runAsync(() => area.adicionar([Importada(contaDeLinha('http://boa.com/l.m3u')!)]));
      await t.pumpWidget(_app(inicio(inicial: Seccao.gestor)));
      await t.pump();
      for (final (n, passo) in [(1, 'Importar'), (3, 'Exportar'), (2, 'Verificar')]) {
        await abrirPasso(t, passo);
        expect(find.byKey(ValueKey('faixa $n')).hitTestable(), findsOneWidget, reason: 'a faixa no passo $n');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byKey(ValueKey('faixa $n')), findsNothing, reason: 'sem faixa no resumo');
        expect(find.text('Gestor de listas'), findsOneWidget);
        expect(_focado(), startsWith('$n | $passo'), reason: 'o foco volta ao cartão $n');
      }
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Gestor de listas'), findsNothing, reason: 'agora sim, Ver TV');
    });

    testWidgets('na TV (960 com a barra lateral) a linha de cima do passo 2 cabe e tudo se alcança com as setas',
        (t) async {
      ecraTvTeste(t);
      await t.runAsync(() => area.adicionar([
            Importada(contaDeLinha('http://boa.com/c/ 00:1A:79:00:00:01')!, _u('funciona')),
            Importada(contaDeLinha('http://meia.com/l.m3u')!),
          ]));
      await t.pumpWidget(_app(inicio(inicial: Seccao.gestor)));
      await t.pump();
      await abrirPasso(t, 'Verificar');
      await marcar(t, '001BOA');
      for (final f in [find.byKey(const ValueKey('botaoAcoes')), find.byType(TextField)]) {
        final r = t.getRect(f);
        expect(r.left >= BarraSeccoes.largura && r.right <= 960, isTrue, reason: '$f em $r');
      }
      // (o toque não deixa o foco no comando: volta-se à linha com Tab) e CIMA até à faixa
      await _irPara(t, '001BOA');
      const faixa = '1 · Importar | 2 · Verificar | 3 · Exportar';
      for (var i = 0; i < 8 && textosFocados() != faixa; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowUp);
      }
      expect(textosFocados(), faixa);
      // BAIXO na faixa entra no passo (pela pesquisa)
      await teclaDpad(t, LogicalKeyboardKey.arrowDown);
      bool noPasso() =>
          FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<PassoVerificar>() != null;

      // daí, tudo o que se alcança só com setas (sem sair do passo): de cada controlo, as quatro
      // setas; cada um que é novo também é explorado
      final vistos = <String>{};
      final rotulos = <String?>{};
      final porVer = [FocusManager.instance.primaryFocus!];
      final explorados = <FocusNode>{};
      while (porVer.isNotEmpty && explorados.length < 40) {
        final no = porVer.removeLast();
        if (!explorados.add(no)) continue;
        for (final k in [
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ]) {
          no.requestFocus();
          await t.pump();
          await teclaDpad(t, k);
          final novo = FocusManager.instance.primaryFocus;
          if (novo == null || !noPasso()) continue;
          vistos.add(textosFocados());
          rotulos.add(novo.debugLabel);
          if (!explorados.contains(novo)) porVer.add(novo);
        }
      }
      final caminho = vistos.join(' / ');
      for (final v in [
        'Funcionam · 1', 'Inconclusivas · 0', 'Não funcionam · 0', 'Por verificar · 1', 'Ações (1)', '001BOA', '002MEIA',
      ]) {
        expect(caminho, contains(v), reason: caminho);
      }
      expect(rotulos, containsAll(['Pesquisar listas', 'Selecionar as visíveis']), reason: '$rotulos');
      // e as ações: a tecla Menu numa linha abre o menu, com o foco no 1.º item; BAIXO percorre-o
      await _irPara(t, '002MEIA');
      await teclaDpad(t, LogicalKeyboardKey.contextMenu);
      await t.pumpAndSettle();
      final menu = [textosFocados()];
      for (var i = 0; i < 2; i++) {
        await teclaDpad(t, LogicalKeyboardKey.arrowDown);
        menu.add(textosFocados());
      }
      expect(menu, ['Verificar selecionadas', 'Verificar todas', 'Remover do gestor']);
      // Voltar fecha o menu e o foco volta à linha
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(textosFocados(), contains('002MEIA'));
    });
  });
}
