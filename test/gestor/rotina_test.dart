import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/area_gestor.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/importar/pesquisa_fontes.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/protocolos/protocolo.dart';
import 'package:player_iptv/rede/http.dart';
import 'package:player_iptv/verificar/estado.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart' show MomentoRotina, momentoDe;
import 'package:player_iptv/verificar/servico.dart';
import 'package:player_iptv/verificar/verificador.dart';
import 'package:player_iptv/verificar/video.dart' show AmostraVideo, amostraZona;

const _sa = 'https://a.pt/', _sb = 'https://b.pt/';

Conta _conta(String host) => contaDeLinha('http://$host.tv/get.php?username=u&password=p&type=m3u')!;
String _host(Lista l) => Uri.parse(l.conta.endereco).host.replaceAll('.tv', '');

/// Fontes falsas: o que cada uma dá (null = falha). Com [porta], espera por ela.
class _Fontes extends PesquisaFontes {
  _Fontes(this.dao);
  final Map<String, List<String>?> dao;
  Completer<void>? porta;
  final lidas = <(String, DateTime, DateTime)>[];

  @override
  Future<ResultadoFonte> ler(Fonte f, DateTime inicio, DateTime fim,
      {void Function(int encontradas)? aoProgresso, bool Function()? cancelado}) async {
    lidas.add((f.valor, inicio, fim));
    await porta?.future;
    if (cancelado?.call() ?? false) throw Cancelado();
    final l = dao[f.valor];
    if (l == null) return ResultadoFonte(f, aviso: 'sem rede', falhou: true);
    return ResultadoFonte(f, listas: [for (final h in l) Importada(_conta(h), null, f.origem)]);
  }
}

/// O nome do servidor diz o resultado: «boa…», «inc…» (também na 2.ª volta), «presa…» só acaba com a
/// porta; o resto não funciona.
class _Falso extends Verificador {
  _Falso() : super(pausaReteste: Duration.zero);
  final comecadas = <String>[];
  final porta = Completer<void>();

  /// Deixa o nome do servidor como se fosse o início do vídeo.
  bool comVideo = false;

  /// Com ela, a 2.ª volta das «inc…» espera e depois funciona.
  Completer<void>? prenderSegunda;

  @override
  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) async {
    final h = Uri.parse(conta.endereco).host;
    comecadas.add(h);
    if (comVideo) (Zone.current[amostraZona] as AmostraVideo?)?.bytes = Uint8List.fromList(h.codeUnits);
    if (h.startsWith('presa')) {
      while (!porta.isCompleted) {
        cancelamento?.verificar();
        await Future<void>.delayed(const Duration(milliseconds: 3));
      }
      return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    }
    if (h.startsWith('boa')) return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    if (h.startsWith('inc') && prenderSegunda != null && timeout > const Duration(seconds: 8)) {
      while (!prenderSegunda!.isCompleted) {
        cancelamento?.verificar();
        await Future<void>.delayed(const Duration(milliseconds: 3));
      }
      return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    }
    if (h.startsWith('inc')) return const ResultadoVerificacao(EstadoV.inconclusivo, 'demorou');
    return const ResultadoVerificacao(EstadoV.naoFunciona, 'acesso recusado');
  }
}

Future<void> _ate(bool Function() f) async {
  final fim = DateTime.now().add(const Duration(seconds: 5));
  while (!f() && DateTime.now().isBefore(fim)) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(f(), isTrue, reason: 'esperou 5 s');
}

