import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// O movimento de cada área que rola, enquanto dura.
final _aAndar = Expando<_Andar>('andar suave');

/// Para onde a área está a ir (parada, ou levada pelo dedo: onde está).
double destinoDe(ScrollPosition p) {
  final a = _aAndar[p];
  return a == null || a.acabou ? p.pixels : a.destino;
}

/// Leva `p` até `alvo` numa mola sem ressalto. A meio de outro movimento muda só o destino e
/// aproveita a velocidade que já leva: com uma tecla presa ou a roda a girar, a área nunca pára
/// para voltar a arrancar. Quanto mais longe o destino, mais rija a mola (até [rijezaMaxima]).
/// Com "reduzir movimento" chega logo.
void andarSuave(ScrollPosition p, double alvo, {double rijezaMaxima = 55}) {
  alvo = alvo.clamp(p.minScrollExtent, p.maxScrollExtent);
  final c = p.context.notificationContext;
  if (c == null || semAnimacoes(c)) {
    if (alvo != p.pixels) p.jumpTo(alvo);
    return;
  }
  var a = _aAndar[p];
  if (a == null || a.acabou) {
    if ((alvo - p.pixels).abs() < .5) return;
    a = _aAndar[p] = _Andar(p as ScrollActivityDelegate, p);
    a.irPara(alvo, rijezaMaxima);
    p.beginActivity(a);
  } else if (alvo != a.destino) {
    a.irPara(alvo, rijezaMaxima);
  }
}

class _Andar extends ScrollActivity {
  _Andar(super.delegate, this.posicao) {
    _relogio = posicao.context.vsync.createTicker(_passo)..start();
  }

  final ScrollPosition posicao;
  late final Ticker _relogio;
  late SpringSimulation _mola;
  late double destino;

  /// O instante da última imagem e aquele em que a mola atual começou (segundos).
  double _agora = 0, _desde = 0, _velocidade = 0;
  bool acabou = false;

  void irPara(double alvo, double rijezaMaxima) {
    destino = alvo;
    _desde = _agora;
    final w = math.max(22.0, math.min(rijezaMaxima, (alvo - posicao.pixels).abs() / 2.4));
    _mola = SpringSimulation(SpringDescription(mass: 1, stiffness: w * w, damping: 2 * w), posicao.pixels, alvo,
        _velocidade, tolerance: const Tolerance(distance: .3, velocity: 6));
  }

  void _passo(Duration d) {
    _agora = d.inMicroseconds / Duration.microsecondsPerSecond;
    final t = _agora - _desde;
    final fim = _mola.isDone(t);
    _velocidade = _mola.dx(t);
    final fora = delegate.setPixels(fim ? destino : _mola.x(t));
    // quem ouve a posição pode ter começado outro movimento
    if (acabou) return;
    if (fim || fora.abs() > precisionErrorTolerance) delegate.goBallistic(0);
  }

  /// A área mudou de tamanho a meio: o destino continua, dentro dos limites novos.
  @override
  void applyNewDimensions() {
    final d = destino.clamp(posicao.minScrollExtent, posicao.maxScrollExtent);
    if (d != destino) irPara(d, 55);
  }

  @override
  bool get shouldIgnorePointer => false;
  @override
  bool get isScrolling => true;
  @override
  double get velocity => _velocidade;

  @override
  void dispose() {
    acabou = true;
    _relogio.dispose();
    super.dispose();
  }
}

/// O `scrollBehavior` da app: a roda do rato desliza, em vez de saltar 100 px por entalhe. O
/// touchpad e o dedo ficam como o Flutter os trata.
class RolarSuave extends MaterialScrollBehavior {
  const RolarSuave();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => _Roda(
        area: context,
        child: super.buildOverscrollIndicator(context, child, details),
      );
}

class _Roda extends SingleChildRenderObjectWidget {
  const _Roda({required this.area, required super.child});
  final BuildContext area;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRoda(area);

  @override
  void updateRenderObject(BuildContext context, _RenderRoda renderObject) => renderObject.area = area;
}

class _RenderRoda extends RenderProxyBox {
  _RenderRoda(this.area);
  BuildContext area;

  /// As áreas por baixo do rato para a roda em curso, de fora para dentro.
  static final _candidatas = <_RenderRoda>[];
  static PointerScrollEvent? _evento;

