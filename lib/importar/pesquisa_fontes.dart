/// Procurar listas nas fontes guardadas (sites e canais do Telegram), fora de qualquer ecrã: usam-na
/// a rotina do Gestor («Atualizar tudo») e as janelas de «Juntar listas».
library;

import '../edicao.dart';
import '../idioma/idioma.dart';
import '../modelo/conta.dart';
import '../modelo/origem.dart';
import '../rede/http.dart';
import 'importar.dart';
import 'posts_por_data.dart';
import 'site.dart';
import 'telegram.dart';

/// Como um site aparece na lista: o domínio, e o caminho se não for a página inicial.
String nomeDoSite(String site) {
  final u = Uri.parse(site);
  return raizDoSite(site) ? u.host : '${u.host}${u.path}';
}

/// Um site ou um canal do Telegram onde se procura.
class Fonte {
  const Fonte.site(this.valor) : telegram = false;
  const Fonte.telegram(this.valor) : telegram = true;

  final bool telegram;

  /// O endereço do site, ou o nome do canal (sem «@»).
  final String valor;

  String get nome => telegram ? '@$valor' : nomeDoSite(valor);
  Origem get origem => telegram ? Origem.doTelegram(valor) : Origem.doSite(valor);

  @override
  bool operator ==(Object other) => other is Fonte && other.telegram == telegram && other.valor == valor;
  @override
  int get hashCode => Object.hash(telegram, valor);
}

/// O que uma fonte deu.
class ResultadoFonte {
  const ResultadoFonte(this.fonte, {this.listas = const [], this.aviso, this.falhou = false});
  final Fonte fonte;
  final List<Importada> listas;

  /// Porque não deu nada (sem posts nas datas, sem rede…), sem credenciais.
  final String? aviso;

  /// Não se conseguiu ler (vale a pena tentar outra vez); sem listas publicadas não é uma falha.
  final bool falhou;
}

class PesquisaFontes {
  const PesquisaFontes({this.baseStb = stbBase, this.baseTelegram = telegramBase});
  final String baseStb, baseTelegram;

  /// O stbstalker tem um leitor próprio; a edição de partilha não o tem (lê-o como outro site qualquer).
  static bool _eStb(String site) => !edicaoPartilha && Uri.parse(site).host.toLowerCase() == Uri.parse(stbBase).host;

  /// Lê uma fonte entre duas datas. Uma falha vem no resultado; só lança [Cancelado].
  Future<ResultadoFonte> ler(Fonte f, DateTime inicio, DateTime fim,
      {void Function(int encontradas)? aoProgresso, bool Function()? cancelado}) async {
    final parada = cancelado ?? () => false;
    try {
      final (contas, aviso) = await _contas(f, inicio, fim, (n) => aoProgresso?.call(n), parada);
      if (parada()) throw Cancelado();
      final origem = f.origem;
      return ResultadoFonte(f, listas: [for (final c in contas) Importada(c, null, origem)], aviso: aviso);
    } on Cancelado {
      rethrow;
    } catch (e) {
      if (parada()) throw Cancelado();
      return ResultadoFonte(f, aviso: tr('Não foi possível ler: {0}', [descreverErro(e)]), falhou: true);
    }
  }

  Future<(List<Conta>, String?)> _contas(
      Fonte f, DateTime inicio, DateTime fim, void Function(int) progresso, bool Function() cancelado) async {
    if (f.telegram) {
      final r = await importarTelegram(f.valor, inicio, fim,
          base: baseTelegram, aoProgresso: (_, n) => progresso(n), cancelado: cancelado);
      return (r.contas, r.erro);
    }
    if (!edicaoPartilha && _eStb(f.valor)) {
      final r = await importarEntre(inicio, fim,
          base: baseStb, aoProgresso: (_, _, n) => progresso(n), cancelado: cancelado);
      return ([for (final l in r.linhas) ?contaDeLinha(l)], r.erro);
    }
    final r = await importarSite(f.valor, inicio, fim, aoProgresso: (_, n) => progresso(n), cancelado: cancelado);
    return (r.contas, r.erro);
  }

  /// Uma fonte de cada vez, pela ordem dada; uma que falha não pára as outras. Uma lista que vem de
  /// duas fontes fica só na primeira. `aoProgresso` diz em qual vai e quantas já há ao todo.
  Future<List<ResultadoFonte>> procurar(List<Fonte> fontes, DateTime inicio, DateTime fim,
      {void Function(int i, Fonte fonte, int encontradas)? aoProgresso, bool Function()? cancelado}) async {
    final resultados = <ResultadoFonte>[];
    final vistas = <String>{};
    for (final (i, f) in fontes.indexed) {
      aoProgresso?.call(i, f, vistas.length);
      if (cancelado?.call() ?? false) throw Cancelado();
      final r = await ler(f, inicio, fim,
          aoProgresso: (n) => aoProgresso?.call(i, f, vistas.length + n), cancelado: cancelado);
      resultados.add(ResultadoFonte(f,
          listas: [for (final l in r.listas) if (vistas.add(chave(l.conta))) l], aviso: r.aviso, falhou: r.falhou));
    }
    return resultados;
  }
}
