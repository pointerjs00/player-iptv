import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../gestor/motivos.dart';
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
import '../design/dica_ecra.dart';
import '../design/mensagens.dart';
import '../navegacao_blocos.dart';
import '../poupanca_dados.dart';
import '../principal/tela_principal.dart';
import '../realce_foco.dart';
import '../tema.dart' show temaChips;
import 'acoes_gestor.dart';
import 'avisos_juntos.dart';
import 'cartao_rotina.dart';
import 'como_verificar.dart';
import 'fontes.dart';
import 'juntar.dart';
import 'aos_poucos.dart';
import 'linha_gestor.dart';
import 'painel_atividade.dart';
import 'textos_gestor.dart';
import 'ver_ja.dart';

export 'acoes_gestor.dart' show guardarNoAparelho;

/// O Gestor, num só ecrã: o cartão de «Atualizar tudo», juntar listas, os filtros com os totais, as
/// listas e, sempre presa em baixo, a barra do que se pode fazer às marcadas (ou, sem marcadas, às do
/// filtro).
///
/// As listas vêm juntas por servidor (as dele abrem-se por baixo) ou uma a uma, em 3, 2 ou 1 colunas.
///
/// Comando: CIMA/BAIXO percorrem as zonas e as linhas; num servidor OK abre e ESQUERDA vai à caixa que
/// marca todas as dele; numa lista OK marca. No fim de qualquer linha, em todas as zonas, DIREITA vai à
/// barra: ESQUERDA volta ao sítio de onde se veio e CIMA às listas. Numa lista, Menu ou OK mantido abrem
/// as ações dela; no resto do ecrã, Menu é «Ir para…», com todas as zonas. Voltar sobe um nível: da
/// barra ao sítio de onde se veio, das listas aos filtros, dos filtros ao cartão, do cartão para fora.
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

/// Uma linha do que rola: um servidor, ou as listas que cabem lado a lado.
sealed class _Item {
  const _Item();
}

class _ItemGrupo extends _Item {
  const _ItemGrupo(this.grupo, this.aberto);
  final GrupoGestor grupo;
  final bool aberto;
}

class _ItemLinhas extends _Item {
  const _ItemLinhas(this.listas, {this.grupo, this.ultima = false, this.abertura});
  final List<Lista> listas;

  /// O servidor (null: uma a uma) e se são as últimas dele.
  final String? grupo;
  final bool ultima;

  /// A abrir ou a fechar agora.
  final Animation<double>? abertura;
}

/// Os destinos de «Ir para…».
enum _Destino { atualizar, verJa, juntar, procurar, filtros, listas, acoes }

enum _Acao { verificar, cancelar, enviar, guardar, remover }

class _TelaGestorState extends State<TelaGestor> with AvancaComOTempo, TickerProviderStateMixin {
  late var _acoes = _criarAcoes();

  /// Acabou enquanto se estava mais abaixo, com o cartão fora da vista: um aviso leva lá.
  late MomentoRotina _momento;

  void _aoMudarMomento() {
    final m = momentoDe(_r, _s), antes = _momento;
    _momento = m;
    if (m == antes || (m != MomentoRotina.fim && m != MomentoRotina.semNada)) return;
    if (antes != MomentoRotina.aVerificar && antes != MomentoRotina.aMao) return;
    if (!mounted || !_rolar.hasClients || _rolar.offset < 160) return;
    if (context.getInheritedWidgetOfExactType<SeccaoAtual>()?.seccao != Seccao.gestor) return;
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    final n = _r.funcionam;
    mostrarMensagem(
        context,
        '${tr('Verificação terminada')}: ${n == 0 ? tr('nenhuma lista funciona') : n == 1 ? tr('1 lista funciona') : tr('{0} listas funcionam', [n])}',
        tipo: n == 0 ? MensagemTipo.info : MensagemTipo.sucesso,
        acao: tr('Ver resultado'),
        aoAcao: () {
          if (mounted) _focarCartao();
        });
  }

  @override
  void initState() {
    super.initState();
    _momento = momentoDe(_r, _s);
    _r.addListener(_aoMudarMomento);
    _s.addListener(_aoMudarMomento);
  }

  /// O filtro (null = todas) e a pesquisa.
  EstadoLista? _filtro;
  final _pesquisa = TextEditingController();
  final _marcadas = <String>{};

  /// Só as que falharam por isto (escolhe-se nos Detalhes).
  Motivo? _motivo;

  /// Os servidores abertos; com uma pesquisa estão todos abertos, menos os que se fecharem.
  final _abertos = <String>{}, _fechadosNaPesquisa = <String>{};
  final _aberturas = <String, AnimationController>{};

  /// No frame em que uma abertura acaba entram as linhas que faltavam: também aos poucos.
  bool _acabouAgora = false;

  /// A ordem dos servidores, os com mais listas boas primeiro. Não muda durante uma verificação: nada
  /// foge debaixo do dedo.
  List<String> _servidores = const [];

  /// As chaves da primeira linha à vista: dela, CIMA vai aos filtros.
  Set<String> _primeiras = const {};

  /// Com centenas de listas a serem verificadas, o ecrã segue o serviço sem se refazer a cada passo.
  late final _avisos = AvisosJuntos(Listenable.merge([_g, _s, widget.biblioteca]),
      () => _g.listas.length > 60 ? const Duration(milliseconds: 120) : Duration.zero);

  static const _filtros = <(EstadoLista?, String)>[
    (null, 'Todas'),
    (EstadoLista.funciona, 'Funcionam'),
    (EstadoLista.inconclusiva, 'Inconclusivas'),
    (EstadoLista.naoFunciona, 'Não funcionam'),
    (EstadoLista.porVerificar, 'Por verificar'),
  ];

  final _cartao = GlobalKey<CartaoRotinaState>();
  final _rolar = ScrollController();

