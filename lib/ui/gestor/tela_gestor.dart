import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../modelo/canal.dart' show semAcentos;
import '../../modelo/conta.dart';
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../avanca_com_o_tempo.dart';
import '../campo_tv.dart';
import '../conteudo/opcoes_conteudo.dart' show OkMantido;
import '../design/barra_teclas.dart';
import '../design/design.dart';
import '../navegacao_blocos.dart';
import '../poupanca_dados.dart';
import '../principal/tela_principal.dart';
import 'acoes_gestor.dart';
import 'cartao_rotina.dart';
import 'como_verificar.dart';
import 'fontes.dart';
import 'juntar.dart';
import 'linha_gestor.dart';
import 'painel_atividade.dart';
import 'textos_gestor.dart';
import 'ver_ja.dart';

export 'acoes_gestor.dart' show guardarNoAparelho;

/// O Gestor, num só ecrã: o cartão de «Atualizar tudo», juntar listas, os filtros com os totais, as
/// listas e, sempre presa em baixo, a barra do que se pode fazer às marcadas (ou, sem marcadas, às do
/// filtro).
///
/// Comando: CIMA/BAIXO percorrem as zonas e as linhas; numa linha OK marca, DIREITA vai à barra (onde
/// ESQUERDA ou CIMA voltam à mesma linha) e Menu ou OK mantido abrem as ações dessa lista. Voltar sobe
/// um nível: da barra à linha, da lista ao cartão, do cartão para fora.
class TelaGestor extends StatefulWidget {
  const TelaGestor({super.key, required this.biblioteca, required this.area, required this.servico,
      required this.tarefas, required this.rotina, this.preferencias, this.guardar = guardarNoAparelho, this.agora,
      this.verCanal = verCanalJa});

  /// Abre um canal de «Ver já» (injetável para os testes).
  final VerCanalJa verCanal;

  /// As listas de Ver TV (recebem os envios).
  final Biblioteca biblioteca;
  final AreaGestor area;

  /// Grava os resultados no Gestor.
  final ServicoVerificacao servico;

  /// O trabalho longo que corre fora dos ecrãs.
  final ServicoTarefas tarefas;
  final Rotina rotina;

  /// Por omissão, as da app.
  final Preferencias? preferencias;

  /// Guarda o ficheiro exportado (injetável para os testes; por omissão, a janela do sistema).
  final GuardarFicheiro guardar;

  /// O relógio dos «há 5 min» (trocável nos testes).
  final DateTime Function()? agora;

  @override
  State<TelaGestor> createState() => _TelaGestorState();
}

enum _Acao { verificar, cancelar, enviar, guardar, remover }

class _TelaGestorState extends State<TelaGestor> with AvancaComOTempo {
  late var _acoes = _criarAcoes();

  /// O filtro (null = todas) e a pesquisa.
  EstadoLista? _filtro;
  final _pesquisa = TextEditingController();
  final _marcadas = <String>{};

  static const _filtros = <(EstadoLista?, String, String)>[
    (null, 'Todas', ''),
    (EstadoLista.funciona, 'Funcionam', 'funcionam'),
    (EstadoLista.inconclusiva, 'Inconclusivas', 'inconclusivas'),
    (EstadoLista.naoFunciona, 'Não funcionam', 'não funcionam'),
    (EstadoLista.porVerificar, 'Por verificar', 'por verificar'),
  ];

  final _cartao = GlobalKey<CartaoRotinaState>();
  final _rolar = ScrollController();

  /// As zonas, de cima para baixo.
  static FocusNode _zona(String nome) => FocusNode(debugLabel: nome, canRequestFocus: false, skipTraversal: true);
  final _zCartao = _zona('Cartão'), _zVerJa = _zona('Ver já'), _zJuntar = _zona('Juntar'), _zCabecalho = _zona('Cabeçalho');
  final _zFiltros = _zona('Filtros'), _zLinhas = _zona('Listas'), _zBarra = _zona('Barra');
  late final _zonas = [_zCartao, _zVerJa, _zJuntar, _zCabecalho, _zFiltros, _zLinhas, _zBarra];

  final _focosFiltros = [for (final (_, t, _) in _filtros) FocusNode(debugLabel: 'Filtro $t')];
  final _focoPesquisa = FocusNode(debugLabel: 'Procurar nas listas');
  final _focosLinhas = <String, FocusNode>{};

