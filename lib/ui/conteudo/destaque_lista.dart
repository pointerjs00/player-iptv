import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../guia/servico_guia.dart';
import '../../idioma/idioma.dart';
import '../../modelo/canal.dart';
import '../design/design.dart';
import 'painel_canal.dart';

/// As três colunas da lista aberta (TV e computador): os grupos, os canais e, à direita, a imagem com
/// o programa por baixo. A imagem é 16:9, no canto de cima, e nunca muda de tamanho.
class MedidasColunas {
  const MedidasColunas._(this.grupos, this.detalhe, this.imagem);

  factory MedidasColunas.de(BuildContext context, Size area) {
    final w = area.width;
    final grupos = w < 900 ? 200.0 : (w < 1100 ? 220.0 : (ecraTv(context) ? 268.0 : (w < 1600 ? 244.0 : 264.0)));
    final detalhe = (w * (w < 900 ? .34 : (w < 1600 ? .42 : .46))).floorToDouble();
    // a imagem fica dentro da coluna dela, afastada da lista; numa janela baixa deixa sempre espaço
    // para o programa
    final largura = math.min(detalhe - Tokens.e12, area.height * .56 * 16 / 9);
    return MedidasColunas._(grupos, detalhe, Size(largura, largura * 9 / 16));
  }

  final double grupos, detalhe;
  final Size imagem;

  /// A letra do sistema conta até aqui no topo e no programa: daí para cima não cabia nada.
  static const letraMaxima = 1.4;
  static double fator(BuildContext context) =>
      math.max(1, MediaQuery.textScalerOf(context).clamp(maxScaleFactor: letraMaxima).scale(1));
}

/// Um valor que segue outro com atraso: só muda depois de ele estar parado [demora]. O primeiro, e
/// «nenhum», passam logo. A descer a lista com a tecla presa, não muda.
class Seguidor<T extends Object> extends ValueNotifier<T?> {
  Seguidor(this.origem, this.demora) : super(origem.value) {
    origem.addListener(_mudou);
  }
  final ValueListenable<T?> origem;
  final Duration demora;
  Timer? _relogio;

  void _mudou() {
    _relogio?.cancel();
    if (value == null || origem.value == null) {
      value = origem.value;
    } else {
      _relogio = Timer(demora, () => value = origem.value);
    }
  }

  @override
  void dispose() {
    _relogio?.cancel();
    origem.removeListener(_mudou);
    super.dispose();
  }
}

/// A imagem (ou o vídeo) do canal, no canto de cima à direita, a desfazer-se no fundo pela esquerda e
/// por baixo.
class ImagemDestaqueLista extends StatelessWidget {
  const ImagemDestaqueLista({super.key, required this.child});
  final Widget child;

  static Widget _esbater(Alignment de, Alignment ate, double fim, Widget filho) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: de,
          end: ate,
          colors: const [Color(0x00000000), Color(0xFF000000)],
          stops: [0, fim],
        ).createShader(r),
        child: filho,
      );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: _esbater(Alignment.bottomCenter, Alignment.topCenter, .17,
            _esbater(Alignment.centerLeft, Alignment.centerRight, .09, ClipRect(child: child))),
      );
}

/// O que está a dar no canal em destaque, por baixo da imagem: o canal, o programa, o tempo, a
/// descrição e o que vem a seguir. O que não cabe em altura não se mostra (nada fica cortado a meio).
class DestaqueLista extends StatefulWidget {
  const DestaqueLista({super.key, required this.canal, required this.nome, required this.numero, required this.guia,
      required this.favorito, this.semLogo = false});

  final Canal canal;

  /// O nome como se mostra na lista e o número.
  final String nome, numero;
  final ServicoGuia? guia;
  final bool favorito;

  /// O logótipo é igual em todos os canais do grupo: mostram-se as iniciais.
  final bool semLogo;

  @override
  State<DestaqueLista> createState() => _DestaqueListaState();
}

class _DestaqueListaState extends State<DestaqueLista> {
  Timer? _relogio, _pedido;

  @override
  void initState() {
    super.initState();
    widget.guia?.addListener(_mudou);
    // a barra e o «faltam» andam com o tempo
    _relogio = Timer.periodic(const Duration(seconds: 30), (_) => _mudou());
    _pedir();
  }

  @override
  void didUpdateWidget(DestaqueLista antes) {
    super.didUpdateWidget(antes);
    if (!identical(antes.guia, widget.guia)) {
      antes.guia?.removeListener(_mudou);
      widget.guia?.addListener(_mudou);
    }
    if (antes.canal.id != widget.canal.id || !identical(antes.guia, widget.guia)) _pedir();
  }

  /// Parado no canal, pede-se a programação dele (o guia decide se é preciso).
  void _pedir() {
    _pedido?.cancel();
    final g = widget.guia;
    if (g != null) _pedido = Timer(PainelCanal.atraso, () => unawaited(g.pedirCanal(widget.canal)));
  }

