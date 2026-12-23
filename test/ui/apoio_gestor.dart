/// O Gestor com fontes, verificador e ficheiros falsos, para os testes do ecrã.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/guardar_ficheiro.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/importar/pesquisa_fontes.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/protocolos/protocolo.dart';
import 'package:player_iptv/rede/http.dart';
import 'package:player_iptv/tarefas/servico_tarefas.dart';
import 'package:player_iptv/ui/design/mensagens.dart';
import 'package:player_iptv/ui/gestor/acoes_gestor.dart';
import 'package:player_iptv/ui/gestor/tela_gestor.dart';
import 'package:player_iptv/ui/principal/tela_principal.dart';
import 'package:player_iptv/ui/realce_foco.dart';
import 'package:player_iptv/ui/tema.dart';
import 'package:player_iptv/verificar/estado.dart';
import 'package:player_iptv/verificar/servico.dart';
import 'package:player_iptv/verificar/verificador.dart';
import 'package:player_iptv/verificar/video.dart' show AmostraVideo, amostraZona;

const siteA = 'https://a.pt/', siteB = 'https://b.pt/';
final hojeTeste = DateTime(2026, 3, 10, 20);

/// `http://<host>.tv/…`: o nome do servidor diz o resultado (ver [VerificadorFalso]).
Conta contaDe(String host) => contaDeLinha('http://$host.tv/get.php?username=u&password=p&type=m3u')!;
String hostDaLista(Lista l) => Uri.parse(l.conta.endereco).host.replaceAll('.tv', '');

UltimaVerificacao resultado(String estado, {String motivo = ''}) => UltimaVerificacao(
    estado: estado, data: hojeTeste.subtract(const Duration(minutes: 5)), validade: '', motivo: motivo);

/// O que cada fonte dá (null = falha); com [porta], espera por ela.
class FontesFalsas extends PesquisaFontes {
  FontesFalsas(this.dao);
  final Map<String, List<String>?> dao;
  Completer<void>? porta;
  final lidas = <String>[];

  @override
  Future<ResultadoFonte> ler(Fonte f, DateTime inicio, DateTime fim,
      {void Function(int encontradas)? aoProgresso, bool Function()? cancelado}) async {
    lidas.add(f.valor);
    await porta?.future;
    if (cancelado?.call() ?? false) throw Cancelado();
    final l = dao[f.valor];
    if (l == null) return ResultadoFonte(f, aviso: 'sem rede', falhou: true);
    return ResultadoFonte(f, listas: [for (final h in l) Importada(contaDe(h), null, f.origem)]);
  }
}

/// «boa…» funciona, «inc…» fica inconclusiva, «presa…» espera por [soltar] no canal 2 de 3; o resto
/// não funciona.
class VerificadorFalso extends Verificador {
  VerificadorFalso() : super(pausaReteste: Duration.zero);
  final _porta = Completer<void>();
  void soltar() => _porta.isCompleted ? null : _porta.complete();

  @override
  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) async {
    final h = Uri.parse(conta.endereco).host;
    (Zone.current[amostraZona] as AmostraVideo?)?.bytes = Uint8List.fromList(h.codeUnits);
    if (h.startsWith('presa')) {
      aviso?.call('canal 2/3 · RTP 1 · variante 1/2 · RTP 1 HD');
      await _porta.future;
      cancelamento?.verificar();
      return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    }
    if (h.startsWith('boa')) return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    if (h.startsWith('inc')) return const ResultadoVerificacao(EstadoV.inconclusivo, 'demorou');
    return const ResultadoVerificacao(EstadoV.naoFunciona, 'acesso recusado');
  }

  @override
  Future<ResultadoVerificacao> verificarComLimite(Conta conta, List<String> canaisTeste,
          {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso, Duration? limite}) =>
      // sem o relógio do limite: o teste não pode acabar com tempos pendentes
      verificarUmaVez(conta, canaisTeste, timeout: timeout, cancelamento: cancelamento, aviso: aviso);
}

class ApoioGestor {
  late Directory pasta;
  late Biblioteca bib;
  late AreaGestor area;
  late Preferencias prefs;
  late ServicoTarefas tarefas;
  final verificador = VerificadorFalso();
  late ServicoVerificacao servico;
  late FontesFalsas fontes;
  late Rotina rotina;
  final guardados = <String>[];

  /// As listas (e o canal) abertas em «Ver já».
  final abertos = <(String, Canal?)>[];
  bool falharGuardar = false;