  /// A última linha com o foco (a barra devolve-lho) e a ordem em que as linhas estavam.
  String? _linha;
  List<String> _ordem = const [];

  /// Com o foco numa linha, as que se veem não mudam de sítio nem saem quando chega um resultado.
  List<String>? _congeladas;

  VoidCallback? _tirarVoltar, _tirarEntrada;

  AreaGestor get _g => widget.area;
  ServicoVerificacao get _s => widget.servico;
  Rotina get _r => widget.rotina;
  Preferencias get _p => widget.preferencias ?? Preferencias.atual;
  DateTime get _agora => (widget.agora ?? DateTime.now)();

  AcoesGestor _criarAcoes() => AcoesGestor(
      biblioteca: widget.biblioteca,
      area: widget.area,
      servico: widget.servico,
      tarefas: widget.tarefas,
      rotina: widget.rotina,
      preferencias: widget.preferencias,
      guardar: widget.guardar);

  @override
  void didUpdateWidget(TelaGestor antigo) {
    super.didUpdateWidget(antigo);
    _acoes = _criarAcoes();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tirarVoltar ??= TelaPrincipal.aoVoltar(context, _voltar);
    _tirarEntrada ??= TelaPrincipal.aoEntrar(context, () => _cartao.currentState?.focarPrincipal());
  }

