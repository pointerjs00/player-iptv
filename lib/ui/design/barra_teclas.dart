import 'package:material_ui/material_ui.dart';

import 'ecra.dart';
import 'tokens.dart';
import '../../idioma/idioma.dart';

/// A barra de dicas de teclas ("OK ver", "Menu opções"...) em baixo. Só aparece na TV e no
/// computador ([mostrarDicasComando]; no telemóvel e no tablet não há teclas).
///
/// Os itens dizem as teclas do comando; no computador passam às do teclado e do rato ([_noComputador]),
/// ou usam-se os de `computador`, quando lá há outras.
class BarraTeclas extends StatelessWidget {
  const BarraTeclas(this.itens, {super.key, this.computador});
  final List<(String tecla, String acao)> itens;
  final List<(String tecla, String acao)>? computador;

  static const _noComputador = {
    'OK': 'Enter',
    'OK mantido': 'Botão direito',
    'Menu': 'Botão direito',
    'Voltar': 'Esc',
  };

  @override
  Widget build(BuildContext context) {
    if (!mostrarDicasComando(context)) return const SizedBox.shrink();
    final itens = ecraTv(context)
        ? this.itens
        : computador ?? [for (final (t, a) in this.itens) (_noComputador[t] ?? t, a)];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e8),
      child: Wrap(spacing: Tokens.e16, runSpacing: Tokens.e4, children: [
        for (final (tecla, acao) in itens)
          Row(mainAxisSize: MainAxisSize.min, children: [
            TeclaDica(tr(tecla)),
            const SizedBox(width: Tokens.e8),
            Flexible(
              child: Text(tr(acao),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
            ),
          ]),
      ]),
    );
  }
}

/// O desenho de uma tecla ("Menu", "Enter"...) nas dicas.
class TeclaDica extends StatelessWidget {
  const TeclaDica(this.tecla, {super.key});
  final String tecla;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Tokens.e8, vertical: 2),
        decoration: BoxDecoration(
          color: Tokens.superficie3,
          borderRadius: BorderRadius.circular(Tokens.raioPequeno),
          border: Border.all(color: Tokens.bordaVidro),
        ),
        child: Text(tecla, style: const TextStyle(color: Tokens.texto, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}
