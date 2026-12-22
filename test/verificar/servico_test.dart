import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/dados/biblioteca.dart';
import 'package:player_iptv/dados/preferencias.dart';
import 'package:player_iptv/importar/importar.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/protocolos/protocolo.dart';
import 'package:player_iptv/rede/http.dart';
import 'package:player_iptv/verificar/estado.dart';
import 'package:player_iptv/verificar/servico.dart';
import 'package:player_iptv/verificar/verificador.dart';

/// Verificador falso: cada lista espera que o teste a solte (por endereço) e regista quem
/// começou. Com `ignorarCancelamento` devolve o resultado mesmo depois de cancelada.
class _Falso extends Verificador {
  _Falso({this.ignorarCancelamento = false}) : super(pausaReteste: Duration.zero);
  final bool ignorarCancelamento;
  final comecadas = <String>[];
  final _portas = <String, Completer<void>>{};

  Completer<void> porta(String endereco) => _portas.putIfAbsent(endereco, Completer<void>.new);
  void soltar(String endereco) {
    if (!porta(endereco).isCompleted) porta(endereco).complete();
  }

  @override
  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) async {
    comecadas.add(conta.endereco);
    if (ignorarCancelamento) {
      await porta(conta.endereco).future;
    } else {
      await Future.any([porta(conta.endereco).future, _quandoCancelado(cancelamento)]);
      cancelamento?.verificar();
    }
    return const ResultadoVerificacao(EstadoV.funciona, 'ok');
  }
}

