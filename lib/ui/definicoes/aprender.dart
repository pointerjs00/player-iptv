import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'linha_opcao.dart';

/// Com que se usa a app neste aparelho: os dedos, o teclado e o rato, ou o comando.
enum ModoUso {
  toque,
  teclado,
  comando;

  static ModoUso de(BuildContext context) => ecraTv(context)
      ? comando
      : switch (Theme.of(context).platform) {
          TargetPlatform.android || TargetPlatform.iOS => toque,
          _ => teclado,
        };

  String get frase => switch (this) {
        toque => tr('Com os gestos do telemóvel.'),
        teclado => tr('Com os atalhos do teclado e do rato.'),
        comando => tr('Com os botões do comando.'),
      };
}

/// Os temas de «Aprender a usar». Cada gesto e cada tecla é o que a app faz mesmo: ao mudar um
/// (`maquina_controlos.dart`, `controlos_player.dart`, `cartao_lista.dart`…), muda-se aqui.
enum TemaAprender {
  verTv,
  player,
  gestor,
  jogos,
  outro;

  String get titulo => switch (this) {
        verTv => tr('Ver TV'),
        player => tr('No player'),
        gestor => tr('Gestor'),
        jogos => tr('Jogos'),
        outro => tr('Outro aparelho'),
      };

  String get frase => switch (this) {
        verTv => tr('As tuas listas e os teus canais'),
        player => tr('Mudar de canal, volume e recuar'),
        gestor => tr('Encontrar listas que funcionam'),
        jogos => tr('Que canal dá cada jogo'),
        outro => tr('Levar as listas para a TV ou o telemóvel'),
      };

  IconData get icone => switch (this) {
        verTv => Icons.live_tv_rounded,
        player => Icons.play_arrow_rounded,
        gestor => Icons.inventory_2_outlined,
        jogos => Icons.sports_soccer_rounded,
        outro => Icons.swap_horiz_rounded,
      };

  /// O gesto, a tecla ou o botão, e o que faz.
  List<(String, String)> passos(ModoUso m) => switch ((this, m)) {
        (verTv, ModoUso.toque) => [
            (tr('Tocar'), tr('Abre a lista ou o canal.')),
            (tr('Manter o dedo na lista'), tr('Opções: favorita, editar, remover.')),
            (tr('Manter o dedo no canal'), tr('Mostra os detalhes e o que vai dar.')),
          ],
        (verTv, ModoUso.teclado) => [
            ('Enter', tr('Abre a lista ou o canal.')),
            (tr('Botão direito'), tr('Mostra as opções da lista ou do canal.')),
            ('Ctrl F', tr('Procura um canal.')),
            ('F2', tr('Edita a lista.')),
          ],
        (verTv, ModoUso.comando) => [
            ('OK', tr('Abre a lista ou o canal.')),
            (tr('OK mantido na lista'), tr('Opções: favorita, editar, remover.')),
            (tr('OK mantido no canal'), tr('Põe e tira dos favoritos.')),
            ('◀', tr('Vai aos grupos e ao menu.')),
          ],
        (player, ModoUso.toque) => [
            (tr('Tocar'), tr('Mostra e esconde os comandos.')),
            (tr('Deslizar no meio'), tr('Muda de canal.')),
            (tr('Deslizar à direita'), tr('Muda o volume.')),
            (tr('Deslizar à esquerda'), tr('Muda o brilho.')),
          ],
        (player, ModoUso.teclado) => [
            ('▲ ▼', tr('Mudam de canal.')),
            ('◀ ▶', tr('Recuam e avançam no direto.')),
            ('L', tr('Abre a lista de canais.')),
            ('F11', tr('Ecrã inteiro.')),
          ],
        (player, ModoUso.comando) => [
            ('OK', tr('Mostra os comandos.')),
            ('▲ ▼', tr('Mudam de canal.')),
            ('◀ ▶', tr('Recuam e avançam no direto.')),
            (tr('0 a 9'), tr('Vai ao canal com esse número.')),
          ],
        (gestor, _) => [
            (tr('Atualizar tudo'), tr('Procura listas novas e testa-as.')),
            (tr('Ver já'), tr('Abre uma lista enquanto o resto continua.')),
            if (m == ModoUso.comando)
              ('▶', tr('Vai às ações da lista onde estás.'))
            else
              (tr('Enviar para Ver TV'), tr('Põe lá as que marcaste.')),
          ],
        (jogos, _) => [
            (
              switch (m) {
                ModoUso.toque => tr('Tocar no jogo'),
                ModoUso.teclado => tr('Enter no jogo'),
                ModoUso.comando => tr('OK no jogo'),
              },
              tr('Mostra os canais que o dão.')
            ),
            (tr('Este não é o canal'), tr('Corrige o canal, e a app lembra-se.')),
          ],
        (outro, ModoUso.comando) => [
            (tr('Exportar cópia'), tr('No outro aparelho, em Definições, Dados guardados.')),
            (tr('Importar cópia'), tr('Aqui, no mesmo sítio.')),
          ],
        (outro, _) => [
            (tr('Exportar cópia'), tr('Aqui, em Definições, Dados guardados.')),
            (tr('Importar cópia'), tr('No outro aparelho, no mesmo sítio.')),
          ],
      };
}

