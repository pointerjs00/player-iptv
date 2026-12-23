import 'package:material_ui/material_ui.dart';

import '../../dados/estatisticas.dart';
import '../../idioma/idioma.dart';
import '../design/design.dart';

/// Os dias da semana abreviados (segunda primeiro), para os gráficos.
List<String> diasAbreviados() => [tr('Seg'), tr('Ter'), tr('Qua'), tr('Qui'), tr('Sex'), tr('Sáb'), tr('Dom')];

/// "+1 h 20 que na semana anterior", "−35 min…", "Igual à semana anterior" ou, sem semana
/// anterior, "Primeira semana com dados".
String comparacaoSemana(ResumoSemana s) {
  if (s.anterior == Duration.zero) return tr('Primeira semana com dados');
  final d = s.total - s.anterior;
  if (d.inMinutes.abs() < 1) return tr('Igual à semana anterior');
  return d.isNegative
      ? tr('{0} que na semana anterior', ['−${textoDuracao(-d)}'])
      : tr('{0} que na semana anterior', ['+${textoDuracao(d)}']);
}

/// «A tua semana» em Ver TV, ao lado do título das listas: as horas vistas nos últimos 7 dias.
/// OK (ou toque) abre as Estatísticas, com o resto.
class BotaoSemana extends StatelessWidget {
  const BotaoSemana({super.key, required this.resumo, required this.aoAbrir});

  final ResumoSemana resumo;
  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final tamanho = tv ? 15.0 : 13.5;
    return Semantics(
      button: true,
      label: tr('A tua semana: {0}. Abrir as estatísticas', [textoDuracao(resumo.total)]),
      onTap: aoAbrir,
      excludeSemantics: true,
      child: TextButton(
        key: const Key('cartao-semana'),
        onPressed: aoAbrir,
        style: TextButton.styleFrom(
            foregroundColor: Tokens.texto2, padding: const EdgeInsets.only(left: Tokens.e12, right: Tokens.e4)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.bar_chart_rounded, size: tamanho + 5, color: Tokens.anelFoco),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: textoDuracao(resumo.total),
                    style: const TextStyle(color: Tokens.texto, fontWeight: FontWeight.w600)),
                TextSpan(text: ' ${tr('esta semana')}'),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: tamanho, fontWeight: FontWeight.w400),
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: tamanho + 6),
        ]),
      ),
    );
  }
}
