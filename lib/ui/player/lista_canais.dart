import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../guia/programa.dart';
import '../../idioma/idioma.dart';
import '../../modelo/canal.dart';
import '../conteudo/painel_canal.dart' show LogoCanal, intervaloPrograma;
import '../design/design.dart';

/// O programa a dar num canal, só do guia que já está na memória (null = não se sabe): a lista do
/// player nunca faz pedidos por cada linha que passa.
typedef ProgramaGuardado = Programa? Function(Canal canal);

/// Os canais que se podem ver sem sair do player: o que está a dar vem marcado e à vista. Só se
/// constroem as linhas que se veem (um grupo pode ter milhares).
class ListaCanais extends StatefulWidget {
  const ListaCanais({super.key, required this.canais, required this.atual, required this.aoEscolher,
      this.programa, this.detalhe, this.autofocus = false, this.padding = const EdgeInsets.all(Tokens.e8)});

  final List<Canal> canais;

  /// O índice do que está a dar.
  final int atual;
  final ValueChanged<int> aoEscolher;
  final ProgramaGuardado? programa;

  /// A segunda linha quando não há programa (no modo «Jogo», o nome da lista).
  final String Function(Canal canal)? detalhe;

  /// O foco começa no canal que está a dar (com o comando ou o teclado).
  final bool autofocus;
  final EdgeInsets padding;

  static double alturaLinha(BuildContext context) => (ecraTv(context) ? 68 : 60) * fatorTexto(context);

  @override
  State<ListaCanais> createState() => _ListaCanaisState();
}

class _ListaCanaisState extends State<ListaCanais> {
  ScrollController? _scroll;
  final _focoAtual = FocusNode(debugLabel: 'canal a dar');
  double _altura = 60;

  /// Com o canal `i` a um terço da altura da lista.
  double _ate(int i, double janela) => math.max(0, widget.padding.top + i * _altura - janela / 3);

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focoAtual.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(ListaCanais old) {
    super.didUpdateWidget(old);
    final s = _scroll;
    if (old.atual == widget.atual || s == null) return;
    // mudou-se de canal por fora da lista: o novo fica à vista
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !s.hasClients) return;
      final p = s.position;
      final topo = widget.padding.top + widget.atual * _altura;
      if (topo >= p.pixels && topo + _altura <= p.pixels + p.viewportDimension) return;
      final alvo = _ate(widget.atual, p.viewportDimension).clamp(0.0, p.maxScrollExtent);
      final d = duracaoAnimada(context);
      d == Duration.zero ? s.jumpTo(alvo) : s.animateTo(alvo, duration: d, curve: Tokens.curva);
    });
  }

  @override
  void dispose() {
    _scroll?.dispose();
    _focoAtual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _altura = ListaCanais.alturaLinha(context);
    return LayoutBuilder(builder: (context, c) {
      final maximo = math.max(0.0, widget.padding.vertical + widget.canais.length * _altura - c.maxHeight);
      final s = _scroll ??=
          ScrollController(initialScrollOffset: math.min(_ate(widget.atual, c.maxHeight), maximo));
      return Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          key: const Key('lista-canais'),
          controller: s,
          padding: widget.padding,
          itemExtent: _altura,
          itemCount: widget.canais.length,
          itemBuilder: (context, i) {
            final canal = widget.canais[i];
            if (canal.separador) return _Titulo(canal.nome);
            final p = widget.programa?.call(canal);
            return _Linha(
              key: ValueKey(i),
              canal: canal,
              numero: canal.numero,
              detalhe: p?.titulo ?? widget.detalhe?.call(canal) ?? '',
              progresso: p?.progresso(DateTime.now().millisecondsSinceEpoch ~/ 1000),
              aDar: i == widget.atual,
              foco: i == widget.atual ? _focoAtual : null,
              aoEscolher: () => widget.aoEscolher(i),
            );
          },
        ),
      );
    });
  }
}

/// «##### Portugal #####»: um título entre os canais (não se escolhe nem recebe o foco).
class _Titulo extends StatelessWidget {
  const _Titulo(this.nome);
  final String nome;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e12, 0, Tokens.e12, Tokens.e8),
          child: Text(nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Tokens.texto2, fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      );
}

