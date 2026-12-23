import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/preferencias.dart' show FormatoImagem;
import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../design/mensagens.dart';
import '../realce_foco.dart';
import 'miniatura_formato.dart';
import 'opcao.dart';

/// Onde se escolhe o valor de uma opção: uma folha de baixo no telemóvel, um menu ao pé da linha no
/// computador e um painel ao lado, que se lê do sofá, na TV.
enum _Forma { folha, menu, lado }

_Forma _formaDe(BuildContext context) => ecraTv(context)
    ? _Forma.lado
    : ecraTelemovel(context)
        ? _Forma.folha
        : _Forma.menu;

/// Abre o painel da opção `chave` (`linha`: o contexto da linha dela). Ao fechar, diz o aviso da
/// opção se o valor mudou.
Future<void> abrirPainelOpcao(BuildContext linha, FonteOpcoes fonte, String chave) async {
  final antes = fonte.opcao(linha, chave);
  if (antes == null) return;
  final forma = _formaDe(linha);
  final painel = _Painel(fonte: fonte, chave: chave, forma: forma);
  if (forma == _Forma.folha) {
    await abrirJanela<void>(linha, (_) => painel);
  } else {
    final navegador = Navigator.of(linha, rootNavigator: true);
    final caixa = linha.findRenderObject() as RenderBox?;
    final onde = caixa == null || !caixa.attached
        ? Rect.zero
        : MatrixUtils.transformRect(
            caixa.getTransformTo(navegador.overlay?.context.findRenderObject()), Offset.zero & caixa.size);
    final lado = forma == _Forma.lado;
    await navegador.push(_RotaPainel(
      forma: forma,
      onde: onde,
      largura: lado ? 480 : (antes is OpcaoEscolha && antes.respostas.first.formato != null ? 520 : 380),
      painel: painel,
      entrada: duracaoAnimada(linha, lado ? Tokens.duracaoMedia : Tokens.duracaoRapida),
      saida: duracaoAnimada(linha, lado ? Tokens.duracaoSaida : Tokens.duracaoSaidaRapida),
    ));
  }
  if (!linha.mounted) return;
  final depois = fonte.opcao(linha, chave);
  if (depois == null || depois.valor == antes.valor) return;
  if (depois.aviso?.call() case final a?) mostrarMensagem(linha, a, tipo: MensagemTipo.sucesso);
}

class _RotaPainel extends PopupRoute<void> {
  _RotaPainel(
      {required this.forma, required this.onde, required this.largura, required this.painel, required this.entrada,
      required this.saida});
  final _Forma forma;
  final Rect onde;
  final double largura;
  final Widget painel;
  final Duration entrada, saida;

  @override
  Color? get barrierColor => forma == _Forma.lado ? const Color(0xA8030712) : null;
  @override
  bool get barrierDismissible => true;
  @override
  String get barrierLabel => tr('Fechar');
  @override
  Duration get transitionDuration => entrada;
  @override
  Duration get reverseTransitionDuration => saida;

  @override
  Widget buildPage(BuildContext context, Animation<double> a, Animation<double> b) => forma == _Forma.lado
      ? Align(alignment: Alignment.centerRight, child: SizedBox(width: largura, height: double.infinity, child: painel))
      : CustomSingleChildLayout(delegate: _AoPeDaLinha(onde, largura), child: painel);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> a, Animation<double> b, Widget filho) {
    final e = CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped);
    if (forma == _Forma.lado) {
      return SlideTransition(position: e.drive(Tween(begin: const Offset(.5, 0), end: Offset.zero)), child: filho);
    }
    final ecra = MediaQuery.sizeOf(context);
    return FadeTransition(
      opacity: e,
      child: ScaleTransition(
        // cresce a partir da ponta direita da linha
        alignment: Alignment((onde.right / ecra.width * 2 - 1).clamp(-1.0, 1.0),
            (onde.center.dy / ecra.height * 2 - 1).clamp(-1.0, 1.0)),
        scale: e.drive(Tween(begin: .95, end: 1.0)),
        child: filho,
      ),
    );
  }
}