  /// As zonas, de cima para baixo.
  static FocusNode _zona(String nome) => FocusNode(debugLabel: nome, canRequestFocus: false, skipTraversal: true);
  final _zCartao = _zona('Cartão'), _zVerJa = _zona('Ver já'), _zJuntar = _zona('Juntar'), _zCabecalho = _zona('Cabeçalho');
  final _zDica = _zona('Dica'), _zFiltros = _zona('Filtros'), _zLinhas = _zona('Listas'), _zBarra = _zona('Barra');
  late final _zonas = [_zCartao, _zDica, _zVerJa, _zJuntar, _zCabecalho, _zFiltros, _zLinhas, _zBarra];

  final _focosFiltros = [for (final (_, t) in _filtros) FocusNode(debugLabel: 'Filtro $t')];
  final _focoMotivo = FocusNode(debugLabel: 'Filtro motivo');
  final _focoPesquisa = FocusNode(debugLabel: 'Procurar nas listas');
  final _focosLinhas = <String, FocusNode>{};

  /// A última linha com o foco (a barra devolve-lho) e a ordem em que as linhas estavam.
  String? _linha;
  List<String> _ordem = const [];

  /// De onde se veio para a barra, quando não foi das listas.
  FocusNode? _antesDaBarra;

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
    for (final (a, b) in [(antigo.rotina as Listenable, _r as Listenable), (antigo.servico, _s)]) {
      if (a == b) continue;
      a.removeListener(_aoMudarMomento);
      b.addListener(_aoMudarMomento);
    }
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
    _r.removeListener(_aoMudarMomento);
    _s.removeListener(_aoMudarMomento);
    _pesquisa.dispose();
    _rolar.dispose();
    _avisos.dispose();
    for (final c in _aberturas.values) {
      c.dispose();
    }
    for (final f in [..._zonas, ..._focosFiltros, _focoPesquisa, _focoMotivo, ..._focosLinhas.values]) {
      f.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- as listas

  /// O foco de uma lista (id), de um servidor («g:…») ou da caixa dele («c:…»).
  FocusNode _focoLinha(String id) => _focosLinhas.putIfAbsent(id, () => FocusNode(debugLabel: 'Linha'));

  bool get _porServidor => _p.gestorPorServidor;
  bool get _aProcurar => _pesquisa.text.trim().isNotEmpty;
  bool _aberto(String s) => _aProcurar ? !_fechadosNaPesquisa.contains(s) : _abertos.contains(s);

  void _abrirOuFechar(String s) {
    final abre = !_aberto(s);
    setState(() {
      if (_aProcurar) {
        abre ? _fechadosNaPesquisa.remove(s) : _fechadosNaPesquisa.add(s);
      } else {
        abre ? _abertos.add(s) : _abertos.remove(s);
      }
      if (semAnimacoes(context)) return;
      final c = _aberturas[s] ??= AnimationController(vsync: this, duration: Tokens.duracaoMedia, value: abre ? 0 : 1);
      void acabou() {
        if (_aberturas[s] == c) _aberturas.remove(s);
        c.dispose();
        if (!mounted) return;
        setState(() => _acabouAgora = true);
        WidgetsBinding.instance.addPostFrameCallback((_) => _acabouAgora = false);
      }

      (abre ? c.forward() : c.reverse()).then((_) => acabou());
    });
  }

  List<GrupoGestor> _grupos(List<Lista> visiveis) {
    final de = <String, List<Lista>>{};
    for (final l in visiveis) {
      (de[servidorDe(l)] ??= []).add(l);
    }
    final grupos = {for (final e in de.entries) e.key: GrupoGestor(e.key, e.value, _s.passos)};
    if (_servidores.isEmpty || (!_s.ocupado && _congeladas == null)) {
      final v = [...grupos.values];
      final lugar = {for (final (i, g) in v.indexed) g.servidor: i};
      v.sort((a, b) {
        final boas = b.funcionam.compareTo(a.funcionam);
        if (boas != 0) return boas;
        final n = b.listas.length.compareTo(a.listas.length);
        return n != 0 ? n : lugar[a.servidor]!.compareTo(lugar[b.servidor]!);
      });
      _servidores = [for (final g in v) g.servidor];
    } else {
      final ja = _servidores.toSet();
      _servidores = [..._servidores, for (final s in grupos.keys) if (!ja.contains(s)) s];
    }
    return [for (final s in _servidores) ?grupos[s]];
  }

  /// O que rola, linha a linha.
  List<_Item> _itens(List<Lista> visiveis, int colunas, int linhasNoEcra) {
    List<List<Lista>> partir(List<Lista> l, [int? maximo]) => [
          for (var i = 0; i < l.length && (maximo == null || i < maximo * colunas); i += colunas)
            l.sublist(i, i + colunas > l.length ? l.length : i + colunas),
        ];
    if (!_porServidor) return [for (final p in partir(visiveis)) _ItemLinhas(p)];
    final itens = <_Item>[];
    for (final g in _grupos(visiveis)) {
      final aberto = _aberto(g.servidor), c = _aberturas[g.servidor];
      itens.add(_ItemGrupo(g, aberto || c != null));
      if (!aberto && c == null) continue;
      // a abrir, só as que cabem no ecrã: as outras entram no fim, já fora da vista
      final partes = partir(g.listas, c == null ? null : linhasNoEcra);
      for (final (i, p) in partes.indexed) {
        itens.add(_ItemLinhas(p, grupo: g.servidor, ultima: i == partes.length - 1, abertura: c));
      }
    }
    return itens;
  }

  bool _serve(Lista l) =>
      (_filtro == null || estadoDe(l) == _filtro) && (_motivo == null || motivoDe(l) == _motivo) && _naPesquisa(l);

  bool _naPesquisa(Lista l) {
    final q = semAcentos(_pesquisa.text.trim());
    return q.isEmpty || semAcentos('${nomeNoGestor(l)} ${l.nome} ${nomeOrigem(l.origem)}').contains(q);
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

  /// Onde caem as ações da barra: nas marcadas, e só nelas.
  List<Lista> _alvo() => [for (final l in _g.listas) if (_marcadas.contains(l.id)) l];

  /// Sem nada marcado, a barra propõe um passo: enviar as boas à vista ou, sem nenhuma, verificar as
  /// que faltam.
  (_Acao, List<Lista>)? _sugestao() {
    final vistas = _doFiltro();
    List<Lista> em(EstadoLista e) => [for (final l in vistas) if (estadoDe(l) == e && !_s.aVerificar(l.id)) l];
    final boas = em(EstadoLista.funciona);
    if (boas.isNotEmpty) return (_Acao.enviar, boas);
    final faltam = em(EstadoLista.porVerificar);
    return faltam.isEmpty ? null : (_Acao.verificar, faltam);
  }

  String _textoAlvo() {
    if (_marcadas.isNotEmpty) {
      final fora = [for (final l in _g.listas) if (_marcadas.contains(l.id) && !_serve(l)) l].length;
      final n = _marcadas.length;
      if (fora > 0) return tr('{0} marcadas, {1} fora deste filtro', [n, fora]);
      return n == 1 ? tr('1 lista marcada') : tr('{0} listas marcadas', [n]);
    }
    return tr('Marca as listas que queres: por estado, por servidor ou uma a uma.');
  }

  void _marcar(Lista l) => setState(() => _marcadas.remove(l.id) ? null : _marcadas.add(l.id));

  void _marcarGrupo(GrupoGestor g) {
    final ids = {for (final l in g.listas) l.id};
    setState(() => _marcadas.containsAll(ids) ? _marcadas.removeAll(ids) : _marcadas.addAll(ids));
  }

  /// Marca estas (ou desmarca-as, se já estavam todas).
  void _marcarVarias(Iterable<Lista> listas) {
    final ids = {for (final l in listas) l.id};
    if (ids.isEmpty) return;
    setState(() => _marcadas.containsAll(ids) ? _marcadas.removeAll(ids) : _marcadas.addAll(ids));
  }

  /// As de um estado (null = todas) que servem a pesquisa: as que a caixa do filtro dele marca.
  List<Lista> _doEstado(EstadoLista? e) =>
      [for (final l in _g.listas) if ((e == null || estadoDe(l) == e) && _naPesquisa(l)) l];

  void _limparMarcas() => setState(_marcadas.clear);

  void _filtrar(EstadoLista? f) => setState(() {
        _filtro = f;
        _motivo = null;
        _congeladas = null;
      });

  /// O motivo, o servidor ou a fonte que se escolheu nos Detalhes: só essas listas, com elas à vista.
  void _verDosDetalhes(EscolhaDetalhes e) {
    setState(() {
      _filtro = null;
      _motivo = e.motivo;
      _congeladas = null;
      _fechadosNaPesquisa.clear();
    });
    _pesquisa.text = e.pesquisa ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = _zFiltros.context;
      if (c != null) {
        unawaited(Scrollable.ensureVisible(c,
            alignment: .1, duration: duracaoAnimada(context, Tokens.duracaoLenta), curve: Tokens.curva));
      }
      if (mostrarDicasComando(context)) (e.motivo != null ? _focoMotivo : _focosFiltros.first).requestFocus();
    });
  }

