import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

/// De onde o player cresce: a imagem do destaque de Ver TV e o sítio dela no ecrã.
class OrigemPlayer {
  OrigemPlayer({required this.lugar, required this.ecra, required this.imagem, required this.aoAlto});

  final Rect lugar;

  /// O tamanho do ecrã nessa altura: se entretanto rodou, o lugar já não é esse.
  final Size ecra;
  final ui.Image imagem;

  /// Num aparelho de toque ao alto o vídeo fica numa caixa no cimo, não no ecrã todo.
  final bool aoAlto;

  /// O player ainda está no canal da imagem? (Depois de mudar de canal, ao sair já não encolhe
  /// para lá a imagem de outro.)
  bool Function() vale = () => true;

  /// A fotografia do que está em `chave` (um [RepaintBoundary]); null se não der depressa ou se o
  /// utilizador não quer animações: o player abre logo, sem crescer.
  static Future<OrigemPlayer?> de(BuildContext context, GlobalKey chave) async {
    if (semAnimacoes(context)) return null;
    final caixa = chave.currentContext?.findRenderObject();
    if (caixa is! RenderRepaintBoundary || !caixa.hasSize || caixa.size.isEmpty) return null;
    final ecra = MediaQuery.sizeOf(context);
    final aoAlto = !EcraTv.nativo && ecra.width < ecra.height;
    final navegador = Navigator.of(context).context.findRenderObject();
    final lugar = MatrixUtils.transformRect(caixa.getTransformTo(navegador), Offset.zero & caixa.size);
    try {
      final copia = caixa.toImage();
      var tarde = false;
      final img = await copia.timeout(const Duration(milliseconds: 250), onTimeout: () {
        tarde = true;
        copia.then((i) => i.dispose(), onError: (_) {});
        throw StateError('tarde');
      });
      return tarde ? null : OrigemPlayer(lugar: lugar, ecra: ecra, imagem: img, aoAlto: aoAlto);
    } catch (_) {
      return null;
    }
  }
}

/// A rota do player. Sem [origem] abre e fecha num instante; com ela, a imagem do destaque cresce até
/// ao sítio do vídeo e, ao sair, volta ao lugar. O player só aparece no fim: durante a animação vê-se
/// a página de baixo, e o vídeo do ExoPlayer é transparente.
class RotaPlayer extends PageRouteBuilder<void> {
  RotaPlayer({required Widget pagina, this.origem})
      : super(
          pageBuilder: (_, _, _) => pagina,
          transitionDuration: origem == null ? Duration.zero : crescer,
          reverseTransitionDuration: origem == null ? Duration.zero : encolher,
          transitionsBuilder: (_, a, _, filho) =>
              origem == null ? filho : _Crescer(animacao: a, origem: origem, child: filho),
        );

  final OrigemPlayer? origem;

  static const crescer = Duration(milliseconds: 380);
  static const encolher = Duration(milliseconds: 290);
}

class _Crescer extends StatefulWidget {
  const _Crescer({required this.animacao, required this.origem, required this.child});
  final Animation<double> animacao;
  final OrigemPlayer origem;
  final Widget child;

  @override
  State<_Crescer> createState() => _CrescerState();
}

class _CrescerState extends State<_Crescer> {
  bool _aMexer = false;

  @override
  void initState() {
    super.initState();
    widget.animacao.addStatusListener(_estado);
    _estado(widget.animacao.status);
  }

  /// Enquanto se vê a página de baixo, o fundo da app volta a pintar-se (o vídeo nativo tira-o).
  void _estado(AnimationStatus s) {
    final mexe = s != AnimationStatus.completed;
    if (mexe == _aMexer) return;
    _aMexer = mexe;
    FundoCinema.emTransicao.value += mexe ? 1 : -1;
  }

  @override
  void dispose() {
    widget.animacao.removeStatusListener(_estado);
    if (_aMexer) FundoCinema.emTransicao.value--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.origem;
    return AnimatedBuilder(
      animation: widget.animacao,
      child: widget.child,
      builder: (context, filho) {
        final a = widget.animacao;
        final parado = a.isCompleted;
        final sai = a.status == AnimationStatus.reverse;
        final ecra = MediaQuery.sizeOf(context);
        final t = (sai ? Curves.easeInOutCubic : Curves.easeOutCubic).transform(a.value);
        // rodou ou está noutro canal: a página de baixo aparece, sem a imagem
        final comImagem = !parado && ecra == o.ecra && (!sai || o.vale());
        final destino = o.aoAlto
            ? Rect.fromLTWH(0, MediaQuery.paddingOf(context).top, ecra.width, ecra.width * 9 / 16)
            : Offset.zero & ecra;
        return Stack(fit: StackFit.expand, children: [
          IgnorePointer(ignoring: !parado, child: Opacity(opacity: parado ? 1 : 0, child: filho)),
          if (!parado)
            IgnorePointer(child: ColoredBox(color: (o.aoAlto ? Tokens.fundo : Colors.black).withValues(alpha: t))),
          if (comImagem)
            Positioned.fromRect(
              rect: Rect.lerp(o.lugar, destino, t)!,
              child: IgnorePointer(
                child: Opacity(
                  // ao voltar funde-se com a imagem que lá está (esbatida nas pontas)
                  opacity: sai ? (a.value * 3).clamp(0, 1) : (a.value * 6).clamp(0, 1),
                  child: RawImage(key: const Key('player-a-crescer'), image: o.imagem, fit: BoxFit.cover),
                ),
              ),
            ),
        ]);
      },
    );
  }
}
