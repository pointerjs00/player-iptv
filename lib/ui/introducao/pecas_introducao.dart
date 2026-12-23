import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../design/design.dart';

/// Em que etapa está uma lista (0 = a ligar, 1 = a ler os canais, 2 = a ver se dá imagem), pelo passo
/// que a verificação diz (`ServicoVerificacao.passos`).
int etapaDoPasso(String passo) {
  if (passo.startsWith('canal ') || passo.contains('variante') || passo.contains('2.ª')) return 2;
  final aLigar = passo == 'na fila' ||
      passo == 'a resolver o DNS' ||
      passo == tr('a entrar na conta') ||
      passo.startsWith(tr('a ligar ao portal ({0})').split('(').first);
  return aLigar ? 0 : 1;
}

/// A partir desta largura a mira fica ao lado do texto; abaixo, por cima.
const larguraLadoIntroducao = 700.0;
bool _aoLado(BuildContext context) => MediaQuery.sizeOf(context).width >= larguraLadoIntroducao;

class TituloIntroducao extends StatelessWidget {
  const TituloIntroducao(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(texto,
            style: TextStyle(
                fontFamily: Tokens.letraTitulos,
                fontSize: !_aoLado(context)
                    ? 32
                    : ecraTv(context)
                        ? 52
                        : 44,
                height: 1.08,
                letterSpacing: -.8,
                fontWeight: FontWeight.w600,
                color: Tokens.texto)),
      );
}

class FraseIntroducao extends StatelessWidget {
  const FraseIntroducao(this.texto, {super.key, this.pequena = false});
  final String texto;
  final bool pequena;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    return Text(texto,
        style: TextStyle(
            fontSize: pequena
                ? (tv ? 17 : 14)
                : !_aoLado(context)
                    ? 15
                    : tv
                        ? 20
                        : 17,
            height: 1.4,
            color: Tokens.texto2));
  }
}

class AcoesIntroducao extends StatelessWidget {
  const AcoesIntroducao(this.botoes, {super.key});
  final List<Widget> botoes;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Tokens.e8),
        child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: botoes),
      );
}

/// Os três passos do teste, com o que já se sabe à direita.
class EtapasIntroducao extends StatelessWidget {
  const EtapasIntroducao(this.etapas, {super.key, required this.atual, required this.pronto});
  final List<(String, String)> etapas;
  final int atual;
  final bool pronto;

  Widget _sinal(int i) {
    if (i < atual || pronto) {
      return Container(
          key: const ValueKey('feito'),
          decoration: const BoxDecoration(color: Tokens.ok, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: const Icon(Icons.check_rounded, size: 17, color: Color(0xFF062417)));
    }
    if (i == atual) {
      return const Padding(
          key: ValueKey('agora'),
          padding: EdgeInsets.all(2),
          child: CircularProgressIndicator(
              strokeWidth: 2.5, color: Tokens.anelFoco, backgroundColor: Color(0x3345608F)));
    }
    return Container(
        key: const ValueKey('falta'),
        margin: const EdgeInsets.all(2),
        decoration:
            BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF45608F), width: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = ecraTv(context) ? 20.0 : 16.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, (texto, valor)) in etapas.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 6 : 14),
          // o leitor de ecrã diz cada etapa quando chega a vez dela
          child: Semantics(
            liveRegion: i == atual,
            child: Row(children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 26,
                  child: AnimatedSwitcher(
                    duration: duracaoAnimada(context, const Duration(milliseconds: 220)),
                    transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                    child: _sinal(i),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(texto,
                    style: TextStyle(fontSize: tamanho, color: i <= atual || pronto ? Tokens.texto : Tokens.texto2)),
              ),
              if (valor.isNotEmpty)
                Text(valor,
                    style: TextStyle(
                        fontSize: tamanho,
                        fontWeight: FontWeight.w600,
                        color: Tokens.texto,
                        fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
          ),
        ),
    ]);
  }
}

/// O fundo da introdução: a mira à direita (no telemóvel, em cima) a desvanecer-se para o texto.
class PalcoIntroducao extends StatelessWidget {
  const PalcoIntroducao({super.key, required this.mira, required this.conteudo, required this.passo});
  final Widget mira;
  final List<Widget> conteudo;

  /// O passo à vista: ao mudar, o texto entra outra vez.
  final Object passo;

  static const _fundo = Color(0xFF071228);

  static const _paraOLado =
      LinearGradient(colors: [_fundo, Color(0xBF071228), Color(0x00071228)], stops: [.4, .52, .78]);
  static const _paraBaixo = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xB8071228), Color(0x00071228), Color(0x00071228), _fundo],
      stops: [0, .22, .52, 1]);

  @override
  Widget build(BuildContext context) {
    final lado = _aoLado(context);
    final coluna = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, w) in conteudo.indexed) ...[
          if (i > 0) SizedBox(height: lado ? 16 : 12),
          _Entra(key: ValueKey((passo, i)), atraso: i.clamp(0, 3), child: w),
        ],
      ],
    );
    return Scaffold(
      backgroundColor: _fundo,
      body: LayoutBuilder(builder: (context, c) {
        if (lado) {
          return Stack(children: [
            Positioned(top: 0, right: 0, bottom: 0, width: c.maxWidth * .62, child: mira),
            const Positioned.fill(
                child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: _paraOLado)))),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: (c.maxWidth * .62).clamp(0, 700),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(c.maxWidth < 1000 ? 32 : 64, Tokens.e24, Tokens.e16, Tokens.e24),
                    child: coluna,
                  ),
                ),
              ),
            ),
          ]);
        }
        final alto = (c.maxHeight * .34).clamp(110.0, 290.0) + MediaQuery.paddingOf(context).top;
        return Stack(children: [
          Positioned(top: 0, left: 0, right: 0, height: alto, child: mira),
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: alto + 1,
              child: const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: _paraBaixo)))),
          Positioned.fill(
            top: alto - 16,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 26), child: coluna),
            ),
          ),
        ]);
      }),
    );
  }
}

/// Cada linha de um passo entra da direita, uma a seguir à outra. Só transformação e opacidade.
class _Entra extends StatefulWidget {
  const _Entra({super.key, required this.atraso, required this.child});
  final int atraso;
  final Widget child;

  @override
  State<_Entra> createState() => _EntraState();
}

class _EntraState extends State<_Entra> with SingleTickerProviderStateMixin {
  static const _uma = 380, _entre = 40;
  late final _total = _uma + _entre * widget.atraso;
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: _total));
  late final _a = CurvedAnimation(parent: _c, curve: Interval(1 - _uma / _total, 1, curve: Tokens.curva));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed) semAnimacoes(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, w) => Transform.translate(offset: Offset(22 * (1 - _a.value), 0), child: w),
          child: widget.child,
        ),
      );
}