/// O menu encostado à direita da linha, sem sair do ecrã.
class _AoPeDaLinha extends SingleChildLayoutDelegate {
  const _AoPeDaLinha(this.onde, this.largura);
  final Rect onde;
  final double largura;
  static const _margem = 14.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) {
    final l = math.min(largura, math.max(0.0, c.maxWidth - 2 * _margem));
    return BoxConstraints(minWidth: l, maxWidth: l, maxHeight: math.max(0, c.maxHeight - 2 * _margem));
  }

  @override
  Offset getPositionForChild(Size ecra, Size menu) => Offset(
      (onde.right - 10 - menu.width).clamp(_margem, math.max(_margem, ecra.width - _margem - menu.width)),
      (onde.top + 8).clamp(_margem, math.max(_margem, ecra.height - _margem - menu.height)));

  @override
  bool shouldRelayout(_AoPeDaLinha antes) => antes.onde != onde || antes.largura != largura;
}

class _Painel extends StatelessWidget {
  const _Painel({required this.fonte, required this.chave, required this.forma});
  final FonteOpcoes fonte;
  final String chave;
  final _Forma forma;

  Widget _conteudo(BuildContext context, Opcao o) => switch (o) {
        OpcaoEscolha() when o.respostas.first.formato != null => _Formatos(o),
        OpcaoEscolha() => _Lista(
            respostas: o.respostas,
            escolhidas: {o.escolhida},
            varias: false,
            aoCarregar: (i) {
              o.aoEscolher(i);
              Navigator.pop(context);
            }),
        OpcaoVarias() => _Lista(
            respostas: o.respostas,
            escolhidas: o.escolhidas,
            varias: true,
            aoCarregar: (i) {
              if (o.aoAlternar(i) case final motivo?) mostrarMensagem(context, motivo);
            }),
        OpcaoNumero() => _Numero(o),
        OpcaoPainel() => o.construir(context),
        OpcaoInterruptor() || OpcaoAcao() => const SizedBox.shrink(),
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: fonte.ouvir,
        builder: (context, _) {
          final o = fonte.opcao(context, chave);
          if (o == null) return const SizedBox.shrink();
          final lado = forma == _Forma.lado;
          // a explicação desliza com o resto: com a letra grande ocupa meio ecrã
          final corpo = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: EdgeInsets.fromLTRB(forma == _Forma.folha ? 0 : Tokens.e8, 0, Tokens.e8, Tokens.e12),
              child: Text(o.explicacao, style: TextStyle(fontSize: lado ? 17 : 14, height: 1.4, color: Tokens.texto2)),
            ),
            _conteudo(context, o),
          ]);
          final acoes = [
            if (o is OpcaoVarias) FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Feito'))),
          ];
          if (forma == _Forma.folha) {
            return Janela(titulo: o.titulo, acoes: acoes, child: corpo);
          }
          return Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: o.titulo,
            child: Material(
              color: const Color(0xFF122350),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: lado
                    ? const BorderRadius.horizontal(left: Radius.circular(28))
                    : BorderRadius.circular(Tokens.raioCartao),
                side: const BorderSide(color: Tokens.bordaCartao),
              ),
              child: SafeArea(
                minimum: EdgeInsets.symmetric(
                    horizontal: lado ? Tokens.e24 : Tokens.e12, vertical: lado ? Tokens.e32 : Tokens.e12),
                child: Column(
                  mainAxisSize: lado ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Tokens.e12, Tokens.e4, Tokens.e12, Tokens.e4),
                      child: Text(o.titulo,
                          style: TextStyle(
                              fontFamily: Tokens.letraTitulos,
                              fontSize: lado ? 26 : 17,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: Tokens.texto)),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        // o realce do foco passa uns píxeis para fora da resposta
                        padding: EdgeInsets.fromLTRB(lado ? Tokens.e8 : Tokens.e4, 0, lado ? Tokens.e8 : Tokens.e4, Tokens.e8),
                        child: corpo,
                      ),
                    ),
                    for (final a in acoes)
                      Padding(padding: const EdgeInsets.fromLTRB(Tokens.e8, Tokens.e12, Tokens.e8, Tokens.e4), child: a),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

