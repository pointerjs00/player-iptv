import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import '../design/mensagens.dart';
import '../design/texto_realcado.dart';
import '../realce_foco.dart';
import 'opcao.dart';
import 'painel_opcao.dart';

/// O fundo das caixas das Definições.
const corCaixaDefinicoes = Color(0xFF0C1938);

/// Os tamanhos da letra de uma linha: na TV, vista de longe, maiores.
double letraOpcao(BuildContext context) => ecraTv(context) ? 18 : 16;
double letraExplicacao(BuildContext context) => ecraTv(context) ? 15 : 13.5;

/// As opções arrumadas em caixas, cada uma com o título do grupo por cima (ou o que `titulo` der).
/// `q`: o que se procurou (já sem acentos), para se ver na linha.
List<Widget> caixasDeOpcoes(BuildContext context, FonteOpcoes fonte, List<Opcao> opcoes,
    {String q = '', String Function(Opcao)? titulo}) {
  final grupos = <String, List<Opcao>>{};
  for (final o in opcoes) {
    grupos.putIfAbsent(titulo?.call(o) ?? o.grupo, () => []).add(o);
  }
  return [
    for (final MapEntry(key: nome, value: linhas) in grupos.entries) ...[
      TituloGrupo(nome),
      CaixaDefinicoes([
        for (final o in linhas) LinhaOpcao(key: ValueKey(o.chave), opcao: o, fonte: fonte, q: q),
      ]),
    ],
  ];
}

class TituloGrupo extends StatelessWidget {
  const TituloGrupo(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Tokens.e4, 22, Tokens.e4, 9),
        child: Semantics(
          header: true,
          child: Text(texto,
              style: TextStyle(fontSize: ecraTv(context) ? 17 : 15, fontWeight: FontWeight.w600, color: Tokens.anelFoco)),
        ),
      );
}

/// Uma caixa com as linhas e um separador fino entre elas.
class CaixaDefinicoes extends StatelessWidget {
  const CaixaDefinicoes(this.linhas, {super.key});
  final List<Widget> linhas;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: corCaixaDefinicoes, borderRadius: BorderRadius.circular(Tokens.raioCartao)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, l) in linhas.indexed) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, indent: 18, endIndent: 18, color: Color(0x17A0BEFF)),
            l,
          ],
        ]),
      );
}

/// Uma opção: o título e a explicação à esquerda, o valor à direita. A linha toda é uma só paragem
/// do foco: OK (ou tocar) liga e desliga, abre o painel onde se escolhe ou faz a ação. Desativada,
/// continua a receber o foco, para se ler porquê.
class LinhaOpcao extends StatelessWidget {
  const LinhaOpcao({super.key, required this.opcao, required this.fonte, this.q = ''});
  final Opcao opcao;
  final FonteOpcoes fonte;
  final String q;

  void _avisar(BuildContext context) {
    if (opcao.aviso?.call() case final a?) mostrarMensagem(context, a, tipo: MensagemTipo.sucesso);
  }

  void _carregar(BuildContext context) {
    if (opcao.nota case final n?) return mostrarMensagem(context, n);
    switch (opcao) {
      case final OpcaoInterruptor o:
        o.aoMudar(!o.ligado);
        _avisar(context);
      case final OpcaoAcao o:
        o.aoCarregar?.call();
      case OpcaoEscolha() || OpcaoVarias() || OpcaoNumero() || OpcaoPainel():
        abrirPainelOpcao(context, fonte, opcao.chave);
    }
  }

