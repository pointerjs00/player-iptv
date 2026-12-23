import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../modelo/canal.dart';
import '../gestor/ver_ja.dart' show VerCanalJa, verCanalJa;
import '../../dados/copia_seguranca.dart';
import '../../dados/estatisticas.dart';
import '../../dados/guardar_ficheiro.dart';
import '../../dados/preferencias.dart';
import '../../edicao.dart';
import '../../desporto/preferencias_jogos.dart';
import '../../marca.dart';
import '../../rede/http.dart';
import '../../verificar/servico.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../design/mensagens.dart';
import '../atualizar/fluxo_atualizar.dart';
import '../novidades.dart';
import '../principal/tela_principal.dart';
import 'aprender.dart';
import 'linha_opcao.dart';
import 'opcao.dart';
import 'opcoes.dart';
import '../escolher_ficheiros.dart';
import '../realce_foco.dart';
import '../../idioma/idioma.dart';

/// Escolhe um ficheiro e devolve o seu texto (null = cancelado).
typedef EscolherCopia = Future<String?> Function();

/// O tamanho máximo de uma cópia que se aceita ler.
const _maxCopia = 64 * 1024 * 1024;

Future<String?> escolherCopiaNativa() async {
  final ficheiros = await escolherFicheiros(tr('Escolher a cópia de segurança'));
  if (ficheiros.isEmpty) return null;
  final f = ficheiros.first;
  final bytes = await f.readAsBytes();
  if (bytes.length > _maxCopia) throw ErroCopia(tr('O ficheiro é demasiado grande para ser uma cópia de segurança.'));
  return utf8.decode(bytes, allowMalformed: true);
}

/// Definições por categorias, com pesquisa: a lista à esquerda e a página da categoria à direita; no
/// telemóvel, uma lista que abre cada categoria. Cada opção (ver [OpcoesDefinicoes]) mostra o valor
/// que tem e grava logo ao mudar.
class TelaDefinicoes extends StatefulWidget {
  const TelaDefinicoes({
    super.key,
    required this.biblioteca,
    required this.area,
    required this.preferencias,
    this.servico,
    this.escolherCopia,
    this.guardarCopia,
    this.android,
    this.jogos,
    this.atualizador,
    this.aoVerIntroducao,
    this.verCanal = verCanalJa,
  });

  /// Para testes: em vez de abrir o player.
  final VerCanalJa verCanal;

  /// «Ver a introdução outra vez» (null: a opção não aparece).
  final void Function(BuildContext context)? aoVerIntroducao;

  /// Para testes: o que «Procurar atualizações» usa (null: o da app).
  final Atualizador? atualizador;

  /// As preferências dos «Jogos» (null: sem a secção, como na edição de partilha).
  final PreferenciasJogos? jogos;

  final Biblioteca biblioteca;
  final AreaGestor area;
  final Preferencias preferencias;

  /// Enquanto verifica, os canais de teste não mudam.
  final ServicoVerificacao? servico;

  /// Para testes: em vez do seletor de ficheiros / do "Guardar como".
  final EscolherCopia? escolherCopia;
  final Future<ResultadoGuardar> Function(String nome, List<int> bytes)? guardarCopia;

  /// Para testes: mostra as opções do Android.
  final bool? android;

  @override
  State<TelaDefinicoes> createState() => _TelaDefinicoesState();
}

class _TelaDefinicoesState extends State<TelaDefinicoes> {
  /// A partir desta largura a lista de categorias fica ao lado das opções.
  static const _larguraDuasColunas = 640.0;

  bool _ocupado = false;
  CategoriaDefinicoes _cat = CategoriaDefinicoes.geral;

  /// Estreito: a categoria está aberta (senão vê-se a lista de categorias).
  bool _aberta = false;
  bool _estreito = false;

  final _focosCat = [for (final c in CategoriaDefinicoes.values) FocusNode(debugLabel: 'Categoria ${c.name}')];

  /// A área das opções (não recebe foco: serve para saber onde ele está).
  final _focoPainel = FocusNode(debugLabel: 'Opções', canRequestFocus: false, skipTraversal: true);
  final _pesquisa = TextEditingController();
  final _focoPesquisa = FocusNode(debugLabel: 'Procurar nas definições');

