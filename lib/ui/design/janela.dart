import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../campo_tv.dart' show focoAEscrever;
import '../navegacao_blocos.dart';
import '../realce_foco.dart';
import '../tema.dart' show botaoPerigo;
import 'ancora_menu.dart';
import 'andar_suave.dart';
import 'barra_teclas.dart';
import 'componentes.dart';
import 'ecra.dart';
import 'movimento.dart';
import 'tokens.dart';

/// Abre uma [Janela]: ao centro na TV e no computador; no telemóvel sobe de baixo. Fecha mais depressa
/// do que abre: quem fecha já quer estar no ecrã de trás. `fechaFora`: um toque fora fecha-a.
Future<T?> abrirJanela<T>(BuildContext context, WidgetBuilder janela, {bool fechaFora = true}) {
  final telemovel = ecraTelemovel(context);
  return Navigator.of(context, rootNavigator: true).push(_RotaJanela<T>(
    barrierDismissible: fechaFora,
    barrierLabel: tr('Fechar'),
    barrierColor: const Color(0xB305070C),
    transitionDuration: duracaoAnimada(context, telemovel ? Tokens.duracaoMedia : Tokens.duracaoRapida),
    saida: duracaoAnimada(context, telemovel ? Tokens.duracaoSaida : Tokens.duracaoSaidaRapida),
    pageBuilder: (c, _, _) => janela(c),
    transitionBuilder: (_, a, _, filho) {
      final e = CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped);
      return telemovel
          ? SlideTransition(position: e.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)), child: filho)
          : FadeTransition(
              opacity: e, child: ScaleTransition(scale: e.drive(Tween(begin: .96, end: 1.0)), child: filho));
    },
  ));
}

class _RotaJanela<T> extends RawDialogRoute<T> {
  _RotaJanela({required super.pageBuilder, required super.transitionBuilder, required super.transitionDuration,
      required this.saida, super.barrierDismissible, super.barrierLabel, super.barrierColor});
  final Duration saida;

  @override
  Duration get reverseTransitionDuration => saida;
}

/// A folha do telemóvel arrasta-se para baixo com o dedo: larga-se a mais de 40% da altura, ou com
/// velocidade, e fecha; senão volta ao sítio como uma mola. (Com o conteúdo a deslizar, arrasta-se
/// pelo cimo.)
class _FolhaArrastavel extends StatefulWidget {
  const _FolhaArrastavel({required this.child});
  final Widget child;

  @override
  State<_FolhaArrastavel> createState() => _FolhaArrastavelState();
}

class _FolhaArrastavelState extends State<_FolhaArrastavel> with SingleTickerProviderStateMixin {
  static final _mola = SpringDescription(mass: 1, stiffness: 320, damping: 26);
  static const _fecharAcimaDe = .4, _velocidade = 700.0;
  late final _desvio = AnimationController.unbounded(vsync: this, value: 0);

  @override
  void dispose() {
    _desvio.dispose();
    super.dispose();
  }

  Future<void> _largar(double velocidade) async {
    final altura = context.size?.height ?? 0;
    if (velocidade > _velocidade || (velocidade > -_velocidade && _desvio.value > altura * _fecharAcimaDe)) {
      final rota = ModalRoute.of(context);
      await Navigator.maybePop(context);
      // (há quem não deixe fechar: a folha volta ao sítio)
      if (!mounted || !(rota?.isCurrent ?? false)) return;
    }
    if (semAnimacoes(context)) {
      _desvio.value = 0;
    } else {
      await _desvio.animateWith(SpringSimulation(_mola, _desvio.value, 0, velocidade));
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragStart: (_) => _desvio.stop(),
        onVerticalDragUpdate: (d) => _desvio.value = math.max(0, _desvio.value + d.delta.dy),
        onVerticalDragEnd: (d) => unawaited(_largar(d.primaryVelocity ?? 0)),
        onVerticalDragCancel: () => unawaited(_largar(0)),
        child: AnimatedBuilder(
          animation: _desvio,
          // a mola passa um pouco do sítio: para cima via-se o fundo por baixo da folha
          builder: (_, f) => Transform.translate(offset: Offset(0, math.max(0, _desvio.value)), child: f),
          child: widget.child,
        ),
      );
}

/// Com o comando, DIREITA no fim de uma linha do conteúdo vai logo ao botão principal (sem percorrer
/// o que falta), e ESQUERDA no primeiro botão volta ao sítio de onde se veio.
class _AtalhoAcoes extends StatefulWidget {
  const _AtalhoAcoes({required this.conteudo, required this.acoes, required this.child});

