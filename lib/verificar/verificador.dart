/// Verifica uma lista: entra, procura os canais de teste e lê o stream de cada um.
/// As regras são as do verificador (`motor/verificador.py`, `candidatos.py`):
/// - funciona se um dos canais de teste der vídeo;
/// - não funciona só com prova (conta recusada/expirada, portal inexistente, DNS inexistente,
///   canal que não existe na lista, todos os candidatos a provar que não abrem);
/// - o resto é inconclusivo, e as inconclusivas são testadas outra vez (com o dobro do tempo).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../importar/importar.dart';
import '../modelo/canal.dart';
import '../modelo/conta.dart';
import '../protocolos/protocolo.dart';
import '../rede/http.dart';
import 'canais_teste.dart';
import 'estado.dart';
import 'video.dart';
import '../idioma/idioma.dart';

const maxCandidatos = 3;

/// O que as voltas de uma lista já conseguiram, para a 2.ª continuar daí: não volta a pedir os
/// canais (se a lista veio inteira) nem testa outra vez os canais de teste que já deram resposta.
class ProgressoVerificacao {
  /// Os canais da lista, se uma volta os chegou a ler.
  ConteudoLista? get conteudo => _conteudo;
  set conteudo(ConteudoLista? c) {
    _conteudo = c;
    _reduzidoA = null;
  }

  ConteudoLista? _conteudo;

  /// Os perfis para que [soCandidatos] escolheu os canais (null: a lista está inteira).
  Set<String>? _reduzidoA;

  /// Os canais lidos chegam para testar estes canais de teste, sem os pedir outra vez?
  bool serve(List<String> canaisTeste) {
    final c = _conteudo;
    if (c == null || !c.completa || c.canais.isEmpty) return false;
    return _reduzidoA?.containsAll(perfisDe(canaisTeste).map((p) => p.id)) ?? true;
  }

  /// Larga a lista (pode ter 100 mil canais) e fica só com os canais que a 2.ª volta vai testar:
  /// podem esperar muitas ao mesmo tempo, e a memória de uma TV é pouca.
  void soCandidatos(List<String> canaisTeste) {
    final c = _conteudo;
    if (c == null) return;
    if (!serve(canaisTeste)) return conteudo = null;
    final perfis = perfisDe(canaisTeste);
    _conteudo = ConteudoLista(const [], {for (final p in perfis) ..._candidatosDe(p, c)}.toList(),
        validade: c.validade, limiteLigacoes: c.limiteLigacoes);
    _reduzidoA = {for (final p in perfis) p.id};
  }

  /// O resultado de cada canal de teste já testado (pelo id do perfil: "rtp1"...).
  final perfis = <String, ResultadoVerificacao>{};
}

/// Os canais da lista a testar para este perfil, os melhores primeiro.
List<Canal> _candidatosDe(PerfilCanal p, ConteudoLista c) =>
    candidatos(p, c.canais.where((c) => !c.separador), (c) => c.nome, (c) => c.id, (c) => c.grupo)
        .take(maxCandidatos)
        .toList();

/// Chave da zona com o [ProgressoVerificacao] da lista em verificação (o serviço dá um por
/// lista; sem ele, cada volta começa do zero).
const progressoZona = #progressoVerificacao;

ProgressoVerificacao? get _progresso => Zone.current[progressoZona] as ProgressoVerificacao?;

/// Chave da zona que diz «sem insistir»: cada variante lê-se uma só vez, e uma recusa da conta inteira
/// acaba logo. É para as contas de um servidor que já falhou com várias (ver o serviço).
const semInsistirZona = #semInsistir;

bool get _semInsistir => Zone.current[semInsistirZona] == true;

/// Lê o stream de um canal (substituível nos testes).
typedef LerStream = Future<ResultadoVerificacao> Function(String url, Map<String, String> headers,
    {Duration timeout, Cancelamento? cancelamento, bool stream401Inc});

/// Resolve o nome do host (substituível nos testes): null = existe; senão o resultado.
typedef ResolverDns = Future<ResultadoVerificacao?> Function(String host);