  /// O que se procura, já sem acentos ('' = nada).
  String _q = '';

  /// «Aprender a usar» está aberto na página (e o tema escolhido nele).
  bool _guia = false;
  TemaAprender? _tema;

  /// Telemóvel: abriu-se do cartão no topo da lista (Voltar regressa a ela).
  bool _guiaDaLista = false;

  /// Para que lado desliza a página ao mudar (1 = para dentro).
  int _sentido = 1;
  final _focosTemas = [for (final t in TemaAprender.values) FocusNode(debugLabel: 'Tema ${t.name}')];
  final _focoVoltarGuia = FocusNode(debugLabel: 'Voltar do tema');
  final _focoAprender = FocusNode(debugLabel: 'Aprender a usar');

  /// A opção onde se estava ao ir para a categoria (DIREITA volta a ela).
  FocusNode? _ultimaOpcao;
  VoidCallback? _tirarVoltar, _tirarEntrar;

  Preferencias get _p => widget.preferencias;
  bool get _android => widget.android ?? Platform.isAndroid;

  late final _fonte = FonteOpcoes(
      Listenable.merge([_p, widget.biblioteca, if (!edicaoPartilha && widget.jogos != null) widget.jogos!]),
      (context) => _opcoes.todas(context));

  OpcoesDefinicoes get _opcoes => OpcoesDefinicoes(
        p: _p,
        b: widget.biblioteca,
        jogos: edicaoPartilha ? null : widget.jogos,
        android: _android,
        mudar: _mudar,
        // as opções do player só valem a partir do próximo canal; a verificação lê-as ao começar cada
        // lista: o que muda vale para as que ainda não começaram
        avisoPlayer: () => tr('Guardado · vale a partir do próximo canal'),
        avisoListas: () => widget.servico?.ocupado ?? false ? tr('Guardado · vale para as próximas listas') : null,
        acoes: AcoesDefinicoes(
          aprender: _abrirGuia,
          introducao: widget.aoVerIntroducao == null ? null : () => widget.aoVerIntroducao!(context),
          exportar: _ocupado ? null : _exportar,
          importar: _ocupado ? null : _importar,
          apagarEstatisticas: _apagarEstatisticas,
          limparAssociacoes: () {
            widget.jogos?.limparAssociacoes();
            _aviso(tr('Correções apagadas'), tipo: MensagemTipo.sucesso);
          },
          novidades: () => abrirNovidades(context),
          atualizacoes: () => procurarAtualizacoes(context, a: widget.atualizador),
          licencas: () => showLicensePage(context: context, applicationName: nomeApp),
          reporAvancado: () {
            _mudar(_p.reporAvancado);
            _aviso(tr('Avançado reposto'), tipo: MensagemTipo.sucesso);
          },
        ),
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tirarVoltar ??= TelaPrincipal.aoVoltar(context, _voltar);
    // entra-se na categoria à vista, e não na pesquisa que está por cima dela
    _tirarEntrar ??= TelaPrincipal.aoEntrar(context, () => _focosCat[_cat.index].requestFocus());
  }

  @override
  void dispose() {
    _tirarVoltar?.call();
    _tirarEntrar?.call();
    _pesquisa.dispose();
    for (final f in [..._focosCat, ..._focosTemas, _focoVoltarGuia, _focoAprender, _focoPainel, _focoPesquisa]) {
      f.dispose();
    }
    super.dispose();
  }

  /// Voltar: com uma categoria aberta no telemóvel, volta à lista de categorias; com uma pesquisa,
  /// limpa-a.
  bool _voltar() {
    if (_q.isNotEmpty) {
      _limparPesquisa();
      return true;
    }
    if (_guia) {
      _voltarNoGuia();
      return true;
    }
    if (!_aberta || !_estreito) return false;
    _fechar();
    return true;
  }

