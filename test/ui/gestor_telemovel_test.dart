import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/gestor/rotina.dart';
import 'package:player_iptv/ui/design/barra_teclas.dart';
import 'package:player_iptv/ui/gestor/cartao_rotina.dart';
import 'package:player_iptv/ui/gestor/juntar.dart';
import 'package:player_iptv/ui/gestor/linha_gestor.dart';

import 'apoio_gestor.dart';
import 'apoio_telemovel.dart';

const _muitas = {
  'boa-servidor-com-um-nome-comprido': 'funciona',
  'inc1': 'inconclusivo',
  'ma1': 'nao_funciona',
  'nova1': '',
};

/// O Gestor ao toque (360 e 412 de largura, letra a 1 e a 1,3): nada transborda, tudo se alcança e os
/// alvos têm 48.
void main() {
  setUpAll(carregarRoboto);

  Future<ApoioGestor> abrir(WidgetTester t,
      {Map<String, String> gestor = _muitas, Map<String, List<String>?> fontes = const {siteA: [], siteB: []}}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final a = await ApoioGestor.criar(t, gestor: gestor, verTv: {'boa9': 'funciona'}, fontes: fontes);
    await t.pumpWidget(appTelemovel(a.casca()));
    await t.pump();
    return a;
  }

  /// O corpo, repondo no fim a plataforma (o Flutter confere antes dos tearDown).
  Future<void> Function(WidgetTester, Size) android(Future<void> Function(WidgetTester t, Size ecra) f) => (t, e) async {
        try {
          await f(t, e);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 20));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      };

  noTelemovel('o ecrã: «Atualizar tudo» sem deslizar, a barra presa em baixo e alvos de 48', android((t, ecra) async {
    await abrir(t);
    noEcra(t, find.byKey(const ValueKey(AcaoRotina.atualizar)), ecra);
    alvo48(t, find.byKey(const ValueKey(AcaoRotina.atualizar)));
    expect(find.byKey(const ValueKey('acao-verificar')), findsNothing, reason: 'sem marcadas, não ocupa espaço');
    await tocar(t, find.byKey(const Key('marcar-todas')));
    for (final a in ['verificar', 'enviar', 'guardar', 'remover']) {
      noEcra(t, find.byKey(ValueKey('acao-$a')), ecra, motivo: a);
      alvo48(t, find.byKey(ValueKey('acao-$a')), motivo: a);
    }
    for (final x in ['Verificar', 'Enviar', 'Guardar', 'Remover']) {
      semReticencias(t, find.descendant(of: find.byType(TextButton), matching: find.text(x)));
    }
    expect(find.byType(BarraTeclas), findsNothing);
    for (final o in OrigemJuntar.values) {
      await t.ensureVisible(find.byKey(ValueKey(o)));
      await t.pump();
      alvo48(t, find.byKey(ValueKey(o)), motivo: o.rotulo);
    }
    await t.scrollUntilVisible(find.textContaining('nova1.tv'), 200, scrollable: find.byType(Scrollable).first);
    expect(t.getSize(find.byType(LinhaGestor).last).height, greaterThanOrEqualTo(64));
  }));

  noTelemovel('o cartão em cada momento cabe', android((t, ecra) async {
    final a = await abrir(t, gestor: const {}, fontes: {siteA: ['boa1', 'ma1', 'presa1'], siteB: null});
    await tocar(t, find.byKey(const ValueKey(AcaoRotina.atualizar)));
    await esperar(t, () => a.rotina.boasEmVerTv == 1);
    a.servico.pausar();
    await assentar(t);
    a.servico.retomar();
    await assentar(t);
    await tocar(t, find.byKey(const ValueKey(AcaoRotina.detalhes)));
    await t.tap(find.byTooltip('Fechar'));
    await assentar(t);
    await tocar(t, find.byKey(const ValueKey(AcaoRotina.parar)));
    a.verificador.soltar();
    await tocar(t, find.byKey(const ValueKey(AcaoRotina.continuar)));
    await esperar(t, () => a.rotina.fase == FaseRotina.fim);
  }));

  noTelemovel('as janelas sobem de baixo e cabem', android((t, ecra) async {
    await abrir(t);
    Future<void> ver(Finder abre) async {
      await tocar(t, abre);
      final fechar = find.byTooltip('Fechar');
      noEcra(t, fechar, ecra);
      for (final b in find.byType(FilledButton).hitTestable().evaluate()) {
        expect((b.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48));
      }
      await t.tap(fechar);
      await assentar(t);
    }

    await ver(find.byKey(const ValueKey(AcaoRotina.fontes)));
    for (final o in OrigemJuntar.values) {
      await ver(find.byKey(ValueKey(o)));
    }
    await ver(find.byKey(const Key('como-verificar')));
    await tocar(t, find.byKey(const Key('marcar-todas')));
    for (final a in ['enviar', 'guardar', 'remover']) {
      await ver(find.byKey(ValueKey('acao-$a')));
    }
  }));

  noTelemovel('toque longo numa linha abre as ações dela; o toque marca-a', android((t, ecra) async {
    await abrir(t);
    final linha = find.ancestor(of: find.textContaining('inc1.tv'), matching: find.byType(LinhaGestor));
    await t.scrollUntilVisible(linha, 200, scrollable: find.byType(Scrollable).first);
    await tocar(t, linha);
    expect(find.text('1 lista marcada'), findsOneWidget);
    // (a barra das ações subiu por cima dela)
    await t.drag(find.byType(CustomScrollView), const Offset(0, -150));
    await assentar(t);
    await t.longPress(linha);
    await assentar(t);
    expect(find.text('Enviar para Ver TV'), findsOneWidget);
    expect(find.text('1 lista marcada'), findsOneWidget, reason: 'o toque longo não a desmarca');
  }), configs: const [(360, 800, 1.0)]);
}