  /// Os nós à volta do conteúdo e dos botões.
  final FocusNode conteudo, acoes;
  final Widget child;

  @override
  State<_AtalhoAcoes> createState() => _AtalhoAcoesState();
}

class _AtalhoAcoesState extends State<_AtalhoAcoes> {
  FocusNode? _antes;

  KeyEventResult _tecla(KeyEvent e) {
    final f = FocusManager.instance.primaryFocus;
    if (e is! KeyDownEvent || f == null || focoAEscrever()) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowRight && widget.conteudo.hasFocus) {
      final principal = controlosDe(widget.acoes).lastOrNull;
      if (principal == null || haAoLadoDe(f, controlosDe(widget.conteudo))) return KeyEventResult.ignored;
      _antes = f;
      principal.requestFocus();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft && widget.acoes.hasFocus) {
      final antes = _antes;
      if (antes?.context == null || haAoLadoDe(f, controlosDe(widget.acoes), direita: false)) {
        return KeyEventResult.ignored;
      }
      pedirFocoSuave(antes!, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: (_, e) => _tecla(e),
      child: widget.child);
}

/// Uma janela com o título em cima, o conteúdo a deslizar e os botões sempre à vista em baixo.
class Janela extends StatefulWidget {
  const Janela({super.key, required this.titulo, this.child, this.explicacao, this.acoes = const [],
      this.teclas = const [], this.largura = 560, this.icone, this.corIcone = Tokens.anelFoco, this.fechavel = true});

  final String titulo;
  final String? explicacao;
  final Widget? child;

  /// O principal é o último (no telemóvel fica em cima dos outros, à largura toda).
  final List<Widget> acoes;

  /// O que as teclas do comando fazem aqui (só na TV, por cima dos botões).
  final List<(String, String)> teclas;
  final double largura;

  /// À esquerda do título, num círculo da cor do que se pergunta (ver [abrirPergunta]).
  final IconData? icone;
  final Color corIcone;

  /// Tem o ✕ (uma espera que não se pode deixar a meio não tem).
  final bool fechavel;

  @override
  State<Janela> createState() => _JanelaState();
}

class _JanelaState extends State<Janela> {
  final _zConteudo = FocusNode(debugLabel: 'Conteúdo da janela', canRequestFocus: false, skipTraversal: true);
  final _zAcoes = FocusNode(debugLabel: 'Botões da janela', canRequestFocus: false, skipTraversal: true);

