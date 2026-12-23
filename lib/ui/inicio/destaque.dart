import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../guia/programa.dart';
import '../../idioma/idioma.dart';
import '../conteudo/painel_canal.dart' show LogoCanal, intervaloPrograma;
import '../conteudo/linha_canal.dart' show NomeCanal;
import '../design/design.dart';
import 'favoritos_inicio.dart';

/// O canal em destaque no topo de Ver TV: o último visto ou, na TV, o favorito em foco.
class CanalDestaque {
  const CanalDestaque({required this.lista, required this.canal, required this.nome, this.grupo = '', this.logo = '',
      this.numero, this.ultimo = false});

  CanalDestaque.visto(UltimoVisto v, this.lista, {this.numero})
      : canal = v.canal, nome = v.nome, grupo = v.grupo, logo = v.logo, ultimo = true;

  CanalDestaque.favorito(FavoritoInicio f, {Lista? lista})
      : lista = lista ?? f.lista, canal = f.canal.id, nome = f.canal.nome, grupo = f.canal.grupo, logo = f.canal.logo,
        numero = f.canal.numero, ultimo = false;

  final Lista lista;

  /// O id do canal na lista.
  final String canal;
  final String nome, grupo, logo;
  final int? numero;

  /// É o último canal visto («Continuar a ver»).
  final bool ultimo;

  /// O mesmo canal da mesma lista?
  bool mesmo(CanalDestaque? o) => o != null && o.canal == canal && o.lista.id == lista.id;

  String get chave => '${lista.id}|$canal';
}

/// O destaque grande de Ver TV: a imagem do canal a toda a largura e, por cima dela, o que está a
/// dar, quanto falta, «Ver» e «Favorito». Cresce com a letra do sistema (a altura é um mínimo).
class Destaque extends StatelessWidget {
  const Destaque({super.key, required this.canal, required this.aoVer, required this.aoLista,
      required this.aoFavorito, this.favorito = false,
      this.programa, this.agora, this.imagem, this.autofocus = false, this.focoVer, this.chaveImagem});

  final CanalDestaque canal;
  /// `aoVer` abre o canal; `aoLista`, a lista dele, nesse canal.
  final VoidCallback aoVer, aoLista, aoFavorito;
  final bool favorito, autofocus;
  final FocusNode? focoVer;

  /// O programa a dar (do guia guardado).
  final Programa? programa;

  /// O instante para o progresso do programa (por omissão, agora).
  final DateTime? agora;

  /// O vídeo ou a última imagem do canal; sem ela, o logótipo em grande.
  final Widget? imagem;

  /// Onde está a imagem (o player cresce a partir daqui).
  final GlobalKey? chaveImagem;

