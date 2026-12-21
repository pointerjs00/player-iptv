/// A árvore de acessibilidade tal como segue para o motor do Flutter.
///
/// No Windows, o motor (`accessibility_bridge.cc`) rejeita uma atualização com nós sem pai ou com
/// filhos por enviar e fica com a árvore a meio; a atualização seguinte lê um pai nulo e a app
/// fecha-se (11 fechos a 14/12/2026). [ArvoreAcessibilidade] recebe as mesmas atualizações e diz
/// o que o motor rejeitaria.
library;

import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

class ArvoreAcessibilidade {
  final filhos = <int, List<int>>{};
  final rotulos = <int, String>{};
  final erros = <String>[];
  int atualizacoes = 0;

  void aplicar(Map<int, ({List<int> filhos, String rotulo})> nos) {
    atualizacoes++;
    nos.forEach((id, n) {
      filhos[id] = n.filhos;
      rotulos[id] = n.rotulo;
    });
    final vistos = <int>{};
    void andar(int id, int? pai) {
      if (!vistos.add(id)) {
        erros.add('atualização $atualizacoes: o nó $id tem dois pais (${rotulos[id]})');
        return;
      }
      final f = filhos[id];
      if (f == null) {
        erros.add('atualização $atualizacoes: o nó $id, filho de $pai (${rotulos[pai]}), nunca foi enviado');
        return;
      }
      for (final x in f) {
        andar(x, id);
      }
    }

    andar(0, null);
    for (final id in nos.keys) {
      if (!vistos.contains(id)) erros.add('atualização $atualizacoes: o nó $id não tem pai («${rotulos[id]}»)');
    }
    // o motor apaga o que deixa de se alcançar
    filhos.removeWhere((id, _) => !vistos.contains(id));
  }
}

class _Construtor extends Fake implements ui.SemanticsUpdateBuilder {
  _Construtor(this.arvore);
  final ArvoreAcessibilidade arvore;
  final ui.SemanticsUpdateBuilder _real = ui.SemanticsUpdateBuilder();
  final _nos = <int, ({List<int> filhos, String rotulo})>{};

  @override
  void updateCustomAction({required int id, String? label, String? hint, int overrideId = -1}) {}

  @override
  ui.SemanticsUpdate build() {
    arvore.aplicar(_nos);
    return _real.build();
  }

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName != #updateNode) return super.noSuchMethod(i);
    final a = i.namedArguments;
    _nos[a[#id] as int] = (
      filhos: List<int>.of(a[#childrenInTraversalOrder] as List<int>),
      rotulo: '${a[#label]}|${a[#tooltip]}',
    );
  }
}

/// O binding dos testes que confirmam a árvore (pôr no início do `main`).
class BindingAcessibilidade extends AutomatedTestWidgetsFlutterBinding {
  static BindingAcessibilidade? _unico;
  static BindingAcessibilidade garantir() => _unico ??= BindingAcessibilidade();

  ArvoreAcessibilidade arvore = ArvoreAcessibilidade();

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _Construtor(arvore);
}
