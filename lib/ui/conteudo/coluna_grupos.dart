import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../../modelo/nomes_lista.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'linha_canal.dart' show PilulaGrupo;
import 'opcoes_conteudo.dart' show OkMantido;

/// Uma linha da coluna dos grupos. Têm todas a mesma altura (a lista é virtualizada).
sealed class LinhaGrupo {
  const LinhaGrupo();
}

/// «Todos os canais» ([grupo] null), Favoritos e Vistos há pouco.
class LinhaPropria extends LinhaGrupo {
  const LinhaPropria(this.grupo, this.nome, this.icone);
  final String? grupo;
  final String nome;
  final IconData icone;
}

/// «Fixados» e «Grupos da lista».
class LinhaTitulo extends LinhaGrupo {
  const LinhaTitulo(this.nome);
  final String nome;
}

/// Um grupo da lista.
class LinhaDaLista extends LinhaGrupo {
  const LinhaDaLista(this.grupo, this.nome, {this.fixado = false, this.dentro = false});
  final String grupo, nome;
  final bool fixado, dentro;
}

/// Um país com vários grupos.
class LinhaPais extends LinhaGrupo {
  const LinhaPais(this.pais, this.quantos, {required this.aberto});
  final String pais;
  final int quantos;
  final bool aberto;
}

/// O nome de um grupo sozinho, sem o país por cima: «Notícias, Estados Unidos».
String nomeComPais(NomeGrupo n) {
  final p = n.pais;
  if (p != null && n.nome == p) return tr(p);
  final nome = nomeSemGritar(letrasNormais(n.nome));
  return p == null ? nome : '$nome, ${tr(p)}';
}

/// As linhas da coluna: [proprias] em cima, os [fixados] que existem nos [grupos] e o resto deles, com
/// os do mesmo país juntos.
List<LinhaGrupo> linhasDosGrupos({
  required List<LinhaPropria> proprias,
  required List<String> grupos,
  required List<String> fixados,
  required Set<String> abertos,
  required Map<String, NomeGrupo> lidos,
}) {
  final ha = grupos.toSet();
  final presos = [for (final g in fixados) if (ha.contains(g)) g];
  final resto = presos.isEmpty ? grupos : [for (final g in grupos) if (!presos.contains(g)) g];
  return [
    ...proprias,
    if (presos.isNotEmpty) LinhaTitulo(tr('Fixados')),
    for (final g in presos) LinhaDaLista(g, nomeComPais(lidos[g] ?? (pais: null, nome: g)), fixado: true),
    if (resto.isNotEmpty) LinhaTitulo(tr('Grupos da lista')),
    for (final e in arrumarGrupos(resto, abertos: abertos, traduzir: tr, lidos: lidos))
      switch (e) {
        UmGrupo() => LinhaDaLista(e.grupo, e.nome, dentro: e.dentro),
        UmPais() => LinhaPais(e.pais, e.quantos, aberto: e.aberto),
      },
  ];
}

/// A coluna dos grupos (TV e computador). O fundo do escolhido é a [PilulaGrupo], que desliza.
class ColunaGrupos extends StatelessWidget {
  const ColunaGrupos({
    super.key,
    required this.linhas,
    required this.escolhido,
    required this.altura,
    required this.margem,
    required this.rolar,
    required this.contagem,
    required this.escondido,
    required this.foco,
    required this.focoPais,
    required this.aoEscolher,
    required this.aoAbrirPais,
    required this.aoFixar,
    required this.aoMenu,
  });

  final List<LinhaGrupo> linhas;

  /// A linha escolhida (−1 = nenhuma à vista).
  final int escolhido;
  final double altura, margem;
  final ScrollController rolar;

  /// Quantos canais tem um grupo (null = todos) e se está escondido.
  final int Function(String?) contagem;
  final bool Function(String) escondido;

  /// O foco de cada grupo (null = «Todos os canais») e de cada país.
  final FocusNode Function(String?) foco;
  final FocusNode Function(String) focoPais;