Future<void> _quandoCancelado(Cancelamento? can) async {
  while (!(can?.cancelado ?? false)) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Future<void> _dar([int ms = 30]) => Future<void>.delayed(Duration(milliseconds: ms));

/// Espera até a condição se cumprir, com prazo (a gravação em disco pode demorar com a máquina
/// carregada). Se o prazo acabar, volta na mesma e o `expect` a seguir diz o que falhou.
Future<void> _ate(bool Function() condicao, {Duration prazo = const Duration(seconds: 5)}) async {
  final fim = DateTime.now().add(prazo);
  while (!condicao() && DateTime.now().isBefore(fim)) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

void main() {
  late Directory pasta;
  late Biblioteca bib;
  setUp(() async {
    pasta = Directory.systemTemp.createTempSync('servico');
    bib = await Biblioteca.abrir(pasta);
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {/* Windows */}
  });

  /// Listas Stalker em servidores diferentes, cada uma com o seu MAC (ou o mesmo, com `mac`).
  Future<List<Lista>> juntar(int n, {String? mac, String prefixo = 's'}) async {
    await bib.adicionar([
      for (var i = 1; i <= n; i++)
        Importada(contaDeLinha('http://$prefixo$i.com/c/ ${mac ?? '00:1A:79:00:00:${i.toString().padLeft(2, '0')}'}')!),
    ]);
    return bib.listas.where((l) => l.conta.endereco.contains('//$prefixo')).toList();
  }

  ServicoVerificacao servico(Verificador f, {int workers = 4, DateTime Function()? agora, RitmoHost? ritmo}) =>
      ServicoVerificacao(bib,
          verificador: f, workers: workers, ritmo: ritmo ?? RitmoHost(intervalo: Duration.zero), agora: agora);

  Lista? daBib(Lista l) => bib.listas.where((x) => x.id == l.id).firstOrNull;

  test('enquanto se vê um canal: o servidor e o MAC dele esperam, os outros continuam (4 de cada vez)', () async {
    final falso = _Falso();
    final s = ServicoVerificacao(bib, verificador: falso, ritmo: RitmoHost(intervalo: Duration.zero), workers: 8);
    await bib.adicionar([
      for (var i = 0; i < 12; i++) Importada(contaDeLinha('http://s$i.com/c/ 00:1A:79:00:00:${(i + 10)}')!),
      Importada(contaDeLinha('http://outro.com/c/ 00:1A:79:00:00:10')!), // o MAC da s0
    ]);
    final fim = s.verificarVarias(bib.listas);
    await _ate(() => falso.comecadas.length == 8);
    s.verCanalDe(bib.listas.first.conta);
    await _ate(() => s.passos[bib.listas.first.id] == 'na fila');
    falso.comecadas.clear();
    String end(int i) => bib.listas[i].conta.endereco;
    for (var i = 1; i < 12; i++) {
      falso.soltar(end(i));
    }
    await _ate(() => s.feitas == 11);
    await _dar();
    expect(s.feitas, 11);
    expect(falso.comecadas, isNot(contains(end(0))));
    expect(falso.comecadas, isNot(contains(end(12))), reason: 'o mesmo MAC noutro servidor também espera');
    expect((s.workers, s.esperaPeloCanal, s.emPausa), (4, true, false));
    s.verCanalDe(null);
    expect((s.workers, s.esperaPeloCanal), (8, false));
    falso
      ..soltar(end(0))
      ..soltar(end(12));
    await fim;
    expect(falso.comecadas, containsAll([end(0), end(12)]));
  });

  test('no computador, com mais de 200 listas, são 16 ao mesmo tempo (se não se escolheu outro número)', () async {
    final prefs = Preferencias.omissao();
    final falso = _Falso();
    final s = ServicoVerificacao(bib,
        verificador: falso, ritmo: RitmoHost(intervalo: Duration.zero), preferencias: prefs, computador: true);
    await bib.adicionar([
      for (var i = 0; i < 201; i++) Importada(contaDeLinha('http://s$i.com/get.php?username=u&password=p&type=m3u')!),
    ]);
    unawaited(s.verificarVarias(bib.listas.take(200).toList()));
    expect(s.workers, 8);
    unawaited(s.verificar(bib.listas.last));
    expect(s.workers, 16);
    await _ate(() => falso.comecadas.length == 16);
    expect(falso.comecadas, hasLength(16));
    prefs.listasEmSimultaneo = 5;
    expect(s.workers, 5);
    s.parar();
    final telemovel = ServicoVerificacao(bib, verificador: _Falso(), preferencias: Preferencias.omissao(), computador: false);
    unawaited(telemovel.verificarVarias(bib.listas));
    expect(telemovel.workers, 8);
    telemovel.parar();
  });

  test('com 3 a correr, verificarVarias de mais 2 junta-as à fila (total 5) e todas acabam', () async {
    final ls = await juntar(5);
    final f = _Falso();
    final s = servico(f, workers: 3);
    final primeiras = s.verificarVarias(ls.take(3));
    await _ate(() => f.comecadas.length == 3);
    expect(f.comecadas, hasLength(3));
    final outras = s.verificarVarias(ls.skip(3));
    expect((s.feitas, s.total), (0, 5));
    for (final l in ls) {
      f.soltar(l.conta.endereco);
    }
    await Future.wait([primeiras, outras]).timeout(const Duration(seconds: 5));
    expect(ls.every((l) => daBib(l)!.ultima?.estado == 'funciona'), isTrue);
    expect(s.ocupado, isFalse);
  });

  test('workers vem das definições', () async {
    final ls = await juntar(5);
    final f = _Falso();
    final s = ServicoVerificacao(bib,
        verificador: f,
        ritmo: RitmoHost(intervalo: Duration.zero),
        preferencias: Preferencias.omissao()..listasEmSimultaneo = 2);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 2);
    await _dar();
    expect(f.comecadas, hasLength(2));
    for (final l in ls) {
      f.soltar(l.conta.endereco);
    }
    await todas.timeout(const Duration(seconds: 5));
  });

  test('sem «começar pelas que funcionaram», a ordem é a dada', () async {
    final ls = await juntar(3);
    await bib.registarVerificacao(ls[2].id, UltimaVerificacao(estado: 'funciona', data: DateTime(2026)));
    Future<List<String>> ordem(bool pelasBoas) async {
      final f = _Falso();
      for (final l in ls) {
        f.soltar(l.conta.endereco);
      }
      final s = ServicoVerificacao(bib,
          verificador: f,
          workers: 1,
          ritmo: RitmoHost(intervalo: Duration.zero),
          preferencias: Preferencias.omissao()..comecarPelasBoas = pelasBoas);
      await s.verificarVarias(ls).timeout(const Duration(seconds: 5));
      await bib.registarVerificacao(ls[0].id, UltimaVerificacao(estado: 'nao_funciona', data: DateTime(2026)));
      await bib.registarVerificacao(ls[1].id, UltimaVerificacao(estado: 'nao_funciona', data: DateTime(2026)));
      return f.comecadas;
    }

    expect((await ordem(true)).first, ls[2].conta.endereco);
    expect(await ordem(false), [for (final l in ls) l.conta.endereco]);
  });

  test('aoConcluir diz cada lista que chegou ao fim (não as paradas nem as canceladas)', () async {
    final ls = await juntar(3);
    final f = _Falso();
    final s = servico(f, workers: 3);
    final fim = <String>[];
    s.aoConcluir.add(fim.add);
    unawaited(s.verificarVarias(ls));
    await _ate(() => f.comecadas.length == 3);
    f.soltar(ls[0].conta.endereco);
    await _ate(() => fim.isNotEmpty);
    expect(fim, [ls[0].id]);
    expect(daBib(ls[0])!.ultima!.estado, 'funciona', reason: 'o resultado já está gravado');
    s.cancelar(ls[1].id);
    s.parar();
    await _ate(() => !s.ocupado);
    expect(fim, [ls[0].id]);
  });

  test('baixar as listas em simultâneo não cancela as que correm', () async {
    final ls = await juntar(6);
    final f = _Falso();
    final prefs = Preferencias.omissao()..listasEmSimultaneo = 4;
    final s = ServicoVerificacao(bib,
        verificador: f, ritmo: RitmoHost(intervalo: Duration.zero), preferencias: prefs);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 4);
    expect(f.comecadas, hasLength(4));
    prefs.listasEmSimultaneo = 1;
    // acaba uma: ficam 3 a correr, acima do novo limite, e nenhuma nova arranca
    f.soltar(ls[0].conta.endereco);
    await _ate(() => !s.aVerificar(ls[0].id));
    await _dar(60);
    expect(f.comecadas, hasLength(4));
    // acabam mais duas: resta 1 a correr (ainda nao abaixo do limite)
    f.soltar(ls[1].conta.endereco);
    f.soltar(ls[2].conta.endereco);
    await _ate(() => !s.aVerificar(ls[1].id) && !s.aVerificar(ls[2].id));
    await _dar(60);
    expect(f.comecadas, hasLength(4));
    // acaba a última: passa a arrancar uma de cada vez
    f.soltar(ls[3].conta.endereco);
    await _ate(() => f.comecadas.length == 5);
    await _dar(60);
    expect(f.comecadas, hasLength(5));
    f.soltar(ls[4].conta.endereco);
    await _ate(() => f.comecadas.length == 6);
    for (final l in ls) {
      f.soltar(l.conta.endereco);
    }
    await todas.timeout(const Duration(seconds: 5));
  });

  test('cancelar a 2.ª na fila: não é verificada, total 4 e as outras acabam', () async {
    final ls = await juntar(5);
    final f = _Falso();
    final s = servico(f, workers: 3);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 3);
    expect(f.comecadas, hasLength(3));
    s.cancelar(ls[4].id);
    expect((s.feitas, s.total), (0, 4));
    expect(s.aVerificar(ls[4].id), isFalse);
    for (final l in ls) {
      f.soltar(l.conta.endereco);
    }
    await todas.timeout(const Duration(seconds: 5));
    expect(f.comecadas, isNot(contains(ls[4].conta.endereco)));
    expect(daBib(ls[4])!.ultima, isNull);
    expect(ls.take(4).every((l) => daBib(l)!.ultima?.estado == 'funciona'), isTrue);
  });

  test('feitas e total certos ao cancelar a meio', () async {
    final ls = await juntar(4);
    final f = _Falso();
    final s = servico(f, workers: 2);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 2);
    f.soltar(ls[0].conta.endereco);
    await _ate(() => s.feitas == 1);
    expect((s.feitas, s.total), (1, 4));
    s.cancelar(ls[1].id); // a correr
    expect((s.feitas, s.total), (1, 3));
    s.cancelar(ls[3].id); // na fila
    expect((s.feitas, s.total), (1, 2));
    f.soltar(ls[2].conta.endereco);
    await todas.timeout(const Duration(seconds: 5));
    expect(s.ocupado, isFalse);
    expect((s.feitas, s.total), (0, 0));
  });

  test('cancelar a que está a correr: o resultado dela não é gravado e as outras seguem', () async {
    final ls = await juntar(2);
    final f = _Falso(ignorarCancelamento: true);
    final s = servico(f, workers: 2);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 2);
    s.cancelar(ls[0].id);
    expect(s.aVerificar(ls[0].id), isFalse);
    f.soltar(ls[0].conta.endereco); // o verificador devolve na mesma um resultado
    f.soltar(ls[1].conta.endereco);
    await todas.timeout(const Duration(seconds: 5));
    await _ate(() => daBib(ls[1])!.ultima != null);
    expect(daBib(ls[0])!.ultima, isNull);
    expect(daBib(ls[1])!.ultima?.estado, 'funciona');
  });

  test('cancelar a que está a correr liberta logo o MAC, e só uma vez', () async {
    final ls = await juntar(3, mac: '00:1A:79:00:00:01');
    final f = _Falso(ignorarCancelamento: true); // a cancelada demora a sair
    final s = servico(f, workers: 4);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.isNotEmpty);
    expect(f.comecadas, [ls[0].conta.endereco], reason: 'um MAC de cada vez');
    s.cancelar(ls[0].id);
    await _ate(() => f.comecadas.length == 2);
    expect(f.comecadas, [ls[0].conta.endereco, ls[1].conta.endereco], reason: 'o MAC foi libertado');
    f.soltar(ls[0].conta.endereco); // a cancelada acaba agora: não pode libertar o MAC outra vez
    await _dar();
    expect(f.comecadas, hasLength(2), reason: 'a 3.ª espera pela 2.ª (mesmo MAC)');
    f.soltar(ls[1].conta.endereco);
    f.soltar(ls[2].conta.endereco);
    await todas.timeout(const Duration(seconds: 5));
    expect(f.comecadas, hasLength(3));
  });

  test('cancelar a que espera a 2.ª volta: fica o resultado da 1.ª e não é retestada', () async {
    // as duas no mesmo servidor: a 2.ª volta da 1.ª espera que o servidor fique livre
    await bib.adicionar([
      Importada(contaDeLinha('http://mesmo.com/c/ 00:1A:79:00:00:01')!),
      Importada(contaDeLinha('http://mesmo.com/stalker_portal/c/ 00:1A:79:00:00:02')!),
    ]);
    final ls = bib.listas.where((l) => l.conta.endereco.contains('//mesmo')).toList();
    var voltas2 = 0;
    final soltar = Completer<void>();
    final f = _Funcao((c, volta, can) async {
      if (volta == 2) {
        voltas2++;
        return const ResultadoVerificacao(EstadoV.funciona, 'abriu na 2.ª volta');
      }
      if (c.endereco == ls[0].conta.endereco) return const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
      await soltar.future;
      return const ResultadoVerificacao(EstadoV.funciona, 'ok');
    });
    final s = servico(f, workers: 2);
    final todas = s.verificarVarias(ls);
    // a 1.ª volta da 1.ª acaba (INC) e a da 2.ª fica presa: a 1.ª espera a 2.ª volta
    await _ate(() => s.passos[ls[0].id]?.startsWith('inconclusiva: à espera') ?? false);
    expect(s.passos[ls[0].id], startsWith('inconclusiva: à espera'));
    s.cancelar(ls[0].id);
    expect((s.feitas, s.total), (0, 1));
    soltar.complete();
    await todas.timeout(const Duration(seconds: 5));
    expect(voltas2, 0);
    expect(daBib(ls[0])!.ultima?.estado, 'inconclusivo');
    expect(daBib(ls[1])!.ultima?.estado, 'funciona');
  });

  test('parar: a que esperava a 2.ª volta entra no relatório; a que estava a meio da 1.ª fica de fora',
      () async {
    await bib.adicionar([
      Importada(contaDeLinha('http://mesmo.com/c/ 00:1A:79:00:00:01')!),
      Importada(contaDeLinha('http://mesmo.com/stalker_portal/c/ 00:1A:79:00:00:02')!),
    ]);
    final ls = bib.listas.where((l) => l.conta.endereco.contains('//mesmo')).toList();
    final f = _Funcao((c, volta, can) async {
      if (c.endereco == ls[0].conta.endereco) return const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
      while (true) {
        can?.verificar();
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    final s = servico(f, workers: 2);
    final todas = s.verificarVarias(ls);
    await _ate(() => s.passos[ls[0].id]?.startsWith('inconclusiva: à espera') ?? false);
    s.parar();
    await todas.timeout(const Duration(seconds: 5));
    expect(s.ocupado, isFalse);
    expect(s.parada, isTrue);
    expect(s.concluidas, [ls[0].id]);
    expect(s.fimRonda, isNotNull);
    expect(daBib(ls[0])!.ultima?.estado, 'inconclusivo');
    expect(daBib(ls[1])!.ultima, isNull, reason: 'a meio: fica como estava');
  });

  test('estimativaRestante conta as que correm ao mesmo tempo: 2 de 4 feitas aos 10 s, a 2 de cada vez, faltam 10 s',
      () async {
    final ls = await juntar(4);
    var agora = DateTime(2026, 11, 19, 10);
    final f = _Falso();
    final s = servico(f, workers: 2, agora: () => agora);
    expect(s.estimativaRestante, isNull);
    final todas = s.verificarVarias(ls);
    await _ate(() => f.comecadas.length == 2);
    expect(f.comecadas, hasLength(2));
    expect(s.estimativaRestante, isNull, reason: 'nenhuma terminou');
    agora = agora.add(const Duration(seconds: 10));
    f.soltar(ls[0].conta.endereco);
    f.soltar(ls[1].conta.endereco);
    await _ate(() => s.feitas == 2 && f.comecadas.length == 4);
    expect((s.feitas, s.total), (2, 4));
    expect(f.comecadas, hasLength(4));
    // as duas que faltam correm ao mesmo tempo, a 10 s cada
    expect(s.estimativaRestante, const Duration(seconds: 10));
    s.cancelar(ls[3].id);
    expect(s.estimativaRestante, const Duration(seconds: 10), reason: 'a outra demora o mesmo');
    f.soltar(ls[2].conta.endereco);
    await todas.timeout(const Duration(seconds: 5));
    expect(s.estimativaRestante, isNull, reason: 'acabou: começa do zero na próxima');
  });

  test('gravar não se cancela: cancelar durante a gravação da 1.ª volta é ignorado', () async {
    final ls = await juntar(1);
    final g = _Gravacao(bib);
    final s = ServicoVerificacao(bib,
        colecao: g,
        verificador: _Funcao((c, v, can) async => const ResultadoVerificacao(EstadoV.inconclusivo, 'sem canais')),
        ritmo: RitmoHost(intervalo: Duration.zero));
    g.prender = true;
    final fim = s.verificar(ls[0]);
    await _ate(() => g.aGravar == 1);
    expect(g.aGravar, 1);
    s.cancelar(ls[0].id);
    expect((s.aVerificar(ls[0].id), s.total), (true, 1), reason: 'já está a gravar');
    g.prender = false;
    g.soltar();
    await fim.timeout(const Duration(seconds: 5));
    expect(daBib(ls[0])!.ultima?.estado, 'inconclusivo');
  });

  test('gravar não se cancela: cancelar durante a gravação da 2.ª volta é ignorado', () async {
    final ls = await juntar(1);
    final g = _Gravacao(bib);
    final s = ServicoVerificacao(bib,
        colecao: g,
        verificador: _Funcao((c, volta, can) async => volta == 1
            ? const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado')
            : const ResultadoVerificacao(EstadoV.funciona, 'abriu na 2.ª volta')),
        ritmo: RitmoHost(intervalo: Duration.zero));
    g.prenderA = 2; // só a gravação da 2.ª volta fica presa
    final fim = s.verificar(ls[0]);
    await _ate(() => g.aGravar == 2);
    expect(g.aGravar, 2);
    s.cancelar(ls[0].id);
    expect((s.aVerificar(ls[0].id), s.total), (true, 1), reason: 'já está a gravar');
    g.soltar();
    await fim.timeout(const Duration(seconds: 5));
    expect(daBib(ls[0])!.ultima?.estado, 'funciona');
  });

  test('gravar que falha na 1.ª volta: a lista acaba, o serviço fica livre e as outras correm', () async {
    final ls = await juntar(2, mac: '00:1A:79:00:00:01'); // o mesmo MAC: a 2.ª só corre se o MAC sair
    final g = _Gravacao(bib)..falharId = ls[0].id;
    final s = ServicoVerificacao(bib,
        colecao: g,
        workers: 1,
        verificador: _Funcao((c, v, can) async => const ResultadoVerificacao(EstadoV.funciona, 'ok')),
        ritmo: RitmoHost(intervalo: Duration.zero));
    await s.verificarVarias(ls).timeout(const Duration(seconds: 5));
    expect(daBib(ls[0])!.ultima, isNull, reason: 'não se conseguiu gravar');
    expect(daBib(ls[1])!.ultima?.estado, 'funciona');
    expect((s.ocupado, s.feitas, s.total), (false, 0, 0));
    // e o serviço continua a servir
    await s.verificar(ls[0]).timeout(const Duration(seconds: 5));
    expect(s.ocupado, isFalse);
  });

  test('gravar que falha na 2.ª volta: a lista acaba, o serviço fica livre e as outras correm', () async {
    final ls = await juntar(2, mac: '00:1A:79:00:00:01');
    final g = _Gravacao(bib)
      ..falharId = ls[0].id
      ..falharSoNa = 2; // a 1.ª volta grava, a 2.ª falha
    final s = ServicoVerificacao(bib,
        colecao: g,
        workers: 1,
        verificador: _Funcao((c, volta, can) async => volta == 1 && c.endereco == ls[0].conta.endereco
            ? const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado')
            : const ResultadoVerificacao(EstadoV.funciona, 'ok')),
        ritmo: RitmoHost(intervalo: Duration.zero));
    await s.verificarVarias(ls).timeout(const Duration(seconds: 5));
    expect(daBib(ls[0])!.ultima?.estado, 'inconclusivo', reason: 'fica o da 1.ª volta');
    expect(daBib(ls[1])!.ultima?.estado, 'funciona');
    expect((s.ocupado, s.feitas, s.total), (false, 0, 0));
    await s.verificar(ls[1]).timeout(const Duration(seconds: 5));
    expect(s.ocupado, isFalse);
  });

  test('parar com uma a gravar: acaba quando a gravação sai e o serviço fica livre', () async {
    final ls = await juntar(2);
    final g = _Gravacao(bib)..prenderA = 1;
    final s = ServicoVerificacao(bib,
        colecao: g,
        workers: 1,
        verificador: _Funcao((c, v, can) async => const ResultadoVerificacao(EstadoV.funciona, 'ok')),
        ritmo: RitmoHost(intervalo: Duration.zero));
    final todas = s.verificarVarias(ls);
    await _ate(() => g.aGravar == 1);
    expect(g.aGravar, 1);
    s.parar();
    g.soltar();
    await todas.timeout(const Duration(seconds: 5));
    await _ate(() => !s.ocupado);
    expect(s.ocupado, isFalse);
    expect(daBib(ls[1])!.ultima, isNull, reason: 'a da fila saiu com o parar');
    await s.verificar(ls[1]).timeout(const Duration(seconds: 5));
    expect(daBib(ls[1])!.ultima?.estado, 'funciona');
  });

  test('estimativaRestante de uma 2.ª volta é o que as outras 2.as voltas demoraram', () async {
    final ls = await juntar(2);
    var agora = DateTime(2026, 11, 19, 10);
    late ServicoVerificacao s;
    Duration? vista;
    final f = _Funcao((c, volta, can) async {
      if (volta == 1) {
        agora = agora.add(const Duration(seconds: 10));
        return const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
      }
      if (c.endereco == ls[0].conta.endereco) {
        agora = agora.add(const Duration(minutes: 5));
      } else {
        vista = s.estimativaRestante; // a 1.ª já foi retestada (5 min)
      }
      return const ResultadoVerificacao(EstadoV.funciona, 'abriu na 2.ª volta');
    });
    s = servico(f, workers: 1, agora: () => agora);
    await s.verificarVarias(ls).timeout(const Duration(seconds: 5));
    expect(vista, const Duration(minutes: 5));
  });

  test('dois serviços com o mesmo RitmoHost: cancelar num não liberta a vez que o outro tem', () async {
    final ls = await juntar(3, prefixo: 'p');
    final player = ls[0], x = ls[1], y = ls[2];
    // os três no mesmo servidor
    final ritmo = RitmoHost(intervalo: Duration.zero);
    final f = _NoServidor();
    final gestor = ServicoVerificacao(bib, verificador: f, ritmo: ritmo);
    final doPlayer = ServicoVerificacao(bib, verificador: f, ritmo: ritmo);
    final p = doPlayer.verificar(player);
    await _ate(() => f.pedidos.isNotEmpty);
    expect(f.pedidos, [player.conta.endereco], reason: 'o Player tem a vez do servidor');
    final gx = gestor.verificar(x);
    final gy = gestor.verificar(y);
    await _dar();
    gestor.cancelar(x.id);
    await _dar();
    expect(f.pedidos, [player.conta.endereco], reason: 'Y espera que o Player acabe');
    expect(f.pico, 1);
    f.soltar.complete();
    await Future.wait([p, gx, gy]).timeout(const Duration(seconds: 5));
    expect(f.pedidos, [player.conta.endereco, y.conta.endereco]);
    expect(f.pico, 1);
    expect(daBib(x)!.ultima, isNull);
    expect(daBib(y)!.ultima?.estado, 'funciona');
  });

  group('servidores difíceis', () {
    /// `n` contas no mesmo servidor, cada uma com o seu MAC.
    Future<List<Lista>> noServidor(String host, int n) async {
      await bib.adicionar([
        for (var i = 1; i <= n; i++)
          Importada(contaDeLinha('http://$host.com/c/ 00:1A:79:00:${host.length}0:${i.toString().padLeft(2, '0')}')!),
      ]);
      return bib.listas.where((l) => l.conta.endereco.contains('//$host.')).toList();
    }

    const inc = ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
    const ok = ResultadoVerificacao(EstadoV.funciona, 'ok');

    test('depois de 3 inconclusivas, as outras do servidor vão para o fim e testam-se uma só vez', () async {
      final mas = await noServidor('mau', 8);
      final boas = await noServidor('certo', 3);
      final ordem = <(String, int, bool)>[];
      final f = _Funcao((c, volta, can) async {
        ordem.add((c.endereco.contains('mau') ? 'mau' : 'certo', volta, Zone.current[semInsistirZona] == true));
        return c.endereco.contains('mau') ? inc : ok;
      });
      final s = servico(f, workers: 1);
      await s.verificarVarias([...mas, ...boas]).timeout(const Duration(seconds: 5));
      expect(ordem.where((e) => e.$1 == 'mau' && e.$2 == 1), hasLength(8), reason: 'nenhuma fica por testar');
      expect(ordem.where((e) => e.$1 == 'mau' && e.$2 == 2), hasLength(1), reason: 'só uma volta a ver se recuperou');
      expect(ordem.where((e) => e.$3), hasLength(5), reason: 'as que faltavam: sem insistir');
      final fimBoas = ordem.lastIndexWhere((e) => e.$1 == 'certo');
      expect(ordem.sublist(0, fimBoas).where((e) => e.$1 == 'mau'), hasLength(3));
      expect(bib.listas.where((l) => l.ultima == null), isEmpty);
    });

    test('um servidor com contas a funcionar não é difícil por ter umas inconclusivas', () async {
      final ls = await noServidor('misto', 8);
      var semInsistir = 0;
      final f = _Funcao((c, volta, can) async {
        if (Zone.current[semInsistirZona] == true) semInsistir++;
        return c.mac.endsWith('1') || c.mac.endsWith('2') || c.mac.endsWith('5') ? ok : inc;
      });
      await servico(f, workers: 1).verificarVarias(ls).timeout(const Duration(seconds: 5));
      expect(semInsistir, 0);
    });

    test('uma boa num servidor difícil encontra-se na mesma', () async {
      final ls = await noServidor('mau', 9);
      final f = _Funcao((c, volta, can) async => c.mac.endsWith('8') ? ok : inc);
      await servico(f, workers: 4).verificarVarias(ls).timeout(const Duration(seconds: 5));
      expect(bib.listas.where((l) => l.ultima?.estado == 'funciona'), hasLength(1));
    });

    test('soDificeis e a estimativa sem elas: quando o resto acaba, só faltam as do servidor que falha', () async {
      final mas = await noServidor('mau', 6);
      final boas = await noServidor('certo', 2);
      var agora = DateTime(2026, 12, 22, 10);
      final presa = Completer<void>();
      var n = 0;
      final f = _Funcao((c, volta, can) async {
        agora = agora.add(const Duration(seconds: 10));
        if (c.endereco.contains('mau') && ++n > 3) await presa.future;
        return c.endereco.contains('mau') ? inc : ok;
      });
      final s = servico(f, workers: 1, agora: () => agora);
      final vistos = <(bool, bool)>{};
      s.addListener(() => vistos.add((s.soDificeis, bib.listas.where((l) => l.ultima?.estado == 'funciona').length == 2)));
      final todas = s.verificarVarias([...mas, ...boas]);
      await _ate(() => n == 4);
      expect(s.soDificeis, isTrue);
      expect(vistos, isNot(contains((true, false))), reason: 'não antes de as outras acabarem');
      expect(s.estimativaSemDificeis, Duration.zero);
      expect(s.estimativaRestante, greaterThan(const Duration(seconds: 20)));
      presa.complete();
      await todas.timeout(const Duration(seconds: 5));
      expect(s.soDificeis, isFalse);
    });

    test('a estimativa sem as difíceis não conta todas as de um servidor que começou a falhar', () async {
      final ls = await noServidor('mau', 8);
      var agora = DateTime(2026, 12, 22, 10);
      final portas = {for (final l in ls) l.conta.mac: Completer<void>()};
      final comecadas = <String>[];
      final f = _Funcao((c, volta, can) async {
        comecadas.add(c.mac);
        await portas[c.mac]!.future;
        return inc;
      });
      final s = servico(f, workers: 1, agora: () => agora);
      final todas = s.verificarVarias(ls);
      await _ate(() => comecadas.length == 1);
      agora = agora.add(const Duration(seconds: 10));
      portas[comecadas.first]!.complete();
      await _ate(() => comecadas.length == 2);
      // à 3.ª falha o servidor passa a difícil: faltam duas, e não as sete
      expect(s.estimativaSemDificeis, const Duration(seconds: 20));
      expect(s.estimativaRestante, greaterThanOrEqualTo(const Duration(seconds: 70)));
      for (final p in portas.values) {
        if (!p.isCompleted) p.complete();
      }
      await todas.timeout(const Duration(seconds: 5));
    });

    test('a estimativa sem as difíceis conta com as que ficaram inconclusivas da última vez', () async {
      final ls = await noServidor('mau', 12);
      for (final l in ls.skip(1)) {
        await bib.registarVerificacao(l.id, paraUltima(inc));
      }
      var agora = DateTime(2026, 12, 22, 10);
      final portas = {for (final l in ls) l.conta.mac: Completer<void>()};
      final comecadas = <String>[];
      final f = _Funcao((c, volta, can) async {
        comecadas.add(c.mac);
        await portas[c.mac]!.future;
        return c.mac == ls.first.conta.mac ? ok : inc;
      });
      final s = servico(f, workers: 1, agora: () => agora);
      final todas = s.verificarVarias(bib.listas.where((l) => l.conta.endereco.contains('mau')));
      await _ate(() => comecadas.length == 1);
      expect(comecadas.single, ls.first.conta.mac);
      agora = agora.add(const Duration(seconds: 10));
      portas[comecadas.first]!.complete();
      await _ate(() => comecadas.length == 2);
      // uma boa: passa a difícil à 6.ª falha
      expect(s.estimativaSemDificeis, const Duration(seconds: 60));
      for (final p in portas.values) {
        if (!p.isCompleted) p.complete();
      }
      await todas.timeout(const Duration(seconds: 5));
    });

    test('a estimativa soma as do mesmo servidor, que não correm ao mesmo tempo', () async {
      final ls = await noServidor('um', 5);
      var agora = DateTime(2026, 12, 22, 10);
      final portas = {for (final l in ls) l.conta.mac: Completer<void>()};
      final comecadas = <String>[];
      final f = _Funcao((c, volta, can) async {
        comecadas.add(c.mac);
        await portas[c.mac]!.future;
        return ok;
      });
      final s = servico(f, workers: 8, agora: () => agora);
      final todas = s.verificarVarias(ls);
      await _ate(() => comecadas.length == 2);
      await _dar();
      expect(comecadas, hasLength(2), reason: 'mais ao mesmo tempo no mesmo servidor não adianta');
      agora = agora.add(const Duration(seconds: 10));
      portas[comecadas.first]!.complete();
      await _ate(() => s.feitas == 1 && comecadas.length == 3);
      // faltam 4 em série: metade de uma e três inteiras, a 10 s
      expect(s.estimativaRestante, const Duration(seconds: 35));
      for (final p in portas.values) {
        if (!p.isCompleted) p.complete();
      }
      await todas.timeout(const Duration(seconds: 5));
    });
  });

  group('os canais lidos', () {
    final canais = ConteudoLista(const ['G'], const [Canal(id: '1', nome: 'c', grupo: 'G', url: 'u')]);

    /// Lê `conteudo` e dá os resultados pedidos, um por volta.
    Future<List<String>> entregues(ConteudoLista? conteudo, List<ResultadoVerificacao> voltas,
        {Future<void> Function()? ao}) async {
      final l = (await juntar(1)).single;
      final r = <String>[];
      final s = ServicoVerificacao(bib,
          verificador: _Funcao((c, volta, can) async {
            (Zone.current[progressoZona] as ProgressoVerificacao).conteudo = conteudo;
            return voltas[volta - 1];
          }),
          ritmo: RitmoHost(intervalo: Duration.zero),
          aoLerCanais: (l, c) async {
            r.add(l.id);
            expect(identical(c, conteudo), isTrue);
            await ao?.call();
          });
      await s.verificar(l).timeout(const Duration(seconds: 5));
      expect(s.ocupado, isFalse);
      return [for (final id in r) id == l.id ? 'a certa' : id];
    }

    const ok = ResultadoVerificacao(EstadoV.funciona, 'ok');
    const inc = ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
    const mau = ResultadoVerificacao(EstadoV.naoFunciona, 'sem imagem');

    test('seguem os de uma que funciona', () async => expect(await entregues(canais, [ok]), ['a certa']));
    test('seguem os de uma inconclusiva, uma só vez', () async {
      expect(await entregues(canais, [inc, ok]), ['a certa']);
    });
    test('não seguem os de uma que não funciona', () async => expect(await entregues(canais, [mau]), isEmpty));
    test('não segue uma lista incompleta nem vazia', () async {
      expect(await entregues(ConteudoLista(canais.grupos, canais.canais, completa: false), [ok]), isEmpty);
      expect(await entregues(ConteudoLista(const [], const []), [ok]), isEmpty);
      expect(await entregues(null, [ok]), isEmpty);
    });
    test('sem «testar outra vez», uma inconclusiva acaba na 1.ª volta', () async {
      final l = (await juntar(1)).single;
      var voltas = 0;
      final s = ServicoVerificacao(bib,
          verificador: _Funcao((c, volta, can) async {
            voltas++;
            return inc;
          }),
          ritmo: RitmoHost(intervalo: Duration.zero),
          preferencias: Preferencias.omissao()..retestarInconclusivas = false);
      await s.verificar(l).timeout(const Duration(seconds: 5));
      expect((voltas, daBib(l)!.ultima!.estado), (1, 'inconclusivo'));
    });
    test('à espera da 2.ª volta não fica a lista inteira em memória, só os canais a testar', () async {
      final l = (await juntar(1)).single;
      final muitos = ConteudoLista(const ['PT'], [
        for (var i = 0; i < 5000; i++) Canal(id: '$i', nome: 'Canal $i', grupo: 'PT'),
        const Canal(id: 'rtp', nome: 'PT: RTP 1', grupo: 'PT'),
      ], validade: '2027-01-01', limiteLigacoes: '1/1');
      ConteudoLista? na2;
      final s = ServicoVerificacao(bib,
          verificador: _Funcao((c, volta, can) async {
            final p = Zone.current[progressoZona] as ProgressoVerificacao;
            if (volta == 1) {
              p.conteudo = muitos;
              return inc;
            }
            na2 = p.conteudo;
            return ok;
          }),
          ritmo: RitmoHost(intervalo: Duration.zero));
      await s.verificar(l).timeout(const Duration(seconds: 5));
      expect(na2!.canais.map((c) => c.id), ['rtp']);
      expect((na2!.validade, na2!.limiteLigacoes, na2!.completa), ('2027-01-01', '1/1', true));
    });
    test('os canais reduzidos só servem os canais de teste para que foram escolhidos', () {
      final p = ProgressoVerificacao()
        ..conteudo = ConteudoLista(const [], const [
          Canal(id: 'r', nome: 'PT: RTP 1', grupo: 'PT'),
          Canal(id: 's', nome: 'PT: DAZN 1', grupo: 'PT'),
        ]);
      expect(p.serve(const ['rtp1', 'dazn1']), isTrue);
      p.soCandidatos(const ['rtp1']);
      expect(p.serve(const ['rtp1']), isTrue);
      expect(p.serve(const ['rtp1', 'dazn1']), isFalse, reason: 'mudou nas Definições: pede-se a lista outra vez');
      p.conteudo = ConteudoLista(const [], const [Canal(id: 's', nome: 'PT: DAZN 1', grupo: 'PT')]);
      expect(p.serve(const ['dazn1']), isTrue, reason: 'uma lista lida de novo está inteira');
    });
    test('se guardar os canais falhar, o resultado conta na mesma', () async {
      await entregues(canais, [ok], ao: () async => throw const FileSystemException('disco cheio'));
      expect(bib.listas.single.ultima?.estado, 'funciona');
    });
  });

  group('pausa', () {
    test('pausar interrompe as que correm e não começa mais nenhuma; retomar acaba todas', () async {
      final ls = await juntar(4);
      final f = _Falso();
      final s = servico(f, workers: 2);
      final todas = s.verificarVarias(ls);
      await _ate(() => f.comecadas.length == 2);
      s.pausar();
      s.pausar();
      await _dar(60);
      expect(f.comecadas, hasLength(2));
      expect((s.emPausa, s.ocupado, s.feitas, s.total), (true, true, 0, 4));
      expect(s.passos.values.toSet(), {'na fila'});
      expect(s.estimativaRestante, isNull);
      for (final l in ls) {
        f.soltar(l.conta.endereco);
      }
      s.retomar();
      expect(s.emPausa, isFalse);
      await todas.timeout(const Duration(seconds: 5));
      // as interrompidas primeiro, pela ordem que tinham
      expect(f.comecadas.skip(2).take(2), [ls[0].conta.endereco, ls[1].conta.endereco]);
      expect(ls.every((l) => daBib(l)!.ultima?.estado == 'funciona'), isTrue);
    });

    test('uma nova com melhor resultado não passa à frente das interrompidas', () async {
      final ls = await juntar(2);
      await bib.registarVerificacao(ls[1].id, UltimaVerificacao(estado: 'funciona', data: DateTime(2026)));
      final f = _Falso();
      final s = servico(f, workers: 1);
      final a = s.verificar(ls[0]);
      await _ate(() => f.comecadas.length == 1);
      s.pausar();
      await _dar();
      final b = s.verificar(ls[1]);
      for (final l in ls) {
        f.soltar(l.conta.endereco);
      }
      s.retomar();
      await Future.wait([a, b]).timeout(const Duration(seconds: 5));
      expect(f.comecadas, [ls[0], ls[0], ls[1]].map((l) => l.conta.endereco));
    });

    test('pausar e retomar logo a seguir não corre a mesma lista duas vezes ao mesmo tempo', () async {
      final ls = await juntar(1);
      var aCorrer = 0, pico = 0, vezes = 0;
      final s = servico(_Funcao((c, volta, can) async {
        vezes++;
        aCorrer++;
        if (aCorrer > pico) pico = aCorrer;
        try {
          if (vezes > 1) return const ResultadoVerificacao(EstadoV.funciona, 'ok');
          await _quandoCancelado(can);
          await _dar(50); // demora a sair depois de cancelada
          throw Cancelado();
        } finally {
          aCorrer--;
        }
      }));
      final fim = s.verificar(ls[0]);
      await _ate(() => vezes == 1);
      s.pausar();
      s.retomar();
      await fim.timeout(const Duration(seconds: 5));
      expect((vezes, pico), (2, 1));
      expect(daBib(ls[0])!.ultima?.estado, 'funciona');
    });

    test('a interrompida continua com o que já tinha conseguido', () async {
      final ls = await juntar(1);
      final progressos = <Object?>[];
      final s = servico(_Funcao((c, volta, can) async {
        progressos.add(Zone.current[progressoZona]);
        if (progressos.length == 1) {
          await _quandoCancelado(can);
          throw Cancelado();
        }
        return const ResultadoVerificacao(EstadoV.funciona, 'ok');
      }));
      final fim = s.verificar(ls[0]);
      await _ate(() => progressos.length == 1);
      s.pausar();
      s.retomar();
      await fim.timeout(const Duration(seconds: 5));
      expect(progressos, hasLength(2));
      expect(progressos.first, isNotNull);
      expect(identical(progressos[0], progressos[1]), isTrue);
    });

    test('pausar a meio da 2.ª volta: volta à espera da 2.ª e fica com o resultado dela', () async {
      final ls = await juntar(1);
      final voltas = <int>[];
      final s = servico(_Funcao((c, volta, can) async {
        voltas.add(volta);
        if (volta == 1) return const ResultadoVerificacao(EstadoV.inconclusivo, 'tempo esgotado');
        if (voltas.length == 2) {
          await _quandoCancelado(can);
          throw Cancelado();
        }
        return const ResultadoVerificacao(EstadoV.funciona, 'abriu na 2.ª volta');
      }));
      final fim = s.verificar(ls[0]);
      await _ate(() => voltas.length == 2);
      s.pausar();
      await _dar();
      expect(s.passos[ls[0].id], 'inconclusiva: à espera da 2.ª volta');
      expect((s.feitas, s.total), (0, 1));
      s.retomar();
      await fim.timeout(const Duration(seconds: 5));
      expect(voltas, [1, 2, 2]);
      expect(daBib(ls[0])!.ultima?.motivo, 'abriu na 2.ª volta');
    });

    test('parar e abrir logo um canal: as paradas que ainda estão a sair não voltam', () async {
      final ls = await juntar(1);
      for (final volta2 in [false, true]) {
        final porta = Completer<void>();
        var voltas = 0;
        final s = servico(_Funcao((c, volta, can) async {
          voltas++;
          if (volta2 && volta == 1) return const ResultadoVerificacao(EstadoV.inconclusivo, 'x');
          await porta.future; // demora a sair, como uma consulta de DNS
          can?.verificar();
          return const ResultadoVerificacao(EstadoV.funciona, 'ok');
        }));
        final fim = s.verificar(ls.single);
        await _ate(() => voltas == (volta2 ? 2 : 1));
        s.parar();
        s.pausar();
        porta.complete();
        await fim.timeout(const Duration(seconds: 5));
        s.retomar();
        await _dar();
        expect(s.ocupado, isFalse, reason: '2.ª volta: $volta2');
        expect(voltas, volta2 ? 2 : 1);
      }
    });
    test('parar em pausa: as interrompidas não voltam', () async {
      final ls = await juntar(3);
      final f = _Falso();
      final s = servico(f, workers: 2);
      final todas = s.verificarVarias(ls);
      await _ate(() => f.comecadas.length == 2);
      s.pausar();
      s.parar();
      await todas.timeout(const Duration(seconds: 5));
      expect(s.passos, isEmpty);
      expect((s.emPausa, s.ocupado, s.parada), (true, false, true));
      expect(ls.every((l) => daBib(l)!.ultima == null), isTrue);
      s.retomar();
      await _dar(60);
      expect(f.comecadas, hasLength(2));
    });

    test('cancelar uma em pausa: sai de total e as outras acabam', () async {
      final ls = await juntar(3);
      final f = _Falso();
      final s = servico(f, workers: 2);
      final todas = s.verificarVarias(ls);
      await _ate(() => f.comecadas.length == 2);
      s.pausar();
      s.cancelar(ls[0].id); // ainda a sair
      await _dar(60);
      s.cancelar(ls[1].id); // já de volta à fila
      expect((s.feitas, s.total), (0, 1));
      f.soltar(ls[2].conta.endereco);
      s.retomar();
      await todas.timeout(const Duration(seconds: 5));
      expect(ls.map((l) => daBib(l)!.ultima?.estado), [null, null, 'funciona']);
    });

    test('verificar em pausa espera pelo retomar', () async {
      final ls = await juntar(1);
      final f = _Falso()..soltar(ls[0].conta.endereco);
      final s = servico(f)..pausar();
      final fim = s.verificar(ls[0]);
      await _dar(60);
      expect(f.comecadas, isEmpty);
      expect(s.passos[ls[0].id], 'na fila');
      s.retomar();
      await fim.timeout(const Duration(seconds: 5));
      expect(daBib(ls[0])!.ultima?.estado, 'funciona');
    });

    test('uma que está a gravar quando se pausa acaba', () async {
      final ls = await juntar(1);
      final g = _Gravacao(bib)..prender = true;
      final s = ServicoVerificacao(bib,
          colecao: g,
          verificador: _Funcao((c, v, can) async => const ResultadoVerificacao(EstadoV.funciona, 'ok')),
          ritmo: RitmoHost(intervalo: Duration.zero));
      final fim = s.verificar(ls[0]);
      await _ate(() => g.aGravar == 1);
      s.pausar();
      g.soltar();
      await fim.timeout(const Duration(seconds: 5));
      expect(s.concluidas, [ls[0].id]);
      expect(daBib(ls[0])!.ultima?.estado, 'funciona');
    });

    test('o tempo em pausa não conta na estimativa', () async {
      final ls = await juntar(4);
      var agora = DateTime(2026, 11, 19, 10);
      final f = _Falso();
      final s = servico(f, workers: 1, agora: () => agora);
      final todas = s.verificarVarias(ls);
      f.soltar(ls[0].conta.endereco);
      agora = agora.add(const Duration(seconds: 10));
      f.soltar(ls[1].conta.endereco);
      await _ate(() => s.feitas == 2 && f.comecadas.length == 3);
      expect(s.estimativaRestante, const Duration(seconds: 10));
      s.pausar();
      agora = agora.add(const Duration(minutes: 1));
      expect(s.estimativaRestante, isNull);
      s.retomar();
      expect(s.estimativaRestante, const Duration(seconds: 10));
      s.parar();
      await todas.timeout(const Duration(seconds: 5));
    });

    test('uma ronda pedida já em pausa só conta o tempo depois de retomar', () async {
      final ls = await juntar(2);
      var agora = DateTime(2026, 11, 19, 10);
      final f = _Falso();
      final s = servico(f, workers: 1, agora: () => agora)..pausar();
      agora = agora.add(const Duration(minutes: 5));
      final todas = s.verificarVarias(ls);
      agora = agora.add(const Duration(minutes: 1));
      s.retomar();
      agora = agora.add(const Duration(seconds: 10));
      f.soltar(ls[0].conta.endereco);
      await _ate(() => s.feitas == 1);
      expect(s.estimativaRestante, const Duration(seconds: 10));
      s.parar();
      await todas.timeout(const Duration(seconds: 5));
    });
  });
}

/// Coleção que grava na biblioteca, mas pode prender a gravação até `soltar`.
class _Gravacao implements ColecaoListas {
  _Gravacao(this.bib);
  final Biblioteca bib;
  bool prender = false;
  int? prenderA; // prende só a n.ª gravação
  int aGravar = 0;
  final _porta = Completer<void>();

  /// As gravações desta lista falham; com `falharSoNa`, só a n.ª dela.
  String? falharId;
  int? falharSoNa;
  int _dela = 0;

  void soltar() {
    if (!_porta.isCompleted) _porta.complete();
  }

  @override
  Future<void> registarVerificacao(String id, UltimaVerificacao v) async {
    aGravar++;
    if (prender || prenderA == aGravar) await _porta.future;
    if (id == falharId && (falharSoNa == null || ++_dela == falharSoNa)) {
      throw const FileSystemException('disco cheio');
    }
    await bib.registarVerificacao(id, v);
  }

  @override
  List<Lista> get listas => bib.listas;
  @override
  Lista? porId(String id) => bib.porId(id);
  @override
  void addListener(VoidCallback l) => bib.addListener(l);
  @override
  void removeListener(VoidCallback l) => bib.removeListener(l);
}

typedef _Comportamento = Future<ResultadoVerificacao> Function(Conta conta, int volta, Cancelamento? can);

/// Verificador falso ao nível de uma volta (a 2.ª tem o dobro do tempo).
class _Funcao extends Verificador {
  _Funcao(this.comportamento) : super(pausaReteste: Duration.zero);
  final _Comportamento comportamento;

  @override
  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
          {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) =>
      comportamento(conta, timeout > const Duration(seconds: 8) ? 2 : 1, cancelamento);
}

/// Cada verificação faz um pedido ao mesmo servidor, na vez do [RitmoHost] da zona; o 1.º
/// pedido fica preso até `soltar`.
class _NoServidor extends Verificador {
  _NoServidor() : super(pausaReteste: Duration.zero);
  final soltar = Completer<void>();
  final pedidos = <String>[];
  int aCorrer = 0, pico = 0;

  @override
  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) async {
    await comRitmo(Uri.parse('http://mesmo.com/'), cancelamento, () async {
      pedidos.add(conta.endereco);
      aCorrer++;
      if (aCorrer > pico) pico = aCorrer;
      try {
        if (pedidos.length == 1) await soltar.future;
        await _dar(10);
      } finally {
        aCorrer--;
      }
    });
    return const ResultadoVerificacao(EstadoV.funciona, 'ok');
  }
}
