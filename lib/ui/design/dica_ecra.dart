import 'package:material_ui/material_ui.dart';

import '../../dados/preferencias.dart';
import '../../idioma/idioma.dart';
import 'design.dart';

/// Uma dica que se vê uma vez, no ecrã de que fala; sai com «Percebi».
class DicaEcra extends StatelessWidget {
  const DicaEcra(this.dica,
      {super.key, required this.titulo, required this.texto, this.margem = EdgeInsets.zero, this.preferencias});

  final Dica dica;
  final String titulo, texto;
  final EdgeInsets margem;

  /// null: as da app.
  final Preferencias? preferencias;

  @override
  Widget build(BuildContext context) {
    final p = preferencias ?? Preferencias.atual;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final d = duracaoAnimada(context, const Duration(milliseconds: 360));
        return AnimatedSize(
          duration: d,
          curve: Tokens.curva,
          alignment: Alignment.topLeft,
          child: AnimatedSwitcher(
            duration: d,
            reverseDuration: d * .5,
            switchInCurve: Tokens.curva,
            child: p.faltaDica(dica)
                ? Padding(padding: margem, child: Align(alignment: Alignment.topLeft, child: _cartao(context, p)))
                : const SizedBox(width: double.infinity),
          ),
        );
      },
    );
  }

  Widget _cartao(BuildContext context, Preferencias p) {
    const tinta = Color(0xFF0A1430);
    final letra = ecraTv(context) ? 17.0 : 14.5;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: DecoratedBox(
        decoration: BoxDecoration(color: const Color(0xFFDCEBFF), borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
          child: Row(children: [
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$titulo ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: texto),
                ]),
                style: TextStyle(fontSize: letra, height: 1.35, color: tinta),
              ),
            ),
            const SizedBox(width: Tokens.e12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => darDicaComoVista(dica, p),
              child: Text(tr('Percebi')),
            ),
          ]),
        ),
      ),
    );
  }
}