  final ValueChanged<String?> aoEscolher;
  final ValueChanged<String> aoAbrirPais, aoMenu;
  final void Function(String grupo, bool fixar) aoFixar;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    return PilulaGrupo(
      escolhido: escolhido,
      altura: altura,
      margem: margem,
      rolar: rolar,
      child: ListView.builder(
        key: const Key('lista-grupos'),
        controller: rolar,
        // margem para a borda de realce não ser cortada
        padding: EdgeInsets.fromLTRB(margem, margem, margem, Tokens.e24),
        itemExtent: altura,
        itemCount: linhas.length,
        itemBuilder: (_, i) => switch (linhas[i]) {
          final LinhaTitulo l => _titulo(l, tv),
          final LinhaPropria l => _grupo(l.grupo, l.nome, i == escolhido, tv, icone: l.icone),
          final LinhaPais l => _pais(context, l, tv),
          final LinhaDaLista l => _daLista(l, i == escolhido, tv),
        },
      ),
    );
  }

  Widget _titulo(LinhaTitulo l, bool tv) => Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e12, 0, Tokens.e12, 7),
          child: Semantics(
            header: true,
            child: Text(l.nome, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Tokens.anelFoco, fontSize: tv ? 16 : 13.5, fontWeight: FontWeight.w600, height: 1.1)),
          ),
        ),
      );

  TextStyle _letra(bool tv, {bool apagado = false}) =>
      TextStyle(fontSize: tv ? 17 : 14.5, fontWeight: FontWeight.w500, color: apagado ? Tokens.texto2 : null);

  Widget _numero(int n, bool claro, bool tv) => Text('$n',
      style: TextStyle(
          color: claro ? Colors.white : Tokens.texto2,
          fontSize: tv ? 15 : 13,
          fontFeatures: const [FontFeature.tabularFigures()]));

  Widget _grupo(String? g, String nome, bool sim, bool tv,
          {IconData? icone, bool dentro = false, bool escondido = false, VoidCallback? aoMenu, Widget? alfinete}) =>
      RealceFoco(
        construir: (_, aoMudarFoco) => ListTile(
          focusNode: foco(g),
          onFocusChange: aoMudarFoco,
          dense: true,
          minTileHeight: altura,
          minVerticalPadding: 0,
          contentPadding: EdgeInsets.only(left: dentro ? 41 : Tokens.e12, right: Tokens.e12),
          minLeadingWidth: 0,
          horizontalTitleGap: 11,
          selectedTileColor: Colors.transparent,
          // o foco começa no grupo escolhido
          autofocus: sim,
          selected: sim,
          leading: icone == null ? null : Icon(icone, size: tv ? 23 : 20, color: sim ? Colors.white : Tokens.anelFoco),
          title: Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: _letra(tv, apagado: escondido)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (escondido) ...[
              Icon(Icons.visibility_off_outlined,
                  key: const Key('grupo-escondido'), size: tv ? 18 : 16, color: Tokens.texto2, semanticLabel: tr('escondido')),
              const SizedBox(width: 6),
            ],
            ?alfinete,
            _numero(contagem(g), sim, tv),
          ]),
          onTap: () => aoEscolher(g),
          // o menu do grupo: toque longo (o OK mantido vem do OkMantido)
          onLongPress: aoMenu,
        ),
      );

  Widget _daLista(LinhaDaLista l, bool sim, bool tv) {
    void menu() => aoMenu(l.grupo);
    Widget tile([Widget? alfinete]) => _grupo(l.grupo, l.nome, sim, tv,
        dentro: l.dentro, escondido: escondido(l.grupo), aoMenu: menu, alfinete: alfinete);
    return OkMantido(
      aoCarregar: () => aoEscolher(l.grupo),
      aoManter: menu,
      child: tv
          ? tile()
          : _ComRato(
              aoBotaoDireito: menu,
              construir: (rato) => tile(rato
                  ? _Alfinete(fixado: l.fixado, aoCarregar: () => aoFixar(l.grupo, !l.fixado))
                  : null),
            ),
    );
  }

  Widget _pais(BuildContext context, LinhaPais l, bool tv) => RealceFoco(
        construir: (_, aoMudarFoco) => ListTile(
          key: Key('pais-${l.pais}'),
          focusNode: focoPais(l.pais),
          onFocusChange: aoMudarFoco,
          dense: true,
          minTileHeight: altura,
          minVerticalPadding: 0,
          contentPadding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
          minLeadingWidth: 0,
          horizontalTitleGap: 11,
          leading: AnimatedRotation(
            turns: l.aberto ? .25 : 0,
            duration: duracaoAnimada(context),
            curve: Tokens.curva,
            child: Icon(Icons.chevron_right_rounded, size: tv ? 23 : 20, color: Tokens.texto2),
          ),
          title: Semantics(
            expanded: l.aberto,
            child: Text(tr(l.pais), maxLines: 1, overflow: TextOverflow.ellipsis, style: _letra(tv)),
          ),
          trailing: Tooltip(message: tr('{0} grupos', [l.quantos]), child: _numero(l.quantos, false, tv)),
          onTap: () => aoAbrirPais(l.pais),
        ),
      );
}

class _Alfinete extends StatelessWidget {
  const _Alfinete({required this.fixado, required this.aoCarregar});
  final bool fixado;
  final VoidCallback aoCarregar;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
        child: IconButton(
          key: const Key('fixar-grupo'),
          tooltip: fixado ? tr('Tirar dos fixados') : tr('Fixar em cima'),
          onPressed: aoCarregar,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 30, height: 30),
          icon: Icon(fixado ? Icons.push_pin_rounded : Icons.push_pin_outlined, size: 17, color: Tokens.anelFoco),
        ),
      );
}

/// Diz se o rato está em cima, e ouve o botão direito.
class _ComRato extends StatefulWidget {
  const _ComRato({required this.construir, required this.aoBotaoDireito});
  final Widget Function(bool rato) construir;
  final VoidCallback aoBotaoDireito;

  @override
  State<_ComRato> createState() => _ComRatoState();
}

class _ComRatoState extends State<_ComRato> {
  bool _rato = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _rato = true),
        onExit: (_) => setState(() => _rato = false),
        child: GestureDetector(onSecondaryTap: widget.aoBotaoDireito, child: widget.construir(_rato)),
      );
}
