import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// O que se sabe do ecrã para lá do MediaQuery.
abstract final class EcraTv {
  /// O Android disse que é uma TV (ou um aparelho sem ecrã tátil): ver `configurarRealceFoco`.
  static bool nativo = false;
}

/// É uma TV (vista de longe)? Então canais, logótipos e cartões ficam maiores.
/// Sim se o Android o disse (canal nativo), ou num ecrã de ≥ 1200 lógicos sem toque
/// (navegação direcional). Uma TV 1080p Android tem só 960 lógicos: aí vale o canal nativo.
bool ecraTv(BuildContext context) {
  if (EcraTv.nativo) return true;
  return MediaQuery.navigationModeOf(context) == NavigationMode.directional &&
      MediaQuery.sizeOf(context).width >= 1200;
}

/// Abaixo desta largura (em lógicos), um ecrã que não é TV é um telemóvel ao alto.
const larguraTelemovel = 600.0;

/// É um telemóvel (ao alto)? Não é TV e o ecrã tem menos de [larguraTelemovel] de largura. Aí
/// as filas únicas do D-pad passam a `Wrap`, os alvos de toque têm 48 e as dicas do comando
/// saem; a TV e o Windows (largos) ficam como estão.
bool ecraTelemovel(BuildContext context) =>
    !ecraTv(context) && MediaQuery.sizeOf(context).width < larguraTelemovel;

/// A margem dos lados das filas e dos títulos de Ver TV.
double margemFila(BuildContext context) => ecraTelemovel(context) ? 16 : 24;

/// O que o fundo do ecrã tem por cima do conteúdo (a barra das secções no telemóvel): o que rola
/// deixa esta margem no fim, para nada ficar tapado. Zero onde não há nada por cima.
double margemFundo(BuildContext context) => MediaQuery.paddingOf(context).bottom;

/// Mostra as dicas do comando («OK: abrir →», «OK marca/desmarca…»)? Só na TV e no computador
/// (Windows, Linux, macOS); no telemóvel e no tablet, que se usam ao toque, não.
bool mostrarDicasComando(BuildContext context) =>
    ecraTv(context) ||
    switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS => true,
      _ => false,
    };

/// A [margem] com os lados afastados da câmara (telemóvel deitado): o vídeo vai até à borda, os
/// botões por cima dele não.
EdgeInsets longeDaCamara(BuildContext context, EdgeInsets margem) {
  final f = MediaQuery.paddingOf(context);
  return margem.copyWith(
      left: margem.left < f.left ? f.left : margem.left, right: margem.right < f.right ? f.right : margem.right);
}

/// O maior fator da letra do sistema que as alturas fixas acompanham: acima dele, a letra
/// dessas peças fica presa ([letraPresa]).
const limiteEscalaTexto = 2.0;

/// O fator da letra do sistema (1 = normal), preso a [limiteEscalaTexto]. As peças de altura
/// fixa (os cartões do Início, por exemplo) multiplicam a altura por ele.
double fatorTexto(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: limiteEscalaTexto).scale(1);

/// [child] com a letra do sistema presa a [limiteEscalaTexto], para caber nas alturas que
/// crescem com [fatorTexto].
Widget letraPresa(Widget child) =>
    MediaQuery.withClampedTextScaling(maxScaleFactor: limiteEscalaTexto, child: child);
