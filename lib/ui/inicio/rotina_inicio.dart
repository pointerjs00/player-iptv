import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../principal/tela_principal.dart';

/// O que o Gestor está a procurar ou a verificar, em Ver TV: «A verificar 24 de 46 · 10 funcionam». OK volta
/// ao Gestor. Parada, não aparece.
class PastilhaRotina extends StatelessWidget {
  const PastilhaRotina(this.rotina, {super.key});
  final Rotina rotina;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([rotina, rotina.servico]),
        builder: (context, _) {
          final corre = rotina.aCorrer;
          return AnimatedSize(
            duration: duracaoAnimada(context),
            curve: Tokens.curva,
            alignment: Alignment.topCenter,
            child: !corre ? const SizedBox(width: double.infinity) : _pastilha(context),
          );
        },
      );

  Widget _pastilha(BuildContext context) {
    final verifica = rotina.fase == FaseRotina.aVerificar;
    final pausa = verifica && rotina.servico.emPausa;
    final n = rotina.funcionam;
    final texto = [
      if (!verifica) tr('A procurar listas') else tr('A verificar {0} de {1}', [rotina.feitas, rotina.total]),
      if (verifica && n > 0) n == 1 ? tr('1 funciona') : tr('{0} funcionam', [n]),
      if (pausa) tr('em pausa'),
    ].join(' · ');
    final margem = ecraTelemovel(context) ? Tokens.e16 : Tokens.e24;
    return Padding(
      padding: EdgeInsets.fromLTRB(margem, Tokens.e12, margem, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: CartaoModerno(
          key: const Key('pastilha-rotina'),
          raio: Tokens.raioPilula,
          escalaFoco: 1.02,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e12),
          onTap: () => TelaPrincipal.irPara(context, Seccao.gestor),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 18,
              height: 18,
              child: pausa
                  ? const Icon(Icons.pause_rounded, size: 18, color: Tokens.aviso)
                  : CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Tokens.anelFoco,
                      backgroundColor: Tokens.vidroForte,
                      value: verifica && rotina.total > 0 ? rotina.feitas / rotina.total : null),
            ),
            const SizedBox(width: Tokens.e12),
            Flexible(
              child: Text(texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Tokens.texto, fontSize: 14.5, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: Tokens.e8),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Tokens.texto2),
          ]),
        ),
      ),
    );
  }
}

/// «Acabadas de verificar»: as listas de Ver TV que esta rotina viu funcionar, a mais recente
/// primeiro, até fechar a app. Com o foco na fila a ordem não muda (as novas entram no fim), para o
/// comando não saltar de lista.
class FilaAcabadas extends StatefulWidget {
  const FilaAcabadas({super.key, required this.rotina, required this.titulo, required this.aoAbrir});
  final Rotina rotina;
  final Widget Function(String texto) titulo;
  final ValueChanged<Lista> aoAbrir;

  /// As que se mostram: as outras estão na grelha, por baixo.
  static const maximo = 20;

  @override
  State<FilaAcabadas> createState() => _FilaAcabadasState();
}

class _FilaAcabadasState extends State<FilaAcabadas> {
  List<String> _ordem = const [];
  bool _comFoco = false;

  List<Lista> _listas() {
    final agora = widget.rotina.acabadas;
    if (!_comFoco) {
      _ordem = [for (final l in agora) l.id];
      return agora.take(FilaAcabadas.maximo).toList();
    }
    final porId = {for (final l in agora) l.id: l};
    _ordem = [
      for (final id in _ordem) if (porId.containsKey(id)) id,
      for (final l in agora) if (!_ordem.contains(l.id)) l.id,
    ];
    return [for (final id in _ordem.take(FilaAcabadas.maximo)) porId[id]!];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.rotina,
        builder: (context, _) {
          final total = widget.rotina.acabadas.length;
          if (total == 0) return const SizedBox.shrink();
          final listas = _listas();
          final tv = ecraTv(context);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            widget.titulo(tr('Acabadas de verificar · {0}', [total])),
            Focus(
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              onFocusChange: (f) {
                if (f == _comFoco) return;
                // ao sair da fila, a ordem volta a ser a das mais recentes
                setState(() => _comFoco = f);
              },
              child: SizedBox(
                height: (tv ? 76 : 68) * fatorTexto(context) + 16,
                child: FilaEsbatida(child: ListView.separated(
                  key: const Key('acabadas'),
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(
                      horizontal: ecraTelemovel(context) ? Tokens.e16 : Tokens.e24, vertical: Tokens.e8),
                  itemCount: listas.length,
                  separatorBuilder: (_, _) => const SizedBox(width: Tokens.e12),
                  itemBuilder: (_, i) => SizedBox(
                    key: ValueKey('acabada-${listas[i].id}'),
                    width: tv ? 280 : 240,
                    child: letraPresa(CartaoModerno(
                      onTap: () => widget.aoAbrir(listas[i]),
                      padding: const EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e8),
                      child: Row(children: [
                        Icon(Icons.play_circle_fill_rounded, size: tv ? 30 : 26, color: Tokens.ok),
                        const SizedBox(width: Tokens.e12),
                        Expanded(
                          child: Text(listas[i].nomeMostrado,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: tv ? 16 : 14.5, fontWeight: FontWeight.w600, height: 1.2)),
                        ),
                      ]),
                    )),
                  ),
                )),
              ),
            ),
          ]);
        },
      );
}