// Só "o host não existe" é prova (11001 no Windows; EAI_NONAME/EAI_NODATA no Linux/Android).
const _dnsInexistente = {11001, -2, 7, 8};

/// Nomes conhecidos que existem sempre: se nenhum resolve, o aparelho não tem rede (ou o DNS
/// está em baixo) e "o host não existe" não prova nada. Só se pergunta o nome (sem dados da conta).
const nomesControloDns = ['example.com', 'cloudflare.com', 'google.com'];

final _semRede = ResultadoVerificacao(EstadoV.inconclusivo, tr('sem rede (o DNS não confirmou o endereço)'));

/// Há uma interface de rede (sem ser a de loopback) com endereço? Na dúvida, sim (o nome de
/// controlo decide).
Future<bool> _temInterface() async {
  try {
    final ifs = await NetworkInterface.list();
    return ifs.any((i) => i.addresses.isNotEmpty);
  } catch (_) {
    return true;
  }
}

/// O host existe? null = existe; senão o resultado. "Não existe" só é prova com o aparelho em
/// linha: sem rede, o Android responde EAI_NODATA (7) e o Windows 11001 a qualquer nome. Por isso,
/// depois de "não existe": tem de haver uma interface de rede, um nome de controlo tem de resolver
/// e o host tem de falhar outra vez da mesma maneira.
Future<ResultadoVerificacao?> resolverDns(String host,
    {@visibleForTesting Future<List<InternetAddress>> Function(String host) procurar = InternetAddress.lookup,
    @visibleForTesting Future<bool> Function() temInterface = _temInterface,
    @visibleForTesting List<String> nomesControlo = nomesControloDns}) async {
  if (host.isEmpty || InternetAddress.tryParse(host) != null) return null;
  const limite = Duration(seconds: 5);

  /// null = resolve; o código do erro "não existe"; ou -1 para outra falha.
  Future<int?> tentar(String h) async {
    try {
      await procurar(h).timeout(limite);
      return null;
    } on SocketException catch (e) {
      final codigo = e.osError?.errorCode;
      return codigo != null && _dnsInexistente.contains(codigo) ? codigo : -1;
    } on TimeoutException {
      return -1;
    }
  }

  final r1 = await tentar(host);
  if (r1 == null) return null;
  if (r1 == -1) return ResultadoVerificacao(EstadoV.inconclusivo, tr('DNS sem resposta'));
  if (!await temInterface()) return _semRede;
  var emLinha = false;
  for (final n in nomesControlo) {
    if (await tentar(n) == null) {
      emLinha = true;
      break;
    }
  }
  if (!emLinha) return _semRede;
  // a rede pode ter voltado a meio: o host tem de falhar outra vez
  final r2 = await tentar(host);
  if (r2 == null) return null;
  if (r2 == -1) return ResultadoVerificacao(EstadoV.inconclusivo, tr('DNS sem resposta'));
  return ResultadoVerificacao(EstadoV.naoFunciona, tr('DNS: {0} não existe', [host]));
}

class Verificador {
  Verificador({this.ler = lerStream, this.dns = resolverDns, this.espera = const Duration(seconds: 3),
      this.pausaReteste = const Duration(seconds: 5), this.limiteConta = const Duration(seconds: 120)});

  /// Tempo máximo de uma volta por conta, por canal de teste (`limite_conta`).
  final Duration limiteConta;

  final LerStream ler;
  final ResolverDns dns;

  /// Antes da 2.ª leitura de um candidato que falhou.
  final Duration espera;

  /// Antes de voltar a testar uma conta inconclusiva.
  final Duration pausaReteste;