  @override
  void dispose() {
    _tirarVoltar?.call();
    _tirarEntrada?.call();
    _pesquisa.dispose();
    _rolar.dispose();
    for (final f in [..._zonas, ..._focosFiltros, _focoPesquisa, ..._focosLinhas.values]) {
      f.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- as listas

  FocusNode _focoLinha(String id) => _focosLinhas.putIfAbsent(id, () => FocusNode(debugLabel: 'Linha'));

  bool _serve(Lista l) {
    if (_filtro != null && estadoDe(l) != _filtro) return false;
    final q = semAcentos(_pesquisa.text.trim());
    return q.isEmpty || semAcentos('${nomeNoGestor(l)} ${l.nome} ${l.origem?.nome ?? ''}').contains(q);
  }

  /// As do filtro e da pesquisa.
  List<Lista> _doFiltro() => [for (final l in _g.listas) if (_serve(l)) l];

  /// As linhas à vista: as do filtro ou, com o foco nelas, as que lá estavam (e as novas no fim).
  List<Lista> _visiveis() {
    final c = _congeladas;
    if (c == null) return _doFiltro();
    final ficam = c.toSet();
    return [for (final id in c) ?_g.porId(id), for (final l in _doFiltro()) if (!ficam.contains(l.id)) l];
  }

  /// Onde caem as ações da barra: nas marcadas ou, sem nenhuma, nas do filtro.
  List<Lista> _alvo() => _marcadas.isEmpty ? _doFiltro() : [for (final l in _g.listas) if (_marcadas.contains(l.id)) l];

  String _textoAlvo() {
    if (_marcadas.isNotEmpty) {
      final fora = [for (final l in _g.listas) if (_marcadas.contains(l.id) && !_serve(l)) l].length;
      final n = _marcadas.length;
      if (fora > 0) return tr('{0} marcadas, {1} fora deste filtro', [n, fora]);
      return n == 1 ? tr('1 lista marcada') : tr('{0} listas marcadas', [n]);
    }
    final n = _doFiltro().length;
    if (n == 0) return tr('Nenhuma lista aqui. Muda de filtro ou marca listas para usar estas ações.');
    if (_pesquisa.text.trim().isNotEmpty) return n == 1 ? tr('1 lista encontrada') : tr('{0} listas encontradas', [n]);
    if (_filtro == null) return n == 1 ? tr('A única lista') : tr('Todas as {0} listas', [n]);
    return '${nListas(n)}: ${tr(_filtros.firstWhere((f) => f.$1 == _filtro).$3)}';
  }

  void _marcar(Lista l) => setState(() => _marcadas.remove(l.id) ? null : _marcadas.add(l.id));

  /// «Marcar todas»: as do filtro e da pesquisa. Com todas marcadas, desmarca tudo.
  void _marcarTodas() {
    final ids = {for (final l in _doFiltro()) l.id};
    setState(() => ids.isNotEmpty && _marcadas.containsAll(ids) ? _marcadas.clear() : _marcadas.addAll(ids));
  }

  void _filtrar(EstadoLista? f) => setState(() {
        _filtro = f;
        _congeladas = null;
      });

  // ---------------------------------------------------------------- ações

  Future<void> _atualizarTudo() async {
    if (_r.aCorrer || _r.semFontes) return;
    // pergunta-se uma vez, antes de procurar
    if (!await PoupancaDados.atual.autorizar(context, AcaoDados.verificacao, quantas: 0)) return;
    unawaited(_r.atualizarTudo());
  }

  Future<void> _agir(AcaoRotina a) async {
    switch (a) {
      case AcaoRotina.fontes:
        if (await abrirFontes(context, rotina: _r, preferencias: _p) && mounted) await _atualizarTudo();
      case AcaoRotina.detalhes:
        await abrirPainelAtividade(context, servico: _s, tarefas: widget.tarefas, rotina: _r);
      case AcaoRotina.parar:
        _r.aCorrer ? _r.parar() : _s.parar();
      case AcaoRotina.atualizar:
        await _atualizarTudo();
      case AcaoRotina.continuar:
        await _r.continuar();
      case AcaoRotina.resto:
        await _r.verificarResto();
      case AcaoRotina.continuarJa:
        _s.retomar();
      case AcaoRotina.tirarFalhadas:
        await _acoes.tirarFalhadas(context);
      case AcaoRotina.enviarBoas:
        _acoes.enviarJa(context, boasPorEnviar(_r, _s));
      case AcaoRotina.verTv:
        TelaPrincipal.irPara(context, Seccao.verTv);
    }
  }

  Future<void> _fazer(_Acao a, List<Lista> listas) async {
    if (listas.isEmpty) return;
    switch (a) {
      case _Acao.verificar:
        await _acoes.verificar(context, listas);
      case _Acao.cancelar:
        for (final l in listas) {
          _s.cancelar(l.id);
        }
      case _Acao.enviar:
        await _acoes.enviar(context, listas);
      case _Acao.guardar:
        await _acoes.exportar(context, listas);
      case _Acao.remover:
        await _acoes.remover(context, listas);
    }
  }

  static (IconData, String) _rotulo(_Acao a) => switch (a) {
        _Acao.verificar => (Icons.fact_check_outlined, tr('Verificar')),
        _Acao.cancelar => (Icons.close_rounded, tr('Cancelar esta verificação')),
        _Acao.enviar => (Icons.live_tv_rounded, tr('Enviar para Ver TV')),
        _Acao.guardar => (Icons.save_alt_rounded, tr('Guardar em ficheiro')),
        _Acao.remover => (Icons.delete_outline_rounded, tr('Remover')),
      };

  Future<void> _menuLinha(Lista l) async {
    final a = await escolherAcao<_Acao>(
      context,
      titulo: nomeNoGestor(l),
      explicacao: [
        [estadoDe(l).rotulo, detalheEstado(l, _agora)].where((t) => t.isNotEmpty).join(' · '),
        textoOrigem(l.origem, _agora),
        ...canaisTestados(l),
      ].where((t) => t.isNotEmpty).join('\n'),
      acoes: [
        for (final a in [_s.aVerificar(l.id) ? _Acao.cancelar : _Acao.verificar, _Acao.enviar, _Acao.guardar, _Acao.remover])
          AcaoMenu(a, _rotulo(a).$1, _rotulo(a).$2, perigo: a == _Acao.remover),
      ],
    );
    if (a != null && mounted) await _fazer(a, [l]);
  }

  // ---------------------------------------------------------------- comando e teclado

  bool _em(FocusNode zona) => FocusManager.instance.primaryFocus?.ancestors.contains(zona) ?? false;

  /// (sem listas não há filtros: o cartão)
  void _focarFiltro() => _g.listas.isEmpty
      ? _focarCartao()
      : _focar(_focosFiltros[_filtros.indexWhere((f) => f.$1 == _filtro)]);

  void _focar(FocusNode f) => pedirFocoSuave(f,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);

  void _focarCartao() {
    if (_rolar.hasClients) {
      andarSuave(_rolar.position, 0);
    }
    _cartao.currentState?.focarPrincipal();
  }

  /// Da barra: à linha de onde se veio, ou ao filtro se já não há linhas.
  void _voltarALinha() {
    final id = _linha;
    final no = id == null ? null : _focosLinhas[id];
    if (no != null && no.context != null) return no.requestFocus();
    final primeira = controlosDe(_zLinhas).firstOrNull;
    primeira != null ? _focar(primeira) : _focarFiltro();
  }

  KeyEventResult _tecla(KeyEvent e) {
    if (e is KeyUpEvent || focoAEscrever()) return KeyEventResult.ignored;
    final k = e.logicalKey;
    KeyEventResult feito(void Function() f) {
      f();
      return KeyEventResult.handled;
    }

    final ctrl = HardwareKeyboard.instance.isControlPressed;
    if (ctrl && k == LogicalKeyboardKey.keyF && _g.listas.isNotEmpty) return feito(_focoPesquisa.requestFocus);
    if (ctrl && k == LogicalKeyboardKey.keyA) return feito(_marcarTodas);
    if (k == LogicalKeyboardKey.f5) return feito(() => unawaited(_atualizarTudo()));
    if (k == LogicalKeyboardKey.delete) return feito(() => unawaited(_fazer(_Acao.remover, _alvo())));
    if (_em(_zLinhas)) {
      final l = _linha == null ? null : _g.porId(_linha!);
      if (k == LogicalKeyboardKey.contextMenu && e is KeyDownEvent && l != null) {
        return feito(() => unawaited(_menuLinha(l)));
      }
      if (k == LogicalKeyboardKey.arrowRight) {
        final b = controlosDe(_zBarra).firstOrNull;
        return b == null ? KeyEventResult.handled : feito(b.requestFocus);
      }
      if (k == LogicalKeyboardKey.arrowUp && _ordem.isNotEmpty && _linha == _ordem.first) return feito(_focarFiltro);
    } else if (_em(_zBarra)) {
      final primeiro = controlosDe(_zBarra).firstOrNull?.hasPrimaryFocus ?? false;
      if (k == LogicalKeyboardKey.arrowUp || (k == LogicalKeyboardKey.arrowLeft && primeiro)) {
        return feito(_voltarALinha);
      }
    } else if (_em(_zJuntar) && k == LogicalKeyboardKey.arrowDown && _g.listas.isNotEmpty && !ecraTelemovel(context)) {
      return feito(_focarFiltro);
    }
    return moverEntreBlocos(_zonas, e);
  }

  /// Voltar sobe um nível; false = já está no de cima (a casca trata). Só com o comando ou o teclado:
  /// ao toque não há foco à vista.
  bool _voltar() {
    if (focoAEscrever()) return true; // o Voltar só fecha o teclado (é o CampoTv que o trata)
    if (FocusManager.instance.highlightMode != FocusHighlightMode.traditional) return false;
    if (_em(_zBarra)) {
      _voltarALinha();
      return true;
    }
    if (_em(_zLinhas) || _em(_zFiltros) || _em(_zCabecalho) || _em(_zJuntar) || _em(_zVerJa)) {
      _focarCartao();
      return true;
    }
    return false;
  }

  /// A linha com o foco saiu (removida, por exemplo): o foco passa à que ficou no lugar dela; sem
  /// linhas, ao filtro. E a barra sem nada a que se aplicar larga o foco para o filtro.
  void _vigiarFoco(List<Lista> visiveis, bool semAlvo) {
    final id = _linha;
    final antes = _ordem;
    _ordem = [for (final l in visiveis) l.id];
    final linhaSaiu = id != null && !_ordem.contains(id);
    final tinhaFoco = linhaSaiu && (_focosLinhas[id]?.hasPrimaryFocus ?? false);
    final i = linhaSaiu ? antes.indexOf(id) : 0;
    if (linhaSaiu) _linha = _ordem.isEmpty ? null : _ordem[i.clamp(0, _ordem.length - 1)];
    final barraVazia = semAlvo && _em(_zBarra);
    if (!tinhaFoco && !barraVazia) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l = _linha;
      if (barraVazia || l == null) return _focarFiltro();
      _focoLinha(l).requestFocus();
    });
  }