  Widget _valor(BuildContext context) {
    final o = opcao;
    final nota = o.nota;
    final cor = nota != null
        ? Tokens.aviso
        : o is OpcaoAcao && o.perigo
            ? Tokens.mau
            : o is OpcaoAcao && o.aoCarregar == null
                ? Tokens.texto2
                : Tokens.anelFoco;
    final texto = nota ?? o.valor;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (texto.isNotEmpty)
        Flexible(
          child: Text(texto,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: nota == null ? letraOpcao(context) - 1 : 14, fontWeight: FontWeight.w500, color: cor)),
        ),
      if (nota == null && (o is! OpcaoAcao || o.rotulo.isEmpty)) ...[
        const SizedBox(width: Tokens.e4),
        const Icon(Icons.chevron_right_rounded, size: 20, color: Tokens.texto2),
      ],
    ]);
  }

  /// O deslizador, só para o rato e o dedo (o teclado e o leitor de ecrã usam a linha).
  Widget _deslizador(BuildContext context, OpcaoNumero o) => Row(children: [
        Expanded(
          child: ExcludeFocus(
            child: Slider(
              padding: const EdgeInsets.all(Tokens.e12),
              min: o.min.toDouble(),
              max: o.max.toDouble(),
              divisions: (o.max - o.min) ~/ o.passo,
              value: o.numero.toDouble(),
              onChanged: (v) => o.aoMudar(v.round()),
              onChangeEnd: (_) => _avisar(context),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 52),
          child: Text(o.valor,
              textAlign: TextAlign.end,
              style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Tokens.anelFoco,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final o = opcao;
    final texto = Opacity(
      opacity: o.nota == null ? 1 : .7,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        textoRealcado(
            o.titulo, q, TextStyle(fontSize: letraOpcao(context), fontWeight: FontWeight.w500, color: Tokens.texto),
            linhas: null),
        const SizedBox(height: 2),
        textoRealcado(
            o.explicacao, q, TextStyle(fontSize: letraExplicacao(context), height: 1.35, color: Tokens.texto2),
            linhas: null),
      ]),
    );
    final deslizador = o is OpcaoNumero && !ecraTv(context);
    final corpo = LayoutBuilder(builder: (context, c) {
      final Widget direita;
      if (o is OpcaoInterruptor && o.nota == null) {
        return Row(children: [
          Expanded(child: texto),
          const SizedBox(width: Tokens.e12),
          ExcludeFocus(child: IgnorePointer(child: Switch(value: o.ligado, onChanged: (_) {}))),
        ]);
      } else if (deslizador) {
        direita = _deslizador(context, o);
      } else {
        direita = _valor(context);
      }
      // com pouca largura para a letra que está, o valor vai para baixo do texto
      if (c.maxWidth / fatorTexto(context) < (deslizador ? 520 : 250)) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          texto,
          const SizedBox(height: Tokens.e4),
          deslizador ? direita : Align(alignment: Alignment.centerRight, child: direita),
        ]);
      }
      return Row(children: [
        Expanded(child: texto),
        const SizedBox(width: Tokens.e16),
        deslizador
            ? SizedBox(width: 290, child: direita)
            : ConstrainedBox(constraints: BoxConstraints(maxWidth: c.maxWidth * .46), child: direita),
      ]);
    });
    return RealceFoco(
      raio: Tokens.raioCartao,
      construir: (context, aoMudarFoco) => Semantics(
        container: true,
        button: o is! OpcaoInterruptor,
        toggled: o is OpcaoInterruptor ? o.ligado : null,
        enabled: o.nota == null && (o is! OpcaoAcao || o.aoCarregar != null),
        label: '${o.titulo}. ${o.explicacao}',
        value: o.nota ?? o.valor,
        increasedValue: o is OpcaoNumero ? o.escrito(o.depois(1)) : null,
        decreasedValue: o is OpcaoNumero ? o.escrito(o.depois(-1)) : null,
        onIncrease: o is OpcaoNumero ? () => o.aoMudar(o.depois(1)) : null,
        onDecrease: o is OpcaoNumero ? () => o.aoMudar(o.depois(-1)) : null,
        onTap: () => _carregar(context),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Tokens.raioCartao),
            excludeFromSemantics: true,
            hoverColor: const Color(0x0AFFFFFF),
            onFocusChange: aoMudarFoco,
            onTap: () => _carregar(context),
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Align(
                  alignment: Alignment.centerLeft,
                  heightFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: ecraTelemovel(context) ? 16 : 18, vertical: 11),
                    child: corpo,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
