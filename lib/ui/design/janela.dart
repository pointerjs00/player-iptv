import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../realce_foco.dart';
import 'componentes.dart';
import 'ecra.dart';
import 'movimento.dart';
import 'tokens.dart';

/// Abre uma [Janela]: ao centro na TV e no computador; no telemóvel sobe de baixo.
Future<T?> abrirJanela<T>(BuildContext context, WidgetBuilder janela) {
  final telemovel = ecraTelemovel(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar'),
    barrierColor: const Color(0xB305070C),
    transitionDuration: duracaoAnimada(context, telemovel ? Tokens.duracaoMedia : Tokens.duracaoRapida),
    pageBuilder: (c, _, _) => janela(c),
    transitionBuilder: (_, a, _, filho) {
      final e = CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped);
      return telemovel
          ? SlideTransition(position: e.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)), child: filho)
          : FadeTransition(
              opacity: e, child: ScaleTransition(scale: e.drive(Tween(begin: .96, end: 1.0)), child: filho));
    },
  );
}

/// Uma janela com o título em cima, o conteúdo a deslizar e os botões sempre à vista em baixo.
class Janela extends StatelessWidget {
  const Janela({super.key, required this.titulo, this.child, this.explicacao, this.acoes = const [],
      this.largura = 560});

  final String titulo;
  final String? explicacao;
  final Widget? child;

  /// O principal é o último (no telemóvel fica em cima dos outros, à largura toda).
  final List<Widget> acoes;
  final double largura;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context), telemovel = ecraTelemovel(context);
    final ecra = MediaQuery.sizeOf(context);
    final lado = telemovel ? Tokens.e16 : Tokens.e24;
    final corpo = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.fromLTRB(lado, tv ? Tokens.e24 : Tokens.e12, tv ? lado : Tokens.e8, Tokens.e4),
        child: Row(children: [
          Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontFamily: Tokens.letraTitulos, fontSize: 21, fontWeight: FontWeight.w600, color: Tokens.texto)),
          ),
          // na TV fecha-se com Voltar: um ✕ era mais uma paragem do comando
          if (!tv)
            ExcludeFocus(
              child: IconButton(
                  tooltip: tr('Fechar'), icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ),
        ]),
      ),
      if (explicacao != null)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: lado),
          child: Text(explicacao!, style: const TextStyle(color: Tokens.texto2, height: 1.35)),
        ),
      if (child == null)
        const SizedBox(height: Tokens.e16)
      else
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(lado, Tokens.e12, lado, Tokens.e12),
            child: child,
          ),
        ),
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
              : Wrap(alignment: WrapAlignment.end, spacing: Tokens.e12, runSpacing: Tokens.e8, children: acoes),
        ),
    ]);
    final raio = Radius.circular(telemovel ? 28 : Tokens.raioCartao);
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
            child: Semantics(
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
                child: SafeArea(top: false, bottom: telemovel, child: corpo),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
/// escolhida, ou null com Voltar.
Future<T?> escolherAcao<T>(BuildContext context,
        {required String titulo, String? explicacao, required List<AcaoMenu<T>> acoes}) =>
    abrirJanela<T>(
      context,
      (ctx) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        // o OK mantido que abriu o menu não pode escolher logo a primeira ação
        onKeyEvent: (_, e) => e is! KeyDownEvent && teclasOk.contains(e.logicalKey)
            ? KeyEventResult.handled
            : KeyEventResult.ignored,
        child: Janela(
          titulo: titulo,
          explicacao: explicacao,
          largura: 440,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, a) in acoes.indexed)
              RealceFoco(
                construir: (_, aoMudarFoco) => ListTile(
                  autofocus: i == 0,
                  onFocusChange: aoMudarFoco,
                  leading: Icon(a.icone, color: a.perigo ? Tokens.mau : Tokens.texto2),
                  title: Text(a.rotulo,
                      style: TextStyle(fontWeight: FontWeight.w500, color: a.perigo ? Tokens.mau : Tokens.texto)),
                  subtitle: a.explicacao == null
                      ? null
                      : Text(a.explicacao!, style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
                  onTap: () => Navigator.pop(ctx, a.valor),
                ),
              ),
          ]),
        ),
      ),
    );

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
