/// Os três estados da verificação e a classificação das falhas. Porta de `motor/estados.py`.
library;

import 'dart:async';
import 'dart:io';

import '../rede/http.dart';
import '../idioma/idioma.dart';

enum EstadoV {
  funciona('funciona'),
  naoFunciona('nao_funciona'),
  inconclusivo('inconclusivo');

  const EstadoV(this.valor);
  final String valor;
}

/// Se vale a pena testar outra vez uma lista inconclusiva.
enum Repeticao {
  /// O motivo não muda em minutos ("conta sem canais", a página não é uma lista): fica o 1.º.
  inutil,

  /// Servidor lento, ligação cortada, erro 5xx...: a 2.ª volta pode dar outra resposta.
  imediata,

  /// O servidor recusou por limite (ligações, 429, MAC em uso): a 2.ª volta espera um pouco antes.
  depoisDePausa,
}

class ResultadoVerificacao {
  const ResultadoVerificacao(this.estado, this.motivo,
      {this.canal = '', this.validade = '', this.canais = const [], this.tempoEsgotado = false,
      this.repeticao = Repeticao.imediata});
  final EstadoV estado;
  final String motivo;

  /// O nome do canal que abriu (ou que se tentou).
  final String canal;
  final String validade;

  /// Com vários canais de teste: [{"id","nome","estado","motivo"}].
  final List<Map<String, dynamic>> canais;

  /// INC porque se esgotou o tempo limite (da lista ou da conta), não por uma resposta.
  final bool tempoEsgotado;

  /// Só conta nas inconclusivas: se a 2.ª volta pode mudar o resultado.
  final Repeticao repeticao;

  ResultadoVerificacao com({String? canal, String? validade, Repeticao? repeticao}) =>
      ResultadoVerificacao(estado, motivo,
          canal: canal ?? this.canal, validade: validade ?? this.validade, canais: canais,
          tempoEsgotado: tempoEsgotado, repeticao: repeticao ?? this.repeticao);
}

const _httpDefinitivos = {
  401: 'credenciais ou acesso recusados (401)',
  403: 'acesso proibido (403)',
  404: 'não encontrado (404)',
  410: 'removido (410)',
};
const _httpInconclusivos = {
  429: 'servidor a limitar pedidos (429)',
  456: 'o painel recusa todos os canais (456) — MAC em uso noutro aparelho?',
  458: 'servidor recusou temporariamente (458)',
  459: 'limite de ligações simultâneas atingido (459)',
  461: 'servidor recusou temporariamente (461)',
};

/// Porque é que a ligação falhou, pelo código do sistema (Windows · Linux/Android). O texto do sistema
/// vem na língua dele e não diz nada a quem usa a app («The semaphore timeout period has expired»).
String _motivoLigacao(SocketException e) => switch (e.osError?.errorCode) {
      121 || 10060 || 110 => tr('o servidor não respondeu a tempo'),
      1225 || 10061 || 111 => tr('o servidor recusou a ligação'),
      _ => tr('não foi possível ligar ao servidor'),
    };

ResultadoVerificacao classificarFalha(Object e) {
  if (e is ErroHttp) {
    final d = _httpDefinitivos[e.status];
    if (d != null) return ResultadoVerificacao(EstadoV.naoFunciona, tr(d));
    final limite = _httpInconclusivos[e.status];
    return limite != null
        ? ResultadoVerificacao(EstadoV.inconclusivo, tr(limite),
            // o 456 é o painel a recusar a conta inteira: uns segundos depois é igual
            repeticao: e.status == 456 ? Repeticao.inutil : Repeticao.depoisDePausa)
        : ResultadoVerificacao(EstadoV.inconclusivo, tr('erro do servidor ({0})', [e.status]));
  }
  if (e is TimeoutException) return ResultadoVerificacao(EstadoV.inconclusivo, tr('tempo esgotado'));
  if (e is ErroTamanho) {
    return ResultadoVerificacao(EstadoV.inconclusivo, tr('resposta grande demais (mais de {0} MB)', [e.maxBytes ~/ (1024 * 1024)]));
  }
  if (e is SocketException) {
    return ResultadoVerificacao(EstadoV.inconclusivo, _motivoLigacao(e));
  }
  if (e is HttpException) return ResultadoVerificacao(EstadoV.inconclusivo, tr('ligação cortada pelo servidor'));
  return ResultadoVerificacao(EstadoV.inconclusivo, descreverErro(e));
}