  /// A altura mínima: menos de metade do ecrã na TV e no computador (as listas ficam à vista); no telemóvel, a imagem 16:9 e o texto.
  static double alturaMinima(BuildContext context) {
    final e = MediaQuery.sizeOf(context);
    if (ecraTelemovel(context)) return math.min(e.width * 9 / 16 + 170, 440);
    return (e.height * (ecraTv(context) ? .4 : .44)).clamp(230.0, 380.0);
  }

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final telemovel = ecraTelemovel(context);
    final minima = alturaMinima(context);
    final alturaImagem = telemovel ? MediaQuery.sizeOf(context).width * 9 / 16 : null;
    final figura = AnimatedSwitcher(
      duration: duracaoAnimada(context, Tokens.duracaoLenta),
      layoutBuilder: (atual, antes) => Stack(fit: StackFit.expand, children: [...antes, ?atual]),
      child: KeyedSubtree(key: ValueKey(canal.chave), child: imagem ?? SemImagemDestaque(canal)),
    );
    return letraPresa(Semantics(
      container: true,
      explicitChildNodes: true,
      child: Stack(key: const Key('continuar-a-ver'), children: [
        Positioned(
          left: telemovel ? 0 : MediaQuery.sizeOf(context).width * .18,
          right: 0,
          top: 0,
          bottom: telemovel ? null : 0,
          height: alturaImagem,
          // toda a imagem abre o canal (o comando usa o botão)
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: aoVer,
              // a imagem apaga-se para o fundo do ecrã por baixo do texto
              child: ClipRect(clipper: const _SemABorda(), child: _Esbater(
                inicio: Alignment.bottomCenter,
                fim: Alignment.topCenter,
                alfas: const [0, .38, 1],
                paragens: telemovel ? const [0, .22, .6] : const [.02, .3, .65],
                child: telemovel
                    ? RepaintBoundary(key: chaveImagem, child: figura)
                    : _Esbater(
                        inicio: Alignment.centerLeft,
                        fim: Alignment.centerRight,
                        alfas: const [0, .5, 1],
                        paragens: const [0, .28, .58],
                        child: RepaintBoundary(key: chaveImagem, child: figura),
                      ),
              )),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minima),
          child: Align(
            alignment: Alignment.bottomLeft,
            heightFactor: 1,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                telemovel ? Tokens.e16 : Tokens.e24,
                // por cima do texto fica sempre um bocado de imagem
                telemovel ? alturaImagem! * .72 : Tokens.e32,
                telemovel ? Tokens.e16 : Tokens.e24,
                Tokens.e8,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: tv ? 520 : 560),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AnimatedSwitcher(
                    duration: duracaoAnimada(context),
                    switchOutCurve: const Threshold(1),
                    transitionBuilder: (filho, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                          position: a.drive(CurveTween(curve: Tokens.curva)).drive(
                              Tween(begin: const Offset(0, .06), end: Offset.zero)),
                          child: filho),
                    ),
                    layoutBuilder: (atual, antes) => Stack(alignment: Alignment.bottomLeft, children: [?atual]),
                    child: KeyedSubtree(key: ValueKey(canal.chave), child: _textos(context, tv, telemovel)),
                  ),
                  const SizedBox(height: Tokens.e16),
                  _botoes(tv, telemovel),
                ]),
              ),
            ),
          ),
        ),
      ]),
    ));
  }

  Widget _textos(BuildContext context, bool tv, bool telemovel) {
    final p = programa;
    final titulo = TextStyle(
      fontFamily: Tokens.letraTitulos,
      fontSize: telemovel ? 28 : (tv ? 36 : 40),
      height: 1.08,
      letterSpacing: -.5,
      fontWeight: FontWeight.w700,
      color: Tokens.texto,
    );
    final apoio = TextStyle(color: Tokens.texto2, fontSize: tv ? 15 : 14, fontWeight: FontWeight.w400);
    final detalhe = [
      canal.lista.nomeVisto,
      if (canal.numero != null) tr('Canal {0}', [canal.numero]),
      if (canal.grupo.isNotEmpty) canal.grupo,
    ].join(' · ');
    final nome = NomeCanal(canal.nome,
        chave: const Key('continuar-canal'),
        linhas: 2,
        estilo: p == null ? titulo : TextStyle(color: Tokens.texto, fontSize: tv ? 17 : 15.5, fontWeight: FontWeight.w600));
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (p == null)
        Text(canal.ultimo ? tr('Continuar a ver') : tr('Nos favoritos'),
            style: apoio.copyWith(color: Tokens.anelFoco, fontWeight: FontWeight.w500))
      else
        Row(mainAxisSize: MainAxisSize.min, children: [
          SeloDireto(tr('Em direto')),
          const SizedBox(width: 10),
          Flexible(child: nome),
        ]),
      const SizedBox(height: Tokens.e8),
      if (p == null)
        nome
      else ...[
        Text(p.titulo, key: const Key('continuar-programa'), maxLines: 2, overflow: TextOverflow.ellipsis, style: titulo),
        const SizedBox(height: Tokens.e8),
        _tempo(p, apoio),
      ],
      const SizedBox(height: Tokens.e8),
      Text(detalhe,
          key: const Key('continuar-lista'), maxLines: 2, overflow: TextOverflow.ellipsis, style: apoio),
    ]);
  }

  /// «14:05–15:30 · faltam 25 min» e a barra do progresso.
  Widget _tempo(Programa p, TextStyle estilo) {
    final s = (agora ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    final faltam = ((p.fim - s) / 60).ceil();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text([intervaloPrograma(p), if (faltam > 0) tr('faltam {0} min', [faltam])].join(' · '),
          key: const Key('continuar-faltam'),
          style: estilo.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      const SizedBox(height: Tokens.e8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Tokens.raioPilula),
          child: LinearProgressIndicator(
            key: const Key('continuar-progresso'),
            value: p.progresso(s),
            minHeight: 4,
            color: Tokens.anelFoco,
            backgroundColor: const Color(0x2EFFFFFF),
          ),
        ),
      ),
    ]);
  }

  static const _altura = WidgetStatePropertyAll(Size(0, 50));
  static const _margem = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: Tokens.e8));

  Widget _botoes(bool tv, bool telemovel) {
    final ver = Semantics(
      label: canal.ultimo
          ? tr('Continuar a ver {0}, {1}', [canal.nome, canal.lista.nomeVisto])
          : tr('Ver {0}, {1}', [canal.nome, canal.lista.nomeVisto]),
      button: true,
      onTap: aoVer,
      excludeSemantics: true,
      child: FilledButton.icon(
        key: const Key('destaque-ver'),
        autofocus: autofocus,
        focusNode: focoVer,
        style: const ButtonStyle(minimumSize: _altura, padding: _margem),
        onPressed: aoVer,
        icon: const Icon(Icons.play_arrow_rounded, size: 26),
        label: Text(tr('Ver'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
    const vidro = ButtonStyle(
      minimumSize: _altura,
      padding: _margem,
      backgroundColor: WidgetStatePropertyAll(Color(0x1AFFFFFF)),
      foregroundColor: WidgetStatePropertyAll(Tokens.texto),
    );
    final lista = Semantics(
      label: tr('Abrir a lista {0} neste canal', [canal.lista.nomeVisto]),
      button: true,
      onTap: aoLista,
      excludeSemantics: true,
      child: OutlinedButton.icon(
        key: const Key('destaque-lista'),
        style: vidro,
        onPressed: aoLista,
        icon: const Icon(Icons.format_list_bulleted_rounded, size: 22),
        label: Text(tr('Abrir a lista')),
      ),
    );
    final oFavorito = favorito ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos');
    final icone = Estrela(marcada: favorito, de: canal.chave,
        tamanho: 22, apagada: Tokens.texto, rotulo: telemovel ? oFavorito : null);
    // no telemóvel só a estrela: os três cabem numa linha
    final estrela = telemovel
        ? OutlinedButton(
            key: const Key('destaque-favorito'),
            style: vidro.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(50, 50)),
                padding: const WidgetStatePropertyAll(EdgeInsets.zero)),
            onPressed: aoFavorito,
            child: icone,
          )
        : OutlinedButton.icon(
            key: const Key('destaque-favorito'),
            style: vidro,
            onPressed: aoFavorito,
            icon: icone,
            label: Text(tr('Favorito'), semanticsLabel: oFavorito),
          );
    // com a letra grande partem em duas linhas
    return Wrap(spacing: 10, runSpacing: Tokens.e8, children: [ver, lista, estrela]);
  }
}

/// Apaga [child] ao longo de um gradiente (0 = não se vê, 1 = inteiro).
/// Tira o último píxel de baixo: a máscara acaba num píxel inteiro e o vídeo podia passar uma fração
/// dela, o que se via como uma risca às cores.
class _SemABorda extends CustomClipper<Rect> {
  const _SemABorda();
  @override
  Rect getClip(Size s) => Rect.fromLTRB(0, 0, s.width, s.height - 1.5);
  @override
  bool shouldReclip(_SemABorda _) => false;
}

class _Esbater extends StatelessWidget {
  const _Esbater({required this.inicio, required this.fim, required this.alfas, required this.paragens,
      required this.child});
  final Alignment inicio, fim;
  final List<double> alfas, paragens;
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: inicio,
          end: fim,
          colors: [for (final a in alfas) Colors.black.withValues(alpha: a)],
          stops: paragens,
        ).createShader(r),
        child: child,
      );
}

/// Sem vídeo nem imagem guardada: o logótipo do canal em grande, sobre uma luz azul.
class SemImagemDestaque extends StatelessWidget {
  const SemImagemDestaque(this.canal, {super.key});
  final CanalDestaque canal;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.35, -.2),
            radius: .9,
            colors: [Color(0xFF1B3E86), Color(0xFF0B1A3C), Tokens.fundo],
            stops: [0, .55, 1],
          ),
        ),
        child: LayoutBuilder(
          builder: (_, c) => Align(
            alignment: Alignment(ecraTelemovel(context) ? 0 : .4, -.25),
            child: LogoCanal(canal.logo, canal.nome,
                tamanho: (c.maxHeight * .42).clamp(56.0, 170.0), chave: const Key('destaque-logo')),
          ),
        ),
      );
}