  // ---------------------------------------------------------------- ações

  /// As que funcionam, na lista por baixo (ainda não estão em Ver TV).
  void _verFuncionam() {
    _filtrar(EstadoLista.funciona);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _zFiltros.context;
      if (!mounted || c == null) return;
      unawaited(Scrollable.ensureVisible(c,
          alignment: .1, duration: duracaoAnimada(context, Tokens.duracaoLenta), curve: Tokens.curva));
      if (mostrarDicasComando(context)) _focosFiltros[_filtros.indexWhere((f) => f.$1 == EstadoLista.funciona)].requestFocus();
    });
  }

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
        final e = await abrirPainelAtividade(context, servico: _s, tarefas: widget.tarefas, rotina: _r);
        if (e != null && mounted) _verDosDetalhes(e);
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
        await _acoes.enviar(context, _r.porEnviar);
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

  /// As mesmas ações para todas as listas de um servidor.
  Future<void> _menuGrupo(GrupoGestor g) async {
    final aVerificar = g.listas.every((l) => _s.aVerificar(l.id));
    final a = await escolherAcao<_Acao>(
      context,
      titulo: '${g.servidor}, ${nListas(g.listas.length)}',
      explicacao: [
        for (final (m, n) in contarMotivos(g.listas)) '${m.texto}: $n',
      ].join('\n'),
      acoes: [
        for (final a in [aVerificar ? _Acao.cancelar : _Acao.verificar, _Acao.enviar, _Acao.guardar, _Acao.remover])
          AcaoMenu(a, _rotulo(a).$1, a == _Acao.cancelar ? tr('Cancelar estas verificações') : _rotulo(a).$2,
              perigo: a == _Acao.remover),
      ],
    );
    if (a != null && mounted) await _fazer(a, g.listas);
  }

  // ---------------------------------------------------------------- comando e teclado

  bool _em(FocusNode zona) => FocusManager.instance.primaryFocus?.ancestors.contains(zona) ?? false;

  /// (sem listas não há filtros: o cartão)
  void _focarFiltro() => _g.listas.isEmpty
      ? _focarCartao()
      : _focar(_motivo != null ? _focoMotivo : _focosFiltros[_filtros.indexWhere((f) => f.$1 == _filtro)]);

  /// O foco, e o ecrã até ele, esteja acima ou abaixo do que se vê.
  void _focar(FocusNode f) {
    pedirFocoSuave(f, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    if (f.context case final c?) mostrarSuave(c, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
  }

  void _focarCartao() {
    if (_rolar.hasClients) {
      andarSuave(_rolar.position, 0);
    }
    _cartao.currentState?.focarPrincipal();
  }

  /// A primeira linha: num servidor o nome dele (OK abre), não a caixa.
  FocusNode? get _primeiraLinha {
    final no = _ordem.isEmpty ? null : _focosLinhas[_ordem.first];
    return no?.context != null ? no : controlosDe(_zLinhas).firstOrNull;
  }

  /// À última linha com o foco (ou à primeira). Com as linhas longe demais para existirem já, desce-se
  /// até aos filtros e entra-se nelas quando aparecerem; sem linhas, fica-se nos filtros.
  void _irAsLinhas() {
    bool entrar() {
      final no = _linha == null ? null : _focosLinhas[_linha!];
      final alvo = no?.context != null ? no : _primeiraLinha;
      if (alvo != null) _focar(alvo);
      return alvo != null;
    }

    if (entrar()) return;
    _focarFiltro();
    void tentar(int vezes) => WidgetsBinding.instance.addPostFrameCallback((_) {
          // (quem carregou noutra tecla entretanto fica onde está)
          if (!mounted || !_em(_zFiltros) || entrar() || vezes == 0) return;
          tentar(vezes - 1);
        });
    if (_doFiltro().isNotEmpty) tentar(40);
  }

  /// Da barra: ao sítio de onde se veio.
  void _voltarDaBarra() {
    final antes = _antesDaBarra;
    if (antes?.context == null || !antes!.canRequestFocus) return _irAsLinhas();
    _focar(antes);
  }

  /// DIREITA no fim de uma linha: as ações. `de`: para onde ESQUERDA volta (null = às listas).
  void _irABarra([FocusNode? de]) {
    final b = controlosDe(_zBarra).firstOrNull;
    if (b == null) return;
    _antesDaBarra = de;
    b.requestFocus();
  }

  /// «Ir para…»: todas as zonas do ecrã, sem as percorrer.
  Future<void> _irPara() async {
    final comListas = _g.listas.isNotEmpty;
    final de = FocusManager.instance.primaryFocus;
    final d = await escolherAcao<_Destino>(context, titulo: tr('Ir para'), acoes: [
      AcaoMenu(_Destino.atualizar, Icons.autorenew_rounded, tr('Atualizar tudo')),
      if (controlosDe(_zVerJa).isNotEmpty) AcaoMenu(_Destino.verJa, Icons.play_arrow_rounded, tr('Ver já')),
      AcaoMenu(_Destino.juntar, Icons.add_rounded, tr('Juntar listas')),
      if (comListas) ...[
        AcaoMenu(_Destino.procurar, Icons.search_rounded, tr('Procurar nas listas')),
        AcaoMenu(_Destino.filtros, Icons.filter_list_rounded, tr('Filtros')),
        AcaoMenu(_Destino.listas, Icons.view_list_rounded, tr('As minhas listas')),
        AcaoMenu(_Destino.acoes, Icons.checklist_rounded, tr('Ações para as listas')),
      ],
    ]);
    if (d == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void zona(FocusNode z) {
        if (cantoDe(controlosDe(z)) case final f?) _focar(f);
      }

      switch (d) {
        case _Destino.atualizar:
          _focarCartao();
        case _Destino.verJa:
          zona(_zVerJa);
        case _Destino.juntar:
          zona(_zJuntar);
        case _Destino.procurar:
          _focar(_focoPesquisa);
        case _Destino.filtros:
          _focarFiltro();
        case _Destino.listas:
          _irAsLinhas();
        case _Destino.acoes:
          _irABarra(de);
      }
    });
    WidgetsBinding.instance.scheduleFrame();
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
    if (ctrl && k == LogicalKeyboardKey.keyA) return feito(() => _marcarVarias(_doFiltro()));
    if (k == LogicalKeyboardKey.f5) return feito(() => unawaited(_atualizarTudo()));
    if (k == LogicalKeyboardKey.delete) return feito(() => unawaited(_fazer(_Acao.remover, _alvo())));
    if (_em(_zLinhas)) {
      if (k == LogicalKeyboardKey.contextMenu && e is KeyDownEvent) {
        final l = _linha == null ? null : _g.porId(_linha!);
        if (l != null) return feito(() => unawaited(_menuLinha(l)));
        final g = [for (final i in _itensAVista) if (i is _ItemGrupo && 'g:${i.grupo.servidor}' == _linha) i.grupo].firstOrNull;
        if (g != null) return feito(() => unawaited(_menuGrupo(g)));
      }
      if (k == LogicalKeyboardKey.arrowRight && !_haAoLado()) return feito(_irABarra);
      if (k == LogicalKeyboardKey.arrowUp && _primeiras.contains(_linha)) return feito(_focarFiltro);
      if (_vizinhoDoServidor(k) case final f?) {
        return feito(() => pedirFocoSuave(f,
            alignmentPolicy: k == LogicalKeyboardKey.arrowDown
                ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                : ScrollPositionAlignmentPolicy.keepVisibleAtStart));
      }
    } else if (_em(_zBarra)) {
      final primeiro = controlosDe(_zBarra).firstOrNull?.hasPrimaryFocus ?? false;
      if (k == LogicalKeyboardKey.arrowUp) return feito(_irAsLinhas);
      if (k == LogicalKeyboardKey.arrowLeft && primeiro) return feito(_voltarDaBarra);
    }
    if (_em(_zFiltros) && k == LogicalKeyboardKey.arrowDown) {
      if (_primeiraLinha case final f?) return feito(() => _focar(f));
    }
    // do cabeçalho entra-se pelo nome do filtro escolhido, não pela caixa que marca
    if (k == LogicalKeyboardKey.arrowDown && _em(_zCabecalho)) {
      final base = FocusManager.instance.primaryFocus!.rect.bottom;
      if (!controlosDe(_zCabecalho).any((n) => n.rect.top >= base - 1)) return feito(_focarFiltro);
    }
    if (k == LogicalKeyboardKey.contextMenu && e is KeyDownEvent) return feito(() => unawaited(_irPara()));
    final foco = FocusManager.instance.primaryFocus;
    // (com a tecla presa pára-se no fim da linha)
    if (k == LogicalKeyboardKey.arrowRight && e is KeyDownEvent && foco != null) {
      final zona = _zonas.where(_em).firstOrNull;
      if (zona != null && zona != _zBarra && !haAoLadoDe(foco, controlosDe(zona))) return feito(() => _irABarra(foco));
    }
    return moverEntreBlocos(_zonas, e);
  }

  /// CIMA/BAIXO à entrada e à saída de um servidor: do nome dele à primeira lista, e das listas ao
  /// nome (nunca à caixa, que está mais perto das da esquerda).
  FocusNode? _vizinhoDoServidor(LogicalKeyboardKey k) {
    final baixo = k == LogicalKeyboardKey.arrowDown;
    if (!baixo && k != LogicalKeyboardKey.arrowUp) return null;
    final i = _itensAVista.indexWhere((x) => switch (x) {
          _ItemGrupo(:final grupo) => 'g:${grupo.servidor}' == _linha,
          _ItemLinhas(:final listas) => listas.any((l) => l.id == _linha),
        });
    final j = baixo ? i + 1 : i - 1;
    if (i < 0 || j < 0 || j >= _itensAVista.length) return null;
    final chave = switch ((_itensAVista[i], _itensAVista[j])) {
      (_, _ItemGrupo(:final grupo)) => 'g:${grupo.servidor}',
      (_ItemGrupo(), _ItemLinhas(:final listas)) => listas.first.id,
      _ => null,
    };
    final no = chave == null ? null : _focosLinhas[chave];
    return no?.context == null ? null : no;
  }

  /// Há outra lista (ou o corpo do servidor) à direita do foco?
  bool _haAoLado() {
    final f = FocusManager.instance.primaryFocus;
    if (f == null) return false;
    final r = f.rect;
    return controlosDe(_zLinhas).any((n) => (n.rect.center.dy - r.center.dy).abs() < 10 && n.rect.center.dx > r.right - 1);
  }

  /// Voltar sobe um nível; false = já está no de cima (a casca trata). Só com o comando ou o teclado:
  /// ao toque não há foco à vista.
  bool _voltar() {
    if (focoAEscrever()) return true; // o Voltar só fecha o teclado (é o CampoTv que o trata)
    if (FocusManager.instance.highlightMode != FocusHighlightMode.traditional) return false;
    if (_em(_zBarra)) {
      _voltarDaBarra();
      return true;
    }
    if (_em(_zLinhas)) {
      _focarFiltro();
      return true;
    }
    if (_em(_zFiltros) || _em(_zCabecalho) || _em(_zJuntar) || _em(_zVerJa) || _em(_zDica)) {
      _focarCartao();
      return true;
    }
    return false;
  }

  /// A linha com o foco saiu (removida, por exemplo): o foco passa à que ficou no lugar dela; sem
  /// linhas, ao filtro. E a barra sem nada a que se aplicar larga o foco para o filtro.
  void _vigiarFoco(List<_Item> itens, bool semAlvo) {
    final id = _linha;
    final antes = _ordem;
    List<String> chaves(_Item i) => switch (i) {
          _ItemGrupo(:final grupo) => ['g:${grupo.servidor}'],
          _ItemLinhas(:final listas) => [for (final l in listas) l.id],
        };
    _ordem = [for (final i in itens) ...chaves(i)];
    _primeiras = itens.isEmpty ? const {} : chaves(itens.first).toSet();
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
          listenable: Listenable.merge([_avisos, _pesquisa]),
          builder: (context, _) {
            _marcadas.removeWhere((id) => _g.porId(id) == null);
            final telemovel = ecraTelemovel(context);
            final visiveis = _visiveis();
            final alvo = _alvo();
            final ecra = MediaQuery.sizeOf(context);
            final margem = telemovel ? Tokens.e16 : Tokens.e24;
            Widget zona(FocusNode n, Widget filho) =>
                Focus(focusNode: n, includeSemantics: false, child: filho);
            Widget caixa(FocusNode n, Widget filho, {double cima = Tokens.e16}) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, cima, margem, 0),
                  sliver: SliverToBoxAdapter(child: zona(n, filho)),
                );
            return LayoutBuilder(builder: (context, espaco) {
              final colunas = telemovel
                  ? 1
                  : ecraTv(context)
                      ? 2
                      : ((espaco.maxWidth - 2 * margem) / (330 * fatorTexto(context))).floor().clamp(1, 5);
              final itens = _itens(visiveis, colunas,
                  (ecra.height / (LinhaGestor.alturaDe(context, noGrupo: true) + _entreLinhas)).ceil());
              _itensAVista = itens;
              _vigiarFoco(itens, alvo.isEmpty && _sugestao() == null);
              final comBarra = _g.listas.isNotEmpty && (!telemovel || _marcadas.isNotEmpty);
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
                      _zDica,
                      DicaEcra(
                        Dica.gestor,
                        preferencias: _p,
                        margem: EdgeInsets.fromLTRB(margem, Tokens.e12, margem, 0),
                        titulo: tr('«Atualizar tudo» faz o trabalho.'),
                        texto: tr('Procura listas novas, testa cada uma e deixa-te ver as boas logo que aparecem.'),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: zona(
                      _zVerJa,
                      VerJa(
                        rotina: _r,
                        margem: margem,
                        aoVer: (l, c) => unawaited(widget.verCanal(context, widget.biblioteca, _g, l, c)),
                        aoVerTodas: () => _r.porEnviar.isEmpty
                            ? TelaPrincipal.irPara(context, Seccao.verTv)
                            : _verFuncionam(),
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
                        Tokens.e16 + (comBarra ? 0 : margemFundo(context))),
                    sliver: zona(_zLinhas, _linhas(itens, colunas)),
                  ),
                ]),
              ),
              zona(
                _zBarra,
                _BarraSobe(aVista: comBarra, animada: telemovel, child: LayoutBuilder(builder: (context, caixa) {
                  // a letra do sistema conta: com ela grande, a barra passa à forma do telemóvel
                  final largura = caixa.maxWidth / MediaQuery.textScalerOf(context).scale(1);
                  return _barra(alvo, telemovel || largura < 770, curta: largura < 1000);
                })),
              ),
              if (ecraTv(context) && _g.listas.isNotEmpty)
                // o que as teclas fazem no sítio onde se está
                ListenableBuilder(
                  listenable: Listenable.merge([_zLinhas, _zBarra]),
                  builder: (_, _) => BarraTeclas(_zLinhas.hasFocus
                      ? [
                          if (_porServidor) ...const [('OK', 'abrir ou marcar'), ('←', 'marcar o servidor')] else const ('OK', 'marcar'),
                          const ('→', 'ações'),
                          const ('Menu', 'ações desta lista'),
                          const ('Voltar', 'filtros'),
                        ]
                      : _zBarra.hasFocus
                          ? const [('OK', 'escolher'), ('↑', 'listas'), ('Voltar', 'onde estavas')]
                          : const [('OK', 'escolher'), ('→', 'ações para as listas'), ('Menu', 'ir para…'), ('Voltar', 'subir')]),
                ),
              ]);
            });
          },
        ),
      );

  static const _entreLinhas = 4.0;
  List<_Item> _itensAVista = const [];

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
    final pc = mostrarDicasComando(context) && !ecraTv(context);
    final procurar = CampoTv(
      controller: _pesquisa,
      focusNode: _focoPesquisa,
      onChanged: (t) {
        _congeladas = null;
        if (t.trim().isEmpty) _fechadosNaPesquisa.clear();
      },
      decoration: InputDecoration(
        hintText: pc ? tr('Procurar nas listas (Ctrl+F)') : ecraTv(context) ? tr('Procurar') : tr('Procurar nas listas'),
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
    final como = TextButton.icon(
      key: const Key('como-verificar'),
      onPressed: () => unawaited(abrirComoVerificar(context, _p, widget.biblioteca)),
      icon: const Icon(Icons.tune_rounded, size: 20),
      label: Text(tr('Como verificar')),
    );
    final titulo = Text(tr('As minhas listas'), maxLines: 1, overflow: TextOverflow.ellipsis, style: _titulo);
    final chips = [
      for (final (junto, texto) in [(true, tr('Por servidor')), (false, tr('Uma a uma'))])
        ChoiceChip(
          key: ValueKey('vista-${junto ? 'servidor' : 'lista'}'),
          label: Text(texto),
          selected: _porServidor == junto,
          onSelected: (_) => _mudarVista(junto),
        ),
    ];
    final escolhido = _porServidor ? 0 : 1;
    Widget empilhado() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tokens.e12,
            // num telemóvel estreito, ou com a letra grande, os dois não cabem lado a lado
            children: [titulo, FiltrosDeslizantes.partidos(escolhido: escolhido, chips: chips)]),
        const SizedBox(height: Tokens.e8),
        procurar,
        Align(alignment: Alignment.centerRight, child: como),
      ]);
    if (telemovel) return empilhado();
    return LayoutBuilder(
      // (numa janela estreita, ou com a letra grande, também não cabem lado a lado)
      builder: (context, caixa) => caixa.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 900
          ? empilhado()
          : Row(children: [
        Expanded(
          child: Row(children: [Flexible(child: titulo), const SizedBox(width: Tokens.e16), FiltrosDeslizantes(escolhido: escolhido, chips: chips)]),
        ),
        const SizedBox(width: Tokens.e16),
        SizedBox(width: caixa.maxWidth >= 1050 ? 300 : 190, child: procurar),
        const SizedBox(width: Tokens.e8),
        como,
      ]),
    );
  }

  void _mudarVista(bool junto) {
    if (_porServidor == junto) return;
    _p.gestorPorServidor = junto;
    unawaited(_p.guardar().catchError((Object _) {}));
    setState(() => _congeladas = null);
  }

  Widget _filtrosUi() {
    final doMotivo = _motivo == null ? const <Lista>[] : _doFiltro();
    final porEstado = {for (final (e, _) in _filtros) e: _doEstado(e)};
    // só estes deslizam para o lado, no telemóvel
    return FilaEsbatida(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: FiltrosDeslizantes(
            escolhido: _motivo != null ? _filtros.length : _filtros.indexWhere((f) => f.$1 == _filtro), chips: [
          for (final (i, (e, nome)) in _filtros.indexed)
            _FiltroMarca(
              chaveCaixa: e == null ? 'marcar-todas' : 'marcar-$nome',
              nome: tr(nome),
              n: porEstado[e]!.length,
              marcadas: porEstado[e]!.where((l) => _marcadas.contains(l.id)).length,
              aoMarcar: () => _marcarVarias(porEstado[e]!),
              filtro: ChoiceChip(
                key: ValueKey('filtro-$nome'),
                focusNode: _focosFiltros[i],
                side: _FiltroMarca.borda,
                backgroundColor: Colors.transparent,
                avatar: e == null ? null : Icon(e.icone, size: 16, color: e.cor),
                label: Text('${tr(nome)} ${porEstado[e]!.length}'),
                selected: _filtro == e && _motivo == null,
                onSelected: (_) => _filtrar(e),
              ),
            ),
          // escolhido nos Detalhes; carregar nele tira-o
          if (_motivo case final m?)
            _FiltroMarca(
              chaveCaixa: 'marcar-motivo',
              nome: m.texto,
              n: doMotivo.length,
              marcadas: doMotivo.where((l) => _marcadas.contains(l.id)).length,
              aoMarcar: () => _marcarVarias(doMotivo),
              filtro: ChoiceChip(
              key: const Key('filtro-motivo'),
              side: _FiltroMarca.borda,
              backgroundColor: Colors.transparent,
              focusNode: _focoMotivo,
              label: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(m.texto),
                const SizedBox(width: 6),
                Icon(Icons.close_rounded, size: 16, semanticLabel: tr('Tirar este filtro')),
              ]),
              selected: true,
              onSelected: (_) {
                final tinhaFoco = _focoMotivo.hasFocus;
                _filtrar(null);
                if (tinhaFoco) _focosFiltros.first.requestFocus();
              },
            )),
        ]),
      ),
    );
  }

  Widget _linhas(List<_Item> itens, int colunas) {
    if (itens.isEmpty) {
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
    final emVerTv = {for (final l in widget.biblioteca.listas) chave(l.conta)};
    Key chaveDe(_Item i) => switch (i) {
          _ItemGrupo(:final grupo) => ValueKey('g:${grupo.servidor}'),
          _ItemLinhas(:final listas) => ValueKey('l:${listas.first.id}'),
        };
    final lugar = {for (final (i, x) in itens.indexed) chaveDe(x): i};
    return SliverList.builder(
      itemCount: itens.length,
      findChildIndexCallback: (k) => lugar[k],
      itemBuilder: (_, i) => switch (itens[i]) {
        final _ItemGrupo g => _grupo(g, key: chaveDe(g), primeiro: i == 0),
        final _ItemLinhas l => _fila(l, colunas, emVerTv, key: chaveDe(l)),
      },
    );
  }

  static const _fundoGrupo = Color(0xFF0B1734), _fundoAberto = Color(0xFF0D1A3B);

  Widget _grupo(_ItemGrupo i, {required Key key, required bool primeiro}) {
    final g = i.grupo;
    const r = Radius.circular(16);
    return Padding(
      key: key,
      padding: EdgeInsets.fromLTRB(Tokens.e4, primeiro ? 0 : Tokens.e8, Tokens.e4, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
            color: i.aberto ? _fundoAberto : _fundoGrupo,
            borderRadius: i.aberto ? const BorderRadius.vertical(top: r) : const BorderRadius.all(r)),
        child: CabecalhoGrupo(
          grupo: g,
          aberto: _aberto(g.servidor),
          marcadas: g.listas.where((l) => _marcadas.contains(l.id)).length,
          focoCaixa: _focoLinha('c:${g.servidor}'),
          focoCorpo: _focoLinha('g:${g.servidor}'),
          aoMarcar: () => _marcarGrupo(g),
          aoAbrir: () => _abrirOuFechar(g.servidor),
          aoMenu: () => unawaited(_menuGrupo(g)),
          aoFocar: (f) => _focouLinha('g:${g.servidor}', f),
        ),
      ),
    );
  }

  /// As listas que cabem lado a lado.
  Widget _fila(_ItemLinhas i, int colunas, Set<String> emVerTv, {required Key key}) {
    final noGrupo = i.grupo != null;
    Widget linhas() => Row(children: [
      for (var c = 0; c < colunas; c++) ...[
        if (c > 0) const SizedBox(width: _entreLinhas),
        Expanded(
          child: c >= i.listas.length ? const SizedBox.shrink() : _linhaDe(i.listas[c], emVerTv, noGrupo: noGrupo),
        ),
      ],
    ]);
    if (!noGrupo) {
      return Padding(
          key: key, padding: const EdgeInsets.fromLTRB(Tokens.e4, 0, Tokens.e4, _entreLinhas), child: linhas());
    }
    final a = i.abertura;
    final corpo = Container(
      margin: const EdgeInsets.symmetric(horizontal: Tokens.e4),
      padding: EdgeInsets.fromLTRB(Tokens.e8, 2, Tokens.e8, i.ultima ? Tokens.e8 : 2),
      decoration: BoxDecoration(
          color: _fundoAberto,
          borderRadius: i.ultima ? const BorderRadius.vertical(bottom: Radius.circular(16)) : null),
      child: AosPoucos(
        altura: LinhaGestor.alturaDe(context, noGrupo: true),
        adiar: () => a != null || _acabouAgora,
        construir: (_) => linhas(),
      ),
    );
    // sempre aqui, mesmo sem nada a abrir: pô-la e tirá-la obrigava a construir as linhas outra vez
    return SizeTransition(
      key: key,
      sizeFactor: a?.drive(CurveTween(curve: Tokens.curva)) ?? kAlwaysCompleteAnimation,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: a ?? kAlwaysCompleteAnimation, child: corpo),
    );
  }

  Widget _linhaDe(Lista l, Set<String> emVerTv, {required bool noGrupo}) => OkMantido(
        key: ValueKey(l.id),
        aoCarregar: () => _marcar(l),
        aoManter: () => unawaited(_menuLinha(l)),
        child: LinhaGestor(
          lista: l,
          noGrupo: noGrupo,
          marcada: _marcadas.contains(l.id),
          emVerTv: emVerTv.contains(chave(l.conta)),
          passo: _s.passos[l.id],
          focusNode: _focoLinha(l.id),
          aoMarcar: () => _marcar(l),
          aoMenu: () => unawaited(_menuLinha(l)),
          aoCancelar: () => _s.cancelar(l.id),
          aoFocar: (f) => _focouLinha(l.id, f),
        ),
      );

  void _focouLinha(String id, bool f) {
    if (f) {
      _linha = id;
      _antesDaBarra = null;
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
    final sugestao = liga ? null : _sugestao();
    final texto = Semantics(
      liveRegion: true,
      child: Text(_textoAlvo(),
          key: const Key('alvo'),
          maxLines: liga ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontWeight: FontWeight.w500, color: _marcadas.isEmpty ? Tokens.texto2 : Tokens.texto)),
    );
    // (na TV era mais uma paragem do comando: desmarca-se na caixa de «Todas»)
    final limpar = ecraTv(context) ? const SizedBox.shrink() : TextButton(
        key: const Key('limpar-marcas'), onPressed: _limparMarcas, style: _baixo, child: Text(tr('Desmarcar')));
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
        Padding(
            padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e4, Tokens.e4, 0),
            child: Row(children: [Expanded(child: texto), limpar])),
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
          Expanded(child: Row(children: [Flexible(child: texto), if (liga) limpar])),
          const SizedBox(width: Tokens.e12),
          if (sugestao case (final a, final listas)?)
            FilledButton.icon(
                key: const Key('sugestao'),
                onPressed: () => unawaited(_fazer(a, listas)),
                style: _baixo,
                icon: Icon(_rotulo(a).$1, size: 20),
                label: Text(_textoSugestao(a, listas.length))),
          if (liga) for (final a in acoes) ...[
            if (a == _Acao.remover) Padding(padding: const EdgeInsets.only(left: Tokens.e8), child: traco(Tokens.e8)),
            Padding(
              padding: const EdgeInsets.only(left: Tokens.e8),
              child: a == _Acao.enviar
                  ? FilledButton.icon(
                      key: ValueKey('acao-${a.name}'),
                      onPressed: fazer(a),
                      style: _baixo,
                      icon: Icon(_rotulo(a).$1, size: 20),
                      label: Text(curta ? tr('Enviar {0}', [alvo.length]) : tr('Enviar {0} para Ver TV', [alvo.length])))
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

  static String _textoSugestao(_Acao a, int n) => a == _Acao.enviar
      ? (n == 1 ? tr('Enviar a que funciona') : tr('Enviar as {0} que funcionam', [n]))
      : (n == 1 ? tr('Verificar a que falta') : tr('Verificar as {0} que faltam', [n]));

  static final _baixo = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)));
}