  /// Entra antes dos filhos: a roda fica para o primeiro que a pedir, e pede-se antes da área do Flutter.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    result.add(_Entrada(this, position, result));
    return hitTestChildren(result, position: position);
  }

  @override
  void handleEvent(PointerEvent event, covariant _Entrada entry) {
    if (event is! PointerScrollEvent || event.kind == PointerDeviceKind.trackpad) return;
    final original = (event.original ?? event) as PointerScrollEvent;
    if (!identical(original, _evento)) {
      _evento = original;
      _candidatas.clear();
      // um campo com várias linhas rola sozinho, e à frente da página
      if (entry.tudo.path.any((e) => e.target is RenderEditable && (e.target as RenderEditable).maxLines != 1 &&
          (e.target as RenderEditable).maxScrollExtent > 0)) {
        return;
      }
      GestureBinding.instance.pointerSignalResolver.register(event, (e) => _rolar(e as PointerScrollEvent));
    }
    _candidatas.add(this);
  }

  /// A de dentro primeiro; se já não anda para esse lado, a que está à volta.
  static void _rolar(PointerScrollEvent e) {
    for (final r in _candidatas.reversed) {
      final s = r.area is StatefulElement && r.area.mounted ? (r.area as StatefulElement).state : null;
      if (s is! ScrollableState) continue;
      final p = s.position;
      if (!p.hasContentDimensions || !p.physics.shouldAcceptUserOffset(p)) continue;
      final troca = HardwareKeyboard.instance.logicalKeysPressed
          .any(ScrollConfiguration.of(r.area).pointerAxisModifiers.contains);
      final eixo = troca ? flipAxis(p.axis) : p.axis;
      var d = eixo == Axis.horizontal ? e.scrollDelta.dx : e.scrollDelta.dy;
      if (axisDirectionIsReversed(p.axisDirection)) d = -d;
      final de = destinoDe(p);
      final para = (de + d).clamp(p.minScrollExtent, p.maxScrollExtent);
      if (para == de) continue;
      andarSuave(p, para, rijezaMaxima: 30);
      break;
    }
    _candidatas.clear();
    _evento = null;
  }
}

class _Entrada extends BoxHitTestEntry {
  _Entrada(super.target, super.localPosition, this.tudo);
  final BoxHitTestResult tudo;
}

/// Dá o foco a `node` e desliza até o mostrar (o do Flutter salta). Para as chamadas diretas e para a
/// [PoliticaSuave].
void pedirFocoSuave(FocusNode node, {ScrollPositionAlignmentPolicy? alignmentPolicy, double? alignment,
    Duration? duration, Curve? curve}) {
  node.requestFocus();
  final c = node.context;
  if (c != null) mostrarSuave(c, alignmentPolicy: alignmentPolicy, alignment: alignment ?? 1);
}

/// O `Scrollable.ensureVisible` com [andarSuave]: em todas as áreas à volta de `c`.
void mostrarSuave(BuildContext c, {ScrollPositionAlignmentPolicy? alignmentPolicy, double alignment = 0}) {
  final alvo = c.findRenderObject();
  if (alvo == null || !alvo.attached) return;
  RenderObject objeto = alvo;
  var area = Scrollable.maybeOf(c);
  while (area != null) {
    final p = area.position;
    final v = RenderAbstractViewport.maybeOf(objeto);
    if (v != null && p.hasContentDimensions) {
      final r = identical(objeto, alvo)
          ? null
          : MatrixUtils.transformRect(alvo.getTransformTo(objeto), objeto.paintBounds.intersect(alvo.paintBounds));
      double em(double a) =>
          v.getOffsetToReveal(objeto, a, rect: r, axis: p.axis).offset.clamp(p.minScrollExtent, p.maxScrollExtent);
      final de = destinoDe(p);
      final invertida = axisDirectionIsReversed(p.axisDirection);
      // fica à vista também um pouco do que vem a seguir: com a tecla presa, o foco vai à frente do
      // movimento e não sai do ecrã
      final alto = p.axis == Axis.vertical ? alvo.paintBounds.height : alvo.paintBounds.width;
      final m = alto > p.viewportDimension / 3 ? 0.0 : math.min(alto, 72.0);
      double fim() => (em(1) + m).clamp(p.minScrollExtent, p.maxScrollExtent);
      double inicio() => (em(0) - m).clamp(p.minScrollExtent, p.maxScrollExtent);
      final para = switch (alignmentPolicy) {
        null || ScrollPositionAlignmentPolicy.explicit => em(alignment),
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd => invertida ? math.min(inicio(), de) : math.max(fim(), de),
        ScrollPositionAlignmentPolicy.keepVisibleAtStart => invertida ? math.max(fim(), de) : math.min(inicio(), de),
      };
      if (para != de) andarSuave(p, para);
    }
    objeto = area.context.findRenderObject()!;
    area = Scrollable.maybeOf(area.context);
  }
}

/// A ordem do foco do Flutter, a deslizar até ao que recebe o foco.
class PoliticaSuave extends ReadingOrderTraversalPolicy {
  PoliticaSuave() : super(requestFocusCallback: pedirFocoSuave);
}
