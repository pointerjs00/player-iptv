import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../guia/servico_guia.dart';
import '../../idioma/idioma.dart';
import '../../modelo/canal.dart';
import '../design/design.dart';
import 'painel_canal.dart';

/// As medidas do canal em destaque no topo da lista aberta (TV e computador).
class MedidasDestaque {
  const MedidasDestaque._(this.inteiro, this.faixa, this.cabecalho);

  /// Num ecrã baixo (`altura` da área) não há espaço para os dois: fica sempre em faixa.
  factory MedidasDestaque.de(BuildContext context, double altura) {
    final f = fator(context);
    final (i, c) = ecraTv(context) ? (184.0, 78.0) : (170.0, 68.0);
    final faixa = (c * f).ceilToDouble(), cab = (40 * f).ceilToDouble();
    final inteiro = (i * f).ceilToDouble();
    // com o destaque inteiro cabem pelo menos três canais
    return MedidasDestaque._(altura < inteiro + cab + 190 ? faixa : inteiro, faixa, cab);
  }

  /// A letra do sistema conta até aqui no destaque: daí para cima tapava a lista.
  static const letraMaxima = 1.4;
  static double fator(BuildContext context) =>
      math.max(1, MediaQuery.textScalerOf(context).clamp(maxScaleFactor: letraMaxima).scale(1));

  /// A altura do destaque inteiro e em faixa, e a do cabeçalho da lista (o grupo e a contagem).
  final double inteiro, faixa, cabecalho;

  double get curso => inteiro - faixa;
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

/// Pinta [child] deslocado na vertical `p` × [distancia], sem o construir nem medir de novo.
class DeslizarCom extends StatelessWidget {
  const DeslizarCom({super.key, required this.p, required this.distancia, required this.child});
  final ValueListenable<double> p;
  final double distancia;
  final Widget child;

  @override
  Widget build(BuildContext context) => Flow(delegate: _Deslize(p, distancia), clipBehavior: Clip.none, children: [child]);
}

class _Deslize extends FlowDelegate {
  _Deslize(this.p, this.distancia) : super(repaint: p);
  final ValueListenable<double> p;
  final double distancia;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) => BoxConstraints.tight(constraints.biggest);

  @override
  void paintChildren(FlowPaintingContext context) =>
      context.paintChild(0, transform: Matrix4.translationValues(0, p.value * distancia, 0));

  @override
  bool shouldRelayout(_Deslize antigo) => false;
  @override
  bool shouldRepaint(_Deslize antigo) => antigo.p != p || antigo.distancia != distancia;
}

/// A imagem (ou o vídeo) do canal, no canto de cima à direita, a desfazer-se no fundo. O tamanho é
/// sempre o mesmo: com `p` só sobe, e por dentro desce um pouco, para o assunto continuar à vista.
class ImagemDestaqueLista extends StatelessWidget {
  const ImagemDestaqueLista({super.key, required this.p, required this.curso, required this.child});
  final ValueListenable<double> p;
  final double curso;
  final Widget child;

  static Widget _esbater(Alignment de, Alignment ate, List<double> alfas, List<double> paragens, Widget filho) =>
      ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: de,
          end: ate,
          colors: [for (final a in alfas) Colors.black.withValues(alpha: a)],
          stops: paragens,
        ).createShader(r),
        child: filho,
      );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: DeslizarCom(
          p: p,
          distancia: -curso,
          child: _esbater(
            Alignment.bottomCenter,
            Alignment.topCenter,
            const [0, .5, 1],
            const [.04, .38, .7],
            _esbater(
              Alignment.centerLeft,
              Alignment.centerRight,
              const [0, .55, 1],
              const [0, .3, .55],
              // o corte fica dentro das máscaras e um pouco antes da borda delas: o que a imagem desce
              // para lá da máscara não é esbatido, e na borda via-se como uma linha
              ClipRect(clipper: const _SemBorda(), child: DeslizarCom(p: p, distancia: curso * .6, child: child)),
            ),
          ),
        ),
      );
}

class _SemBorda extends CustomClipper<Rect> {
  const _SemBorda();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(1, 0, size.width, math.max(0, size.height - 3));

  @override
  bool shouldReclip(_SemBorda antes) => false;
}