  @override
  void dispose() {
    _zConteudo.dispose();
    _zAcoes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Janela(:titulo, :explicacao, :child, :acoes, :teclas, :largura, :icone, :corIcone, :fechavel) = widget;
    final tv = ecraTv(context), telemovel = ecraTelemovel(context);
    final ecra = MediaQuery.sizeOf(context);
    final lado = telemovel ? Tokens.e16 : Tokens.e24;
    final corpo = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (telemovel)
        Center(
          child: Container(
            key: const Key('pega-folha'),
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: Tokens.e8),
            decoration: BoxDecoration(color: Tokens.superficie3, borderRadius: BorderRadius.circular(Tokens.raioPilula)),
          ),
        ),
      Padding(
        padding: EdgeInsets.fromLTRB(lado, tv ? Tokens.e24 : (telemovel ? Tokens.e4 : Tokens.e12) + (icone == null ? 0 : Tokens.e8), tv ? lado : Tokens.e8, Tokens.e4),
        child: Row(children: [
          if (icone != null) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: Color.alphaBlend(corIcone.withValues(alpha: .16), Tokens.superficie), shape: BoxShape.circle),
              child: Icon(icone, size: 22, color: corIcone),
            ),
            const SizedBox(width: Tokens.e12),
          ],
          Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontFamily: Tokens.letraTitulos, fontSize: 21, fontWeight: FontWeight.w600, color: Tokens.texto)),
          ),
          // na TV fecha-se com Voltar: um ✕ era mais uma paragem do comando
          if (!tv && fechavel)
            ExcludeFocus(
              child: IconButton(
                  tooltip: tr('Fechar'), icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ),
        ]),
      ),
      if (explicacao != null)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: lado),
          child: Padding(
            padding: EdgeInsets.only(top: icone == null ? 0 : Tokens.e8),
            child: Text(explicacao, style: const TextStyle(color: Tokens.texto2, fontSize: 15, height: 1.4)),
          ),
        ),
      if (child == null)
        const SizedBox(height: Tokens.e16)
      else
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(lado, Tokens.e16, lado, Tokens.e12),
            child: Focus(focusNode: _zConteudo, includeSemantics: false, child: child),
          ),
        ),
      if (tv && teclas.isNotEmpty) BarraTeclas(teclas),
      if (acoes.isNotEmpty)
        Container(
          padding: EdgeInsets.fromLTRB(lado, Tokens.e12, lado, lado),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Tokens.bordaVidro))),
          child: telemovel
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, a) in acoes.reversed.indexed) ...[
                    if (i > 0) const SizedBox(height: Tokens.e8),
                    ConstrainedBox(constraints: const BoxConstraints(minHeight: Tokens.alvoToque), child: a),
                  ],
                ])
              : Focus(
                  focusNode: _zAcoes,
                  includeSemantics: false,
                  child: Wrap(alignment: WrapAlignment.end, spacing: Tokens.e12, runSpacing: Tokens.e8, children: acoes),
                ),
        ),
    ]);
    final raio = Radius.circular(telemovel ? 28 : Tokens.raioCartao);
    Widget arrastar(Widget w) => telemovel ? _FolhaArrastavel(child: w) : w;
    return AnimatedPadding(
      // o teclado do telemóvel empurra a janela (os botões ficam à vista)
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      duration: duracaoAnimada(context, Tokens.duracaoRapida),
      child: SafeArea(
        bottom: !telemovel,
        child: Align(
          alignment: telemovel ? Alignment.bottomCenter : Alignment.center,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: telemovel ? double.infinity : largura,
                maxHeight: telemovel ? ecra.height * .92 : ecra.height - (ecra.height < 640 ? 24 : 80)),
            child: arrastar(Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: titulo,
              child: Material(
                color: Tokens.superficie,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      telemovel ? BorderRadius.vertical(top: raio) : BorderRadius.all(raio),
                  side: const BorderSide(color: Tokens.bordaVidro),
                ),
                child: SafeArea(
                  top: false,
                  bottom: telemovel,
                  child: tv ? _AtalhoAcoes(conteudo: _zConteudo, acoes: _zAcoes, child: corpo) : corpo,
                ),
              ),
            )),
          ),
        ),
      ),
    );
  }
}

/// Uma pergunta ou um aviso curto, com o texto e os botões que `acoes` der (o principal é o último).
Future<T?> abrirPergunta<T>(BuildContext context,
        {required IconData icone,
        required String titulo,
        required String texto,
        Color cor = Tokens.anelFoco,
        required List<Widget> Function(BuildContext) acoes}) =>
    abrirJanela<T>(context,
        (ctx) => Janela(titulo: titulo, icone: icone, corIcone: cor, explicacao: texto, largura: 460, acoes: acoes(ctx)));

