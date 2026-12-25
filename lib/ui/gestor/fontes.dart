import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/preferencias.dart';
import '../../edicao.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../importar/importar.dart';
import '../../importar/pesquisa_fontes.dart';
import '../../importar/site.dart';
import '../../importar/telegram.dart';
import '../../rede/http.dart';
import '../campo_tv.dart';
import '../conteudo/opcoes_conteudo.dart' show OkMantido;
import '../design/design.dart';
import '../design/mensagens.dart';
import 'calendario_intervalo.dart';

/// Os sites (ou canais do Telegram) guardados, cada um com a sua caixa, e o campo para juntar outro.
/// OK marca; Menu, OK mantido, toque longo ou clique direito abrem as ações (favorito, editar,
/// remover), que também estão em botões à direita para o rato e o toque.
class FontesGuardadas extends StatefulWidget {
  const FontesGuardadas({super.key, required this.telegram, required this.marcadas, required this.aoMudar,
      required this.preferencias, this.autofocus = false});

  final bool telegram;
  final Set<String> marcadas;
  final ValueChanged<Set<String>> aoMudar;
  final Preferencias preferencias;
  final bool autofocus;

  @override
  State<FontesGuardadas> createState() => FontesGuardadasState();
}

enum _AcaoFonte { favorita, editar, remover }

class FontesGuardadasState extends State<FontesGuardadas> {
  final _campo = TextEditingController();
  String? _erro;

  Preferencias get _p => widget.preferencias;
  bool get _tg => widget.telegram;

  List<String> get _guardadas => _tg ? _p.canaisTelegram : _p.sitesListas;
  Set<String> get _favoritas => _tg ? _p.favoritosTelegram : _p.favoritosSites;
  String _nome(String v) => (_tg ? Fonte.telegram(v) : Fonte.site(v)).nome;

  /// As favoritas primeiro, depois as outras, pela ordem em que se juntaram.
  List<String> get _ordenadas => [
        for (final f in _guardadas) if (_favoritas.contains(f)) f,
        for (final f in _guardadas) if (!_favoritas.contains(f)) f,
      ];

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  void _gravar() => gravarPreferencias(context, _p);

  /// Junta o que está escrito no campo (e marca-o). false = está escrito mas não serve.
  bool juntarEscrito() {
    if (_campo.text.trim().isEmpty) return true;
    final nova = _tg ? canalDeTexto(_campo.text) : siteDeTexto(_campo.text);
    if (nova == null) {
      setState(() => _erro = _tg
          ? tr('Escreve o nome do canal, por exemplo @nome_do_canal.')
          : tr('Escreve o endereço do site, por exemplo https://blog.exemplo.pt.'));
      return false;
    }
    final existente = _guardadas.where((g) => g.toLowerCase() == nova.toLowerCase()).firstOrNull;
    if (existente == null) {
      _tg ? _p.juntarCanalTelegram(nova) : _p.juntarSiteListas(nova);
      _gravar();
    }
    _campo.clear();
    setState(() => _erro = null);
    widget.aoMudar({...widget.marcadas, existente ?? nova});
    return true;
  }

  void _marcar(String f, bool v) =>
      widget.aoMudar(v ? {...widget.marcadas, f} : ({...widget.marcadas}..remove(f)));

  void _alternarFavorita(String f) {
    _tg ? _p.alternarFavoritoTelegram(f) : _p.alternarFavoritoSite(f);
    _gravar();
    setState(() {});
  }

  void _remover(String f) {
    final favorita = _favoritas.contains(f), marcada = widget.marcadas.contains(f);
    _tg ? _p.removerCanalTelegram(f) : _p.removerSiteListas(f);
    _gravar();
    setState(() {});
    if (marcada) _marcar(f, false);
    mostrarMensagem(context, _tg ? tr('{0} saiu dos canais', [_nome(f)]) : tr('{0} saiu dos sites', [_nome(f)]),
        acao: tr('Desfazer'), aoAcao: () {
      _tg ? _p.juntarCanalTelegram(f) : _p.juntarSiteListas(f);
      if (favorita && !_favoritas.contains(f)) _tg ? _p.alternarFavoritoTelegram(f) : _p.alternarFavoritoSite(f);
      unawaited(_p.guardar().catchError((_) {}));
      if (!mounted) return;
      setState(() {});
      if (marcada) _marcar(f, true);
    });
  }