void main() {
  late Directory pasta;
  late Biblioteca bib;
  late AreaGestor area;
  late Preferencias prefs;
  late _Falso falso;
  late ServicoVerificacao servico;
  late _Fontes fontes;
  late Rotina r;

  Rotina criar(Map<String, List<String>?> dao,
      {Duration espera = const Duration(milliseconds: 5), int muitas = 200, int? workers, Future<Uint8List?> Function(Uint8List)? tirarImagem}) {
    fontes = _Fontes(dao);
    falso = _Falso();
    servico = ServicoVerificacao(bib,
        colecao: area,
        verificador: falso,
        workers: workers,
        ritmo: RitmoHost(intervalo: Duration.zero),
        preferencias: prefs,
        aoLerCanais: area.guardarCanais);
    r = Rotina(
        biblioteca: bib,
        area: area,
        servico: servico,
        pesquisa: fontes,
        preferencias: prefs,
        espera: espera,
        muitas: muitas,
        tirarImagem: tirarImagem,
        agora: () => DateTime(2026, 3, 10, 20));
    addTearDown(r.dispose);
    return r;
  }

  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('rotina');
    bib = await Biblioteca.abrir(pasta);
    area = await AreaGestor.abrir(pasta);
    prefs = Preferencias.omissao();
    for (final s in prefs.sitesListas) {
      prefs.removerSiteListas(s);
    }
    prefs
      ..juntarSiteListas(_sa)
      ..juntarSiteListas(_sb)
      ..escolherFontes(sites: {_sa, _sb}, canais: {}, verTv: true);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  List<String> verTv() => [for (final l in bib.listas) _host(l)];

  test('diz «Pronto» com as difíceis ainda por acabar; as boas que apareçam depois também vão para Ver TV', () async {
    criar({_sa: ['boa1', 'inc1'], _sb: []});
    prefs.enviarInconclusivas = false;
    falso.prenderSegunda = Completer<void>();
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    expect((r.aInsistir, r.porVerificar, r.aCorrer), (true, 1, false));
    expect(momentoDe(r, servico), MomentoRotina.fim);
    expect(verTv(), ['boa1']);
    falso.prenderSegunda!.complete();
    await _ate(() => !servico.ocupado && verTv().length == 2);
    expect((r.aInsistir, r.total, r.funcionam), (false, 2, 2));
  });

  test('parar com o «Pronto» já dito fica pronto, com o que se soube das difíceis', () async {
    criar({_sa: ['boa1', 'inc1'], _sb: []});
    falso.prenderSegunda = Completer<void>();
    await r.atualizarTudo();
    await _ate(() => r.aInsistir);
    r.parar();
    await _ate(() => !servico.ocupado);
    expect((r.fase, r.aInsistir), (FaseRotina.fim, false));
    expect(momentoDe(r, servico), MomentoRotina.fim);
    falso.prenderSegunda!.complete();
  });

  group('com muitas listas', () {
    List<String> hosts(String p, int n) => [for (var i = 0; i < n; i++) '$p$i'];

    test('pára ao chegar à meta; as outras ficam por verificar e «Verificar o resto» acaba-as', () async {
      prefs.metaListas = 50;
      criar({_sa: hosts('boa', 60), _sb: []}, muitas: 55, workers: 1);
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.naMeta, r.funcionam, r.porVerificar, r.aInsistir, r.aCorrer), (true, 50, 10, false, false));
      expect(servico.ocupado, isFalse);
      expect(verTv(), hasLength(50));
      await r.verificarResto();
      await _ate(() => r.fase == FaseRotina.fim && r.porVerificar == 0);
      expect((r.naMeta, r.funcionam, r.meta), (false, 60, 0));
      expect(verTv(), hasLength(60));
    });

    test('com poucas listas não há meta', () async {
      prefs.metaListas = 50;
      criar({_sa: hosts('boa', 60), _sb: []}, muitas: 60, workers: 1);
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.naMeta, r.funcionam, r.meta), (false, 60, 0));
    });

    test('mudar a meta a meio vale logo', () async {
      prefs.metaListas = 0;
      criar({_sa: [...hosts('boa', 55), 'presa1', 'presa2'], _sb: []}, muitas: 55, workers: 2);
      await r.atualizarTudo();
      await _ate(() => r.funcionam == 55);
      expect(r.fase, FaseRotina.aVerificar);
      r.meta = 50;
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.naMeta, r.porVerificar, prefs.metaListas), (true, 2, 50));
    });

    test('parada na meta, uma maior continua', () async {
      prefs.metaListas = 50;
      criar({_sa: hosts('boa', 105), _sb: []}, muitas: 55, workers: 1);
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      r.meta = 100;
      await _ate(() => r.fase == FaseRotina.fim && r.funcionam == 100);
      expect((r.naMeta, r.porVerificar), (true, 5));
    });

    test('à meta, as que esperavam a 2.ª volta ficam com o resultado da 1.ª', () async {
      prefs.metaListas = 50;
      falso = _Falso();
      criar({_sa: ['inc1', ...hosts('boa', 60)], _sb: []}, muitas: 55, workers: 1);
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.naMeta, r.funcionam, r.inconclusivas, r.porVerificar), (true, 50, 1, 10));
    });

    test('a meta não pára o que se pediu à mão', () async {
      prefs.metaListas = 50;
      await area.adicionar([Importada(_conta('presa9'), null)]);
      criar({_sa: hosts('boa', 60), _sb: []}, muitas: 55, workers: 2);
      unawaited(servico.verificar(area.listas.single));
      await r.atualizarTudo();
      await _ate(() => r.naMeta && r.fase == FaseRotina.fim);
      expect(servico.aVerificar(area.listas.first.id), isTrue);
      falso.porta.complete();
    });
  });

  group('imagem do canal', () {
    test('só das que funcionam, uma de cada vez, sem a verificação esperar; sem imagem não há nada', () async {
      var aoMesmoTempo = 0, pior = 0;
      final porta = Completer<void>();
      criar({_sa: ['boa1', 'ma1', 'boa2', 'boa3']}, tirarImagem: (v) async {
        pior = ++aoMesmoTempo > pior ? aoMesmoTempo : pior;
        await porta.future;
        aoMesmoTempo--;
        final h = String.fromCharCodes(v);
        if (h.startsWith('boa2')) return null;
        if (h.startsWith('boa3')) throw StateError('vídeo cortado');
        return v;
      });
      falso.comVideo = true;
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      Lista l(String h) => bib.listas.firstWhere((l) => _host(l) == h);
      expect(r.imagemDe(l('boa1')), isNull);
      porta.complete();
      await _ate(() => r.imagemDe(l('boa1')) != null);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(String.fromCharCodes(r.imagemDe(l('boa1'))!), 'boa1.tv');
      expect(r.imagemDe(l('boa2')), isNull);
      expect(r.imagemDe(l('boa3')), isNull);
      expect(pior, 1);
    });

    test('não guarda mais do que as que se mostram', () async {
      var pedidas = 0;
      criar({_sa: [for (var i = 0; i < 26; i++) 'boa$i']}, tirarImagem: (v) async {
        pedidas++;
        return v;
      });
      falso.comVideo = true;
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim && pedidas >= Rotina.maximoImagens);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(pedidas, Rotina.maximoImagens);
    });

    test('outra vez «Atualizar tudo»: a imagem é a de agora', () async {
      final abertas = <Completer<void>>[];
      var n = 0;
      criar({_sa: ['boa1']}, tirarImagem: (v) async {
        final minha = ++n;
        await (abertas..add(Completer<void>())).last.future;
        return Uint8List.fromList([minha]);
      });
      falso.comVideo = true;
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim && n == 1);
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect(n, 1);
      abertas[0].complete();
      await _ate(() => n == 2);
      expect(r.imagemDe(bib.listas.single), isNull, reason: 'a antiga não serve');
      abertas[1].complete();
      await _ate(() => r.imagemDe(bib.listas.single) != null);
      expect(r.imagemDe(bib.listas.single), [2]);
    });
  });

  test('uma de cada fonte e de cada servidor antes de repetir, com as mais recentes à frente', () async {
    criar({}, workers: 1);
    Conta c(String host, int n) => contaDeLinha('http://$host.tv/get.php?username=u$n&password=p&type=m3u')!;
    fontes = _Fontes({});
    final a = Fonte.site(_sa).origem, b = Fonte.site(_sb).origem;
    final ordem = ordemDaRotina([
      Importada(c('x', 1), null, a),
      Importada(c('x', 2), null, a),
      Importada(c('x', 3), null, a),
      Importada(c('y', 1), null, a),
      Importada(c('z', 1), null, b),
      Importada(c('x', 4), null, b),
    ]);
    expect([for (final i in ordem) i.conta.endereco.contains('//x') ? 'x' : Uri.parse(i.conta.endereco).host[0]],
        ['x', 'z', 'y', 'x', 'x', 'x']);
  });

  group('as que falharam há pouco', () {
    UltimaVerificacao u(String estado, int dias) => UltimaVerificacao(
        estado: estado, data: DateTime(2026, 3, 10, 20).subtract(Duration(days: dias)), validade: '', motivo: '');

    test('não se repetem durante 3 dias; as de Ver TV e as inconclusivas verificam-se sempre', () async {
      await bib.adicionar([Importada(_conta('ma0'), u('nao_funciona', 1))]);
      await area.adicionar([
        Importada(_conta('ma1'), u('nao_funciona', 1)),
        Importada(_conta('ma2'), u('nao_funciona', 4)),
        Importada(_conta('inc1'), u('inconclusivo', 1)),
      ]);
      criar({_sa: ['ma0', 'ma1', 'ma2', 'inc1'], _sb: []});
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect(falso.comecadas.toSet(), {'ma0.tv', 'ma2.tv', 'inc1.tv'});
      expect((r.total, r.saltadas), (3, 1));
    });

    test('todas saltadas: acaba logo e diz quantas', () async {
      await area.adicionar([Importada(_conta('ma1'), u('nao_funciona', 1))]);
      criar({_sa: ['ma1'], _sb: []});
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.total, r.saltadas), (0, 1));
      expect(falso.comecadas, isEmpty);
    });

    test('com a opção desligada, verificam-se', () async {
      prefs.saltarFalhadas = false;
      await area.adicionar([Importada(_conta('ma1'), u('nao_funciona', 1))]);
      criar({_sa: ['ma1'], _sb: []});
      await r.atualizarTudo();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.total, r.saltadas), (1, 0));
    });
  });

  test('sem nenhuma boa ainda, espera pelas difíceis antes de dizer que acabou', () async {
    criar({_sa: ['inc1', 'ma1'], _sb: []});
    falso.prenderSegunda = Completer<void>();
    await r.atualizarTudo();
    await _ate(() => servico.soDificeis);
    expect(r.fase, FaseRotina.aVerificar);
    falso.prenderSegunda!.complete();
    await _ate(() => r.fase == FaseRotina.fim);
  });

  test('procura, verifica só o que encontrou e as de Ver TV, e envia as boas', () async {
    await bib.adicionar([Importada(_conta('boa0'), null), Importada(_conta('ma0'), null)]);
    await area.adicionar([Importada(_conta('boa9'), null)]);
    criar({_sa: ['boa1', 'ma1'], _sb: ['boa1', 'inc1']});
    expect(r.fase, FaseRotina.parada);
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim && !r.aInsistir);
    expect(falso.comecadas, isNot(contains('boa9.tv')), reason: 'as que já estavam no Gestor não se tocam');
    expect(verTv(), ['boa0', 'ma0', 'boa1', 'inc1'], reason: 'nunca tira nenhuma e não envia as que falham');
    expect(bib.listas[1].ultima!.estado, 'nao_funciona', reason: 'as que já lá estavam ficam com o resultado');
    expect((r.total, r.feitas, r.funcionam, r.inconclusivas, r.falharam), (5, 5, 2, 1, 2));
    expect((r.boasEmVerTv, r.inconclusivasEmVerTv, r.novas), (2, 1, 1), reason: 'a nova inconclusiva conta-se à parte');
    expect([for (final l in r.deixaramDeFuncionar) _host(l)], ['ma0']);
    expect({for (final l in r.acabadas) _host(l)}, {'boa0', 'boa1'});
    expect({for (final l in fontes.lidas) (l.$2, l.$3)}, {(DateTime(2026, 3, 10), DateTime(2026, 3, 10))});
  });

  test('as boas ficam em Ver TV sem esperar pelo fim; as inconclusivas só depois da 2.ª volta', () async {
    criar({_sa: ['boa1', 'presa1', 'inc1'], _sb: []});
    unawaited(r.atualizarTudo());
    await _ate(() => verTv().contains('boa1'));
    expect(r.fase, FaseRotina.aVerificar);
    expect(verTv(), isNot(contains('presa1')));
    falso.porta.complete();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(verTv().toSet(), {'boa1', 'inc1', 'presa1'});
    expect(falso.comecadas.where((h) => h == 'inc1.tv').length, 2);
  });

  test('com «enviar também as inconclusivas» desligado, ficam no Gestor', () async {
    prefs.enviarInconclusivas = false;
    criar({_sa: ['boa1', 'inc1'], _sb: []});
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(verTv(), ['boa1']);
    expect(area.listas, hasLength(2));
  });

  test('uma fonte que falha não pára as outras; «Tentar outra vez» junta o que ela dá', () async {
    criar({_sa: null, _sb: ['boa1']});
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    expect([for (final f in r.fontesFalhadas) (f.fonte.valor, f.aviso)], [(_sa, 'sem rede')]);
    fontes.dao[_sa] = ['boa2', 'boa1'];
    await r.repetirFalhadas();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(r.fontesFalhadas, isEmpty);
    expect(verTv(), ['boa1', 'boa2']);
    expect((r.total, r.novas), (2, 2));
  });

  test('parar a procurar volta ao princípio e não junta nada', () async {
    criar({_sa: ['boa1'], _sb: []});
    fontes.porta = Completer();
    final f = r.atualizarTudo();
    expect(r.fase, FaseRotina.aProcurar);
    r.parar();
    fontes.porta!.complete();
    await f;
    expect(r.fase, FaseRotina.parada);
    expect(area.listas, isEmpty);
  });

  test('parar a verificar envia as boas que já havia; continuar verifica só as que faltavam', () async {
    criar({_sa: ['boa1', 'presa1', 'presa2'], _sb: []}, espera: const Duration(minutes: 1));
    unawaited(r.atualizarTudo());
    await _ate(() => r.feitas == 1);
    r.parar();
    await _ate(() => verTv().isNotEmpty);
    expect((r.fase, r.porVerificar), (FaseRotina.interrompida, 2));
    falso.comecadas.clear();
    unawaited(r.continuar());
    falso.porta.complete();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(falso.comecadas.toSet(), {'presa1.tv', 'presa2.tv'});
    expect(verTv().toSet(), {'boa1', 'presa1', 'presa2'});
  });

  test('repetir uma fonte depois do fim: vê-se que está a ler, e Parar fica com o que já havia', () async {
    criar({_sa: null, _sb: ['boa1']});
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    fontes.dao[_sa] = ['boa2'];
    fontes.porta = Completer();
    final f = r.repetirFalhadas();
    expect(momentoDe(r, servico), MomentoRotina.aProcurar);
    r.parar();
    expect((r.aRepetir, momentoDe(r, servico)), (false, MomentoRotina.fim));
    fontes.porta!.complete();
    await f;
    expect(verTv(), ['boa1']);
    expect(r.fontesFalhadas, hasLength(1), reason: 'ainda se pode tentar outra vez');
  });

  test('repetir uma fonte depois de Parar verifica também as que faltavam', () async {
    criar({_sa: null, _sb: ['boa1', 'presa1']});
    unawaited(r.atualizarTudo());
    await _ate(() => r.feitas == 1);
    r.parar();
    await _ate(() => !servico.ocupado);
    expect((r.fase, r.porVerificar), (FaseRotina.interrompida, 1));
    fontes.dao[_sa] = ['boa2'];
    falso.porta.complete();
    await r.repetirFalhadas();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(verTv().toSet(), {'boa1', 'presa1', 'boa2'});
    expect((r.total, r.feitas), (3, 3));
  });

  test('parar noutro sítio (o serviço) também pára a rotina', () async {
    criar({_sa: ['presa1'], _sb: []});
    unawaited(r.atualizarTudo());
    await _ate(() => falso.comecadas.isNotEmpty);
    servico.parar();
    expect(r.fase, FaseRotina.interrompida);
  });

  test('ao fazer pausa envia logo o que já há', () async {
    criar({_sa: ['boa1', 'presa1'], _sb: []}, espera: const Duration(minutes: 1));
    unawaited(r.atualizarTudo());
    await _ate(() => r.feitas == 1);
    expect(verTv(), isEmpty);
    servico.pausar();
    await _ate(() => verTv().contains('boa1'));
    servico.retomar();
    falso.porta.complete();
    await _ate(() => r.fase == FaseRotina.fim);
  });

  test('cancelar uma lista: sai das contas e a rotina acaba na mesma', () async {
    criar({_sa: ['boa1', 'presa1'], _sb: []});
    unawaited(r.atualizarTudo());
    await _ate(() => r.feitas == 1);
    servico.cancelar(area.listas.firstWhere((l) => _host(l) == 'presa1').id);
    await _ate(() => r.fase == FaseRotina.fim);
    expect((r.total, r.feitas), (1, 1));
  });

  test('uma lista tirada de Ver TV a meio não volta a entrar', () async {
    await bib.adicionar([Importada(_conta('presa1'), null)]);
    criar({_sa: [], _sb: []});
    unawaited(r.atualizarTudo());
    await _ate(() => falso.comecadas.isNotEmpty);
    await bib.remover(bib.listas.single.id);
    falso.porta.complete();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(verTv(), isEmpty);
  });

  test('uma verificação à mão a decorrer não é enviada', () async {
    await area.adicionar([Importada(_conta('presa9'), null)]);
    criar({_sa: ['boa1'], _sb: []});
    unawaited(servico.verificar(area.listas.single));
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    expect(servico.ocupado, isTrue, reason: 'a rotina acaba sem esperar pela outra');
    falso.porta.complete();
    await _ate(() => !servico.ocupado);
    expect(verTv(), ['boa1']);
  });

  group('as que se pedem', () {
    Future<List<Lista>> juntar(List<String> hosts, {String? estado}) async {
      await area.adicionar([
        for (final h in hosts)
          Importada(_conta(h), estado == null ? null : UltimaVerificacao(
              estado: estado, data: DateTime(2026, 3, 10, 12), validade: '', motivo: '')),
      ]);
      return area.listas;
    }

    test('contam-se e veem-se como as outras, mas não vão sozinhas para Ver TV', () async {
      final ls = await juntar(['boa1', 'ma1', 'inc1']);
      criar({}, tirarImagem: (v) async => v);
      falso.comVideo = true;
      r.verificarPedidas(ls);
      expect((r.aPedido, momentoDe(r, servico)), (true, MomentoRotina.aMao));
      await _ate(() => r.fase == FaseRotina.fim && !servico.ocupado && r.imagemDe(ls.first) != null);
      expect((r.total, r.funcionam, r.inconclusivas, r.falharam), (3, 1, 1, 1));
      expect([for (final l in r.paraVer) _host(l)], ['boa1']);
      expect([for (final l in r.porEnviar) _host(l)], ['boa1']);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(verTv(), isEmpty);
      await bib.receber(r.porEnviar, ModoEnvio.adicionar);
      expect(r.porEnviar, isEmpty);
      expect(r.paraVer.single, same(bib.listas.single), reason: 'já em Ver TV, abre-se essa');
    });

    test('com muitas também há meta, e «Verificar o resto»', () async {
      prefs.metaListas = 50;
      final ls = await juntar([for (var i = 0; i < 60; i++) 'boa$i']);
      criar({}, muitas: 55, workers: 1);
      r.verificarPedidas(ls);
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.naMeta, r.funcionam, r.porVerificar), (true, 50, 10));
      await r.verificarResto();
      await _ate(() => r.fase == FaseRotina.fim && r.porVerificar == 0);
      expect(r.funcionam, 60);
    });

    test('uma de cada servidor primeiro', () async {
      final ls = await juntar([]);
      expect(ls, isEmpty);
      await area.adicionar([
        for (final (h, u) in [('ma1', 'a'), ('ma1', 'b'), ('ma2', 'a')])
          Importada(contaDeLinha('http://$h.tv/get.php?username=$u&password=p&type=m3u')!, null),
      ]);
      criar({}, workers: 1);
      r.verificarPedidas(area.listas);
      await _ate(() => r.fase == FaseRotina.fim);
      expect(falso.comecadas, ['ma1.tv', 'ma2.tv', 'ma1.tv']);
    });

    test('ao juntar, saltam-se as que falharam há pouco; sendo todas, ou marcadas à mão, testam-se', () async {
      await juntar(['ma1'], estado: 'nao_funciona');
      final ls = await juntar(['boa1']);
      criar({});
      r.verificarPedidas(ls, saltarFalhadas: true);
      await _ate(() => r.fase == FaseRotina.fim);
      expect(falso.comecadas, ['boa1.tv']);
      expect((r.total, r.saltadas), (1, 1));
      final ma = [ls.firstWhere((l) => _host(l) == 'ma1')];
      r.verificarPedidas(ma, saltarFalhadas: true);
      await _ate(() => r.fase == FaseRotina.fim);
      expect((falso.comecadas.last, r.total, r.saltadas), ('ma1.tv', 1, 0));
    });

    test('a meio de outra ronda juntam-se a ela; as da rotina continuam a ir para Ver TV', () async {
      await juntar(['boa9']);
      criar({_sa: ['boa1', 'presa1'], _sb: []});
      await r.atualizarTudo();
      r.verificarPedidas([area.listas.firstWhere((l) => _host(l) == 'boa9')]);
      expect((r.total, r.aPedido), (3, false));
      await _ate(() => r.funcionam == 2 && verTv().isNotEmpty);
      falso.porta.complete();
      await _ate(() => r.fase == FaseRotina.fim);
      expect(verTv(), unorderedEquals(['boa1', 'presa1']));
      expect([for (final l in r.porEnviar) _host(l)], ['boa9']);
    });

    test('pedidas enquanto procura: contam, e parar a procura não as pára', () async {
      final ls = await juntar(['presa1']);
      criar({_sa: ['boa1'], _sb: []});
      fontes.porta = Completer<void>();
      final fim = r.atualizarTudo();
      r.verificarPedidas(ls);
      expect(r.fase, FaseRotina.aProcurar);
      r.parar();
      expect((r.fase, r.aPedido), (FaseRotina.aVerificar, true));
      fontes.porta!.complete();
      falso.porta.complete();
      await fim;
      await _ate(() => r.fase == FaseRotina.fim);
      expect(r.funcionam, 1);
      expect(verTv(), isEmpty);
    });

    test('parar e continuar; cancelar todas volta ao princípio', () async {
      final ls = await juntar(['boa1', 'presa1']);
      criar({});
      r.verificarPedidas(ls);
      await _ate(() => r.funcionam == 1);
      r.parar();
      await _ate(() => !servico.ocupado);
      expect((r.fase, r.porVerificar), (FaseRotina.interrompida, 1));
      unawaited(r.continuar());
      await _ate(() => servico.ocupado);
      falso.porta.complete();
      await _ate(() => r.fase == FaseRotina.fim);
      expect(r.funcionam, 2);
      falso = _Falso();
      await juntar(['presa2']);
      criar({});
      r.verificarPedidas([area.listas.last]);
      servico.cancelar(area.listas.last.id);
      await _ate(() => !servico.ocupado);
      expect(r.fase, FaseRotina.parada);
      expect(momentoDe(r, servico), isNot(MomentoRotina.semNada));
    });

    test('verificar outra vez na mesma ronda conta uma só vez', () async {
      final ls = await juntar(['boa1', 'presa1']);
      criar({});
      r.verificarPedidas(ls);
      await _ate(() => r.funcionam == 1);
      r.verificarPedidas([ls.first]);
      expect((r.total, r.feitas), (2, 0));
      falso.porta.complete();
      await _ate(() => r.fase == FaseRotina.fim);
      expect((r.total, r.funcionam, r.paraVer.length), (2, 2, 2));
    });
  });

  test('sem fontes não faz nada; só uma de cada vez', () async {
    prefs.escolherFontes(sites: {}, canais: {}, verTv: true);
    criar({});
    expect(r.semFontes, isTrue, reason: 'Ver TV está vazio');
    await r.atualizarTudo();
    expect(r.fase, FaseRotina.parada);
    await bib.adicionar([Importada(_conta('boa1'), null)]);
    expect(r.semFontes, isFalse);
    final a = r.atualizarTudo(), b = r.atualizarTudo();
    await Future.wait([a, b]);
    await _ate(() => r.fase == FaseRotina.fim);
    expect(falso.comecadas, ['boa1.tv']);
  });

  test('um intervalo dado vale só para essa vez', () async {
    criar({_sa: [], _sb: []});
    r.soDestaVez = (DateTime(2026, 2, 1), DateTime(2026, 2, 5));
    await r.atualizarTudo();
    expect(fontes.lidas.first, (_sa, DateTime(2026, 2, 1), DateTime(2026, 2, 5)));
    expect(r.soDestaVez, isNull);
  });

  test('tirar as que falharam e desfazer repõe tudo', () async {
    await bib.adicionar([Importada(_conta('boa1'), null), Importada(_conta('ma1'), null), Importada(_conta('boa2'), null)]);
    final ma = bib.listas[1];
    await bib.alternarFavorito(ma.id, 'c1');
    await bib.guardarCanais(ma.id, ConteudoLista(const ['G'], const []));
    criar({_sa: [], _sb: []});
    await r.atualizarTudo();
    await _ate(() => r.fase == FaseRotina.fim);
    final desfazer = await bib.tirar([for (final l in r.deixaramDeFuncionar) l.id]);
    expect(verTv(), ['boa1', 'boa2']);
    expect(r.deixaramDeFuncionar, isEmpty);
    expect(await bib.canaisEmCache(ma.id), isNull);
    await desfazer();
    expect(verTv(), ['boa1', 'ma1', 'boa2']);
    expect(bib.listas[1].favoritos, {'c1'});
    expect((await bib.canaisEmCache(ma.id))!.grupos, ['G']);
    final outra = await Biblioteca.abrir(pasta);
    expect(outra.listas, hasLength(3));
  });
}
