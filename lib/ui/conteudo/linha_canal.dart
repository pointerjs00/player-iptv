import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../../modelo/canal.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'opcoes_conteudo.dart';
import 'painel_canal.dart';

/// Um canal na lista aberta: logótipo, nome com a qualidade, o programa a dar (com a hora a que acaba e
/// quanto já passou), a estrela e o número (no telemóvel, o número vem primeiro). É uma só paragem do
/// foco. Tem o seu próprio [FocusNode], que põe em [focos] pela posição: quem muda o foco vai buscá-lo aí, sem refazer a lista.
class LinhaCanal extends StatefulWidget {
  const LinhaCanal({
    super.key,
    required this.i,
    required this.canal,
    required this.numero,
    required this.larguraNumero,
    required this.altura,
    required this.favorito,
    required this.titulo,
    required this.focos,
    required this.aoFocar,
    required this.aoAbrir,
    required this.aoFavorito,
    required this.aoMenu,
    this.etiquetas = const [],
    this.semLogo = false,
    this.subtitulo,
    this.programa,
    this.aoRato,
    this.aoDetalhes,
    this.autofocus = false,
  });

  final int i;
  final Canal canal;
  final String numero;
  final double larguraNumero, altura;
  final bool favorito, autofocus;
  final Widget titulo;
  final Widget? subtitulo;

  /// A qualidade («HD», «4K»), em etiquetas a seguir ao nome.
  final List<String> etiquetas;

  /// O logótipo é igual em todos os canais do grupo: mostram-se as iniciais.
  final bool semLogo;

  /// Do programa a dar: quanto já passou (0 a 1) e a hora a que acaba.
  final (double, String)? programa;
  final Map<int, FocusNode> focos;
  final VoidCallback aoFocar, aoAbrir, aoFavorito;

  /// Clique direito, com o sítio.
  final ValueChanged<Offset> aoMenu;

  /// O rato entrou (true) ou saiu da linha.
  final ValueChanged<bool>? aoRato;

  /// Toque longo no telemóvel (sem isto, o toque longo põe e tira dos favoritos).
  final VoidCallback? aoDetalhes;

  static double tamanhoLogo(BuildContext context) => ecraTv(context) ? 48 : (ecraTelemovel(context) ? 40 : 42);

  @override
  State<LinhaCanal> createState() => _LinhaCanalState();
}

class _LinhaCanalState extends State<LinhaCanal> {
  late final _no = FocusNode(debugLabel: 'Canal ${widget.i}');
  bool _rato = false;

  @override
  void initState() {
    super.initState();
    widget.focos[widget.i] = _no;
  }

  @override
  void didUpdateWidget(LinhaCanal antes) {
    super.didUpdateWidget(antes);
    if (antes.i == widget.i) return;
    if (identical(widget.focos[antes.i], _no)) widget.focos.remove(antes.i);
    widget.focos[widget.i] = _no;
  }

  @override
  void dispose() {
    if (identical(widget.focos[widget.i], _no)) widget.focos.remove(widget.i);
    _no.dispose();
    super.dispose();
  }