/// Uma resposta que se escolhe: em azul cheio quando é a atual.
class _Tocavel extends StatelessWidget {
  const _Tocavel(
      {required this.escolhida, required this.varias, required this.foco, required this.aoCarregar,
      required this.child, required this.rotulo});
  final bool escolhida, varias, foco;
  final VoidCallback aoCarregar;
  final Widget child;
  final String rotulo;

  @override
  Widget build(BuildContext context) => RealceFoco(
        raio: Tokens.raioBotao,
        construir: (context, aoMudarFoco) => Semantics(
          container: true,
          label: rotulo,
          checked: escolhida,
          inMutuallyExclusiveGroup: !varias,
          onTap: aoCarregar,
          child: Material(
            color: escolhida ? Tokens.filtroEscolhido : Colors.transparent,
            borderRadius: BorderRadius.circular(Tokens.raioBotao),
            child: InkWell(
              autofocus: foco,
              excludeFromSemantics: true,
              borderRadius: BorderRadius.circular(Tokens.raioBotao),
              hoverColor: const Color(0x0FFFFFFF),
              onFocusChange: aoMudarFoco,
              onTap: aoCarregar,
              child: ExcludeSemantics(child: child),
            ),
          ),
        ),
      );
}

const _explicacaoEscolhida = Color(0xFFCFE0FF);

class _Lista extends StatelessWidget {
  const _Lista({required this.respostas, required this.escolhidas, required this.varias, required this.aoCarregar});
  final List<Resposta> respostas;
  final Set<int> escolhidas;
  final bool varias;
  final ValueChanged<int> aoCarregar;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    // nas várias, a primeira de todas (a primeira escolhida pode estar longe)
    final foco = varias ? 0 : math.max(0, escolhidas.first);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, r) in respostas.indexed) ...[
        if (r.seccao case final s? when i == 0 || respostas[i - 1].seccao != s)
          Padding(
            padding: EdgeInsets.fromLTRB(Tokens.e12, i == 0 ? 0 : Tokens.e16, Tokens.e12, Tokens.e4),
            child:
                Text(s, style: TextStyle(fontSize: tv ? 16 : 14, fontWeight: FontWeight.w600, color: Tokens.anelFoco)),
          )
        else if (i > 0)
          const SizedBox(height: 2),
        _Tocavel(
          foco: i == foco,
          escolhida: escolhidas.contains(i),
          varias: varias,
          rotulo: r.explicacao == null ? r.rotulo : '${r.rotulo}. ${r.explicacao}',
          aoCarregar: () => aoCarregar(i),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: tv ? 60 : 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: 9),
              child: Row(children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.rotulo,
                          style: TextStyle(fontSize: tv ? 18 : 15.5, fontWeight: FontWeight.w500, color: Tokens.texto)),
                      if (r.explicacao case final e?)
                        Text(e,
                            style: TextStyle(
                                fontSize: tv ? 15.5 : 13.5,
                                height: 1.35,
                                color: escolhidas.contains(i) ? _explicacaoEscolhida : Tokens.texto2)),
                    ],
                  ),
                ),
                const SizedBox(width: Tokens.e12),
                SizedBox(
                    width: 24,
                    child:
                        escolhidas.contains(i) ? const Icon(Icons.check_rounded, size: 22, color: Tokens.texto) : null),
              ]),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// Os formatos da imagem, cada um com o que faz a uma imagem de verdade.