/// Confirmar o que apaga ou tira: o botão diz o que faz, a vermelho, e o foco começa em «Cancelar».
Future<bool> confirmar(BuildContext context,
        {required IconData icone, required String titulo, required String texto, required String acao}) async =>
    await abrirPergunta<bool>(context, icone: icone, titulo: titulo, texto: texto, cor: Tokens.mau, acoes: (ctx) => [
          TextButton(autofocus: true, onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancelar'))),
          FilledButton(style: botaoPerigo, onPressed: () => Navigator.pop(ctx, true), child: Text(acao)),
        ]) ??
    false;

/// Uma ação de [escolherAcao].
class AcaoMenu<T> {
  const AcaoMenu(this.valor, this.icone, this.rotulo, {this.explicacao, this.perigo = false});
  final T valor;
  final IconData icone;
  final String rotulo;
  final String? explicacao;
  final bool perigo;
}

/// O menu das ações de uma linha (tecla Menu, OK mantido, toque longo ou clique direito): devolve a
/// escolhida, ou null com Voltar. No computador abre junto do rato (ou da linha com o foco, ver
/// [AncoraMenu]); no telemóvel sobe de baixo e na TV fica ao centro.
Future<T?> escolherAcao<T>(BuildContext context,
    {required String titulo, String? explicacao, required List<AcaoMenu<T>> acoes}) {
  final junto = ecraTv(context) || ecraTelemovel(context) ? null : AncoraMenu.atual;
  Widget opcoes(BuildContext ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, a) in acoes.indexed)
          RealceFoco(
            construir: (_, aoMudarFoco) => ListTile(
              autofocus: i == 0,
              onFocusChange: aoMudarFoco,
              dense: junto != null,
              leading: Icon(a.icone, size: junto == null ? null : 20, color: a.perigo ? Tokens.mau : Tokens.texto2),
              title: Text(a.rotulo,
                  style: TextStyle(
                      fontSize: junto == null ? null : 14.5,
                      fontWeight: FontWeight.w500,
                      color: a.perigo ? Tokens.mau : Tokens.texto)),
              subtitle: a.explicacao == null
                  ? null
                  : Text(a.explicacao!, style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
              onTap: () => Navigator.pop(ctx, a.valor),
            ),
          ),
      ]);
  // o OK mantido que abriu o menu não pode escolher logo a primeira ação
  Widget semOkMantido(Widget filho) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: (_, e) =>
            e is! KeyDownEvent && teclasOk.contains(e.logicalKey) ? KeyEventResult.handled : KeyEventResult.ignored,
        child: filho,
      );
  if (junto == null) {
    return abrirJanela<T>(
        context,
        (ctx) => semOkMantido(Janela(titulo: titulo, explicacao: explicacao, largura: 440, child: opcoes(ctx))));
  }
  final navegador = Navigator.of(context, rootNavigator: true);
  final ecra = navegador.context.findRenderObject()! as RenderBox;
  final p = ecra.globalToLocal(junto);
  final paraCima = p.dy > ecra.size.height * .6, paraEsquerda = p.dx + _larguraMenu + Tokens.e8 > ecra.size.width;
  return navegador.push(_RotaJanela<T>(
    barrierDismissible: true,
    barrierLabel: tr('Fechar'),
    barrierColor: Colors.transparent,
    transitionDuration: duracaoAnimada(context, Tokens.duracaoRapida),
    saida: duracaoAnimada(context, Tokens.duracaoSaidaRapida),
    pageBuilder: (ctx, _, _) => CustomSingleChildLayout(
      delegate: _LugarMenu(p, paraCima: paraCima, paraEsquerda: paraEsquerda),
      child: semOkMantido(_MenuJunto(titulo: titulo, explicacao: explicacao, child: opcoes(ctx))),
    ),
    transitionBuilder: (_, a, _, filho) {
      final e = CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped);
      final origem = Alignment(p.dx / ecra.size.width * 2 - 1, p.dy / ecra.size.height * 2 - 1);
      return FadeTransition(
        opacity: e,
        // cresce a partir do sítio onde se carregou
        child: ScaleTransition(alignment: origem, scale: e.drive(Tween(begin: .92, end: 1.0)), child: filho),
      );
    },
  ));
}