  Future<void> _editar(String site) async {
    final novo = await abrirJanela<String>(context, (_) => EditarSite(site: site, guardados: _p.sitesListas));
    if (novo == null || !mounted || !_p.editarSiteListas(site, novo)) return;
    _gravar();
    setState(() {});
    if (widget.marcadas.contains(site)) widget.aoMudar({for (final m in widget.marcadas) m == site ? novo : m});
  }

  Future<void> _menu(String f) async {
    final favorita = _favoritas.contains(f);
    final a = await escolherAcao<_AcaoFonte>(context, titulo: _nome(f), acoes: [
      AcaoMenu(_AcaoFonte.favorita, favorita ? Icons.star_outline_rounded : Icons.star_rounded,
          favorita ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos')),
      if (!_tg) AcaoMenu(_AcaoFonte.editar, Icons.edit_outlined, tr('Editar o endereço')),
      AcaoMenu(_AcaoFonte.remover, Icons.delete_outline_rounded, _tg ? tr('Remover o canal') : tr('Remover o site'),
          perigo: true),
    ]);
    if (!mounted) return;
    switch (a) {
      case _AcaoFonte.favorita:
        _alternarFavorita(f);
      case _AcaoFonte.editar:
        await _editar(f);
      case _AcaoFonte.remover:
        _remover(f);
      case null:
    }
  }

  Widget _linha(String f, bool primeira) {
    final marcada = widget.marcadas.contains(f), favorita = _favoritas.contains(f);
    final tipo = _tg ? 'tg' : 'site';
    void alternar() => _marcar(f, !marcada);
    Widget botao(String chave, String dica, Widget icone, VoidCallback f) =>
        IconButton(key: Key(chave), tooltip: dica, color: Tokens.texto2, icon: icone, onPressed: f);
    return Focus(
      // (ao passar para os favoritos a linha muda de sítio: leva o estado dela, com a estrela a saltar)
      key: ValueKey('linha-$tipo-$f'),
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.contextMenu) return KeyEventResult.ignored;
        unawaited(_menu(f));
        return KeyEventResult.handled;
      },
      child: OkMantido(
        aoCarregar: alternar,
        aoManter: () => unawaited(_menu(f)),
        child: OpcaoJanela(
          key: Key('fonte-$tipo-$f'),
          autofocus: primeira && widget.autofocus,
          titulo: _nome(f),
          valor: marcada,
          aoMudar: (_) => alternar(),
          aoManter: () => unawaited(_menu(f)),
          fim: ExcludeFocus(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              botao('favorito-$tipo-$f', favorita ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'),
                  Estrela(marcada: favorita, de: f), () => _alternarFavorita(f)),
              if (!_tg && !ecraTelemovel(context))
                botao('editar-$tipo-$f', tr('Editar o endereço'), const Icon(Icons.edit_outlined), () => unawaited(_editar(f))),
              botao('remover-$tipo-$f', _tg ? tr('Remover o canal') : tr('Remover o site'),
                  const Icon(Icons.delete_outline_rounded), () => _remover(f)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fontes = _ordenadas;
    final favoritas = {for (final f in fontes) if (_favoritas.contains(f)) f};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: Text(_tg ? tr('Canais de Telegram') : tr('Sites'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Tokens.texto)),
        ),
        if (favoritas.length > 1)
          TextButton.icon(
            key: Key(_tg ? 'favoritos-tg' : 'favoritos-site'),
            onPressed: () => widget.aoMudar(favoritas),
            icon: const Icon(Icons.star_rounded, color: Tokens.aviso, size: 18),
            label: Text(tr('Só os favoritos')),
          ),
      ]),
      for (final (i, f) in fontes.indexed) _linha(f, i == 0),
      const SizedBox(height: Tokens.e4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: CampoTv(
            controller: _campo,
            autofocus: widget.autofocus && fontes.isEmpty && ecraTv(context),
            decoration: InputDecoration(
              labelText: _tg ? tr('Juntar um canal') : tr('Juntar um site'),
              hintText: _tg ? '@nome_do_canal' : 'https://blog.exemplo.pt',
              errorText: _erro,
              errorMaxLines: 3,
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_erro != null) setState(() => _erro = null);
            },
            onSubmitted: (_) => juntarEscrito(),
          ),
        ),
        const SizedBox(width: Tokens.e8),
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e4),
          child: OutlinedButton.icon(
            key: Key(_tg ? 'juntar-canal-tg' : 'juntar-site'),
            onPressed: juntarEscrito,
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Juntar')),
          ),
        ),
      ]),
    ]);
  }
}