  /// Prepara tudo. `gestor` e `verTv`: o servidor e o estado ('' = por verificar).
  static Future<ApoioGestor> criar(WidgetTester t,
      {Map<String, String> gestor = const {},
      Map<String, String> verTv = const {},
      Map<String, List<String>?> fontes = const {siteA: [], siteB: []},
      int muitas = 200,
      bool porServidor = false,
      Future<Uint8List?> Function(Uint8List)? tirarImagem}) async {
    final a = ApoioGestor();
    Importada nova(MapEntry<String, String> e) => Importada(
        contaDe(e.key), e.value.isEmpty ? null : resultado(e.value, motivo: e.value == 'funciona' ? '' : 'motivo'));
    await t.runAsync(() async {
      a.pasta = Directory.systemTemp.createTempSync('gestor_ecra');
      a.bib = await Biblioteca.abrir(a.pasta);
      a.area = await AreaGestor.abrir(a.pasta);
      if (gestor.isNotEmpty) await a.area.adicionar([for (final e in gestor.entries) nova(e)]);
      if (verTv.isNotEmpty) await a.bib.adicionar([for (final e in verTv.entries) nova(e)]);
    });
    a.prefs = Preferencias.omissao()..gestorPorServidor = porServidor;
    for (final s in [...a.prefs.sitesListas]) {
      a.prefs.removerSiteListas(s);
    }
    for (final c in [...a.prefs.canaisTelegram]) {
      a.prefs.removerCanalTelegram(c);
    }
    for (final s in fontes.keys) {
      a.prefs.juntarSiteListas(s);
    }
    a.prefs.escolherFontes(sites: fontes.keys.toSet(), canais: {}, verTv: true);
    a.tarefas = ServicoTarefas();
    a.servico = ServicoVerificacao(a.bib,
        colecao: a.area,
        verificador: a.verificador,
        ritmo: RitmoHost(intervalo: Duration.zero),
        preferencias: a.prefs,
        aoLerCanais: a.area.guardarCanais);
    a.fontes = FontesFalsas({...fontes});
    a.rotina = Rotina(
        biblioteca: a.bib,
        area: a.area,
        servico: a.servico,
        pesquisa: a.fontes,
        preferencias: a.prefs,
        espera: const Duration(milliseconds: 5),
        muitas: muitas,
        tirarImagem: tirarImagem,
        agora: () => hojeTeste);
    addTearDown(() async {
      a.verificador.soltar();
      a.rotina.dispose();
      a.tarefas.dispose();
      try {
        a.pasta.deleteSync(recursive: true);
      } on FileSystemException {/* Windows */}
    });
    return a;
  }

  Widget get tela => TelaGestor(
      biblioteca: bib,
      area: area,
      servico: servico,
      tarefas: tarefas,
      rotina: rotina,
      preferencias: prefs,
      agora: () => hojeTeste,
      verCanal: (_, _, _, l, c) async => abertos.add((hostDaLista(l), c)),
      guardar: (nome, Uint8List bytes, mime) async {
        guardados.add(nome);
        if (falharGuardar) throw const ErroGuardar('Sem espaço');
        return ResultadoGuardar('Pasta/$nome');
      });

  /// O Gestor dentro da casca da app.
  Widget casca({Seccao inicial = Seccao.gestor, Widget? verTv}) => TelaPrincipal(
        inicial: inicial,
        tarefas: tarefas,
        verificacao: servico,
        rotina: rotina,
        enviarBoas: AcoesGestor(
                biblioteca: bib, area: area, servico: servico, tarefas: tarefas, rotina: rotina, preferencias: prefs)
            .enviarJa,
        verTv: verTv ?? const Scaffold(body: Center(child: TextButton(onPressed: _nada, child: Text('ecrã ver tv')))),
        gestor: tela,
        definicoes: const Scaffold(body: Center(child: TextButton(onPressed: _nada, child: Text('ecrã definições')))),
      );

  static void _nada() {}

  /// Abre o Gestor (na casca) com este tamanho.
  Future<void> abrir(WidgetTester t,
      {double largura = 1200, double altura = 1800, Seccao inicial = Seccao.gestor}) async {
    t.view.physicalSize = Size(largura, altura);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // as mensagens por cima de tudo, como na app
    await t.pumpWidget(MaterialApp(
        theme: temaApp(),
        builder: (_, c) => TemaConformeRealce(child: AnfitriaoMensagens(child: c!)),
        home: casca(inicial: inicial)));
    await t.pump();
  }

  List<String> get emVerTv => [for (final l in bib.listas) hostDaLista(l)];
  List<String> get noGestor => [for (final l in area.listas) hostDaLista(l)];
}

/// Deixa acabar o trabalho em disco (IO real), com um frame entre cada passo.
/// `voltas`: mais do que as habituais só quando há dezenas de listas a verificar.
Future<void> esperar(WidgetTester t, bool Function() feito, {int voltas = 200}) async {
  for (var i = 0; i < voltas && !feito(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 10));
  }
  expect(feito(), isTrue, reason: 'esperou $voltas voltas');
  await assentar(t);
}

/// Deixa acabar as transições (sem esperar por animações que não acabam).
Future<void> assentar(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> tocar(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await assentar(t);
}
