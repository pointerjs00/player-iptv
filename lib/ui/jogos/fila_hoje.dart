import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../desporto/modelo.dart';
import '../../desporto/nomes.dart';
import '../../desporto/onde_ver.dart';
import '../../desporto/preferencias_jogos.dart';
import '../../desporto/servico_jogos.dart';
import '../../idioma/idioma.dart';
import '../design/design.dart';
import '../design/mensagens.dart';
import '../player/abrir_canal.dart';
import 'linha_jogo.dart';
import 'tela_jogos.dart' show AbrirFontesJogo;

Future<void> _abrirNoPlayer(BuildContext context, List<FonteCanal> fontes, {ValueChanged<FonteCanal>? aoFuncionar}) =>
    abrirFontes(context, fontes, aoFuncionar: aoFuncionar);

/// «Hoje há jogo» no Início: os jogos de hoje das equipas favoritas que têm canal (das
/// competições seguidas: o serviço só tem essas). OK num cartão faz «▶ Ver» (todas as fontes do
/// jogo). Sem nenhum, a fila não aparece. Os dados são os do ecrã «Jogos» (que carrega o dia de
/// hoje ao abrir a app): a fila não pede nada.
class FilaHojeHaJogo extends StatefulWidget {
  const FilaHojeHaJogo({
    super.key,
    required this.servico,
    required this.fontes,
    required this.preferencias,
    this.abrir = _abrirNoPlayer,
    this.agora,
  });

  final ServicoJogos servico;
  final FontesDosCanais fontes;
  final PreferenciasJogos preferencias;
  final AbrirFontesJogo abrir;

  /// Só para os testes: o relógio (o dia de hoje).
  final DateTime Function()? agora;

  @override
  State<FilaHojeHaJogo> createState() => _FilaHojeHaJogoState();
}

class _FilaHojeHaJogoState extends State<FilaHojeHaJogo> {
  @override
  void initState() {
    super.initState();
    widget.servico.addListener(_mudou);
    widget.preferencias.addListener(_mudou);
  }

  @override
  void dispose() {
    widget.servico.removeListener(_mudou);
    widget.preferencias.removeListener(_mudou);
    super.dispose();
  }

  void _mudou() {
    if (mounted) setState(() {});
  }

  Future<void> _ver(JogoComCanais j) async {
    final fontes = fontesDoJogo(j, widget.fontes, widget.preferencias);
    if (fontes.isEmpty) {
      mostrarMensagem(context, tr('Nenhuma das tuas listas tem os canais deste jogo'));
      return;
    }
    await widget.abrir(context, fontes, aoFuncionar: (f) {
      final c = f.canalTv;
      if (c != null) widget.preferencias.registarFuncionou(c, f.lista.id, f.canal.id, DateTime.now().toUtc());
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = (widget.agora ?? DateTime.now)().toLocal();
    final favoritas = widget.preferencias.equipasFavoritas;
    final jogos = favoritas.isEmpty
        ? const <JogoComCanais>[]
        : [
            for (final j in widget.servico.jogos(FiltroJogos(DateTime(a.year, a.month, a.day))))
              if (j.jogo.estado != EstadoJogo.terminado &&
                  favoritas.any((e) => mesmaEquipa(e, j.jogo.casa) || mesmaEquipa(e, j.jogo.fora)))
                j,
          ];
    if (jogos.isEmpty) return const SizedBox.shrink();
    final tv = ecraTv(context);
    // numa só linha, para as listas ficarem perto: o título, e cada jogo com a hora (ou o minuto),
    // as equipas, o resultado e o canal
    return Padding(
      padding: const EdgeInsets.only(top: Tokens.e8),
      child: SizedBox(
        // com margem para o cartão focado crescer; cresce com a letra do sistema
        height: (tv ? 54 : 48) * fatorTexto(context) + 16,
        child: FilaEsbatida(child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: margemFila(context), vertical: Tokens.e8),
          itemCount: jogos.length + 1,
          separatorBuilder: (_, i) => SizedBox(width: i == 0 ? Tokens.e16 : Tokens.e12),
          itemBuilder: (_, i) => letraPresa(i == 0
              ? Center(
                  child: Text(tr('Hoje há jogo · {0}', [jogos.length]),
                      style: TextStyle(
                          fontFamily: Tokens.letraTitulos, color: Tokens.texto, fontSize: tv ? 20 : 17, fontWeight: FontWeight.w600)),
                )
              : _jogo(jogos[i - 1], tv)),
        )),
      ),
    );
  }

  Widget _jogo(JogoComCanais j, bool tv) {
    final (gc, gf) = widget.preferencias.esconderResultados ? (null, null) : golosDe(j.jogo);
    final letra = TextStyle(fontSize: tv ? 15.5 : 14, fontWeight: FontWeight.w500, color: Tokens.texto);
    Widget equipa(String nome) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tv ? 190 : 160),
          child: Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: letra),
        );
    return CartaoModerno(
      destaque: true,
      raio: Tokens.raioBotao,
      onTap: () => unawaited(_ver(j)),
      padding: EdgeInsets.symmetric(horizontal: tv ? 14 : Tokens.e12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        HoraJogo(j.jogo),
        const SizedBox(width: Tokens.e12),
        equipa(j.jogo.casa),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.e8),
          child: gc != null && gf != null
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  GolosJogo(gc, tamanho: tv ? 19 : 17),
                  Text(' – ', style: letra.copyWith(color: Tokens.texto2)),
                  GolosJogo(gf, tamanho: tv ? 19 : 17),
                ])
              : Text('–', style: letra.copyWith(color: Tokens.texto2)),
        ),
        equipa(j.jogo.fora),
        const SizedBox(width: Tokens.e12),
        Icon(Icons.play_arrow_rounded, size: tv ? 18 : 16, color: Tokens.anelFoco),
        const SizedBox(width: 2),
        Text(nomeCanalTv(j.canais.first.canal),
            maxLines: 1, style: TextStyle(color: Tokens.texto2, fontSize: tv ? 13.5 : 12.5)),
      ]),
    );
  }
}
