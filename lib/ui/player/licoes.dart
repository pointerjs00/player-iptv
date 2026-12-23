/// As lições do player, na primeira vez: um gesto (ou uma tecla) de cada vez, por cima do vídeo.
/// Ao fazê-lo, «Isso mesmo» e passa-se à seguinte.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../definicoes/aprender.dart' show ModoUso, Tecla;
import '../design/design.dart';
import '../design/mensagens.dart';

/// O que cada lição ensina.
enum Licao {
  comandos,
  canal,
  volume,
  lista,
  sair;

  /// As lições deste aparelho. `varios`: há mais canais para onde mudar; `comLista`: a lista abre-se
  /// por cima do vídeo.
  static List<Licao> de(ModoUso m, {required bool varios, required bool comLista}) => [
        comandos,
        if (varios) canal,
        ...switch (m) {
          ModoUso.toque => const [volume],
          ModoUso.teclado => [if (comLista) lista],
          ModoUso.comando => const [sair],
        },
      ];

  (String, String) textos(ModoUso m) => switch (this) {
        comandos => (
            switch (m) {
              ModoUso.toque => tr('Toca no vídeo'),
              ModoUso.teclado => tr('Mexe o rato'),
              ModoUso.comando => tr('Carrega em OK'),
            },
            tr('Aparecem os comandos.')
          ),
        canal => (
            switch (m) {
              ModoUso.toque => tr('Desliza para cima no meio'),
              ModoUso.teclado => tr('Carrega na seta para cima'),
              ModoUso.comando => tr('Carrega para cima'),
            },
            tr('Muda para o canal seguinte.')
          ),
        volume => (tr('Desliza à direita'), tr('Muda o volume. À esquerda, o brilho.')),
        lista => (tr('Carrega em L'), tr('Abre a lista de canais sem sair daqui.')),
        sair => (tr('Carrega em Voltar'), tr('Sai do canal e mostra as tuas listas.')),
      };
}

class LicoesPlayer extends StatefulWidget {
  const LicoesPlayer({super.key, required this.licoes, required this.modo, required this.aoMostrar, required this.aVista});

  final List<Licao> licoes;
  final ModoUso modo;

  /// Uma lição vai aparecer: o player esconde a barra, para o gesto servir.
  final VoidCallback aoMostrar;

  /// false: o painel ou um erro ocupam o ecrã, e a lição espera.
  final bool aVista;

  @override
  State<LicoesPlayer> createState() => LicoesPlayerState();
}

class LicoesPlayerState extends State<LicoesPlayer> {
  /// Ao abrir a janela o rato já costuma estar a mexer: antes disto não conta.
  static const _aLer = Duration(milliseconds: 900);
  static const _issoMesmo = Duration(seconds: 1);

  /// Sem ninguém a responder, a lição sai do caminho.
  static const _desiste = Duration(seconds: 45);

  int _i = 0;
  bool _feita = false, _conta = false, _acabou = false;
  Timer? _tempo, _fim;

  /// A lição à vista (null = acabaram).
  Licao? get atual => _acabou ? null : widget.licoes.elementAtOrNull(_i);

  @override
  void initState() {
    super.initState();
    _comecar();
  }

  @override
  void dispose() {
    _tempo?.cancel();
    _fim?.cancel();
    super.dispose();
  }