/// O que está a dar no canal em destaque, por cima da lista. Com `p` de 0 a 1 passa de inteiro
/// (canal, programa, tempo, descrição e o que vem a seguir) a uma faixa com o logótipo, o programa e
/// o tempo. Cada peça só se desloca, encolhe ou esbate.
class DestaqueLista extends StatefulWidget {
  const DestaqueLista({super.key, required this.p, required this.medidas, required this.canal, required this.numero,
      required this.grupo, required this.guia, required this.favorito});

  final ValueListenable<double> p;
  final MedidasDestaque medidas;
  final Canal canal;
  final String numero, grupo;
  final ServicoGuia? guia;
  final bool favorito;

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
    final c = widget.canal;
    final g = widget.guia;
    final agora = g?.agora() ?? 0;
    final (atual, seguinte) = g?.agoraESeguinteDe(c) ?? (null, null);
    final corpo = tv ? 17.0 : 14.5;
    final apoio = TextStyle(color: Tokens.texto2, fontSize: corpo, height: 1.3);
    final claro = apoio.copyWith(color: Tokens.texto);
    Widget linha(String t, TextStyle e, {Key? chave}) =>
        Text(t, key: chave, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: e);
    // RichText (não Text): o nome já se lê na linha do canal; aqui é só o destaque dele
    Widget nome(TextStyle e) => Builder(
        builder: (context) => RichText(
            key: const Key('detalhe-nome'),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(text: c.nome, style: DefaultTextStyle.of(context).style.merge(e))));
    final estiloTitulo = TextStyle(
        fontFamily: Tokens.letraTitulos,
        fontSize: tv ? 31 : 27,
        height: 1.15,
        letterSpacing: -.5,
        fontWeight: FontWeight.w600,
        color: Tokens.texto);
    final forte = claro.copyWith(fontWeight: FontWeight.w600);
    final oCanal = tr('Canal {0}', [widget.numero]);
    final nota = g == null
        ? tr('Esta lista não tem programação.')
        : seguinte == null && (g.aPedir(c) || g.estado == EstadoGuia.aCarregar)
            ? tr('A carregar a programação…')
            : tr('Sem programação disponível.');
    final tamanhoLogo = tv ? 40.0 : 36.0;
    final f = MedidasDestaque.fator(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: MedidasDestaque.letraMaxima,
      child: Semantics(
        container: true,
        child: Flow(
          delegate: _Encolher(p: widget.p, medidas: widget.medidas, folga: (tv ? 7 : 6) * f, topo: (tv ? 12 : 10) * f),
          clipBehavior: Clip.none,
          children: [
            LogoCanal(c.logo, c.nome, tamanho: tamanhoLogo, chave: const Key('logo-detalhe')),
            Row(children: [
              if (widget.favorito) ...[
                Icon(Icons.star_rounded, size: corpo + 3, color: Tokens.aviso, semanticLabel: tr('Nos favoritos')),
                const SizedBox(width: Tokens.e4),
              ],
              Flexible(
                flex: 3,
                child: atual == null ? linha(oCanal, forte) : nome(forte),
              ),
              const SizedBox(width: 10),
              Flexible(flex: 2, child: linha(atual == null ? widget.grupo : '$oCanal · ${widget.grupo}', apoio)),
            ]),
            if (atual == null) nome(estiloTitulo) else linha(atual.titulo, estiloTitulo, chave: const Key('detalhe-agora')),
            if (atual == null)
              const SizedBox.shrink()
            else
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(horaCurta(atual.inicio), style: _numeros(apoio)),
                const SizedBox(width: 12),
                // numa janela estreita ou com a letra grande, encolhe a barra e nunca as horas
                Flexible(
                  child: SizedBox(
                    width: tv ? 180 : 160,
                    child: LinearProgressIndicator(
                      key: const Key('detalhe-progresso'),
                      value: atual.progresso(agora),
                      minHeight: 4,
                      color: Tokens.anelFoco,
                      backgroundColor: const Color(0x2EFFFFFF),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(horaCurta(atual.fim), style: _numeros(apoio)),
              ]),
            atual == null ? const SizedBox.shrink() : linha(faltaPara(atual, agora), apoio),
            if (atual == null)
              linha(nota, apoio, chave: Key(g == null ? 'sem-guia' : 'sem-programacao'))
            else
              linha(atual.descricao, apoio, chave: const Key('detalhe-descricao')),
            if (seguinte == null)
              const SizedBox.shrink()
            else
              Row(children: [
                Text(tr('Às {0}', [horaCurta(seguinte.inicio)]), style: _numeros(apoio)),
                const SizedBox(width: 12),
                Flexible(child: linha(seguinte.titulo, claro, chave: const Key('detalhe-seguinte'))),
              ]),
          ],
        ),
      ),
    );
  }