class _Formatos extends StatelessWidget {
  const _Formatos(this.opcao);
  final OpcaoEscolha opcao;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final colunas = tv || ecraTelemovel(context) ? 2 : 3;
    final r = opcao.respostas;
    Widget celula(int i) => _Tocavel(
          foco: i == opcao.escolhida,
          escolhida: i == opcao.escolhida,
          varias: false,
          rotulo: '${r[i].rotulo}. ${r[i].explicacao}',
          aoCarregar: () {
            opcao.aoEscolher(i);
            Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              MiniaturaFormato(r[i].formato ?? FormatoImagem.ajustar),
              const SizedBox(height: 7),
              Text(r[i].rotulo,
                  style: TextStyle(fontSize: tv ? 17 : 14.5, fontWeight: FontWeight.w500, color: Tokens.texto)),
              Text(r[i].explicacao ?? '',
                  style: TextStyle(
                      fontSize: tv ? 14.5 : 12.5,
                      height: 1.3,
                      color: i == opcao.escolhida ? _explicacaoEscolhida : Tokens.texto2)),
            ]),
          ),
        );
    return Column(children: [
      for (var l = 0; l < r.length; l += colunas)
        Padding(
          padding: EdgeInsets.only(top: l == 0 ? 0 : Tokens.e8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = l; i < l + colunas; i++) ...[
              if (i > l) const SizedBox(width: Tokens.e8),
              Expanded(child: i < r.length ? celula(i) : const SizedBox.shrink()),
            ],
          ]),
        ),
    ]);
  }
}

/// Um número com o comando: ◀ ▶ mudam-no (vale logo) e OK fecha. Com o rato ou o dedo, − e +.
class _Numero extends StatelessWidget {
  const _Numero(this.opcao);
  final OpcaoNumero opcao;

  void _mudar(int passos) {
    final v = opcao.depois(passos);
    if (v != opcao.numero) opcao.aoMudar(v);
  }

  KeyEventResult _tecla(BuildContext context, KeyEvent e) {
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) {
      if (e is! KeyUpEvent) _mudar(k == LogicalKeyboardKey.arrowLeft ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (teclasOk.contains(k)) {
      if (e is KeyDownEvent) Navigator.pop(context);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final o = opcao;
    Widget botao(IconData i, String dica, int passos, bool pode) => ExcludeFocus(
        child: IconButton.filledTonal(
            style: IconButton.styleFrom(
                backgroundColor: Tokens.superficie3,
                foregroundColor: Tokens.texto,
                disabledBackgroundColor: Tokens.superficie3.withValues(alpha: .4)),
            tooltip: dica, iconSize: 26, onPressed: pode ? () => _mudar(passos) : null, icon: Icon(i)));
    return Focus(
      autofocus: true,
      onKeyEvent: (_, e) => _tecla(context, e),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Tokens.e16),
            child: Row(children: [
              botao(Icons.remove_rounded, tr('Menos'), -1, o.numero > o.min),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(o.valor,
                      style: const TextStyle(
                          fontFamily: Tokens.letraTitulos,
                          fontSize: 54,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                          color: Tokens.texto,
                          fontFeatures: [FontFeature.tabularFigures()])),
                ),
              ),
              botao(Icons.add_rounded, tr('Mais'), 1, o.numero < o.max),
            ]),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(Tokens.raioPilula),
            child: ColoredBox(
              color: const Color(0x24FFFFFF),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: (o.numero - o.min) / (o.max - o.min)),
                duration: duracaoAnimada(context, Tokens.duracaoSaidaRapida),
                curve: Tokens.curva,
                builder: (_, t, filho) => Transform.scale(scaleX: t, alignment: Alignment.centerLeft, child: filho),
                child: const SizedBox(height: 10, child: ColoredBox(color: Tokens.acento)),
              ),
            ),
          ),
          if (mostrarDicasComando(context))
            Padding(
              padding: const EdgeInsets.only(top: Tokens.e16, bottom: Tokens.e8),
              child: Text(tr('◀ ▶ mudam o valor. OK fecha.'),
                  style: TextStyle(fontSize: ecraTv(context) ? 16 : 14, color: Tokens.texto2)),
            ),
        ]),
      ),
    );
  }
}