  void _focarDepois(FocusNode? Function() qual) => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) qual()?.requestFocus();
      });

  void _abrirGuia() {
    setState(() {
      _guiaDaLista = _estreito && !_aberta && _q.isEmpty;
      _guia = _aberta = true;
      _tema = null;
      _sentido = 1;
      _cat = CategoriaDefinicoes.ajuda;
      _ultimaOpcao = null;
      _q = '';
      _pesquisa.clear();
    });
    _focarDepois(() => _focosTemas.first);
  }

  void _abrirTema(TemaAprender t) {
    setState(() {
      _tema = t;
      _sentido = 1;
    });
    _focarDepois(() => _focoVoltarGuia);
  }

  /// Do tema para os temas; dos temas para donde se veio.
  void _voltarNoGuia() {
    final t = _tema;
    if (t == null && _guiaDaLista) {
      _guia = false;
      return _fechar(foco: _focoAprender);
    }
    setState(() {
      _sentido = -1;
      _ultimaOpcao = null;
      t == null ? _guia = false : _tema = null;
    });
    _focarDepois(() => t == null ? _primeiraOpcao() : _focosTemas[t.index]);
  }

  void _limparPesquisa() {
    setState(() {
      _pesquisa.clear();
      _q = '';
    });
    _focoPesquisa.requestFocus();
  }

  void _fechar({FocusNode? foco}) {
    setState(() {
      _aberta = _guia = false;
      _sentido = -1;
    });
    final f = foco ?? _focosCat[_cat.index];
    _focarDepois(() => f);
  }

  void _escolher(CategoriaDefinicoes c, {bool abrir = false}) {
    if (c == _cat && _q.isEmpty && (!abrir || _aberta)) return;
    setState(() {
      _guia = false;
      _tema = null;
      _sentido = 1;
      _ultimaOpcao = null;
      _cat = c;
      _q = '';
      _pesquisa.clear();
      if (abrir) _aberta = true;
    });
  }

  void _aviso(String texto, {MensagemTipo tipo = MensagemTipo.info}) {
    if (!mounted) return;
    mostrarMensagem(context, texto, tipo: tipo);
  }

  /// Muda uma opção e grava. Não mexe no foco.
  void _mudar(VoidCallback f) {
    f();
    _p.guardar().catchError((Object _) {}); // as chaves ficam por gravar e voltam a tentar-se
  }

  Future<void> _apagarEstatisticas() async {
    final ok = await confirmar(context,
        icone: Icons.delete_outline_rounded,
        titulo: tr('Apagar as estatísticas?'),
        texto: tr('O tempo de visualização guardado neste aparelho é apagado. Não se pode desfazer.'),
        acao: tr('Apagar'));
    if (!ok || !mounted) return;
    await Estatisticas.atual.apagar();
    _aviso(tr('Estatísticas apagadas'), tipo: MensagemTipo.sucesso);
  }

  Future<void> _exportar() async {
    setState(() => _ocupado = true);
    try {
      // as preferências dos Jogos também (não existem na edição de partilha)
      final bytes = codificarCopia(widget.biblioteca, widget.area, _p, jogos: edicaoPartilha ? null : widget.jogos);
      final nome = nomeFicheiroCopia();
      final r = widget.guardarCopia != null
          ? await widget.guardarCopia!(nome, bytes)
          : await guardarFicheiro(nome, bytes, 'application/json', tv: EcraTv.nativo);
      if (!r.cancelado) _aviso(tr('Cópia guardada em {0}', [r.destino]), tipo: MensagemTipo.sucesso);
    } catch (e) {
      _aviso(e is ErroGuardar ? e.mensagem : tr('Não foi possível exportar: {0}', [descreverErro(e)]),
          tipo: MensagemTipo.erro);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _importar() async {
    setState(() => _ocupado = true);
    try {
      final texto = await (widget.escolherCopia ?? escolherCopiaNativa)();
      if (texto == null) return;
      final copia = lerCopia(texto);
      if (!mounted) return;
      final modo = await _perguntarModo(copia);
      if (modo == null) return;
      final r = await restaurarCopia(copia, modo,
          biblioteca: widget.biblioteca,
          area: widget.area,
          preferencias: _p,
          jogos: edicaoPartilha ? null : widget.jogos);
      _aviso(tr('Cópia importada: {0} em Ver TV, {1} no Gestor{2}{3}.', [r.listasPlayer, r.listasGestor, r.atualizadas > 0 ? tr(', {0} atualizadas', [r.atualizadas]) : '', r.removidas > 0 ? tr(', {0} removidas', [r.removidas]) : '']),
          tipo: MensagemTipo.sucesso);
    } on ErroCopia catch (e) {
      _aviso(e.alterou ? e.mensagem : tr('{0} Nada foi alterado.', [e.mensagem]), tipo: MensagemTipo.erro);
    } on SemEscolhaDeFicheiros catch (e) {
      _aviso('$e', tipo: MensagemTipo.erro);
    } catch (e) {
      _aviso(tr('Não foi possível importar ({0}). Nada foi alterado.', [descreverErro(e)]), tipo: MensagemTipo.erro);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<ModoRestauro?> _perguntarModo(CopiaLida c) => abrirJanela<ModoRestauro>(
        context,
        (ctx) => Janela(
          icone: Icons.settings_backup_restore_rounded,
          titulo: tr('Importar cópia de segurança'),
          largura: 620,
          explicacao: tr('A cópia tem {0} listas de Ver TV e {1} do Gestor{2}.', [c.player.length, c.gestor.length, c.preferencias != null ? tr(', mais as definições') : '']),
          acoes: [
            TextButton(autofocus: true, onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancelar'))),
            OutlinedButton(
                onPressed: () => Navigator.pop(ctx, ModoRestauro.substituir), child: Text(tr('Substituir tudo'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, ModoRestauro.juntar), child: Text(tr('Juntar'))),
          ],
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _modo(Icons.playlist_add_rounded, Tokens.anelFoco, tr('Juntar'),
                tr('Acrescenta o que falta, sem duplicar, e une favoritos e resultados.')),
            const SizedBox(height: Tokens.e12),
            _modo(Icons.warning_amber_rounded, Tokens.aviso, tr('Substituir tudo'),
                tr('Apaga as listas atuais e fica só com as da cópia.')),
          ]),
        ),
      );

  /// O que faz cada botão da pergunta de cima.
  static Widget _modo(IconData icone, Color cor, String nome, String texto) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, size: 20, color: cor),
        const SizedBox(width: Tokens.e12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ExcludeSemantics(child: Text(nome, style: const TextStyle(fontWeight: FontWeight.w600))),
            Text(texto, style: const TextStyle(color: Tokens.texto2, height: 1.35)),
          ]),
        ),
      ]);

  // ---- teclado / comando ----

  /// A opção mais acima à vista.
  FocusNode? _primeiraOpcao() {
    FocusNode? alvo;
    for (final n in _focoPainel.traversalDescendants) {
      if (!n.canRequestFocus || n.skipTraversal || n.context == null) continue;
      if (alvo == null || n.rect.top < alvo.rect.top) alvo = n;
    }
    return alvo;
  }

  /// ESQUERDA numa opção (cada linha é uma só): vai à categoria ou, a procurar, à pesquisa. BAIXO na
  /// última fica nela.
  KeyEventResult _teclaPainel(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent || _estreito) return KeyEventResult.ignored;
    final atual = FocusManager.instance.primaryFocus;
    if (atual == null || !atual.ancestors.contains(_focoPainel)) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      // na última, fica: a procura direcional saltava para as categorias
      final ha = _focoPainel.traversalDescendants
          .any((n) => n.canRequestFocus && !n.skipTraversal && n.context != null && n.rect.top >= atual.rect.bottom);
      return ha ? KeyEventResult.ignored : KeyEventResult.handled;
    }
    if (e.logicalKey != LogicalKeyboardKey.arrowLeft) return KeyEventResult.ignored;
    // na grelha dos temas há cartões lado a lado
    if (_focoPainel.traversalDescendants.any((n) =>
        n.canRequestFocus &&
        !n.skipTraversal &&
        n.context != null &&
        n.rect.right <= atual.rect.left &&
        n.rect.top < atual.rect.bottom &&
        n.rect.bottom > atual.rect.top)) {
      return KeyEventResult.ignored;
    }
    _ultimaOpcao = atual;
    (_q.isEmpty ? _focosCat[_cat.index] : _focoPesquisa).requestFocus();
    return KeyEventResult.handled;
  }

  /// DIREITA numa categoria: volta à opção onde se estava (ou à primeira).
  KeyEventResult _teclaCategorias(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent || _estreito || e.logicalKey != LogicalKeyboardKey.arrowRight) return KeyEventResult.ignored;
    final antes = _ultimaOpcao;
    final volta = antes != null &&
        antes.context?.mounted == true &&
        antes.canRequestFocus &&
        antes.ancestors.contains(_focoPainel);
    final alvo = volta ? antes : _primeiraOpcao();
    if (alvo == null) return KeyEventResult.ignored;
    alvo.requestFocus();
    return KeyEventResult.handled;
  }

  /// BAIXO na pesquisa, com resultados: o primeiro deles.
  bool _descerAosResultados() {
    final alvo = _q.isEmpty ? null : _primeiraOpcao();
    alvo?.requestFocus();
    return alvo != null;
  }

  // ---- peças ----

  Widget _campoPesquisa() => Padding(
        padding: const EdgeInsets.symmetric(vertical: Tokens.e12),
        child: CampoTv(
          controller: _pesquisa,
          focusNode: _focoPesquisa,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: tr('Procurar nas definições'),
            hintMaxLines: 1,
            suffixIcon: _q.isEmpty || ecraTv(context)
                ? null
                : IconButton(
                    tooltip: tr('Limpar'), icon: const Icon(Icons.close_rounded), onPressed: _limparPesquisa),
          ),
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() {
            _q = semAcentos(v.trim());
            _guia = false;
            _ultimaOpcao = null;
          }),
          aoDescer: _descerAosResultados,
          aoSeta: (k, aEscrever) =>
              k == LogicalKeyboardKey.arrowRight && !aEscrever && !_estreito && _descerAosResultados(),
        ),
      );

  /// As opções que têm o que se procurou no título, na explicação ou no valor, por categoria.
  List<Widget> _resultados(BuildContext context, OpcoesDefinicoes o) {
    final de = <Opcao, String>{
      for (final c in o.categorias)
        for (final x in o.de(context, c))
          if ([x.titulo, x.explicacao, x.valor, c.titulo].any((t) => semAcentos(t).contains(_q))) x: c.titulo,
    };
    if (de.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: Tokens.e4),
          child: Text(tr('Nada com esse nome. Experimenta «volume», «idioma» ou «cópia».'),
              style: TextStyle(fontSize: letraOpcao(context), height: 1.4, color: Tokens.texto2)),
        ),
      ];
    }
    return caixasDeOpcoes(context, _fonte, de.keys.toList(), q: _q, titulo: (x) => de[x]!);
  }

  TextStyle _estiloTitulo(BuildContext context) => TextStyle(
      fontFamily: Tokens.letraTitulos,
      fontSize: ecraTv(context) ? 30 : 28,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: Tokens.texto);

  /// O que está à direita (ou, no telemóvel, a página aberta): a categoria ou os resultados.
  List<Widget> _pagina(BuildContext context, OpcoesDefinicoes o, {bool titulo = true}) => _q.isNotEmpty
      ? _resultados(context, o)
      : _guia
      ? _paginaGuia(context, titulo: titulo)
      : [
          if (titulo) Semantics(header: true, child: Text(_cat.titulo, style: _estiloTitulo(context))),
          if (_cat.nota case final n?)
            Padding(
              padding: const EdgeInsets.only(top: Tokens.e4),
              child: Text(n, style: TextStyle(fontSize: letraExplicacao(context) + .5, color: Tokens.texto2)),
            ),
          ...caixasDeOpcoes(context, _fonte, o.de(context, _cat)),
        ];

  /// «Aprender a usar»: os temas ou, com um escolhido, o que se faz nele.
  List<Widget> _paginaGuia(BuildContext context, {required bool titulo}) {
    final t = _tema;
    return [
      if (titulo)
        Row(children: [
          IconButton(
              focusNode: _focoVoltarGuia,
              onPressed: _voltarNoGuia,
              tooltip: tr('Voltar'),
              icon: const Icon(Icons.arrow_back)),
          const SizedBox(width: Tokens.e8),
          Expanded(child: Semantics(header: true, child: Text(_tituloPagina, style: _estiloTitulo(context)))),
        ]),
      Padding(
        padding: const EdgeInsets.only(top: Tokens.e4, bottom: Tokens.e16),
        child: Text(t?.frase ?? ModoUso.de(context).frase,
            style: TextStyle(fontSize: letraExplicacao(context) + .5, color: Tokens.texto2)),
      ),
      if (t == null)
        GrelhaTemas(
            temas: [
              for (final x in TemaAprender.values)
                if (x != TemaAprender.jogos || (!edicaoPartilha && widget.jogos != null)) x
            ],
            focos: _focosTemas,
            aoEscolher: _abrirTema)
      else
        PassosTema(t),
      if (t == TemaAprender.player && _ultimoCanal != null)
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
                key: const ValueKey('experimentar-canal'),
                onPressed: () => unawaited(_experimentarNumCanal()),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(tr('Experimentar num canal'))),
          ),
        ),
    ];
  }

  /// O último canal visto e a lista dele (null: ainda não se viu nenhum).
  (Lista, Canal)? get _ultimoCanal {
    final v = widget.biblioteca.ultimoVisto;
    final l = v == null ? null : widget.biblioteca.porId(v.lista);
    return l == null ? null : (l, Canal(id: v!.canal, nome: v.nome, grupo: v.grupo, logo: v.logo));
  }

  /// Abre o último canal com as lições do player, mesmo a quem já as viu.
  Future<void> _experimentarNumCanal() async {
    final (l, c) = _ultimoCanal!;
    _p
      ..dicas = true
      ..armarDicas(const [Dica.player]);
    await widget.verCanal(context, widget.biblioteca, widget.area, l, c);
  }

  String get _tituloPagina => _guia ? _tema?.titulo ?? tr('Aprender a usar') : _cat.titulo;

  /// O que muda a página: cada um entra a deslizar.
  Object get _chavePagina => (_cat, _guia, _tema);

  Widget _painel(Widget child) => Focus(
        focusNode: _focoPainel,
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _teclaPainel,
        child: child,
      );

  /// Uma categoria na lista: o ícone, o nome e o que está escolhido nela.
  Widget _linhaCategoria(CategoriaDefinicoes c, OpcoesDefinicoes o, {required bool largo}) {
    final ativa = largo && c == _cat && _q.isEmpty;
    final tv = ecraTv(context);
    final raio = BorderRadius.circular(largo ? 15 : Tokens.raioCartao);
    return RealceFoco(
      raio: largo ? 15 : Tokens.raioCartao,
      construir: (context, aoMudarFoco) => Semantics(
        selected: largo ? ativa : null,
        child: Material(
          color: ativa ? Tokens.filtroEscolhido : Colors.transparent,
          borderRadius: raio,
          child: InkWell(
            key: ValueKey('categoria-${c.name}'),
            focusNode: _focosCat[c.index],
            borderRadius: raio,
            hoverColor: const Color(0x0DFFFFFF),
            onFocusChange: (f) {
              aoMudarFoco(f);
              if (f && largo) _escolher(c);
            },
            onTap: () {
              // com «Aprender a usar» aberto, volta às opções dela
              if (largo && c == _cat && _guia) setState(() => _guia = false);
              _escolher(c, abrir: !largo);
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: largo ? 58 : 66),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: largo ? 10 : 14, vertical: Tokens.e8),
                child: Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                        color: ativa ? const Color(0x29FFFFFF) : const Color(0x1F8EC5FF),
                        borderRadius: BorderRadius.circular(11)),
                    child: Icon(c.icone, size: 21, color: ativa ? Tokens.texto : Tokens.anelFoco),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.titulo,
                            style: TextStyle(
                                fontSize: tv ? 18 : 15.5, fontWeight: FontWeight.w600, color: Tokens.texto)),
                        Text(o.resumo(c),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: tv ? 15 : 13.5,
                                color: ativa ? const Color(0xFFCFE0FF) : Tokens.texto2)),
                      ],
                    ),
                  ),
                  if (!largo) const Icon(Icons.chevron_right_rounded, color: Tokens.texto2),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _colunaCategorias(OpcoesDefinicoes o) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _teclaCategorias,
        child: ListView(
          padding: EdgeInsets.fromLTRB(Tokens.e24, Tokens.e24, Tokens.e12, Tokens.e24 + margemFundo(context)),
          children: [
            Semantics(header: true, child: Text(tr('Definições'), style: _estiloTitulo(context))),
            _campoPesquisa(),
            for (final c in o.categorias)
              Padding(
                padding: EdgeInsets.only(top: c == CategoriaDefinicoes.avancado ? 14 : 3),
                child: _linhaCategoria(c, o, largo: true),
              ),
          ],
        ),
      );

  Widget _largo(OpcoesDefinicoes o) => Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: ecraTv(context) ? 350 : 318, child: _colunaCategorias(o)),
        Expanded(
          child: EntradaDeLado(
            chave: _q.isEmpty ? _chavePagina : 'pesquisa',
            sentido: 1,
            deBaixo: true,
            child: _painel(ListView(
              key: ValueKey(_q.isEmpty ? _chavePagina : _q),
              padding: EdgeInsets.fromLTRB(Tokens.e24, Tokens.e24, Tokens.e32, Tokens.e32 + margemFundo(context)),
              children: [
                for (final w in _pagina(context, o))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(width: 760, child: w),
                  ),
              ],
            )),
          ),
        ),
      ]);

  Widget _listaTelemovel(OpcoesDefinicoes o) => _painel(ListView(
        key: const PageStorageKey('definicoes'),
        padding: EdgeInsets.fromLTRB(Tokens.e16, Tokens.e16, Tokens.e16, Tokens.e16 + margemFundo(context)),
        children: [
          Semantics(header: true, child: Text(tr('Definições'), style: _estiloTitulo(context))),
          _campoPesquisa(),
          if (_q.isNotEmpty)
            ..._resultados(context, o)
          else ...[
            CartaoAprender(
                key: const ValueKey('cartao-aprender'),
                icone: Icons.menu_book_rounded,
                titulo: tr('Aprender a usar'),
                texto: tr('Os gestos e os botões, tema a tema.'),
                cor: Tokens.filtroEscolhido,
                seta: true,
                focusNode: _focoAprender,
                aoCarregar: _abrirGuia),
            const SizedBox(height: 14),
            CaixaDefinicoes([
              for (final c in o.categorias)
                if (c != CategoriaDefinicoes.avancado) _linhaCategoria(c, o, largo: false),
            ]),
            const SizedBox(height: 14),
            CaixaDefinicoes([_linhaCategoria(CategoriaDefinicoes.avancado, o, largo: false)]),
          ],
        ],
      ));

  Widget _paginaTelemovel(OpcoesDefinicoes o) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Tokens.e8, Tokens.e8, Tokens.e16, 0),
          child: Row(children: [
            IconButton(
                focusNode: _focoVoltarGuia,
                onPressed: _guia ? _voltarNoGuia : _fechar,
                tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back)),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(_tituloPagina,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: _estiloTitulo(context).copyWith(fontSize: 22)),
              ),
            ),
          ]),
        ),
        Expanded(
          child: _painel(ListView(
            key: ValueKey(_chavePagina),
            padding: EdgeInsets.fromLTRB(Tokens.e16, 0, Tokens.e16, Tokens.e16 + margemFundo(context)),
            children: _pagina(context, o, titulo: false),
          )),
        ),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: ListenableBuilder(
          listenable: _fonte.ouvir,
          builder: (context, _) {
            final o = _opcoes;
            return LayoutBuilder(builder: (context, c) {
              _estreito = c.maxWidth < _larguraDuasColunas;
              if (!_estreito) return _largo(o);
              return EntradaDeLado(
                chave: _aberta ? _chavePagina : false,
                sentido: _sentido,
                child: _aberta ? _paginaTelemovel(o) : _listaTelemovel(o),
              );
            });
          },
        ),
      );
}