/// Um filtro com a caixa que marca as listas dele: a caixa marca e o nome mostra-as, como nos servidores.
class _FiltroMarca extends StatelessWidget {
  const _FiltroMarca({required this.chaveCaixa, required this.nome, required this.n, required this.marcadas,
      required this.aoMarcar, required this.filtro});

  /// A chave da caixa, para os testes, e o que se lê: «Marcar: Funcionam 61».
  final String chaveCaixa, nome;
  final int n, marcadas;
  final VoidCallback aoMarcar;

  /// O filtro em si (a borda é a do conjunto).
  final ChoiceChip filtro;

  /// Só o anel de foco: a borda parada é a do conjunto.
  static final borda = WidgetStateBorderSide.resolveWith((s) {
    final b = temaChips.side is WidgetStateBorderSide ? (temaChips.side! as WidgetStateBorderSide).resolve(s) : null;
    return s.contains(WidgetState.focused) && b != null && b.color != Tokens.bordaVidro
        ? b
        : const BorderSide(color: Colors.transparent);
  });

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context);
    final todas = n > 0 && marcadas == n, meio = marcadas > 0 && !todas;
    final rotulo = '${todas ? tr('Desmarcar') : tr('Marcar')}: $nome $n';
    final caixa = Semantics(
      checked: todas,
      mixed: meio,
      enabled: n > 0,
      label: rotulo,
      child: RealceFoco(
        raio: Tokens.raioCampo,
        construir: (_, aoMudarFoco) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey(chaveCaixa),
            borderRadius: BorderRadius.circular(Tokens.raioCampo),
            onFocusChange: aoMudarFoco,
            onTap: n == 0 ? null : aoMarcar,
            child: SizedBox(
              width: telemovel ? 48 : 40,
              height: telemovel ? 48 : 38,
              child: Center(child: Opacity(opacity: n == 0 ? .4 : 1, child: CaixaMarca(marcada: todas, meio: meio))),
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Tokens.raioCampo), border: Border.all(color: Tokens.bordaVidro)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ForaDoDestaque(
            child: mostrarDicasComando(context) && !ecraTv(context)
                ? Tooltip(message: rotulo, excludeFromSemantics: true, child: caixa)
                : caixa),
        filtro,
      ]),
    );
  }
}

