import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../idioma/idioma.dart';
import '../definicoes/linha_opcao.dart';
import '../definicoes/opcao.dart';
import '../definicoes/opcoes.dart';
import '../design/design.dart';
import 'tela_como_verifica.dart';

/// «Como verificar»: as opções da verificação sem sair do Gestor (as mesmas das Definições). Valem
/// logo, também a meio de uma verificação (para as listas que ainda não começaram).
Future<void> abrirComoVerificar(BuildContext context, Preferencias p, Biblioteca b) =>
    abrirJanela<void>(context, (_) => _ComoVerificar(p, b));

class _ComoVerificar extends StatelessWidget {
  const _ComoVerificar(this.preferencias, this.biblioteca);
  final Preferencias preferencias;
  final Biblioteca biblioteca;

  void _mudar(VoidCallback f) {
    f();
    preferencias.guardar().catchError((Object _) {}); // ficam por gravar e voltam a tentar-se
  }

  FonteOpcoes get _fonte => FonteOpcoes(
      Listenable.merge([preferencias, biblioteca]), (_) => opcoesVerificacao(preferencias, biblioteca, _mudar));

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Como verificar'),
        largura: 680,
        acoes: [
          TextButton(onPressed: () => abrirComoVerifica(context), child: Text(tr('O que é testado'))),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Feito'))),
        ],
        child: ListenableBuilder(
          listenable: _fonte.ouvir,
          builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: caixasDeOpcoes(context, _fonte, _fonte.ler(context))),
        ),
      );
}