  static TextStyle _numeros(TextStyle e) => e.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// Põe as peças do [DestaqueLista] no sítio para cada `p`. Só se pinta: nada se mede de novo.
class _Encolher extends FlowDelegate {
  _Encolher({required this.p, required this.medidas, required this.folga, required this.topo}) : super(repaint: p);
  final ValueListenable<double> p;
  final MedidasDestaque medidas;

  /// O espaço entre as linhas e por cima da primeira.
  final double folga, topo;

  static const _logo = 0, _canal = 1, _titulo = 2, _tempo = 3, _falta = 4, _descricao = 5, _seguinte = 6;
  static const _aoLado = 14.0;

  /// O título em faixa, em relação ao tamanho inteiro.
  static const escala = .72;

  @override
  Size getSize(BoxConstraints constraints) => Size(constraints.maxWidth, medidas.inteiro);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    // o título em faixa começa ao lado do logótipo, mas encolhido: cabe sempre
    final w = i == _canal ? math.max(0.0, constraints.maxWidth - 60) : constraints.maxWidth;
    return BoxConstraints(maxWidth: w);
  }

  static double _entre(double a, double b, double t) => a + (b - a) * t;

  @override
  void paintChildren(FlowPaintingContext context) {
    // num ecrã baixo está sempre em faixa
    final t = medidas.curso <= 0 ? 1.0 : p.value;
    Size s(int i) => context.getChildSize(i)!;
    void pintar(int i, double x, double y, {double escala = 1, double opacidade = 1}) {
      if (opacidade <= 0 || s(i).isEmpty) return;
      context.paintChild(i,
          transform: Matrix4.translationValues(x, y, 0)..scaleByDouble(escala, escala, 1, 1), opacity: opacidade);
    }

    final logo = s(_logo), titulo = s(_titulo), tempo = s(_tempo);
    final comTempo = !tempo.isEmpty;
    // inteiro, de cima para baixo
    final yTitulo = topo + logo.height + folga;
    final yTempo = yTitulo + titulo.height + folga * .7;
    final yDescricao = comTempo ? yTempo + tempo.height + folga * .7 : yTempo;
    final yDepois = s(_descricao).isEmpty ? yDescricao : yDescricao + s(_descricao).height + folga * .7;
    // em faixa: o título e o tempo ao lado do logótipo, ao meio
    final alto = titulo.height * escala + (comTempo ? folga * .6 + tempo.height : 0);
    final cima = (medidas.faixa - alto) / 2;

    // o título chega-se primeiro para o lado e só depois sobe: não passa por cima do logótipo
    final lado = Curves.easeInOut.transform(math.min(1, t * 3.6)) * (logo.width + _aoLado);
    final sobe = math.max(0.0, (t - .14) / .86);
    final some = math.max(0.0, 1 - t * 3);

    pintar(_logo, 0, _entre(topo, (medidas.faixa - logo.height) / 2, t));
    pintar(_canal, logo.width + _aoLado, topo + (logo.height - s(_canal).height) / 2, opacidade: some);
    pintar(_titulo, lado, _entre(yTitulo, cima, sobe), escala: _entre(1, escala, t));
    if (comTempo) {
      final y = _entre(yTempo, cima + titulo.height * escala + folga * .6, sobe);
      pintar(_tempo, lado, y);
      pintar(_falta, lado + tempo.width + 14, y, opacidade: some);
    }
    pintar(_descricao, 0, yDescricao - 40 * t, opacidade: some);
    // com a letra grande, o que vem a seguir só aparece se couber
    if (yDepois + s(_seguinte).height <= medidas.inteiro + 1) pintar(_seguinte, 0, yDepois - 40 * t, opacidade: some);
  }

  @override
  bool shouldRepaint(_Encolher antigo) =>
      antigo.p != p || antigo.medidas.inteiro != medidas.inteiro || antigo.folga != folga;
  @override
  bool shouldRelayout(_Encolher antigo) => antigo.medidas.inteiro != medidas.inteiro;
}
