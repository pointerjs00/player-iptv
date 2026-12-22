import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'textos_gestor.dart';

/// Uma lista do Gestor: a caixa, «012 · servidor», de onde veio, o estado com o motivo e se já está em
/// Ver TV. A ser verificada mostra o passo e um botão para a cancelar (no comando está em Menu).
class LinhaGestor extends StatelessWidget {
  const LinhaGestor({super.key, required this.lista, required this.marcada, required this.emVerTv,
      required this.agora, required this.focusNode, required this.aoMarcar, required this.aoFocar,
      required this.aoMenu, required this.aoCancelar, this.passo});

  final Lista lista;
  final bool marcada, emVerTv;
  final DateTime agora;
  final FocusNode focusNode;
  final VoidCallback aoMarcar, aoMenu, aoCancelar;
  final ValueChanged<bool> aoFocar;

  /// O passo do serviço (null = não está a ser verificada).
  final String? passo;

  static const _pequeno = TextStyle(color: Tokens.texto2, fontSize: 13);

  Widget _estado({required bool telemovel}) {
    final p = passo;
    if (p == null) {
      return PilulaEstado(estadoDe(lista),
          discreta: true, detalhe: detalheEstado(lista, agora), linhasDetalhe: telemovel ? 2 : 1);
    }
    final espera = passoEmEspera(p);
    return Row(children: [
      SizedBox.square(
        dimension: 14,
        child: espera
            ? const Icon(Icons.schedule_rounded, size: 14, color: Tokens.texto2)
            : const CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: Tokens.e8),
      Expanded(
        child: Text(textoPasso(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: espera ? Tokens.texto2 : Tokens.anelFoco, fontSize: 13, fontWeight: FontWeight.w500)),
      ),
      ExcludeFocus(
        child: IconButton(
          key: ValueKey('cancelar-${lista.id}'),
          tooltip: tr('Cancelar esta verificação'),
          visualDensity: telemovel ? null : VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: telemovel ? null : const BoxConstraints.tightFor(width: 32, height: 32),
          iconSize: 18,
          color: Tokens.texto2,
          icon: const Icon(Icons.close_rounded),
          onPressed: aoCancelar,
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context);
    final origem = textoOrigem(lista.origem, agora);
    final nome = Text(nomeNoGestor(lista),
        maxLines: telemovel ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14.5));
    final aqui = emVerTv
        ? Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.live_tv_rounded, size: 14, color: Tokens.anelFoco),
            const SizedBox(width: Tokens.e4),
            Flexible(
              child: Text(tr('Em Ver TV'),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _pequeno.copyWith(color: Tokens.anelFoco)),
            ),
          ])
        : const SizedBox.shrink();
    final Widget corpo;
    if (telemovel) {
      corpo = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        nome,
        const SizedBox(height: 2),
        _estado(telemovel: true),
        if (origem.isNotEmpty || emVerTv)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(children: [
              if (origem.isNotEmpty)
                Flexible(child: Text(origem, maxLines: 1, overflow: TextOverflow.ellipsis, style: _pequeno)),
              if (origem.isNotEmpty && emVerTv) const SizedBox(width: Tokens.e12),
              Flexible(child: aqui),
            ]),
          ),
      ]);
    } else {
      corpo = LayoutBuilder(
        builder: (context, caixa) => Row(children: [
          Expanded(flex: 4, child: nome),
          const SizedBox(width: Tokens.e12),
          if (caixa.maxWidth >= 620) ...[
            Expanded(flex: 3, child: Text(origem, maxLines: 1, overflow: TextOverflow.ellipsis, style: _pequeno)),
            const SizedBox(width: Tokens.e12),
          ],
          Expanded(flex: 6, child: Align(alignment: Alignment.centerLeft, child: _estado(telemovel: false))),
          const SizedBox(width: Tokens.e12),
          SizedBox(width: 92, child: aqui),
          // com o comando, as mesmas ações estão na tecla Menu
          if (!ecraTv(context))
            ExcludeFocus(
              child: IconButton(
                tooltip: tr('Mais ações'),
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                color: Tokens.texto2,
                icon: const Icon(Icons.more_vert_rounded),
                onPressed: aoMenu,
              ),
            ),
        ]),
      );
    }
    return GestureDetector(
      onSecondaryTap: aoMenu,
      child: RealceFoco(
        raio: Tokens.raioCampo,
        construir: (context, aoMudarFoco) => Semantics(
          checked: marcada,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              focusNode: focusNode,
              borderRadius: BorderRadius.circular(Tokens.raioCampo),
              onFocusChange: (f) {
                aoMudarFoco(f);
                aoFocar(f);
              },
              onTap: aoMarcar,
              onLongPress: aoMenu,
              child: AnimatedContainer(
                duration: duracaoAnimada(context, Tokens.duracaoRapida),
                constraints: BoxConstraints(minHeight: telemovel ? 64 : 42),
                padding: EdgeInsets.symmetric(horizontal: Tokens.e4, vertical: telemovel ? Tokens.e8 : 0),
                decoration: BoxDecoration(
                  color: marcada ? Tokens.acento.withValues(alpha: .16) : null,
                  borderRadius: BorderRadius.circular(Tokens.raioCampo),
                ),
                child: Row(children: [
                  ExcludeSemantics(
                    child: ExcludeFocus(
                      child: IgnorePointer(
                        child: Checkbox(
                          value: marcada,
                          visualDensity: VisualDensity.compact,
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Tokens.e4),
                  Expanded(child: corpo),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