  /// Verifica com uma 2.ª volta se o resultado for inconclusivo e o motivo puder mudar; a 2.ª
  /// continua onde a 1.ª ficou.
  Future<ResultadoVerificacao> verificar(Conta conta, List<String> canaisTeste,
          {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) =>
      runZoned(() async {
        final r1 =
            await verificarComLimite(conta, canaisTeste, timeout: timeout, cancelamento: cancelamento, aviso: aviso);
        if (r1.estado != EstadoV.inconclusivo || r1.repeticao == Repeticao.inutil) return r1;
        aviso?.call('inconclusiva: a testar outra vez');
        if (r1.repeticao == Repeticao.depoisDePausa) await esperarCancelavel(pausaReteste, cancelamento);
        final r2 = await verificarComLimite(conta, canaisTeste,
            timeout: timeout * 2, cancelamento: cancelamento, aviso: aviso);
        return r2.validade.isEmpty && r1.validade.isNotEmpty ? r2.com(validade: r1.validade) : r2;
      }, zoneValues: {progressoZona: _progresso ?? ProgressoVerificacao()});

  /// Uma volta com o limite de tempo da conta ([limite] se dado, senão `limiteConta` × nº de
  /// canais de teste). O relógio
  /// pára enquanto a conta espera a vez de um servidor; ao esgotar, os pedidos da conta são
  /// cancelados e o resultado é INC.
  Future<ResultadoVerificacao> verificarComLimite(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8),
      Cancelamento? cancelamento,
      Aviso? aviso,
      Duration? limite}) async {
    final porLista = limite != null;
    final espera = limite ?? limiteConta * perfisDe(canaisTeste).length;
    final filho = cancelamento?.filho() ?? Cancelamento();
    final esgotou = Completer<ResultadoVerificacao>();
    final relogio = RelogioConta(espera, () {
      if (!esgotou.isCompleted) {
        esgotou.complete(ResultadoVerificacao(
            EstadoV.inconclusivo, tr('tempo esgotado (limite de {0}s por {1})', [_segundos(espera), porLista ? 'lista' : 'conta']),
            tempoEsgotado: true));
      }
      filho.cancelar();
    });
    relogio.iniciar();
    try {
      final trabalho = runZoned(
          () => verificarUmaVez(conta, canaisTeste, timeout: timeout, cancelamento: filho, aviso: aviso),
          zoneValues: {relogioZona: relogio});
      return _comOQueAbriu(await Future.any([trabalho, esgotou.future]), canaisTeste);
    } on Cancelado {
      if (esgotou.isCompleted && !(cancelamento?.cancelado ?? false)) {
        return _comOQueAbriu(await esgotou.future, canaisTeste);
      }
      rethrow;
    } finally {
      relogio.parar();
    }
  }

  /// O tempo esgotou-se, mas um canal de teste já tinha aberto: isso prova que a lista
  /// funciona (os que faltaram ficam com o tempo esgotado).
  static ResultadoVerificacao _comOQueAbriu(ResultadoVerificacao r, List<String> canaisTeste) {
    final p = _progresso;
    if (!r.tempoEsgotado || p == null || !p.perfis.values.any((x) => x.estado == EstadoV.funciona)) return r;
    final porCanal = [for (final pf in perfisDe(canaisTeste)) (pf, p.perfis[pf.id] ?? r)];
    final j = porCanal.length == 1 ? porCanal.single.$2 : juntar(porCanal);
    return j.com(validade: p.conteudo?.validade ?? '');
  }

  static String _segundos(Duration d) =>
      d.inMilliseconds % 1000 == 0 ? '${d.inSeconds}' : '${d.inMilliseconds / 1000}';

  Future<ResultadoVerificacao> verificarUmaVez(Conta conta, List<String> canaisTeste,
      {Duration timeout = const Duration(seconds: 8), Cancelamento? cancelamento, Aviso? aviso}) async {
    final progresso = _progresso;
    final proto = Protocolo.para(conta);
    ConteudoLista conteudo;
    if (progresso != null && progresso.serve(canaisTeste)) {
      conteudo = progresso.conteudo!;
      // 2.ª volta: a lista de canais não muda em minutos; só se testam os canais outra vez
      aviso?.call('a usar os canais lidos na 1.ª volta');
    } else {
      final (lido, falha) = await _abrir(conta, proto, cancelamento, aviso);
      if (falha != null) return falha;
      conteudo = lido!;
      progresso?.conteudo = conteudo;
    }
    final perfis = perfisDe(canaisTeste);
    final porCanal = <(PerfilCanal, ResultadoVerificacao)>[];
    for (final (i, p) in perfis.indexed) {
      // um canal de teste que já deu resposta (abriu ou provou que não abre) não se repete
      final ja = progresso?.perfis[p.id];
      if (ja != null && ja.estado != EstadoV.inconclusivo) {
        porCanal.add((p, ja));
        continue;
      }
      // "canal 2/3 · …": o Gestor mostra em que canal de teste vai (não se traduz: o Gestor lê-o)
      final avisoCanal = aviso == null ? null : (String t) => aviso('canal ${i + 1}/${perfis.length} · $t');
      final r = await _testarPerfil(conta, proto, conteudo, p, timeout, cancelamento, avisoCanal);
      progresso?.perfis[p.id] = r;
      porCanal.add((p, r));
    }
    final r = porCanal.length == 1 ? porCanal.single.$2 : juntar(porCanal);
    return r.com(validade: conteudo.validade);
  }

  /// DNS e a lista de canais: o conteúdo, ou o resultado se não se chegou aos canais.
  Future<(ConteudoLista?, ResultadoVerificacao?)> _abrir(
      Conta conta, Protocolo proto, Cancelamento? cancelamento, Aviso? aviso) async {
    aviso?.call('a resolver o DNS');
    final rDns = await dns(hostDe(conta.endereco));
    if (rDns != null) return (null, rDns);
    final ConteudoLista conteudo;
    try {
      conteudo = await proto.abrir(conta, cancelamento: cancelamento, aviso: aviso);
    } on Cancelado {
      rethrow;
    } on ErroLista catch (e) {
      return (
        null,
        ResultadoVerificacao(e.definitivo ? EstadoV.naoFunciona : EstadoV.inconclusivo, e.mensagem,
            repeticao: e.fixo ? Repeticao.inutil : Repeticao.imediata)
      );
    } catch (e) {
      // um erro HTTP de uma API ou lista não prova nada (`_falha_api`); só o download de uma
      // M3U com 404/410 é prova (como em motor/m3u.py)
      if (e is ErroHttp && conta.tipo != Tipo.m3u) {
        return (
          null,
          ResultadoVerificacao(EstadoV.inconclusivo, tr('não foi possível listar os canais (a API respondeu {0})', [e.status]),
              repeticao: respostaFixa(e) ? Repeticao.inutil : Repeticao.imediata)
        );
      }
      return (null, classificarFalha(e));
    }
    if (conteudo.canais.isEmpty) {
      return (
        null,
        conta.tipo == Tipo.m3u
            ? ResultadoVerificacao(EstadoV.naoFunciona, tr('lista vazia ou inválida'))
            // o painel não tem canais: daqui a um minuto continua sem eles
            : ResultadoVerificacao(EstadoV.inconclusivo, tr('conta sem canais'),
                validade: conteudo.validade, repeticao: Repeticao.inutil)
      );
    }
    return (conteudo, null);
  }

  Future<ResultadoVerificacao> _testarPerfil(Conta conta, Protocolo proto, ConteudoLista conteudo, PerfilCanal p,
      Duration timeout, Cancelamento? can, Aviso? aviso) async {
    final cands = _candidatosDe(p, conteudo);
    if (cands.isEmpty) {
      if (!conteudo.completa) {
        return ResultadoVerificacao(EstadoV.inconclusivo, tr('{0} não encontrada (lista de canais incompleta)', [p.nome]));
      }
      return ResultadoVerificacao(EstadoV.naoFunciona,
          tr('{0} não existe na {1}', [p.nome, conta.tipo == Tipo.m3u ? 'lista' : 'conta']));
    }
    final resultados = <ResultadoVerificacao>[];
    for (var k = 0; k < cands.length; k++) {
      final c = cands[k];
      aviso?.call('${p.nome} · variante ${k + 1}/${cands.length} · ${c.nome}');
      final r = await _comRepeticao(conta, proto, c, timeout, can);
      if (r.estado == EstadoV.funciona) return r;
      resultados.add(r);
      if (_semInsistir && r.repeticao == Repeticao.inutil && r.estado == EstadoV.inconclusivo) break;
    }
    final r = resultados.firstWhere((r) => r.estado == EstadoV.inconclusivo, orElse: () => resultados.first);
    // o active_cons não é fiável: testa-se sempre; o limite só explica uma falha
    if (conteudo.limiteLigacoes.isNotEmpty) {
      return ResultadoVerificacao(EstadoV.inconclusivo,
          tr('limite de ligações atingido ({0}) — {1}', [conteudo.limiteLigacoes, r.motivo]),
          canal: r.canal, repeticao: Repeticao.depoisDePausa);
    }
    return r;
  }

  /// Lê; se falhar, espera e lê outra vez (pede o link de novo: no Stalker expira).
  Future<ResultadoVerificacao> _comRepeticao(Conta conta, Protocolo proto, Canal c, Duration timeout,
      Cancelamento? can) async {
    Future<ResultadoVerificacao> uma() async {
      final FonteVideo f;
      try {
        f = await proto.fonte(conta, c, cancelamento: can);
      } on Cancelado {
        rethrow;
      } catch (e) {
        // uma recusa do create_link é problema de sessão, não prova sobre o stream
        return ResultadoVerificacao(EstadoV.inconclusivo, tr('o link do canal falhou: {0}', [descreverErro(e)]));
      }
      return ler(f.url, f.headers, timeout: timeout, cancelamento: can, stream401Inc: conta.tipo == Tipo.xtream);
    }

    final r1 = await uma();
    if (r1.estado == EstadoV.funciona || _semInsistir) return r1.com(canal: c.nome);
    await Future<void>.delayed(espera);
    can?.verificar();
    final r2 = await uma();
    if (r2.estado == EstadoV.funciona) {
      return ResultadoVerificacao(EstadoV.funciona, '${r2.motivo} (2.ª tentativa)', canal: c.nome);
    }
    if (r1.estado == EstadoV.naoFunciona && r2.estado == EstadoV.naoFunciona) return r2.com(canal: c.nome);
    final duvida = r2.estado == EstadoV.inconclusivo ? r2 : r1;
    return ResultadoVerificacao(EstadoV.inconclusivo, duvida.motivo, canal: c.nome, repeticao: duvida.repeticao);
  }
}