/// Grava as preferências; se falhar, diz porquê.
void gravarPreferencias(BuildContext context, Preferencias p) => unawaited(p.guardar().catchError((Object e) {
      if (context.mounted) mostrarMensagem(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
    }));

/// Editar o endereço de um site guardado: devolve o novo (null = cancelou). Um endereço que não
/// serve, ou que já está entre os `guardados`, fica com o aviso por baixo do campo.
class EditarSite extends StatefulWidget {
  const EditarSite({super.key, required this.site, required this.guardados});
  final String site;
  final List<String> guardados;

  @override
  State<EditarSite> createState() => _EditarSiteState();
}

class _EditarSiteState extends State<EditarSite> {
  late final _campo = TextEditingController(text: widget.site);
  String? _erro;

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  void _guardar() {
    final novo = siteDeTexto(_campo.text);
    if (novo == null) {
      setState(() => _erro = tr('Escreve o endereço do site, por exemplo https://blog.exemplo.pt.'));
      return;
    }
    if (novo != widget.site && widget.guardados.contains(novo)) {
      setState(() => _erro = tr('Esse site já está guardado.'));
      return;
    }
    Navigator.of(context).pop(novo);
  }

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Editar o site'),
        largura: 520,
        acoes: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: _guardar, child: Text(tr('Guardar'))),
        ],
        child: CampoTv(
          controller: _campo,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
              labelText: tr('Endereço do site'), hintText: 'https://blog.exemplo.pt', errorText: _erro, errorMaxLines: 3),
          onChanged: (_) {
            if (_erro != null) setState(() => _erro = null);
          },
          onSubmitted: (_) => _guardar(),
        ),
      );
}

/// «10 nov. 2026» ou «10 nov. 2026 – 12 nov. 2026».
String textoDatas((DateTime, DateTime) d) =>
    d.$1 == d.$2 ? dataCurta(d.$1) : '${dataCurta(d.$1)} – ${dataCurta(d.$2)}';

/// O calendário para escolher um intervalo (null = voltou sem escolher).
Future<(DateTime, DateTime)?> escolherDatas(BuildContext context, (DateTime, DateTime) atuais) async {
  final r = await escolherIntervalo(context, inicio: atuais.$1, fim: atuais.$2, hoje: DateTime.now());
  return r == null ? null : (r.start, r.end);
}

/// «Mudar fontes»: onde a rotina procura, o período e se as inconclusivas também vão. Cada escolha
/// fica logo guardada. Devolve true quando se carrega em «Atualizar tudo».
Future<bool> abrirFontes(BuildContext context, {required Rotina rotina, required Preferencias preferencias}) async =>
    await abrirJanela<bool>(context, (_) => _JanelaFontes(rotina: rotina, preferencias: preferencias)) ?? false;

class _JanelaFontes extends StatefulWidget {
  const _JanelaFontes({required this.rotina, required this.preferencias});
  final Rotina rotina;
  final Preferencias preferencias;

  @override
  State<_JanelaFontes> createState() => _JanelaFontesState();
}

class _JanelaFontesState extends State<_JanelaFontes> {
  final _sites = GlobalKey<FontesGuardadasState>(), _canais = GlobalKey<FontesGuardadasState>();
  Preferencias get _p => widget.preferencias;
  Rotina get _r => widget.rotina;

  void _escolher({Set<String>? sites, Set<String>? canais, bool? verTv}) {
    setState(() => _p.escolherFontes(
        sites: sites ?? {..._p.sitesDaRotina},
        canais: canais ?? {..._p.canaisDaRotina},
        verTv: verTv ?? _p.fontesVerTv));
    gravarPreferencias(context, _p);
  }

  Future<void> _mudarDatas() async {
    final d = await escolherDatas(context, _r.soDestaVez ?? _p.periodoFontes.datas(DateTime.now()));
    if (d != null && mounted) setState(() => _r.soDestaVez = d);
  }