class _Linha extends StatelessWidget {
  const _Linha({super.key, required this.canal, required this.numero, required this.detalhe, required this.progresso,
      required this.aDar, required this.foco, required this.aoEscolher});
  final Canal canal;
  final int? numero;
  final String detalhe;
  final double? progresso;
  final bool aDar;
  final FocusNode? foco;
  final VoidCallback aoEscolher;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    const raio = BorderRadius.all(Radius.circular(Tokens.raioBotao));
    return Semantics(
      selected: aDar,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: InkWell(
          focusNode: foco,
          borderRadius: raio,
          focusColor: Colors.transparent,
          onTap: aoEscolher,
          child: Builder(builder: (context) {
            final focado = Focus.of(context).hasPrimaryFocus &&
                FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
            return AnimatedContainer(
              duration: duracaoAnimada(context, Tokens.duracaoRapida),
              padding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
              decoration: BoxDecoration(
                color: aDar ? Tokens.filtroEscolhido : (focado ? Tokens.superficie3 : Colors.transparent),
                borderRadius: raio,
                border: Border.all(color: focado ? Tokens.anelFoco : Colors.transparent, width: 2),
              ),
              child: Row(children: [
                LogoCanal(canal.logo, canal.nome, tamanho: tv ? 44 : 38),
                const SizedBox(width: Tokens.e12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(canal.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Tokens.texto, fontSize: tv ? 17 : 15, fontWeight: FontWeight.w500)),
                      if (detalhe.isNotEmpty)
                        Text(detalhe,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: aDar ? Tokens.texto : Tokens.texto2, fontSize: tv ? 14.5 : 12.5)),
                      if (progresso != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Tokens.raioPilula),
                            child: LinearProgressIndicator(
                                value: progresso,
                                minHeight: 2.5,
                                color: Tokens.anelFoco,
                                backgroundColor: const Color(0x2EFFFFFF)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Tokens.e8),
                if (aDar)
                  Icon(Icons.equalizer_rounded, color: Tokens.texto, size: 22, semanticLabel: tr('A dar agora'))
                else if (numero != null)
                  Text('$numero',
                      style: TextStyle(
                          color: Tokens.texto2,
                          fontSize: tv ? 15 : 13,
                          fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
            );
          }),
        ),
      ),
    );
  }
}

/// A lista de canais por cima do vídeo, à esquerda: escolher muda de canal sem sair do player.
class PainelCanais extends StatelessWidget {
  const PainelCanais({super.key, required this.titulo, required this.lista});
  final String titulo;
  final ListaCanais lista;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.all(ecraTelemovel(context) ? Tokens.e16 : Tokens.e24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tv ? 480 : 400),
          child: SuperficieVidro(
            cor: const Color(0xEB0B0F17),
            elevacao: 3,
            padding: const EdgeInsets.only(top: Tokens.e16),
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              // os lados não levam a lado nenhum: o foco não sai da lista
              onKeyEvent: (_, e) => e is! KeyUpEvent &&
                      (e.logicalKey == LogicalKeyboardKey.arrowLeft || e.logicalKey == LogicalKeyboardKey.arrowRight)
                  ? KeyEventResult.handled
                  : KeyEventResult.ignored,
              child: FocusTraversalGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _Cabecalho(titulo: titulo, canais: lista.canais, tamanho: tv ? 22 : 18),
                  ),
                  const SizedBox(height: Tokens.e8),
                  Expanded(child: lista),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Desporto» e, por baixo, «42 canais».
class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.titulo, required this.canais, required this.tamanho});
  final String titulo;
  final List<Canal> canais;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final n = canais.where((c) => !c.separador).length;
    return Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
      Flexible(
        child: Text(titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: Tokens.letraTitulos,
                fontSize: tamanho,
                fontWeight: FontWeight.w600,
                color: Tokens.texto)),
      ),
      const SizedBox(width: Tokens.e8),
      Text(n == 1 ? tr('1 canal') : tr('{0} canais', [n]), style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
    ]);
  }
}

/// Com o telemóvel ao alto, o que fica por baixo do vídeo: o que está a dar e os outros canais.
class PorBaixoDoVideo extends StatelessWidget {
  const PorBaixoDoVideo({super.key, required this.canal, required this.subtitulo, required this.titulo,
      required this.lista, this.programa, this.seguinte});
  final String canal, subtitulo, titulo;
  final ListaCanais lista;
  final Programa? programa, seguinte;

  @override
  Widget build(BuildContext context) {
    final p = programa, s = seguinte;
    const apoio = TextStyle(color: Tokens.texto2, fontSize: 13.5);
    return Material(
      color: Tokens.fundo,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e16, Tokens.e16, Tokens.e12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p?.titulo ?? canal,
                key: const Key('player-titulo'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: Tokens.letraTitulos,
                    fontSize: 22,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: Tokens.texto)),
            const SizedBox(height: 4),
            Text(p == null ? subtitulo : '$canal · ${intervaloPrograma(p)}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: apoio),
            if (p != null) ...[
              const SizedBox(height: Tokens.e8),
              ClipRRect(
                borderRadius: BorderRadius.circular(Tokens.raioPilula),
                child: LinearProgressIndicator(
                    value: p.progresso(DateTime.now().millisecondsSinceEpoch ~/ 1000),
                    minHeight: 4,
                    color: Tokens.anelFoco,
                    backgroundColor: const Color(0x2EFFFFFF)),
              ),
            ],
            if (s != null) ...[
              const SizedBox(height: Tokens.e8),
              Text(tr('A seguir: {0}', [s.titulo]), maxLines: 1, overflow: TextOverflow.ellipsis, style: apoio),
            ],
          ]),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e12, Tokens.e16, 0),
          child: _Cabecalho(titulo: titulo, canais: lista.canais, tamanho: 17),
        ),
        Expanded(child: lista),
      ]),
    );
  }
}
