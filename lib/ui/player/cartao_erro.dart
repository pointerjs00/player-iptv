import 'package:material_ui/material_ui.dart';
import '../design/andar_suave.dart';
import '../../idioma/idioma.dart';

/// O cartão "o canal não abriu" por cima do vídeo, com as saídas: "Tentar de novo", "Abrir em
/// modo compatível", "Canal visto antes" (só se houver: [aoAnterior]) e "Voltar à lista".
///
/// Com o comando: ao aparecer, o foco vai para "Tentar de novo"; esquerda/direita andam entre os
/// botões e OK carrega no que tem o foco (o [ControlosPlayer] deixa passar estas teclas
/// enquanto o cartão está à vista). Ao sair, o foco volta ao player.
class CartaoErroCanal extends StatefulWidget {
  const CartaoErroCanal({super.key, required this.texto, required this.aoTentar, required this.aoCompativel,
      this.aoAnterior, required this.aoVoltar});

  final String texto;
  final VoidCallback aoTentar;

  /// Reabre o canal em modo compatível (só este canal, nesta sessão).
  final VoidCallback aoCompativel;

  /// Abre o canal visto antes; null = não há (o botão não aparece).
  final VoidCallback? aoAnterior;
  final VoidCallback aoVoltar;

  @override
  State<CartaoErroCanal> createState() => _CartaoErroCanalState();
}

class _CartaoErroCanalState extends State<CartaoErroCanal> {
  final _tentar = FocusNode(debugLabel: 'tentar de novo');

  @override
  void initState() {
    super.initState();
    // (o autofocus não serve: o player já tem o foco)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tentar.requestFocus();
    });
  }

  @override
  void dispose() {
    _tentar.dispose();
    super.dispose();
  }

  /// Num ecrã baixo (telemóvel deitado) a barra dos comandos chega ao meio: o cartão fica em cima,
  /// e mais baixo, para ela não tapar os botões dele.
  bool get _baixo => MediaQuery.sizeOf(context).height < 560;

  @override
  Widget build(BuildContext context) => Align(
        alignment: _baixo ? Alignment.topCenter : Alignment.center,
        child: Card(
          margin: _baixo ? const EdgeInsets.fromLTRB(80, 8, 80, 0) : null,
          child: Padding(
            padding: EdgeInsets.all(_baixo ? 12 : 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.error_outline, size: _baixo ? 28 : 40, color: Colors.redAccent),
              const SizedBox(height: 8),
              Text(widget.texto, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FocusTraversalGroup(
                policy: PoliticaSuave(),
                // (num ecrã estreito os botões passam à linha seguinte)
                child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                  FilledButton(focusNode: _tentar, onPressed: widget.aoTentar, child: Text(tr('Tentar de novo'))),
                  TextButton(onPressed: widget.aoCompativel, child: Text(tr('Abrir em modo compatível'))),
                  if (widget.aoAnterior != null)
                    TextButton(onPressed: widget.aoAnterior, child: Text(tr('Canal visto antes'))),
                  TextButton(onPressed: widget.aoVoltar, child: Text(tr('Voltar à lista'))),
                ]),
              ),
            ]),
          ),
        ),
      );
}
