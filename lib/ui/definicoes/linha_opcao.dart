import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import '../realce_foco.dart';

/// O espaço à volta do conteúdo de uma linha das Definições.
const paddingLinhaOpcao = EdgeInsets.symmetric(horizontal: Tokens.e8, vertical: Tokens.e8);

/// O título e a explicação de uma opção (a coluna da esquerda).
class TextoOpcao extends StatelessWidget {
  const TextoOpcao(this.titulo, this.explicacao, {super.key, this.nota});
  final String titulo;
  final String explicacao;

  /// Porque é que a opção está desativada (por exemplo, «só no motor mpv»); null: está ativa.
  final String? nota;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Tokens.texto)),
        const SizedBox(height: 2),
        Text(explicacao, style: const TextStyle(fontSize: 13.5, color: Tokens.texto2)),
        if (nota case final nota?) NotaOpcao(nota),
      ]);
}

/// A nota (em itálico) de uma opção desativada, por baixo da explicação.
class NotaOpcao extends StatelessWidget {
  const NotaOpcao(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(texto, style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Tokens.texto2)),
      );
}

/// Uma opção das Definições, em linha simples (sem caixa): título e explicação à esquerda e o
/// controlo à direita; por baixo do título quando `empilhar` ou quando a largura é curta. Sem
/// alturas fixas: cresce com a letra do sistema. Com `nota`, a nota aparece por baixo da explicação.
class LinhaOpcao extends StatelessWidget {
  const LinhaOpcao(
      {super.key, required this.titulo, required this.explicacao, this.controlo, this.empilhar = false, this.nota});

  final String titulo;
  final String explicacao;
  final Widget? controlo;
  final bool empilhar;
  final String? nota;

  /// Abaixo desta largura o controlo vai para baixo do título.
  static const larguraMinimaLado = 520.0;

  @override
  Widget build(BuildContext context) => Padding(
        padding: paddingLinhaOpcao,
        child: LayoutBuilder(builder: (context, c) {
          final texto = TextoOpcao(titulo, explicacao, nota: nota);
          final controlo = this.controlo;
          if (controlo == null) return SizedBox(width: double.infinity, child: texto);
          if (empilhar || c.maxWidth < larguraMinimaLado) {
            return SizedBox(
                width: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  texto,
                  const SizedBox(height: Tokens.e8),
                  controlo,
                ]));
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: texto),
            const SizedBox(width: Tokens.e16),
            // o controlo leva o que precisa (até 75 % da linha); o texto fica com o resto
            ConstrainedBox(constraints: BoxConstraints(maxWidth: c.maxWidth * .75), child: controlo),
          ]);
        }),
      );
}

/// O separador fino entre duas linhas.
class SeparadorOpcao extends StatelessWidget {
  const SeparadorOpcao({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1, thickness: 1, color: Tokens.bordaVidro);
}

/// Uma opção ligada/desligada: a linha toda é o interruptor. Com `nota` fica desativada (a nota diz
/// porquê), mas continua a receber o foco (no comando lê-se a nota).
class InterruptorOpcao extends StatelessWidget {
  const InterruptorOpcao({super.key, required this.titulo, required this.explicacao, required this.valor,
      required this.aoMudar, this.nota});

  final String titulo, explicacao;
  final bool valor;
  final ValueChanged<bool> aoMudar;
  final String? nota;

  @override
  Widget build(BuildContext context) => RealceFoco(
        raio: Tokens.raioBotao,
        construir: (context, aoMudarFoco) => Focus(
          // desativado, o SwitchListTile não recebe o foco: recebe-o a linha
          canRequestFocus: nota != null,
          skipTraversal: nota == null,
          onFocusChange: nota != null ? aoMudarFoco : null,
          child: SwitchListTile(
            contentPadding: paddingLinhaOpcao,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.raioBotao)),
            title: Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(explicacao, style: const TextStyle(fontSize: 13.5, color: Tokens.texto2)),
              if (nota case final n?) NotaOpcao(n),
            ]),
            value: valor,
            onFocusChange: aoMudarFoco,
            onChanged: nota != null ? null : aoMudar,
          ),
        ),
      );
}