const _larguraMenu = 340.0;

/// O menu com um canto no ponto pedido, sempre inteiro dentro do ecrã.
class _LugarMenu extends SingleChildLayoutDelegate {
  const _LugarMenu(this.ponto, {required this.paraCima, required this.paraEsquerda});
  final Offset ponto;
  final bool paraCima, paraEsquerda;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) =>
      BoxConstraints.loose(Size(_larguraMenu, math.max(0, c.maxHeight - Tokens.e16)));

  @override
  Offset getPositionForChild(Size ecra, Size menu) {
    double dentro(double v, double maximo) => v.clamp(Tokens.e8, math.max(Tokens.e8, maximo - Tokens.e8));
    return Offset(
      dentro(paraEsquerda ? ponto.dx - menu.width : ponto.dx, ecra.width - menu.width),
      dentro(paraCima ? ponto.dy - menu.height : ponto.dy, ecra.height - menu.height),
    );
  }

  @override
  bool shouldRelayout(_LugarMenu a) => a.ponto != ponto || a.paraCima != paraCima || a.paraEsquerda != paraEsquerda;
}

class _MenuJunto extends StatelessWidget {
  const _MenuJunto({required this.titulo, required this.child, this.explicacao});
  final String titulo;
  final String? explicacao;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: titulo,
        child: Material(
          key: const Key('menu-junto'),
          color: Tokens.superficie2,
          elevation: 12,
          shadowColor: Colors.black,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(Tokens.raioBotao)),
            side: BorderSide(color: Tokens.bordaVidro),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e12, Tokens.e16, Tokens.e8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Tokens.texto)),
                if (explicacao != null && explicacao!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Tokens.e4),
                    child: Text(explicacao!, style: const TextStyle(color: Tokens.texto2, fontSize: 13, height: 1.35)),
                  ),
              ]),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(padding: const EdgeInsets.all(Tokens.e4), child: child),
            ),
          ]),
        ),
      );
}

/// Uma linha com caixa (ou interruptor) para as janelas: OK liga e desliga.
class OpcaoJanela extends StatelessWidget {
  const OpcaoJanela({super.key, required this.titulo, required this.valor, required this.aoMudar, this.explicacao,
      this.interruptor = false, this.autofocus = false, this.icone, this.fim, this.aoManter, this.focusNode});

  final String titulo;
  final String? explicacao;
  final bool valor;
  final ValueChanged<bool> aoMudar;
  final bool interruptor, autofocus;
  final Widget? icone;

  /// Os botões à direita: respondem ao toque e ao rato (o comando tem-nos em [aoManter]).
  final Widget? fim;

  /// Toque longo ou clique direito.
  final VoidCallback? aoManter;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: GestureDetector(
          onSecondaryTap: aoManter,
          child: RealceFoco(
            construir: (_, aoMudarFoco) => ListTile(
              autofocus: autofocus,
              focusNode: focusNode,
              onFocusChange: aoMudarFoco,
              contentPadding: const EdgeInsets.symmetric(horizontal: Tokens.e8),
              minLeadingWidth: 0,
              horizontalTitleGap: Tokens.e8,
              leading: interruptor
                  ? icone
                  : ExcludeFocus(
                      child: IgnorePointer(
                        // (o toque é da linha toda: a caixa não precisa do espaço dela à volta)
                        child: Checkbox(
                            value: valor, onChanged: (_) {}, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      ),
                    ),
              title: Row(children: [
                if (!interruptor && icone != null) ...[icone!, const SizedBox(width: Tokens.e8)],
                Flexible(child: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w500, letterSpacing: 0))),
              ]),
              subtitle:
                  explicacao == null ? null : Text(explicacao!, style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
              trailing: interruptor
                  ? ExcludeFocus(child: IgnorePointer(child: Switch(value: valor, onChanged: (_) {})))
                  : fim,
              onTap: () => aoMudar(!valor),
              onLongPress: aoManter,
            ),
          ),
        ),
      );
}