  void _mudou() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _relogio?.cancel();
    _pedido?.cancel();
    widget.guia?.removeListener(_mudou);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final grande = !tv && MediaQuery.sizeOf(context).width >= 1600;
    final c = widget.canal;
    final g = widget.guia;
    final agora = g?.agora() ?? 0;
    final (atual, seguinte) = g?.agoraESeguinteDe(c) ?? (null, null);
    final depois = seguinte == null ? null : g!.programas(c).where((p) => p.inicio > seguinte.inicio).firstOrNull;
    final corpo = tv || grande ? 17.0 : 15.0;
    final claro = TextStyle(color: Tokens.texto, fontSize: corpo, height: 1.35, fontWeight: FontWeight.w500);
    final apoio = TextStyle(color: Tokens.texto2, fontSize: tv ? 16 : 14, height: 1.3);
    final horas = apoio.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final aCarregar = g != null && seguinte == null && (g.aPedir(c) || g.estado == EstadoGuia.aCarregar);
    Widget linha(String t, TextStyle e, {Key? chave, int linhas = 1}) =>
        Text(t, key: chave, maxLines: linhas, overflow: TextOverflow.ellipsis, style: e);
    Widget aSeguir(int inicio, String titulo, {Key? chave}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Text(horaCurta(inicio), style: horas.copyWith(fontSize: corpo)),
            const SizedBox(width: Tokens.e16),
            Expanded(child: linha(titulo, claro, chave: chave)),
          ]),
        );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: MedidasColunas.letraMaxima,
      child: Semantics(
        container: true,
        child: SoOQueCabe(children: [
          Row(children: [
            LogoCanal(widget.semLogo ? '' : c.logo, c.nome, tamanho: tv ? 48 : 42, chave: const Key('logo-detalhe')),
            const SizedBox(width: 11),
            Flexible(
              // RichText (não Text): o nome já se lê na linha do canal; aqui é só o destaque dele
              child: Builder(
                builder: (context) => RichText(
                  key: const Key('detalhe-nome'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context),
                  text: TextSpan(
                      text: widget.nome,
                      style: DefaultTextStyle.of(context).style.merge(claro.copyWith(fontWeight: FontWeight.w600))),
                ),
              ),
            ),
            const SizedBox(width: Tokens.e8),
            if (widget.favorito) ...[
              Icon(Icons.star_rounded, size: corpo + 3, color: Tokens.aviso, semanticLabel: tr('Nos favoritos')),
              const SizedBox(width: Tokens.e4),
            ],
            Text(tr('Canal {0}', [widget.numero]), maxLines: 1, style: apoio),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: Tokens.e12, bottom: 10),
            child: linha(
              atual?.titulo ?? tr('Em direto'),
              TextStyle(
                  fontFamily: Tokens.letraTitulos,
                  fontSize: grande ? 36 : (tv ? 30 : 28),
                  height: 1.15,
                  letterSpacing: -.4,
                  fontWeight: FontWeight.w600,
                  color: Tokens.texto),
              chave: atual == null ? null : const Key('detalhe-agora'),
              linhas: 2,
            ),
          ),
          if (atual != null)
            Row(children: [
              Text(horaCurta(atual.inicio), style: horas),
              const SizedBox(width: 10),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: grande ? 240 : 150),
                  child: LinearProgressIndicator(
                    key: const Key('detalhe-progresso'),
                    value: atual.progresso(agora),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                    color: Tokens.anelFoco,
                    backgroundColor: const Color(0x21FFFFFF),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(horaCurta(atual.fim), style: horas),
              const SizedBox(width: 10),
              Flexible(child: linha(faltaPara(atual, agora), apoio)),
            ]),
          if (atual != null && atual.descricao.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Tokens.e12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: linha(atual.descricao, claro.copyWith(color: const Color(0xFFC6D5EC), fontWeight: FontWeight.w400),
                    chave: const Key('detalhe-descricao'), linhas: tv ? 2 : 3),
              ),
            ),
          if (atual == null && seguinte == null)
            linha(aCarregar ? tr('A carregar a programação…') : tr('Esta lista não tem a programação deste canal.'), apoio,
                chave: Key(g == null ? 'sem-guia' : 'sem-programacao'), linhas: 2),
          if (seguinte != null) ...[
            Padding(
              padding: EdgeInsets.only(top: tv ? Tokens.e16 : 22, bottom: 2),
              child: linha(tr('A seguir'),
                  TextStyle(color: Tokens.anelFoco, fontSize: tv ? 17 : 15, fontWeight: FontWeight.w600)),
            ),
            aSeguir(seguinte.inicio, seguinte.titulo, chave: const Key('detalhe-seguinte')),
            if (depois != null) aSeguir(depois.inicio, depois.titulo),
          ],
        ]),
      ),
    );
  }
}

/// Uma coluna que pára no primeiro filho que já não cabe inteiro em altura.
class SoOQueCabe extends StatelessWidget {
  const SoOQueCabe({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Flow(delegate: const _QueCabe(), clipBehavior: Clip.none, children: children);
}

class _QueCabe extends FlowDelegate {
  const _QueCabe();

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth, minWidth: constraints.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    var y = 0.0;
    for (var i = 0; i < context.childCount; i++) {
      final h = context.getChildSize(i)!.height;
      if (y + h > context.size.height + 1) return;
      context.paintChild(i, transform: Matrix4.translationValues(0, y, 0));
      y += h;
    }
  }

  @override
  bool shouldRepaint(_QueCabe antigo) => false;
}