/// Os temas em cartões: dois por linha ou, no telemóvel, um.
class GrelhaTemas extends StatelessWidget {
  const GrelhaTemas({super.key, required this.temas, required this.focos, required this.aoEscolher});
  final List<TemaAprender> temas;

  /// O foco de cada tema, por [TemaAprender.index].
  final List<FocusNode> focos;
  final ValueChanged<TemaAprender> aoEscolher;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final colunas = c.maxWidth >= 440 ? 2 : 1;
        Widget cartao(TemaAprender t) => CartaoAprender(
            key: ValueKey('tema-${t.name}'),
            icone: t.icone,
            titulo: t.titulo,
            texto: t.frase,
            focusNode: focos[t.index],
            aoCarregar: () => aoEscolher(t));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < temas.length; i += colunas)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : Tokens.e12),
              child: colunas == 1
                  ? cartao(temas[i])
                  : IntrinsicHeight(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Expanded(child: cartao(temas[i])),
                        const SizedBox(width: Tokens.e12),
                        Expanded(child: i + 1 < temas.length ? cartao(temas[i + 1]) : const SizedBox.shrink()),
                      ]),
                    ),
            ),
        ]);
      });
}

/// Um cartão que se carrega: o ícone, o título e uma frase.
class CartaoAprender extends StatelessWidget {
  const CartaoAprender(
      {super.key,
      required this.icone,
      required this.titulo,
      required this.texto,
      required this.aoCarregar,
      this.focusNode,
      this.autofocus = false,
      this.seta = false,
      this.cor = corCaixaDefinicoes});
  final IconData icone;
  final String titulo, texto;
  final VoidCallback aoCarregar;
  final FocusNode? focusNode;
  final bool autofocus, seta;
  final Color cor;

  @override
  Widget build(BuildContext context) => RealceFoco(
        raio: Tokens.raioCartao,
        construir: (context, aoMudarFoco) => Material(
          color: cor,
          borderRadius: BorderRadius.circular(Tokens.raioCartao),
          child: InkWell(
            focusNode: focusNode,
            autofocus: autofocus,
            borderRadius: BorderRadius.circular(Tokens.raioCartao),
            hoverColor: const Color(0x0DFFFFFF),
            onFocusChange: aoMudarFoco,
            onTap: aoCarregar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e12),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration:
                        BoxDecoration(color: const Color(0x1F8EC5FF), borderRadius: BorderRadius.circular(12)),
                    child: Icon(icone, size: 23, color: Tokens.anelFoco),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo,
                            style: TextStyle(
                                fontSize: letraOpcao(context), fontWeight: FontWeight.w600, color: Tokens.texto)),
                        const SizedBox(height: 2),
                        Text(texto,
                            style: TextStyle(fontSize: letraExplicacao(context), height: 1.35, color: Tokens.texto2)),
                      ],
                    ),
                  ),
                  if (seta) const Icon(Icons.chevron_right_rounded, color: Tokens.texto2),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// O que se faz num tema: a tecla (ou o gesto) à esquerda, o que dá à direita.
class PassosTema extends StatelessWidget {
  const PassosTema(this.tema, {super.key});
  final TemaAprender tema;

  @override
  Widget build(BuildContext context) => CaixaDefinicoes([
        for (final (tecla, efeito) in tema.passos(ModoUso.de(context)))
          MergeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: Tokens.e8),
                child: Row(children: [
                  Expanded(flex: 4, child: Align(alignment: Alignment.centerLeft, child: Tecla(tecla))),
                  const SizedBox(width: Tokens.e16),
                  Expanded(
                    flex: 6,
                    child: Text(efeito,
                        style: TextStyle(fontSize: letraOpcao(context) - .5, height: 1.35, color: Tokens.texto)),
                  ),
                ]),
              ),
            ),
          ),
      ]);
}

/// Uma tecla, um botão do comando ou um gesto, com o aspeto de uma tecla.
class Tecla extends StatelessWidget {
  const Tecla(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 38, minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2C5C),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0x338EC5FF)),
        ),
        child: Text(texto,
            textAlign: TextAlign.center,
            semanticsLabel: _dito[texto],
            style: TextStyle(
                fontSize: letraOpcao(context) - 1.5, fontWeight: FontWeight.w600, height: 1.3, color: Tokens.texto)),
      );

  /// O que o leitor de ecrã diz nas setas.
  static Map<String, String> get _dito => {
        '◀': tr('Seta para a esquerda'),
        '▶': tr('Seta para a direita'),
        '▲ ▼': tr('Setas para cima e para baixo'),
        '◀ ▶': tr('Setas para a esquerda e para a direita'),
      };
}