  void _atualizar() {
    // um site escrito e ainda não junto também conta
    if (!(_sites.currentState?.juntarEscrito() ?? true) || !(_canais.currentState?.juntarEscrito() ?? true)) return;
    if (!_r.semFontes) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final n = _r.biblioteca.listas.length;
    final soDestaVez = _r.soDestaVez;
    const espaco = SizedBox(height: Tokens.e16);
    return Janela(
      titulo: tr('Onde procurar'),
      teclas: teclasFontes('atualizar tudo'),
      explicacao: _r.aCorrer
          ? tr('A verificação em curso não muda: o que marcares vale para a próxima.')
          : tr('O que marcares fica guardado para as próximas vezes.'),
      largura: 620,
      acoes: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Fechar'))),
        FilledButton.icon(
          onPressed: _r.aCorrer ? null : _atualizar,
          icon: const Icon(Icons.autorenew_rounded),
          label: Text(tr('Atualizar tudo')),
        ),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FontesGuardadas(
          key: _sites,
          telegram: false,
          autofocus: true,
          preferencias: _p,
          marcadas: {..._p.sitesDaRotina},
          aoMudar: (s) => _escolher(sites: s),
        ),
        espaco,
        FontesGuardadas(
          key: _canais,
          telegram: true,
          preferencias: _p,
          marcadas: {..._p.canaisDaRotina},
          aoMudar: (c) => _escolher(canais: c),
        ),
        espaco,
        OpcaoJanela(
          key: const Key('fonte-ver-tv'),
          titulo: tr('As de Ver TV'),
          explicacao: n == 0
              ? tr('Ainda não há listas em Ver TV')
              : n == 1
                  ? tr('Verifica outra vez a lista que já tens')
                  : tr('Verifica outra vez as {0} que já tens', [n]),
          valor: _p.fontesVerTv,
          aoMudar: (v) => _escolher(verTv: v),
        ),
        const Divider(height: Tokens.e24),
        Text(tr('Listas publicadas'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Tokens.texto)),
        const SizedBox(height: Tokens.e8),
        Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final p in PeriodoFontes.values)
            ChoiceChip(
              label: Text(p.rotulo),
              selected: soDestaVez == null && _p.periodoFontes == p,
              onSelected: (_) {
                setState(() {
                  _p.periodoFontes = p;
                  _r.soDestaVez = null;
                });
                gravarPreferencias(context, _p);
              },
            ),
          ActionChip(
            key: const Key('mudar-datas'),
            avatar: const Icon(Icons.calendar_today, size: 16, color: Tokens.texto2),
            backgroundColor: soDestaVez == null ? null : Tokens.acento.withValues(alpha: .3),
            label: Text(soDestaVez == null ? tr('Mudar datas') : tr('{0}, só desta vez', [textoDatas(soDestaVez)])),
            onPressed: _mudarDatas,
          ),
        ]),
        const Divider(height: Tokens.e24),
        OpcaoJanela(
          key: const Key('enviar-inconclusivas'),
          interruptor: true,
          titulo: tr('Enviar também as inconclusivas'),
          explicacao: tr('Não deram imagem no teste, mas podem funcionar. Vão no fim, depois da 2.ª tentativa.'),
          valor: _p.enviarInconclusivas,
          aoMudar: (v) {
            setState(() => _p.enviarInconclusivas = v);
            gravarPreferencias(context, _p);
          },
        ),
      ]),
    );
  }
}

/// As teclas do comando nas janelas com fontes; `principal`: o que faz o botão da direita.
List<(String, String)> teclasFontes(String principal) =>
    [const ('OK', 'marcar'), const ('OK mantido', 'favorito ou remover'), ('→', principal)];

/// O texto por baixo do título das janelas Site e Telegram.
String explicacaoFontes({required bool telegram}) => telegram
    ? tr('Lê o texto das mensagens de canais públicos (Xtream, M3U e portal MAC). Não lê ficheiros anexados.')
    : edicaoPartilha
        ? tr('Nos blogs Blogger ou WordPress lê os posts das datas; noutro site, ou no endereço de um post, lê só essa página.')
        : tr('No stbstalker e nos blogs Blogger ou WordPress lê os posts das datas; noutro site, ou no endereço de um post, lê só essa página.');

/// As listas de uma pesquisa e o que correu mal em cada fonte.
(List<Importada>, List<String>) juntarResultados(List<ResultadoFonte> rs) => (
      [for (final r in rs) ...r.listas],
      [for (final r in rs) if (r.aviso != null && r.listas.isEmpty) '${r.fonte.nome}: ${r.aviso}'],
    );