/// Vários canais: funciona se um abrir; não funciona se nenhum existir/abrir; senão INC.
ResultadoVerificacao juntar(List<(PerfilCanal, ResultadoVerificacao)> rs) {
  final estados = rs.map((e) => e.$2.estado);
  final estado = estados.contains(EstadoV.funciona)
      ? EstadoV.funciona
      : estados.every((e) => e == EstadoV.naoFunciona) ? EstadoV.naoFunciona : EstadoV.inconclusivo;
  final melhor = rs.firstWhere((e) => e.$2.estado == estado, orElse: () => rs.first).$2;
  // a 2.ª volta vale a pena se algum canal inconclusivo puder mudar (com pausa, se algum pedir)
  final reps = {for (final e in rs) if (e.$2.estado == EstadoV.inconclusivo) e.$2.repeticao};
  return ResultadoVerificacao(
    estado,
    rs.map((e) => '${e.$1.nome}: ${e.$2.motivo}').join(' · '),
    repeticao: reps.contains(Repeticao.depoisDePausa)
        ? Repeticao.depoisDePausa
        : reps.contains(Repeticao.imediata) || reps.isEmpty ? Repeticao.imediata : Repeticao.inutil,
    canal: melhor.canal,
    canais: [
      for (final (p, r) in rs) {'id': p.id, 'nome': p.nome, 'estado': r.estado.valor, 'motivo': r.motivo},
    ],
  );
}

/// O resultado no formato guardado na biblioteca.
UltimaVerificacao paraUltima(ResultadoVerificacao r, [DateTime? quando]) => UltimaVerificacao(
      estado: r.estado.valor, motivo: r.estado == EstadoV.funciona && r.canal.isNotEmpty ? tr('abriu {0}', [r.canal]) : r.motivo,
      data: quando ?? DateTime.now(), validade: r.validade, canais: r.canais,
    );