  void _comRato(bool dentro) {
    setState(() => _rato = dentro);
    widget.aoRato?.call(dentro);
  }

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    final telemovel = ecraTelemovel(context);
    final w = widget;
    final logo = LinhaCanal.tamanhoLogo(context);
    // fora do telemóvel, a estrela por marcar só aparece com o rato na linha (no comando é o OK mantido)
    final estrela = ExcludeFocus(
      child: Opacity(
        opacity: w.favorito || telemovel || (_rato && !tv) ? 1 : 0,
        child: IconButton(
          tooltip: w.favorito ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'),
          icon: Estrela(marcada: w.favorito, de: w.canal.id, tamanho: tv ? 26 : 24),
          onPressed: w.aoFavorito,
          // no telemóvel, um alvo de 48 × 48 (também numa janela estreita do computador, onde o tema
          // não junta a margem de toque)
          constraints: telemovel
              ? const BoxConstraints(minWidth: Tokens.alvoToque, minHeight: Tokens.alvoToque)
              : const BoxConstraints.tightFor(width: 38, height: 40),
          padding: EdgeInsets.zero,
        ),
      ),
    );
    final p = telemovel ? null : w.programa;
    final Widget titulo = w.etiquetas.isEmpty
        ? w.titulo
        : Row(children: [
            Flexible(child: w.titulo),
            for (final e in w.etiquetas.take(2)) ...[const SizedBox(width: 7), EtiquetaQualidade(e)],
          ]);
    final subtitulo = p == null
        ? w.subtitulo
        : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: w.subtitulo ?? const SizedBox.shrink()),
              const SizedBox(width: Tokens.e8),
              Text(p.$2,
                  key: const Key('linha-fim'),
                  style: TextStyle(color: Tokens.texto2, fontSize: tv ? 15.5 : 13, height: 1.25,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
            const SizedBox(height: 5),
            LinearProgressIndicator(value: p.$1, minHeight: 2, borderRadius: BorderRadius.circular(1),
                color: Tokens.anelFoco, backgroundColor: const Color(0x21FFFFFF)),
          ]);
    final linha = Stack(children: [
      RealceFoco(
        construir: (_, aoMudarFoco) => ListTile(
          focusNode: _no,
          autofocus: w.autofocus,
          onFocusChange: (f) {
            aoMudarFoco(f);
            if (f) w.aoFocar();
          },
          contentPadding: telemovel
              ? EdgeInsets.only(left: Tokens.e8 + w.larguraNumero)
              : EdgeInsets.only(left: 9, right: Tokens.e12 + w.larguraNumero),
          leading: LogoCanal(w.semLogo ? '' : w.canal.logo, w.canal.nome, tamanho: logo),
          // o logótipo ao meio da linha, à altura do número (também com o nome em 2 linhas)
          titleAlignment: ListTileTitleAlignment.center,
          // a linha ocupa a altura toda: com ou sem programa, tudo fica ao meio
          minTileHeight: w.altura,
          minVerticalPadding: 0,
          minLeadingWidth: logo,
          horizontalTitleGap: telemovel ? 10 : 13,
          title: titulo,
          subtitle: subtitulo,
          trailing: estrela,
          onTap: w.aoAbrir,
          // no telemóvel o toque longo abre os detalhes (com os favoritos lá dentro)
          onLongPress: w.aoDetalhes ?? w.aoFavorito,
        ),
      ),
      // o número fica por cima da margem da linha (fora do ListTile: não faz parte do que
      // recebe o foco)
      Positioned(
        left: telemovel ? Tokens.e8 : null,
        right: telemovel ? null : Tokens.e12,
        top: 0,
        bottom: 0,
        width: w.larguraNumero - Tokens.e8,
        child: IgnorePointer(
          child: Align(
            alignment: telemovel ? Alignment.centerLeft : Alignment.centerRight,
            child: Text(w.numero, maxLines: 1, softWrap: false, overflow: TextOverflow.visible,
                style: TextStyle(color: Tokens.texto2, fontSize: tv ? 16 : 14,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
      ),
    ]);
    // no comando, OK mantido (ou toque longo, ou clique direito) põe e tira dos favoritos
    return OkMantido(
      aoCarregar: w.aoAbrir,
      aoManter: w.aoFavorito,
      child: MouseRegion(
        onEnter: telemovel ? null : (_) => _comRato(true),
        onExit: telemovel ? null : (_) => _comRato(false),
        child: GestureDetector(onSecondaryTapUp: (d) => w.aoMenu(d.globalPosition), child: linha),
      ),
    );
  }
}

/// O nome de um canal fora da lista dele: sem o país à frente, e com a qualidade em etiquetas.
class NomeCanal extends StatelessWidget {
  const NomeCanal(this.nome, {super.key, required this.estilo, this.linhas = 1, this.chave});
  final String nome;
  final TextStyle estilo;
  final int linhas;

  /// A chave do texto.
  final Key? chave;

  @override
  Widget build(BuildContext context) {
    final (limpo, qualidade) = LogoCanal.nomeEQualidade(nome);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: Text(limpo, key: chave, maxLines: linhas, overflow: TextOverflow.ellipsis, style: estilo)),
      for (final q in qualidade.take(2)) ...[const SizedBox(width: 7), EtiquetaQualidade(q)],
    ]);
  }
}

/// A qualidade do canal ao lado do nome: «HD», «4K».
class EtiquetaQualidade extends StatelessWidget {
  const EtiquetaQualidade(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
        decoration: BoxDecoration(color: Tokens.anelFoco.withValues(alpha: .14), borderRadius: BorderRadius.circular(5)),
        child: Text(texto, maxLines: 1,
            style: TextStyle(color: Tokens.anelFoco, fontSize: ecraTv(context) ? 13 : 10.5, fontWeight: FontWeight.w600,
                height: 1.1)),
      );
}

/// O fundo azul do grupo escolhido, a deslizar de um para outro por trás da lista deles. Pinta-se
/// conforme a posição da lista (só alguns grupos estão construídos).
class PilulaGrupo extends StatefulWidget {
  const PilulaGrupo({super.key, required this.escolhido, required this.altura, required this.margem,
      required this.rolar, required this.child});