  void _comecar() {
    _feita = _conta = false;
    if (atual == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.aoMostrar();
    });
    _tempo = Timer(_aLer, () => _conta = true);
    _fim?.cancel();
    _fim = Timer(_desiste, _largar);
  }

  void _largar() {
    _tempo?.cancel();
    _fim?.cancel();
    if (mounted) setState(() => _acabou = true);
  }

  /// Fez-se isto no player.
  void fez(Licao l) {
    if (_feita || !_conta || l != atual) return;
    _fim?.cancel();
    setState(() => _feita = true);
    _tempo = Timer(_issoMesmo, () {
      if (!mounted) return;
      setState(() {
        _i++;
        _comecar();
      });
      if (atual == null) mostrarMensagem(context, tr('O resto está em Definições, Ajuda e sobre.'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = atual;
    final d = duracaoAnimada(context, const Duration(milliseconds: 360));
    return AnimatedSwitcher(
      duration: d,
      reverseDuration: d * .5,
      switchInCurve: Tokens.curva,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (w, a) => FadeTransition(
          opacity: a,
          child: AnimatedBuilder(
              animation: a, builder: (_, w) => Transform.translate(offset: Offset(0, 26 * (1 - a.value)), child: w), child: w)),
      child: l == null || !widget.aVista
          ? const SizedBox.shrink()
          : _Cartao(
              key: ValueKey(l),
              licao: l,
              modo: widget.modo,
              feita: _feita,
              passo: _i,
              total: widget.licoes.length,
              aoSaltar: _largar),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao(
      {super.key,
      required this.licao,
      required this.modo,
      required this.feita,
      required this.passo,
      required this.total,
      required this.aoSaltar});
  final Licao licao;
  final ModoUso modo;
  final bool feita;
  final int passo, total;
  final VoidCallback aoSaltar;

  @override
  Widget build(BuildContext context) {
    final tv = modo == ModoUso.comando;
    final (titulo, texto) = licao.textos(modo);
    final lado = (tv ? 92.0 : 76.0);
    final d = duracaoAnimada(context, const Duration(milliseconds: 260));
    final conteudo = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IgnorePointer(
          child: ExcludeSemantics(
            child: AnimatedContainer(
              duration: d,
              width: lado,
              height: lado,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: feita ? Tokens.ok : const Color(0xFF071228), borderRadius: BorderRadius.circular(16)),
              child: AnimatedSwitcher(
                duration: d,
                transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                child: feita
                    ? const Icon(Icons.check_rounded, key: ValueKey('feita'), size: 44, color: Color(0xFF062417))
                    : _Gesto(licao: licao, modo: modo),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            IgnorePointer(
              child: Semantics(
                liveRegion: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(feita ? tr('Isso mesmo') : titulo,
                      style: TextStyle(
                          fontFamily: Tokens.letraTitulos,
                          fontSize: tv ? 24 : 19,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Tokens.texto)),
                  const SizedBox(height: 3),
                  Text(texto, style: TextStyle(fontSize: tv ? 18 : 14.5, height: 1.35, color: Tokens.texto2)),
                ]),
              ),
            ),
            const SizedBox(height: Tokens.e8),
            Row(children: [
              Expanded(
                child: Wrap(spacing: 6, children: [
                  for (var i = 0; i < total; i++)
                    Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: i == passo ? Tokens.anelFoco : const Color(0xFF45608F))),
                ]),
              ),
              // com o comando as setas são do vídeo: a lição sai sozinha
              if (!tv)
                ExcludeFocus(
                  child: TextButton(
                      key: const ValueKey('licao-saltar'), onPressed: aoSaltar, child: Text(tr('Saltar'))),
                ),
            ]),
          ]),
        ),
      ]),
    );
    // o que se faz por cima do cartão é para o vídeo; só «Saltar» apanha toques (o fundo à parte: apanhava-os)
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: tv ? 580 : 480),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: MediaQuery.sizeOf(context).height < 480 ? 1.5 : 2,
        child: Stack(children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF10204A),
                  borderRadius: BorderRadius.circular(Tokens.raioCartao),
                  border: Border.all(color: Tokens.bordaVidro),
                  boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 32, offset: Offset(0, 12))],
                ),
              ),
            ),
          ),
          conteudo,
        ]),
      ),
    );
  }
}

/// O gesto a repetir-se: um dedo que toca ou desliza, o rato, ou a tecla a ser carregada. Só transformações.
class _Gesto extends StatefulWidget {
  const _Gesto({required this.licao, required this.modo});
  final Licao licao;
  final ModoUso modo;

  @override
  State<_Gesto> createState() => _GestoState();
}

class _GestoState extends State<_Gesto> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (semAnimacoes(context)) {
      _c.stop();
      _c.value = .4;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _entre(double v, double a, double b) => ((v - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final tecla = switch ((widget.licao, widget.modo)) {
      (Licao.comandos, ModoUso.comando) => 'OK',
      (Licao.canal, ModoUso.comando || ModoUso.teclado) => '▲',
      (Licao.lista, _) => 'L',
      (Licao.sair, _) => tr('Voltar'),
      _ => null,
    };
    if (tecla != null) {
      return Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, w) {
            final p = _entre(_c.value, .5, .6) - _entre(_c.value, .72, .85);
            return Transform.translate(offset: Offset(0, 4 * p), child: w);
          },
          child: letraPresa(Tecla(tecla)),
        ),
      );
    }
    final rato = widget.modo == ModoUso.teclado;
    final desliza = widget.licao == Licao.canal || widget.licao == Licao.volume;
    final ponto = rato
        ? const Icon(Icons.near_me_rounded, size: 30, color: Colors.white)
        : Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x4D8EC5FF), spreadRadius: 7)]));
    return Align(
      alignment: Alignment(widget.licao == Licao.volume ? .75 : 0, 0),
      child: FadeTransition(
        opacity: rato
            ? const AlwaysStoppedAnimation(1)
            : _c.drive(TweenSequence([
                TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
                TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
                TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
              ])),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, w) {
            final v = _c.value;
            if (rato) {
              final p = Curves.easeInOut.transform(v < .5 ? v * 2 : 2 - v * 2);
              return Transform.translate(offset: Offset(-16 + 32 * p, 10 - 20 * p), child: w);
            }
            if (desliza) {
              return Transform.translate(
                  offset: Offset(0, 22 - 44 * Curves.easeOutCubic.transform(_entre(v, .15, .7))), child: w);
            }
            return Transform.scale(scale: 1.5 - .5 * Curves.easeOut.transform(_entre(v, 0, .3)), child: w);
          },
          child: ponto,
        ),
      ),
    );
  }
}