/// A barra das ações: no telemóvel só aparece com listas marcadas, a subir de baixo.
class _BarraSobe extends StatefulWidget {
  const _BarraSobe({required this.aVista, required this.animada, required this.child});
  final bool aVista, animada;
  final Widget child;

  @override
  State<_BarraSobe> createState() => _BarraSobeState();
}

class _BarraSobeState extends State<_BarraSobe> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoMedia, value: widget.aVista ? 1 : 0)
    ..addStatusListener((e) {
      if (e == AnimationStatus.dismissed && mounted) setState(() {});
    });
  late final _a = CurvedAnimation(parent: _c, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida);

  /// A sair, a barra fica como estava (as listas já não estão marcadas).
  late Widget _filho = widget.child;

  @override
  void didUpdateWidget(_BarraSobe antigo) {
    super.didUpdateWidget(antigo);
    if (widget.aVista) _filho = widget.child;
    if (widget.aVista == antigo.aVista) return;
    if (!widget.animada || semAnimacoes(context)) {
      _c.value = widget.aVista ? 1 : 0;
    } else {
      widget.aVista ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_c.isDismissed && !widget.aVista) return const SizedBox.shrink();
    return ExcludeFocus(
      excluding: !widget.aVista,
      child: IgnorePointer(
        ignoring: !widget.aVista,
        child: SizeTransition(sizeFactor: _a, alignment: Alignment.topCenter, child: _filho),
      ),
    );
  }
}