  /// A posição do grupo escolhido na lista (−1 = não está à vista).
  final int escolhido;

  /// A altura de cada grupo e a margem à volta da lista.
  final double altura, margem;
  final ScrollController rolar;
  final Widget child;

  @override
  State<PilulaGrupo> createState() => _PilulaGrupoState();
}

class _PilulaGrupoState extends State<PilulaGrupo> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoMedia, value: 1);
  late double _de = widget.escolhido.toDouble();

  /// Onde está agora, em grupos.
  double get lugar => _de + (widget.escolhido - _de) * curvaDeslizar.transform(_c.value);

  @override
  void didUpdateWidget(PilulaGrupo antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.escolhido == widget.escolhido) return;
    final onde = _de + (antigo.escolhido - _de) * curvaDeslizar.transform(_c.value);
    _de = antigo.escolhido < 0 || widget.escolhido < 0 ? widget.escolhido.toDouble() : onde;
    semAnimacoes(context) ? _c.value = 1 : unawaited(_c.forward(from: 0));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ClipRect(child: CustomPaint(painter: _PintorPilula(this), child: widget.child));
}

class _PintorPilula extends CustomPainter {
  _PintorPilula(this.e)
      : escolhido = e.widget.escolhido, altura = e.widget.altura,
        super(repaint: Listenable.merge([e._c, e.widget.rolar]));
  final _PilulaGrupoState e;
  final int escolhido;
  final double altura;

  @override
  void paint(Canvas canvas, Size size) {
    if (escolhido < 0) return;
    final m = e.widget.margem;
    final r = e.widget.rolar;
    final y = m + e.lugar * altura - (r.hasClients ? r.offset : 0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(m, y, size.width - 2 * m, altura), const Radius.circular(12)),
      Paint()..color = Tokens.filtroEscolhido,
    );
  }

  @override
  bool shouldRepaint(_PintorPilula antigo) => antigo.escolhido != escolhido || antigo.altura != altura;
}

/// Os grupos numa fila que desliza para os lados (telemóvel); o escolhido fica sempre à vista.
class FilaGrupos extends StatefulWidget {
  const FilaGrupos({super.key, required this.nomes, required this.escolhido, required this.aoEscolher});
  final List<String> nomes;
  final int escolhido;
  final ValueChanged<int> aoEscolher;

  @override
  State<FilaGrupos> createState() => _FilaGruposState();
}

class _FilaGruposState extends State<FilaGrupos> {
  final _rolar = ScrollController();
  final _chaveEscolhido = GlobalKey();

  @override
  void initState() {
    super.initState();
    _mostrar();
  }

  @override
  void didUpdateWidget(FilaGrupos antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.escolhido != widget.escolhido || antigo.nomes.length != widget.nomes.length) _mostrar();
  }

  /// O escolhido (na folha) pode estar longe e por construir. As larguras só se sabem construindo:
  /// procura-se do princípio, um ecrã de cada vez.
  void _mostrar([int passo = 0]) => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      // com pesquisa nenhum está escolhido: a fila fica onde está
      if (!mounted || !_rolar.hasClients || widget.escolhido < 0) return;
      final c = _chaveEscolhido.currentContext;
      if (c != null) return mostrarSuave(c, alignment: .3);
      final p = _rolar.position;
      final para = passo * p.viewportDimension;
      if (passo > 0 && p.pixels >= p.maxScrollExtent) return;
      _rolar.jumpTo(para.clamp(0.0, p.maxScrollExtent));
      _mostrar(passo + 1);
    })
    ..ensureVisualUpdate();

  @override
  void dispose() {
    _rolar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView.separated(
        controller: _rolar,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: Tokens.e16),
        itemCount: widget.nomes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final sim = i == widget.escolhido;
          return Semantics(
            key: sim ? _chaveEscolhido : null,
            selected: sim,
            button: true,
            child: RealceFoco(
              construir: (context, aoMudarFoco) => AnimatedContainer(
                duration: duracaoAnimada(context),
                curve: Tokens.curva,
                decoration: BoxDecoration(
                  color: sim ? Tokens.filtroEscolhido : Tokens.vidro,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onFocusChange: aoMudarFoco,
                    onTap: () => widget.aoEscolher(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: Center(
                        child: Text(widget.nomes[i],
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 14.5, fontWeight: FontWeight.w500, color: sim ? Colors.white : Tokens.texto2)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
