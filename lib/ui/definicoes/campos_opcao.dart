import 'package:material_ui/material_ui.dart';

import '../../desporto/preferencias_jogos.dart';
import '../../idioma/idioma.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../realce_foco.dart';

/// O user-agent: escreve-se e guarda-se, ou volta-se ao do VLC.
class CampoUserAgent extends StatefulWidget {
  const CampoUserAgent({super.key, required this.valor, required this.guardar});
  final String valor;
  final ValueChanged<String> guardar;

  @override
  State<CampoUserAgent> createState() => _CampoUserAgentState();
}

class _CampoUserAgentState extends State<CampoUserAgent> {
  late final _texto = TextEditingController(text: widget.valor);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _guardar(String v) {
    widget.guardar(v);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Tokens.e8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CampoTv(
            controller: _texto,
            autofocus: true,
            decoration: InputDecoration(labelText: tr('User-agent personalizado'), hintText: tr('Em branco: o do VLC')),
            onSubmitted: _guardar,
          ),
          const SizedBox(height: Tokens.e16),
          FilledButton(onPressed: () => _guardar(_texto.text), child: Text(tr('Guardar'))),
          const SizedBox(height: Tokens.e8),
          OutlinedButton(onPressed: () => _guardar(''), child: Text(tr('Usar o do VLC'))),
        ]),
      );
}

/// As equipas favoritas: junta-se pelo nome e tira-se com OK (ou um toque) em cima dela.
class CampoEquipas extends StatefulWidget {
  const CampoEquipas(this.preferencias, {super.key});
  final PreferenciasJogos preferencias;

  @override
  State<CampoEquipas> createState() => _CampoEquipasState();
}

class _CampoEquipasState extends State<CampoEquipas> {
  final _equipa = TextEditingController();
  final _foco = FocusNode(debugLabel: 'Nome da equipa');
  PreferenciasJogos get _p => widget.preferencias;

  @override
  void dispose() {
    _equipa.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _adicionar() {
    final t = _equipa.text.trim();
    if (t.isEmpty) return;
    if (!_p.equipasFavoritas.contains(t)) _p.equipasFavoritas = [..._p.equipasFavoritas, t];
    _equipa.clear();
  }

  void _tirar(String e) {
    _p.equipasFavoritas = [..._p.equipasFavoritas]..remove(e);
    _foco.requestFocus(); // a linha com o foco saiu: o comando não o pode perder
  }

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    return Padding(
      padding: const EdgeInsets.all(Tokens.e8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // na TV, o foco não abre o teclado (só OK) e Voltar fecha-o sem tirar o foco do campo
        CampoTv(
          controller: _equipa,
          focusNode: _foco,
          autofocus: true,
          decoration:
              InputDecoration(labelText: tr('Nome da equipa'), floatingLabelBehavior: FloatingLabelBehavior.always),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _adicionar(),
        ),
        const SizedBox(height: Tokens.e12),
        FilledButton(onPressed: _adicionar, child: Text(tr('Adicionar'))),
        if (_p.equipasFavoritas.isNotEmpty) const SizedBox(height: Tokens.e12),
        for (final e in _p.equipasFavoritas)
          RealceFoco(
            key: ValueKey('equipa-$e'),
            raio: Tokens.raioBotao,
            construir: (context, aoMudarFoco) => Semantics(
              button: true,
              label: tr('Tirar {0}', [e]),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Tokens.raioBotao),
                  onFocusChange: aoMudarFoco,
                  onTap: () => _tirar(e),
                  child: ExcludeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 50),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: Tokens.e8),
                        child: Row(children: [
                          Expanded(
                              child: Text(e, style: TextStyle(fontSize: tv ? 18 : 15.5, fontWeight: FontWeight.w500))),
                          Text(tr('Tirar'), style: TextStyle(fontSize: tv ? 16 : 14, color: Tokens.texto2)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