  // ---------------------------------------------------------------- construção

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: (_, e) => _tecla(e),
        child: ListenableBuilder(
          listenable: Listenable.merge([_g, _s, widget.biblioteca, _pesquisa]),
          builder: (context, _) {
            _marcadas.removeWhere((id) => _g.porId(id) == null);
            final telemovel = ecraTelemovel(context);
            final visiveis = _visiveis();
            final alvo = _alvo();
            _vigiarFoco(visiveis, alvo.isEmpty);
            final margem = telemovel ? Tokens.e12 : Tokens.e24;
            Widget zona(FocusNode n, Widget filho) =>
                Focus(focusNode: n, includeSemantics: false, child: filho);
            Widget caixa(FocusNode n, Widget filho, {double cima = Tokens.e16}) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, cima, margem, 0),
                  sliver: SliverToBoxAdapter(child: zona(n, filho)),
                );
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: CustomScrollView(controller: _rolar, slivers: [
                  caixa(
                    _zCartao,
                    CartaoRotina(
                      key: _cartao,
                      rotina: _r,
                      servico: _s,
                      tarefas: widget.tarefas,
                      preferencias: _p,
                      aoAgir: (a) => unawaited(_agir(a)),
                    ),
                    cima: telemovel ? Tokens.e12 : Tokens.e24,
                  ),
                  SliverToBoxAdapter(
                    child: zona(
                      _zVerJa,
                      VerJa(
                        rotina: _r,
                        margem: margem,
                        aoVer: (l, c) => unawaited(widget.verCanal(context, widget.biblioteca, l, c)),
                        aoVerTodas: () => TelaPrincipal.irPara(context, Seccao.verTv),
                      ),
                    ),
                  ),
                  caixa(_zJuntar, _juntar(telemovel)),
                  // sem listas não há o que procurar, filtrar ou enviar: só o começo
                  if (_g.listas.isNotEmpty) ...[
                    caixa(_zCabecalho, _cabecalho(telemovel), cima: Tokens.e24),
                    caixa(_zFiltros, _filtrosUi(), cima: Tokens.e12),
                  ],
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margem - Tokens.e4, Tokens.e8, margem - Tokens.e4,
                        Tokens.e16 + (_g.listas.isEmpty ? margemFundo(context) : 0)),
                    sliver: zona(_zLinhas, _linhas(visiveis)),
                  ),
                ]),
              ),
              if (_g.listas.isNotEmpty) zona(
                _zBarra,
                LayoutBuilder(builder: (context, caixa) {
                  // a letra do sistema conta: com ela grande, a barra passa à forma do telemóvel
                  final largura = caixa.maxWidth / MediaQuery.textScalerOf(context).scale(1);
                  return _barra(alvo, telemovel || largura < 770, curta: largura < 1000);
                }),
              ),
              if (ecraTv(context) && _g.listas.isNotEmpty)
                const BarraTeclas([('OK', 'marcar'), ('→', 'ações'), ('Menu', 'ações desta lista'), ('Voltar', 'subir')]),
            ]);
          },
        ),
      );

  static const _titulo = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Tokens.texto);

  /// As cinco origens, todas à vista: numa linha ou, no telemóvel, duas por linha.
  Widget _juntar(bool telemovel) {
    Widget botao(OrigemJuntar o) => OutlinedButton.icon(
          key: ValueKey(o),
          onPressed: () => unawaited(abrirJuntar(context, _acoes, o)),
          style: OutlinedButton.styleFrom(
            backgroundColor: Tokens.cartao,
            minimumSize: Size(0, telemovel ? 52 : 44),
            padding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
          ),
          icon: Icon(o.icone, size: 20, color: Tokens.anelFoco),
          label: Text(o.rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        );
    const todas = OrigemJuntar.values;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('Juntar listas'), style: _titulo),
      const SizedBox(height: Tokens.e8),
      if (telemovel)
        for (var i = 0; i < todas.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Tokens.e8),
            child: Row(children: [
              Expanded(child: botao(todas[i])),
              if (i + 1 < todas.length) ...[
                const SizedBox(width: Tokens.e8),
                Expanded(child: botao(todas[i + 1])),
              ],
            ]),
          )
      else
        Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [for (final o in todas) botao(o)]),
    ]);
  }

  Widget _cabecalho(bool telemovel) {
    final vis = _doFiltro();
    final todas = vis.isNotEmpty && vis.every((l) => _marcadas.contains(l.id));
    final pc = mostrarDicasComando(context) && !ecraTv(context);
    Widget comAtalho(String dica, Widget b) => pc ? Tooltip(message: dica, child: b) : b;
    final procurar = CampoTv(
      controller: _pesquisa,
      focusNode: _focoPesquisa,
      onChanged: (_) => _congeladas = null,
      decoration: InputDecoration(
        hintText: pc ? tr('Procurar nas listas (Ctrl+F)') : tr('Procurar nas listas'),
        prefixIcon: const Icon(Icons.search, size: 20),
        contentPadding: EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: telemovel ? 14 : 11),
        suffixIcon: _pesquisa.text.isEmpty
            ? null
            : ExcludeFocus(
                child: IconButton(
                  tooltip: tr('Limpar a pesquisa'),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: _pesquisa.clear,
                ),
              ),
      ),
    );
    final marcar = comAtalho(
      tr('As deste filtro (Ctrl+A)'),
      TextButton.icon(
        key: const Key('marcar-todas'),
        onPressed: _marcarTodas,
        icon: Icon(todas ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, size: 20),
        label: Text(todas ? tr('Desmarcar todas') : tr('Marcar todas')),
      ),
    );
    final como = TextButton.icon(
      key: const Key('como-verificar'),
      onPressed: () => unawaited(abrirComoVerificar(context, _p, widget.biblioteca)),
      icon: const Icon(Icons.tune_rounded, size: 20),
      label: Text(tr('Como verificar')),
    );
    final titulo = Text(tr('As minhas listas'), style: _titulo);
    Widget empilhado() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        titulo,
        const SizedBox(height: Tokens.e8),
        procurar,
        Wrap(alignment: WrapAlignment.spaceBetween, children: [marcar, como]),
      ]);
    if (telemovel) return empilhado();
    return LayoutBuilder(
      // (numa janela estreita, ou com a letra grande, também não cabem lado a lado)
      builder: (context, caixa) => caixa.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 560
          ? empilhado()
          : Row(children: [
        if (caixa.maxWidth >= 680) Expanded(child: titulo) else const Spacer(),
        SizedBox(width: caixa.maxWidth >= 900 ? 280 : 220, child: procurar),
        const SizedBox(width: Tokens.e8),
        marcar,
        como,
      ]),
    );
  }

  Widget _filtrosUi() {
    final contas = <EstadoLista, int>{};
    for (final l in _g.listas) {
      contas.update(estadoDe(l), (n) => n + 1, ifAbsent: () => 1);
    }
    // só estes deslizam para o lado, no telemóvel
    return FilaEsbatida(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: FiltrosDeslizantes(escolhido: _filtros.indexWhere((f) => f.$1 == _filtro), chips: [
          for (final (i, (e, nome, _)) in _filtros.indexed)
            ChoiceChip(
              key: ValueKey('filtro-$nome'),
              focusNode: _focosFiltros[i],
              avatar: e == null ? null : Icon(e.icone, size: 16, color: e.cor),
              label: Text('${tr(nome)} ${e == null ? _g.listas.length : contas[e] ?? 0}'),
              selected: _filtro == e,
              onSelected: (_) => _filtrar(e),
            ),
        ]),
      ),
    );
  }

  Widget _linhas(List<Lista> visiveis) {
    if (visiveis.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.e4, vertical: Tokens.e24),
          child: Text(
              _g.listas.isEmpty
                  ? tr('Ainda não há listas aqui. Usa «Atualizar tudo», ou junta-as com um dos botões acima.')
                  : tr('Nenhuma lista com este filtro.'),
              style: const TextStyle(color: Tokens.texto2)),
        ),
      );
    }
    final agora = _agora;
    final emVerTv = {for (final l in widget.biblioteca.listas) chave(l.conta)};
    return SliverList.builder(
      itemCount: visiveis.length,
      itemBuilder: (_, i) {
        final l = visiveis[i];
        return OkMantido(
          key: ValueKey(l.id),
          aoCarregar: () => _marcar(l),
          aoManter: () => unawaited(_menuLinha(l)),
          child: LinhaGestor(
            lista: l,
            marcada: _marcadas.contains(l.id),
            emVerTv: emVerTv.contains(chave(l.conta)),
            agora: agora,
            passo: _s.passos[l.id],
            focusNode: _focoLinha(l.id),
            aoMarcar: () => _marcar(l),
            aoMenu: () => unawaited(_menuLinha(l)),
            aoCancelar: () => _s.cancelar(l.id),
            aoFocar: (f) => _focouLinha(l.id, f),
          ),
        );
      },
    );
  }

  void _focouLinha(String id, bool f) {
    if (f) {
      _linha = id;
      _congeladas ??= [for (final l in _doFiltro()) l.id];
      return;
    }
    // depois de o foco assentar: se saiu das linhas, a lista volta a seguir o filtro
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _congeladas != null && !_em(_zLinhas)) setState(() => _congeladas = null);
    });
  }

  /// A barra presa em baixo: a que listas se aplica e as quatro ações.
  Widget _barra(List<Lista> alvo, bool telemovel, {required bool curta}) {
    final liga = alvo.isNotEmpty;
    final texto = Semantics(
      liveRegion: true,
      child: Text(_textoAlvo(),
          key: const Key('alvo'),
          maxLines: liga ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontWeight: FontWeight.w500, color: _marcadas.isEmpty ? Tokens.texto2 : Tokens.texto)),
    );
    void Function()? fazer(_Acao a) => liga ? () => unawaited(_fazer(a, _alvo())) : null;
    const acoes = [_Acao.verificar, _Acao.enviar, _Acao.guardar, _Acao.remover];
    // «Remover» à parte: um dedo (ou um clique) ao lado de «Guardar» não apaga listas
    Widget traco(double margem) => Container(
        key: const Key('traco-remover'),
        width: 1,
        height: 28,
        margin: EdgeInsets.symmetric(horizontal: margem),
        color: Tokens.bordaVidro);
    final Widget corpo;
    if (telemovel) {
      const curtos = ['Verificar', 'Enviar', 'Guardar', 'Remover'];
      corpo = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e8, Tokens.e16, 0), child: texto),
        Row(children: [
          for (final (i, a) in acoes.indexed) ...[
            if (a == _Acao.remover) traco(Tokens.e12),
            Expanded(
              child: TextButton(
                key: ValueKey('acao-${a.name}'),
                onPressed: fazer(a),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: Tokens.e4),
                  foregroundColor: a == _Acao.remover ? Tokens.mau : Tokens.texto,
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_rotulo(a).$1, size: 22),
                  const SizedBox(height: 2),
                  Text(tr(curtos[i]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      semanticsLabel: _rotulo(a).$2,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),
          ],
        ]),
      ]);
    } else {
      corpo = Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tokens.e24, vertical: 10),
        child: Row(children: [
          Expanded(child: texto),
          const SizedBox(width: Tokens.e12),
          for (final a in acoes) ...[
            if (a == _Acao.remover) Padding(padding: const EdgeInsets.only(left: Tokens.e8), child: traco(Tokens.e8)),
            Padding(
              padding: const EdgeInsets.only(left: Tokens.e8),
              child: a == _Acao.enviar
                  ? FilledButton.icon(
                      key: ValueKey('acao-${a.name}'),
                      onPressed: fazer(a),
                      style: _baixo,
                      icon: Icon(_rotulo(a).$1, size: 20),
                      label: Text(_rotulo(a).$2))
                  : TextButton.icon(
                      key: ValueKey('acao-${a.name}'),
                      onPressed: fazer(a),
                      style: _baixo.copyWith(
                          foregroundColor: a == _Acao.remover && liga ? const WidgetStatePropertyAll(Tokens.mau) : null),
                      icon: Icon(_rotulo(a).$1, size: 20),
                      label: Text(curta && a == _Acao.guardar ? tr('Guardar') : _rotulo(a).$2)),
            ),
          ],
        ]),
      );
    }
    return Material(
      color: Tokens.superficie,
      shape: const Border(top: BorderSide(color: Tokens.bordaVidro)),
      // o fundo da barra vai até ao fim do ecrã, por trás da barra das secções do telemóvel
      child: Padding(padding: EdgeInsets.only(bottom: margemFundo(context)), child: corpo),
    );
  }

  static final _baixo = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)));
}
