import 'package:flutter/widgets.dart';

import '../../dados/preferencias.dart' show FormatoImagem;

/// Uma opção das Definições, descrita por dados: a mesma descrição serve a página da categoria, a
/// pesquisa, o painel onde se escolhe e o «Como verificar» do Gestor.
sealed class Opcao {
  const Opcao(
      {required this.chave, required this.grupo, required this.titulo, required this.explicacao, this.nota, this.aviso});

  /// Única em todas as Definições (é também a `Key` da linha).
  final String chave;

  /// O título por cima da caixa onde a opção está.
  final String grupo;
  final String titulo, explicacao;

  /// Porque é que está desativada (por exemplo, «Só com o motor mpv»); null: está ativa.
  final String? nota;

  /// O que se diz depois de mudar; null (ou devolver null): o valor à vista basta.
  final String? Function()? aviso;

  /// O valor atual, à direita na linha.
  String get valor => '';
}

class OpcaoInterruptor extends Opcao {
  const OpcaoInterruptor(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.nota,
      super.aviso, required this.ligado, required this.aoMudar});
  final bool ligado;
  final ValueChanged<bool> aoMudar;
}

/// Uma das respostas de uma [OpcaoEscolha] ou [OpcaoVarias].
class Resposta {
  const Resposta(this.rotulo, {this.explicacao, this.formato, this.seccao});
  final String rotulo;
  final String? explicacao;

  /// Mostra-se com uma miniatura da imagem nesse formato.
  final FormatoImagem? formato;

  /// O título por cima, quando muda de uma resposta para a outra.
  final String? seccao;
}

/// Uma resposta só: escolher aplica e fecha o painel.
class OpcaoEscolha extends Opcao {
  const OpcaoEscolha(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.nota,
      super.aviso, required this.respostas, required this.escolhida, required this.aoEscolher});

  /// A partir dos valores de um enum (ou de uma lista).
  static OpcaoEscolha de<T>(List<T> valores, T atual, Resposta Function(T) resposta, ValueChanged<T> aoEscolher,
          {required String chave, required String grupo, required String titulo, required String explicacao, String? nota,
          String? Function()? aviso}) =>
      OpcaoEscolha(
          chave: chave, grupo: grupo, titulo: titulo, explicacao: explicacao, nota: nota, aviso: aviso,
          respostas: [for (final v in valores) resposta(v)],
          escolhida: valores.indexOf(atual),
          aoEscolher: (i) => aoEscolher(valores[i]));

  final List<Resposta> respostas;
  final int escolhida;
  final ValueChanged<int> aoEscolher;

  @override
  String get valor => escolhida < 0 ? '' : respostas[escolhida].rotulo;
}

/// Várias respostas: o painel fica aberto até «Feito».
class OpcaoVarias extends Opcao {
  const OpcaoVarias(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.aviso,
      required this.respostas, required this.escolhidas, required this.aoAlternar, required this.texto});
  final List<Resposta> respostas;
  final Set<int> escolhidas;

  /// Devolve o que se diz quando não se pode mudar (por exemplo, tirar a última); null: mudou.
  final String? Function(int) aoAlternar;
  final String texto;

  @override
  String get valor => texto;
}

class OpcaoNumero extends Opcao {
  const OpcaoNumero(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.aviso,
      required this.numero, required this.min, required this.max, this.passo = 1, this.formatar, required this.aoMudar});
  final int numero, min, max, passo;
  final String Function(int)? formatar;
  final ValueChanged<int> aoMudar;

  String escrito(int v) => formatar?.call(v) ?? '$v';

  /// O valor `passos` à frente (ou atrás), sem sair dos limites.
  int depois(int passos) => (numero + passos * passo).clamp(min, max);

  @override
  String get valor => escrito(numero);
}

/// Abre o painel com um conteúdo próprio (um campo de texto, as equipas).
class OpcaoPainel extends Opcao {
  const OpcaoPainel(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.aviso,
      required this.texto, required this.construir});
  final String texto;
  final WidgetBuilder construir;

  @override
  String get valor => texto;
}

/// Um botão (ou, sem [rotulo], outra página).
class OpcaoAcao extends Opcao {
  const OpcaoAcao(
      {required super.chave, required super.grupo, required super.titulo, required super.explicacao, super.nota,
      this.rotulo = '', this.perigo = false, required this.aoCarregar});
  final String rotulo;

  /// Apaga alguma coisa: em vermelho.
  final bool perigo;

  /// null: agora não há nada a fazer.
  final VoidCallback? aoCarregar;

  @override
  String get valor => rotulo;
}

/// De onde vêm as opções: o painel aberto volta a lê-las quando `ouvir` avisa.
class FonteOpcoes {
  const FonteOpcoes(this.ouvir, this.ler);
  final Listenable ouvir;
  final List<Opcao> Function(BuildContext) ler;

  Opcao? opcao(BuildContext context, String chave) => ler(context).where((o) => o.chave == chave).firstOrNull;
}
