import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../guia/servico_guia.dart';
import '../../modelo/canal.dart';
import '../../modelo/conta.dart';
import '../../modelo/nomes_lista.dart';
import '../../protocolos/protocolo.dart';
import '../../rede/http.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../player/abrir_canal.dart';
import '../poupanca_dados.dart';
import '../realce_foco.dart';
import '../inicio/destaque.dart' show CanalDestaque, SemImagemDestaque;
import '../inicio/video_destaque.dart';
import 'coluna_grupos.dart';
import 'destaque_lista.dart';
import 'linha_canal.dart';
import 'medidas_lista.dart';
import 'opcoes_conteudo.dart';
import 'ordem_filtros.dart';
import 'painel_canal.dart';
import '../tema.dart';
import '../../verificar/estado.dart';
import '../../verificar/servico.dart';
import '../../verificar/verificador.dart';
import '../design/atalhos.dart';
import '../design/barra_teclas.dart';
import '../design/mensagens.dart';
import '../../idioma/idioma.dart';
import '../../importar/m3u.dart' show semGrupo;

const grupoFavoritos = '★ Favoritos';

/// O grupo virtual dos últimos canais vistos (ver [Lista.vistos]).
const grupoVistos = 'Vistos há pouco';

/// Pede os canais de uma lista ao servidor (o protocolo da conta; substituível nos testes).
typedef AbrirLista = Future<ConteudoLista> Function(Conta conta, {Cancelamento? cancelamento, Aviso? aviso});

/// O passo do carregamento para o loader ("a pedir os canais · página 3/12" → "A pedir os
/// canais · página 3/12" e 0.25) e o progresso quando há total. Sem o caminho do portal no fim.
(String, double?) passoCarregamento(String aviso) {
  var t = aviso.trim().replaceFirst(RegExp(r'\s*\([^)]*\)$'), '');
  if (t.isEmpty) return (tr('A ligar…'), null);
  t = t[0].toUpperCase() + t.substring(1);
  final m = RegExp(r'(?:página|page) (\d+)/(\d+)').firstMatch(t);
  final total = m == null ? 0 : int.parse(m[2]!);
  return (t, total > 0 ? (int.parse(m![1]!) / total).clamp(0.0, 1.0) : null);
}

Future<ConteudoLista> _abrirPeloProtocolo(Conta conta, {Cancelamento? cancelamento, Aviso? aviso}) =>
    Protocolo.para(conta).abrir(conta, cancelamento: cancelamento, aviso: aviso);

/// O conteúdo de uma lista. Na TV e no computador, três colunas: os grupos, os canais e, à direita, a
/// imagem do canal em destaque com o programa por baixo ([MedidasColunas]). No telemóvel: os grupos numa
/// fila e os canais por baixo. A pesquisa procura grupos, canais e programas na lista inteira (sem
/// acentos nem maiúsculas).
class TelaConteudo extends StatefulWidget {
  const TelaConteudo({super.key, required this.biblioteca, required this.lista, this.abrir,
      this.atualizar = false, AbrirLista? abrirLista, this.dns = resolverDns, this.continuar, this.mostrar,
      this.indexar, this.guia, this.verificacoes = const []})
      : abrirLista = abrirLista ?? _abrirPeloProtocolo;

  final Biblioteca biblioteca;
  final Lista lista;

  /// Para testes: em vez de abrir o player. Devolve o canal que estava a tocar ao sair.
  final FutureOr<int?> Function(List<Canal> canais, int i)? abrir;

  /// "Atualizar canais": pede os canais ao servidor logo ao abrir (a cache, se houver, fica por baixo).
  final bool atualizar;

  /// Pede os canais ao servidor.
  final AbrirLista abrirLista;

  /// Depois de uma falha: o host existe? (DNS inexistente = a lista não funciona)
  final ResolverDns dns;

  /// "Continuar a ver": o id do canal a abrir no player logo que os canais estejam à vista.
  final String? continuar;

  /// Abre a lista no grupo deste canal (o id), com ele à vista e em foco, sem o abrir.
  final String? mostrar;

  /// Para testes: em vez do isolate, indexa os nomes de uma lista grande (5000 canais ou mais).
  final Future<IndiceNomes> Function(List<String> nomes)? indexar;

  /// O guia (EPG) da lista; null = o do tipo da lista ([guiaDaLista]). Substituível nos testes.
  final ServicoGuia? Function(Lista lista)? guia;

  /// As verificações da app: enquanto uma corre, o vídeo do destaque não ocupa uma ligação.
  final List<ServicoVerificacao> verificacoes;

  @override
  State<TelaConteudo> createState() => _TelaConteudoState();
}

class _TelaConteudoState extends State<TelaConteudo> {
  ConteudoLista? _conteudo;
  String? _erro;
  String _aviso = '';
  bool _aCarregar = false;
  Cancelamento? _cancelamento;

  /// Os canais mostrados vêm da cache gravada a esta hora (null = do servidor, ou nenhuns).
  DateTime? _daCache;

  /// O "Cancelar" do loader, e quem tinha o foco antes do loader (volta para lá ao fechar).
  final _focoCancelar = FocusNode(debugLabel: 'Cancelar o carregamento');
  FocusNode? _focoAntes;

  /// O grupo escolhido (null = nenhum: "Todos os canais"). A pesquisa procura em todos.
  /// Mudar de grupo (por qualquer caminho) leva a lista dos canais ao topo.
  String? get _grupo => _grupoEscolhido;
  set _grupo(String? g) {
    if (g == _grupoEscolhido) return;
    _grupoEscolhido = g;
    // depois do frame: a lista já tem os canais do grupo novo (e pode mudar-se durante um build)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _grupoEscolhido == g && _scrollCanais.hasClients) _scrollCanais.jumpTo(0);
    });
  }

  String? _grupoEscolhido;

  /// A pesquisa (já com o atraso de [_pesquisar]).
  String _q = '';
  final _textoPesquisa = TextEditingController();
  final _focoPesquisa = FocusNode(debugLabel: 'Pesquisa dos canais');
  final _focoOrdem = FocusNode(debugLabel: 'Ordem e filtros');
  final _focoGrupoAchado = FocusNode(debugLabel: 'Primeiro grupo encontrado');

  /// Há texto na pesquisa (já, sem o atraso): o Voltar limpa-o e a barra de teclas muda.
  bool _comTexto = false;

  /// O que se pediu para ver só (enquanto este ecrã está aberto).
  final _so = <FiltroCanais>{};

  /// Os países abertos na coluna dos grupos.
  final _abertos = <String>{};

  bool get _pesquisaCanais => _q.trim().isNotEmpty;
  Map<String, int> _contagens = const {};

  // feitos uma vez por lista (com 100 mil canais, refazê-los a cada build congela a TV)
  Map<String, List<Canal>> _porGrupo = const {};
  Map<String, List<int>> _posicoesPorGrupo = const {}; // as posições em `canais` (para os nomes sem acentos)
  Map<String, String> _gruposSemAcentos = const {}; // para a pesquisa nos grupos
  Map<String, NomeGrupo> _gruposLidos = const {}; // o país e o nome para mostrar
  final _bandeiras = <String, String>{}; // por grupo, o logótipo que é igual em quase todos
  List<String>? _nomes; // os nomes sem acentos, pela ordem de `canais`
  Int32List? _ordemAz; // as posições em `canais` por ordem A–Z (dos nomes sem acentos)
  Int32List? _lugarAz; // o lugar de cada posição na ordem A–Z (para ordenar um grupo sem refazer nomes)

  /// A lista à vista devia estar A–Z mas a ordem ainda não está feita: mostra-se a original.
  bool _aOrdenar = false;
  Timer? _atrasoPesquisa;
  int _versaoFavoritos = 0;
  String? _chaveVisiveis;
  List<Canal> _visiveis = const [];

  final _scrollCanais = ScrollController();
  final _scrollGrupos = ScrollController();

  /// O foco de cada canal construído, pela posição na lista à vista (ver [LinhaCanal]).
  final _focosCanais = <int, FocusNode>{};

  /// As contas da lista à vista.
  MedidasLista _medidas = const MedidasLista(linha: 60, margem: _margemLista);

  /// A coluna dos canais (não recebe o foco: diz se o foco está num canal).
  final _focoColunaCanais = FocusNode(debugLabel: 'Coluna dos canais', canRequestFocus: false, skipTraversal: true);

  /// Os grupos escondidos também à vista (com um ícone), para os voltar a mostrar.
  bool _verEscondidos = false;
  bool _continuou = false;

  /// A coluna dos grupos (não recebe o foco: diz se o foco está num grupo).
  final _focoColunaGrupos = FocusNode(debugLabel: 'Coluna dos grupos', canRequestFocus: false, skipTraversal: true);

  /// O foco de cada grupo (depois de esconder um, o foco passa ao grupo escolhido).
  final _focosGrupos = <String, FocusNode>{};
  FocusNode _focoGrupo(String g) => _focosGrupos.putIfAbsent(g, () => FocusNode(debugLabel: 'Grupo $g'));
  final _focosPaises = <String, FocusNode>{};
  FocusNode _focoPais(String p) => _focosPaises.putIfAbsent(p, () => FocusNode(debugLabel: 'País $p'));

  /// O foco da linha "Todos os canais" (sem grupo escolhido).
  final _focoTodos = FocusNode(debugLabel: 'Todos os canais');

  /// O foco da linha do grupo escolhido («Todos os canais», sem grupo; a do país dele, se está fechado);
  /// null se não estiver à vista.
  FocusNode? get _focoEscolhido {
    final g = _grupo;
    if (g == null) return _focoTodos;
    final f = _focosGrupos[g];
    if (f?.context != null) return f;
    final p = _focosPaises[_gruposLidos[g]?.pais];
    return p?.context != null ? p : f;
  }

  /// O canal com o foco na lista visível (0 = o primeiro): o "i" do "i de n".
  /// Quem mostra isto ouve-o diretamente: mudar de canal não refaz o ecrã (com o comando preso são
  /// vinte vezes por segundo).
  final _noFoco = ValueNotifier<int>(0);
  int get _indice => _noFoco.value;
  set _indice(int i) => _noFoco.value = i;

  /// O guia da lista (null = o tipo da lista não tem guia).
  ServicoGuia? _guia;

  /// O canal do destaque (o último que teve o foco; null = o primeiro à vista).
  final _emDestaque = ValueNotifier<Canal?>(null);
  Canal? get _canalDetalhe => _emDestaque.value;
  set _canalDetalhe(Canal? c) => _emDestaque.value = c;

  /// O destaque segue o canal com atraso: a descer com a tecla presa, não muda a cada passo. O texto
  /// quase logo; a imagem (e o vídeo) só com o canal parado.
  late final _canalTexto = Seguidor<Canal>(_emDestaque, const Duration(milliseconds: 90));
  late final _canalImagem = Seguidor<Canal>(_emDestaque, const Duration(milliseconds: 220));

  /// A lista está a andar (roda, setas presas): o vídeo do destaque espera que ela pare.
  final _aAndar = ValueNotifier<bool>(false);
  Timer? _parada;
  void _andou() {
    _aAndar.value = true;
    _parada?.cancel();
    _parada = Timer(const Duration(milliseconds: 300), () => _aAndar.value = false);
  }

  /// O rato passou para um canal: o destaque só o segue se ele parar aí.
  Timer? _atrasoRato;

  /// Na pesquisa: os canais encontrados pelo programa (por id), com o programa.
  Map<String, EncontradoPeloPrograma> _pelPrograma = const {};

  /// Os dígitos carregados para ir a um canal pelo número (apagam-se ao fim de 1,5 s).
  String _digitos = '';
  Timer? _atrasoDigitos;

  /// A altura de cada canal: maior na TV (vê-se de longe), e a crescer com a letra do sistema. No
  /// telemóvel o nome vai até duas linhas (e, com pesquisa, o grupo por baixo).
  double _alturaCanal() {
    if (!ecraTelemovel(context)) {
      final base = ecraTv(context) ? 72 : (MediaQuery.sizeOf(context).width < 1600 ? 60 : 62);
      return (base * math.max(1, fatorTexto(context))).ceilToDouble();
    }
    // o nome (15) em duas linhas e, com pesquisa, o grupo (12); a altura de cada linha de texto
    // nos ListTile (Material 3) é 1,5 vezes a letra; mais 8 em cima e em baixo
    final comLinha = _pesquisaCanais || _guia != null;
    final letra = 2 * 15 + (comLinha ? 12 : 0);
    final precisa = (Tokens.e16 + fatorTexto(context) * letra * 1.5).ceilToDouble();
    final minimo = comLinha ? 72.0 : 64.0;
    return precisa < minimo ? minimo : precisa;
  }

  static const _margemLista = 8.0;

  @override
  void initState() {
    super.initState();
    _scrollCanais.addListener(_aoRolar);
    final criar = widget.guia ??
        (l) => guiaDaLista(l, manter: {for (final x in widget.biblioteca.listas) chaveGuia(x)});
    _guia = criar(widget.lista)
      ?..addListener(_aoMudarGuia)
      // com dados móveis, pergunta antes de descarregar o guia de todos os canais
      ..autorizarTodos = () async =>
          mounted && await PoupancaDados.atual.autorizar(context, AcaoDados.guia, automatico: true);
    _iniciar();
  }

  /// O ecrã já acabou de entrar. Até lá não se constroem os canais nem o esqueleto: a primeira
  /// construção é pesada e fazia saltar a animação de abrir.
  bool _entrou = false;

  /// O que ficou à espera de o ecrã entrar (mostrar os canais, ou pedi-los ao servidor).
  VoidCallback? _depoisDeEntrar;
  Animation<double>? _animacaoEntrada;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entrou || _animacaoEntrada != null) return;
    final rota = ModalRoute.of(context);
    final a = rota?.animation;
    // «Continuar a ver» vai logo para o canal: não espera. (Na primeira imagem de uma rota, medida às
    // escondidas, a animação diz-se acabada sem ter começado.)
    if (a == null || a.isCompleted && !rota!.offstage || widget.continuar != null) {
      _entrou = true;
      return;
    }
    _animacaoEntrada = a..addStatusListener(_aoEntrar);
  }

  void _aoEntrar(AnimationStatus s) {
    if (!s.isCompleted || _entrou || (ModalRoute.of(context)?.offstage ?? false)) return;
    _animacaoEntrada?.removeStatusListener(_aoEntrar);
    if (!mounted) return;
    setState(() => _entrou = true);
    _depoisDeEntrar?.call();
    _depoisDeEntrar = null;
  }

  void _aoMudarGuia() {
    if (mounted) setState(() {});
  }

  void _aoRolar() => _andou();

  /// O foco chegou a um canal: passa a ser o do destaque.
  void _destacar(Canal c) {
    _atrasoRato?.cancel();
    if (!identical(_canalDetalhe, c)) _canalDetalhe = c;
  }

  void _comRato(Canal c, bool dentro) {
    _atrasoRato?.cancel();
    if (dentro) _atrasoRato = Timer(const Duration(milliseconds: 220), () => _destacar(c));
  }

  @override
  void dispose() {
    _animacaoEntrada?.removeStatusListener(_aoEntrar);
    _cancelamento?.cancelar();
    _atrasoPesquisa?.cancel();
    _atrasoDigitos?.cancel();
    _atrasoRato?.cancel();
    _parada?.cancel();
    _guia?.removeListener(_aoMudarGuia);
    _guia?.dispose();
    _noFoco.dispose();
    _canalTexto.dispose();
    _canalImagem.dispose();
    _emDestaque.dispose();
    _aAndar.dispose();
    _scrollCanais.dispose();
    _scrollGrupos.dispose();
    _focoOrdem.dispose();
    _focoGrupoAchado.dispose();
    _focoColunaGrupos.dispose();
    _focoColunaCanais.dispose();
    _focoCancelar.dispose();
    _textoPesquisa.dispose();
    _focoPesquisa.dispose();
    _focoTodos.dispose();
    for (final f in [..._focosGrupos.values, ..._focosPaises.values]) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _iniciar() async {
    final cache = await widget.biblioteca.canaisEmCache(widget.lista.id);
    final data = cache == null ? null : await widget.biblioteca.dataCache(widget.lista.id);
    if (!mounted) return;
    void seguir() {
      if (cache != null && cache.canais.isNotEmpty) {
        _daCache = data ?? DateTime.now();
        _mostrar(cache);
        if (widget.atualizar) unawaited(_carregar());
      } else {
        unawaited(_carregar());
      }
    }

    _entrou ? seguir() : _depoisDeEntrar = seguir;
  }

  void _mostrar(ConteudoLista c) {
    final porGrupo = <String, List<Canal>>{};
    final posicoes = <String, List<int>>{};
    for (var i = 0; i < c.canais.length; i++) {
      final x = c.canais[i];
      (porGrupo[x.grupo] ??= []).add(x);
      (posicoes[x.grupo] ??= []).add(i);
    }
    setState(() {
      _conteudo = c;
      _contagens = c.contagens();
      _porGrupo = porGrupo;
      _posicoesPorGrupo = posicoes;
      _gruposLidos = lerGrupos(c.grupos);
      // procura-se pelo nome da lista, pelo que se mostra e pelo país
      _gruposSemAcentos = {for (final g in c.grupos) g: semAcentos('$g ${nomeComPais(_gruposLidos[g]!)}')};
      _bandeiras.clear();
      _nomes = null;
      _ordemAz = null;
      _lugarAz = null;
      _chaveVisiveis = null;
      _erro = null;
      // abre sem grupo ("Todos os canais"); ao atualizar, o grupo escolhido fica (se ainda existir)
      _validarGrupo();
    });
    _indexarNomes(c);
    unawaited(_guia?.usarCanais(c.canais));
    if ((widget.continuar ?? widget.mostrar) != null && !_continuou) {
      _continuou = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.continuar != null ? _continuarA(widget.continuar!) : _mostrarCanal(widget.mostrar!);
      });
    }
  }

  /// "Continuar a ver": abre o player nesse canal, com os canais do grupo dele.
  void _continuarA(String id) {
    final canal = _conteudo?.canais.where((c) => c.id == id).firstOrNull;
    if (canal == null || canal.separador) {
      mostrarMensagem(context, tr('O último canal visto já não está nesta lista.'));
      return;
    }
    _limparPesquisa();
    setState(() => _grupo = canal.grupo);
    final canais = _canaisVisiveis();
    final i = canais.indexOf(canal);
    if (i >= 0) _abrirCanal(canais, i);
  }

  /// O canal `id` à vista e em foco no grupo dele (se já não existir, a lista abre como sempre).
  void _mostrarCanal(String id) {
    final canal = _conteudo?.canais.where((c) => c.id == id).firstOrNull;
    if (canal == null || canal.separador) return;
    setState(() => _grupo = canal.grupo);
    // a coluna já com os canais do grupo: só então se sabe até onde rola
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final canais = _canaisVisiveis();
      final i = canais.indexOf(canal);
      if (i >= 0) _focarNoCanal(canais, i);
    });
  }

  /// O que se escolheu nas opções (do grupo `g` ou do topo).
  Future<void> _opcoes([String? g]) async {
    final l = widget.lista;
    final grupo = g ?? (_grupo == grupoFavoritos || _grupo == grupoVistos ? null : _grupo);
    final canais = _canaisVisiveis();
    final canal = g != null || _guia == null ? null : _canalDoDestaque(canais);
    final o = await mostrarOpcoesCanais(context,
        canal: canal?.nome,
        grupo: grupo,
        nomeGrupo: grupo == null ? null : _nomeGrupo(grupo),
        grupoFixado: grupo != null && l.gruposFixados.contains(grupo),
        grupoEscondido: grupo != null && l.gruposEscondidos.contains(grupo),
        soGrupo: g != null,
        ordem: l.ordemCanais,
        verEscondidos: _verEscondidos,
        escondidos: l.gruposEscondidos.length);
    if (o == null || !mounted) return;
    if (o == OpcaoCanais.programacao) return _verProgramacao(canal!);
    _aplicarOpcao(o, grupo);
  }

  /// Aplica a opção `o` (do menu das opções, ou do ⋮ do topo no telemóvel) ao grupo `grupo`.
  void _aplicarOpcao(OpcaoCanais o, String? grupo) {
    final l = widget.lista;
    Future<void> gravar(Future<void> f) => f.catchError((Object e) {
          if (mounted) {
            mostrarMensagem(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
          }
        });
    switch (o) {
      case OpcaoCanais.programacao:
        return;
      case OpcaoCanais.fixarGrupo || OpcaoCanais.soltarGrupo:
        return _fixarGrupo(grupo!, o == OpcaoCanais.fixarGrupo);
      case OpcaoCanais.esconderGrupo:
        final escondido = grupo!;
        final eraAtual = _grupo == escondido;
        unawaited(gravar(widget.biblioteca.esconderGrupo(l.id, escondido, true)));
        if (!_verEscondidos && eraAtual) _grupo = null;
        mostrarMensagem(context, tr('Grupo "{0}" escondido', [_nomeGrupo(escondido)]), acao: tr('Desfazer'), aoAcao: () {
          if (!mounted) return;
          unawaited(gravar(widget.biblioteca.esconderGrupo(l.id, escondido, false)));
          setState(() {
            if (eraAtual) _grupo = escondido;
            _chaveVisiveis = null;
          });
        });
      case OpcaoCanais.mostrarGrupo:
        unawaited(gravar(widget.biblioteca.esconderGrupo(l.id, grupo!, false)));
      case OpcaoCanais.ordemLista || OpcaoCanais.ordemAz:
        unawaited(gravar(widget.biblioteca
            .definirOrdem(l.id, o == OpcaoCanais.ordemAz ? OrdemCanais.az : OrdemCanais.lista)));
      case OpcaoCanais.verEscondidos || OpcaoCanais.ocultarEscondidos:
        _verEscondidos = o == OpcaoCanais.verEscondidos;
        if (!_verEscondidos && l.gruposEscondidos.contains(_grupo)) _grupo = null;
    }
    setState(() => _chaveVisiveis = null);
    // o grupo com o foco pode ter saído: o foco vai para o grupo escolhido
    if (o == OpcaoCanais.esconderGrupo || o == OpcaoCanais.ocultarEscondidos) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focoEscolhido?.requestFocus();
      });
    }
  }

  /// Fixa em cima (ou solta) um grupo; o foco fica nele.
  void _fixarGrupo(String g, bool fixar) {
    unawaited(widget.biblioteca.fixarGrupo(widget.lista.id, g, fixar).catchError((Object e) {
      if (mounted) {
        mostrarMensagem(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
      }
    }));
    final pais = _gruposLidos[g]?.pais;
    setState(() {
      if (!fixar && pais != null) _abertos.add(pais);
    });
    mostrarMensagem(context, fixar ? tr('{0} fica em cima', [_nomeGrupo(g)]) : tr('{0} volta à lista', [_nomeGrupo(g)]));
    if (!ecraTv(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final f = _focosGrupos[g];
      f?.context != null ? f!.requestFocus() : _focoEscolhido?.requestFocus();
    });
  }

  /// Muda a ordem ou os filtros: a lista volta ao princípio.
  void _mudarOrdem(OrdemCanais o) {
    _aplicarOpcao(o == OrdemCanais.az ? OpcaoCanais.ordemAz : OpcaoCanais.ordemLista, null);
    if (_scrollCanais.hasClients) _scrollCanais.jumpTo(0);
  }

  void _filtrar(FiltroCanais f) {
    setState(() => _so.contains(f) ? _so.remove(f) : _so.add(f));
    if (_scrollCanais.hasClients) _scrollCanais.jumpTo(0);
  }

  Future<void> _abrirOrdemEFiltros(BuildContext ancora) async {
    await mostrarOrdemEFiltros(context,
        ancora: ancora,
        filtros: [
          if (_guia != null) FiltroCanais.programacao,
          if (widget.lista.favoritos.isNotEmpty || _so.contains(FiltroCanais.favoritos)) FiltroCanais.favoritos,
          FiltroCanais.hd,
        ],
        ordem: () => widget.lista.ordemCanais,
        ativos: () => _so,
        aoOrdenar: _mudarOrdem,
        aoFiltrar: _filtrar);
    // no comando, o foco volta ao botão (e não ao princípio do ecrã)
    if (mounted && !ecraTelemovel(context) && _noEcra(_focoOrdem)) _focoOrdem.requestFocus();
  }

  /// Os nomes sem acentos (para a pesquisa) e a ordem A–Z: numa lista grande, fora da thread da
  /// interface. Até estarem prontos, a lista A–Z mostra-se pela ordem original ("A ordenar…").
  Future<void> _indexarNomes(ConteudoLista c) async {
    final nomes = [for (final x in c.canais) x.nome];
    final r = nomes.length < 5000 ? indexarNomes(nomes) : await (widget.indexar ?? _indexarNumIsolate)(nomes);
    if (!mounted || !identical(c, _conteudo)) return;
    _nomes = r.nomes;
    _ordemAz = r.ordem;
    _lugarAz = r.lugar;
    if (!_pesquisaCanais && !_aOrdenar) return;
    // a lista troca de ordem: o canal com o foco (as linhas não têm chave: o foco ficava na mesma
    // posição, já com outro canal) continua com ele, na posição nova
    final antes = _visiveis;
    final focado = _focoColunaCanais.hasFocus && _indice < antes.length ? antes[_indice] : null;
    setState(() => _chaveVisiveis = null);
    if (focado == null) return;
    final canais = _canaisVisiveis();
    final i = canais.indexWhere((x) => identical(x, focado));
    if (i < 0) return;
    _indice = i;
    _focarNoCanal(canais, i);
  }

  /// O grupo escolhido ainda existe (depois de mudar o conteúdo ou os favoritos)? Senão (ou
  /// Favoritos/Vistos vazios), passa a "Todos os canais". Diz se mudou.
  bool _validarGrupo() {
    final g = _grupo;
    final c = _conteudo;
    if (g == null || c == null) return false;
    final existe = g == grupoFavoritos
        ? widget.lista.favoritos.isNotEmpty
        : g == grupoVistos
            ? _vistosExistentes(c).isNotEmpty
            : _porGrupo.containsKey(g) || c.grupos.contains(g);
    if (existe) return false;
    _grupo = null;
    _chaveVisiveis = null;
    return true;
  }

  void _pesquisar(String v) {
    if (_comTexto != v.isNotEmpty) setState(() => _comTexto = v.isNotEmpty);
    _atrasoPesquisa?.cancel();
    // espera que se pare de escrever: cada tecla não refaz a pesquisa
    _atrasoPesquisa = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _q = v);
    });
  }

  /// Confirmar a pesquisa (Enter, OK, «Pesquisar» do teclado): aplica-a já (sem esperar os 150 ms) e
  /// o foco vai ao 1.º canal encontrado; sem resultados fica no campo.
  void _confirmarPesquisa(String v) {
    _atrasoPesquisa?.cancel();
    setState(() {
      _comTexto = v.isNotEmpty;
      _q = v;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final canais = _canaisVisiveis();
      final primeiro = _primeiroCanal(canais);
      if (primeiro >= 0) {
        _focarNoCanal(canais, primeiro);
      } else if (_noEcra(_focoGrupoAchado)) {
        _focoGrupoAchado.requestFocus();
      } else if (_focoPesquisa.context != null) {
        _focoPesquisa.requestFocus();
      }
    });
  }

  /// Apaga a pesquisa (o campo e os resultados). Com o foco num canal encontrado, o foco vai
  /// ao 1.º canal do que fica à vista: a linha focada passaria a ser outro canal (ou deixaria
  /// de existir) e o "i de n" e o ↑ ficariam desencontrados dela.
  void _limparPesquisa() {
    _atrasoPesquisa?.cancel();
    _textoPesquisa.clear();
    final nosCanais = _focoColunaCanais.hasFocus;
    setState(() {
      _q = '';
      _comTexto = false;
    });
    if (!nosCanais) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final canais = _canaisVisiveis();
      final primeiro = _primeiroCanal(canais);
      if (primeiro >= 0) {
        _focarNoCanal(canais, primeiro);
      } else {
        final g = _focoEscolhido;
        if (g != null && g.context != null && g.canRequestFocus) g.requestFocus();
      }
    });
  }

  /// O dono do foco está no ecrã (um que já saiu continua com o `context` antigo).
  static bool _noEcra(FocusNode f) => f.context?.mounted ?? false;

  /// Nos grupos: DIREITA vai sempre ao primeiro canal do grupo escolhido (a lista volta ao topo).
  KeyEventResult _teclaGrupos(KeyEvent e) {
    if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowRight) return KeyEventResult.ignored;
    final canais = _canaisVisiveis();
    final primeiro = _primeiroCanal(canais);
    if (primeiro < 0 || _focoColunaCanais.context == null) return KeyEventResult.ignored;
    _focarNoCanal(canais, primeiro);
    return KeyEventResult.handled;
  }

  /// ← na pesquisa volta aos grupos (se há coluna deles): sempre, em modo de leitura (comando); a
  /// escrever, só com o cursor no início do texto.
  bool _setaPesquisa(LogicalKeyboardKey k, bool aEscrever) {
    final s = _textoPesquisa.selection;
    final noInicio = !s.isValid || (s.isCollapsed && s.extentOffset <= 0);
    if (k != LogicalKeyboardKey.arrowLeft || (aEscrever && !noInicio)) return false;
    final g = _focoColunaGrupos.context == null ? null : _focoEscolhido;
    if (g == null || g.context == null) return false;
    g.requestFocus();
    return true;
  }

  /// Escolhe o grupo `g` (null = "Todos os canais"), com os canais a partir do primeiro. Com
  /// pesquisa de canais, apaga-a e abre o grupo, com o foco nele.
  void _escolherGrupo(String? g) {
    // um grupo encontrado pela pesquisa pode estar dentro de um país fechado
    if (_comTexto || _pesquisaCanais) {
      if (_gruposLidos[g]?.pais case final p?) _abertos.add(p);
    }
    // outro grupo: os canais dele aparecem a partir do primeiro (não onde o anterior estava)
    if (g != _grupo && _scrollCanais.hasClients) _scrollCanais.jumpTo(0);
    if (!_comTexto && _q.trim().isEmpty) {
      setState(() => _grupo = g);
      return;
    }
    _limparPesquisa();
    setState(() => _grupo = g);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focoEscolhido?.requestFocus();
    });
  }

  /// A escrever num campo (com o teclado): aí o Voltar só acaba a edição (é do [CampoTv]).
  /// Lê-se o campo como foi construído: o Voltar que acaba a edição ainda não o refez.
  bool _aEscreverEm(FocusNode foco) {
    final e = foco.context?.findAncestorWidgetOfExactType<EditableText>();
    return foco.hasFocus && e != null && !e.readOnly;
  }

  /// O Voltar do sistema com texto na pesquisa limpa-a; sem texto, sai.
  void _voltar(bool saiu, Object? _) {
    if (saiu || !_comTexto || _aEscreverEm(_focoPesquisa)) return;
    _limparPesquisa();
  }

  Future<void> _carregar() async {
    // com dados móveis, pergunta antes (uma lista grande tem vários MB)
    if (!await PoupancaDados.atual.autorizar(context, AcaoDados.canais)) {
      if (mounted && _conteudo == null) setState(() => _erro = tr('carregamento adiado para poupar dados móveis'));
      return;
    }
    if (!mounted) return;
    _cancelamento?.cancelar();
    final can = _cancelamento = Cancelamento();
    final antes = FocusManager.instance.primaryFocus;
    if (antes != _focoCancelar) _focoAntes = antes;
    setState(() {
      _aCarregar = true;
      _erro = null;
      _aviso = '';
    });
    // o loader cobre o ecrã: o foco vai para o "Cancelar"
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _aCarregar && _focoCancelar.context != null) _focoCancelar.requestFocus();
    });
    try {
      final conta = widget.lista.conta;
      final c = await widget.abrirLista(conta, cancelamento: can,
          aviso: (t) { if (mounted && identical(can, _cancelamento)) setState(() => _aviso = t); });
      await widget.biblioteca.guardarCanais(widget.lista.id, c);
      if (mounted) {
        _daCache = null;
        _mostrar(c);
      }
    } on Cancelado {
      // saiu do ecrã ou carregou em Cancelar
    } catch (e) {
      final texto = e is ErroLista ? e.mensagem : descreverErro(e);
      if (mounted && identical(can, _cancelamento)) {
        if (_conteudo == null) {
          setState(() => _erro = texto);
        } else {
          // os canais da cache continuam à vista
          mostrarMensagem(context, tr('Não foi possível atualizar: {0}', [texto]), tipo: MensagemTipo.erro);
        }
      }
      unawaited(_marcarSeMorta(e));
    } finally {
      if (mounted && identical(can, _cancelamento)) {
        setState(() => _aCarregar = false);
        _devolverFoco();
      }
    }
  }

  /// O loader fechou: o foco volta a quem o tinha (por exemplo "Atualizar"); sem ninguém, os
  /// widgets com foco automático (grupo escolhido, "Tentar de novo") ficam com ele.
  void _devolverFoco() {
    final antes = _focoAntes;
    _focoAntes = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (antes != null && antes.context != null && antes is! FocusScopeNode && antes.canRequestFocus) {
        antes.requestFocus();
      }
    });
  }

  /// Uma falha que prova que a lista não funciona (conta recusada/expirada/desativada, portal
  /// inexistente — `ErroLista.definitivo` —, uma M3U com 404/410 ou o host que já não existe no DNS) fica registada
  /// como uma verificação "Não funciona". Erros temporários (tempo esgotado, 5xx, 459…) não mudam
  /// o estado.
  Future<void> _marcarSeMorta(Object e) async {
    ResultadoVerificacao? r;
    if (e is ErroLista && e.definitivo) {
      r = ResultadoVerificacao(EstadoV.naoFunciona, e.mensagem);
    } else if (e is ErroHttp) {
      // o servidor respondeu: o host existe. Como no verificador, só o download de uma M3U com
      // um estado definitivo (404/410) é prova; um erro HTTP de uma API (Stalker/Xtream) não
      if (widget.lista.conta.tipo == Tipo.m3u) {
        final c = classificarFalha(e);
        if (c.estado == EstadoV.naoFunciona) r = c;
      }
    } else {
      // pode ser o DNS
      try {
        final d = await widget.dns(hostDe(widget.lista.conta.endereco));
        if (d?.estado == EstadoV.naoFunciona) r = d;
      } catch (_) {
        // sem prova, o estado fica
      }
    }
    if (r == null) return;
    try {
      await widget.biblioteca.registarVerificacao(widget.lista.id, paraUltima(r));
    } catch (_) {
      return; // não se gravou: fica para a próxima
    }
    if (mounted) setState(() {});
  }

  /// Os grupos à vista: os virtuais (Favoritos, Vistos há pouco), os fixados e os outros.
  List<String> _gruposVisiveis() {
    final c = _conteudo;
    if (c == null) return const [];
    final escondidos = widget.lista.gruposEscondidos;
    final fixados = [
      for (final g in widget.lista.gruposFixados)
        if (_porGrupo.containsKey(g) && (_verEscondidos || !escondidos.contains(g))) g,
    ];
    final presos = fixados.toSet();
    return [
      if (widget.lista.favoritos.isNotEmpty) grupoFavoritos,
      if (_vistosExistentes(c).isNotEmpty) grupoVistos,
      ...fixados,
      for (final g in c.grupos)
        if ((_verEscondidos || !escondidos.contains(g)) && !presos.contains(g)) g,
    ];
  }

  /// Os grupos que a pesquisa encontra (os quatro primeiros).
  List<String> _gruposAchados() {
    if (!_pesquisaCanais) return const [];
    final q = semAcentos(_q.trim());
    final escondidos = widget.lista.gruposEscondidos;
    return [
      for (final g in _conteudo?.grupos ?? const <String>[])
        if ((_verEscondidos || !escondidos.contains(g)) && _gruposSemAcentos[g]!.contains(q)) g,
    ].take(4).toList();
  }

  /// Os vistos há pouco que ainda estão na lista, do mais recente para o mais antigo.
  List<Canal> _vistosExistentes(ConteudoLista c) {
    final vistos = widget.lista.vistos;
    if (vistos.isEmpty) return const [];
    final porId = {for (final x in c.canais) x.id: x};
    return [for (final id in vistos) if (porId[id] case final x? when !x.separador) x];
  }

  List<Canal> _canaisVisiveis() {
    final c = _conteudo;
    if (c == null) return const [];
    final q = _pesquisaCanais ? semAcentos(_q.trim()) : '';
    final ordem = widget.lista.ordemCanais;
    final escondidos = widget.lista.gruposEscondidos;
    final grupo = _grupo == grupoFavoritos
        ? 'f:$_versaoFavoritos'
        : _grupo == grupoVistos ? 'v:${widget.lista.vistos.join(',')}' : 'g:${_grupo ?? ''}';
    final chave = '${ordem.name}|${_verEscondidos ? '' : escondidos.join('\u0000')}|'
        // a pesquisa é na lista inteira
        '${q.isNotEmpty ? 'q:$q|g:${_guia?.versaoDados}' : grupo}|${[for (final f in _so) f.name]}'
        '${_so.contains(FiltroCanais.favoritos) ? _versaoFavoritos : ''}'
        '${_so.contains(FiltroCanais.programacao) ? _guia?.estado : ''}';
    if (chave == _chaveVisiveis) return _visiveis;
    _chaveVisiveis = chave;
    _indice = 0;
    _aOrdenar = false;
    _pelPrograma = const {};
    _canalDetalhe = null;
    return _visiveis = q.isEmpty ? _soOsPedidos(_canaisDoGrupo(c)) : _procurar(c, q);
  }

  /// Só os canais que passam nos filtros ([_so]); com filtros, um título no meio já não separa nada.
  List<Canal> _soOsPedidos(List<Canal> canais) =>
      _so.isEmpty ? canais : [for (final x in canais) if (!x.separador && _passa(x)) x];

  bool _passa(Canal c) =>
      (!_so.contains(FiltroCanais.programacao) || _guia?.agoraESeguinteDe(c).$1 != null) &&
      (!_so.contains(FiltroCanais.favoritos) || widget.lista.favoritos.contains(c.id)) &&
      (!_so.contains(FiltroCanais.hd) || dizHd(c.nome));

  /// Os canais do grupo escolhido (ou todos), pela ordem escolhida.
  List<Canal> _canaisDoGrupo(ConteudoLista c) {
    // sem grupo, os grupos escondidos ficam de fora
    final escondidos = widget.lista.gruposEscondidos;
    final semEscondidos = _verEscondidos || escondidos.isEmpty;
    bool visivel(int i) => semEscondidos || !escondidos.contains(c.canais[i].grupo);
    final favoritos = widget.lista.favoritos;
    // poucos (até maxVistos), pela ordem em que se viram
    if (_grupo == grupoVistos) return _vistosExistentes(c);
    if (widget.lista.ordemCanais != OrdemCanais.az) {
      // pela ordem da lista: as listas já feitas, sem copiar
      if (_grupo == grupoFavoritos) {
        return [for (final x in c.canais) if (favoritos.contains(x.id) && !x.separador) x];
      }
      if (_grupo != null) return _porGrupo[_grupo] ?? const [];
      return semEscondidos ? c.canais : [for (final x in c.canais) if (!escondidos.contains(x.grupo)) x];
    }
    // as posições em `canais` do que fica à vista
    final List<int> pos;
    if (_grupo == grupoFavoritos) {
      pos = [for (var i = 0; i < c.canais.length; i++) if (favoritos.contains(c.canais[i].id)) i];
    } else if (_grupo != null) {
      pos = List.of(_posicoesPorGrupo[_grupo] ?? const <int>[]);
    } else if (_ordemAz != null) {
      // "Todos os canais" A–Z: a ordem já feita (com 100 mil, ordenar aqui congelava a TV)
      return [for (final i in _ordemAz!) if (visivel(i) && !c.canais[i].separador) c.canais[i]];
    } else {
      pos = [for (var i = 0; i < c.canais.length; i++) if (visivel(i)) i];
    }
    _porAz(pos);
    // fora da ordem da lista, um separador já não separa nada
    return [for (final i in pos) if (!c.canais[i].separador) c.canais[i]];
  }

  /// Ordena as posições pelo lugar na ordem A–Z já feita, sem refazer os nomes sem acentos. Se ela
  /// ainda não está pronta, fica a ordem original e troca-se depois.
  void _porAz(List<int> pos) {
    final lugar = _lugarAz;
    if (lugar == null) {
      _aOrdenar = true;
    } else {
      pos.sort((a, b) => lugar[a] - lugar[b]);
    }
  }

  /// A pesquisa na lista inteira: os canais pelo nome (ou pelo número) e, depois, os encontrados pelo
  /// programa a dar ou pelo seguinte. Com mais do que canais pelo nome, cada parte leva um título.
  List<Canal> _procurar(ConteudoLista c, String q) {
    final escondidos = widget.lista.gruposEscondidos;
    final numero = int.tryParse(q); // um número escrito também encontra o canal com esse número
    bool serve(int i) {
      final x = c.canais[i];
      return !x.separador && (_verEscondidos || !escondidos.contains(x.grupo)) && _passa(x);
    }

    final nomes = _nomes ??= [for (final x in c.canais) semAcentos(x.nome)];
    final pos = [
      for (var i = 0; i < nomes.length; i++)
        if ((nomes[i].contains(q) || (numero != null && c.canais[i].numero == numero)) && serve(i)) i,
    ];
    if (widget.lista.ordemCanais == OrdemCanais.az) _porAz(pos);
    final achados = q.length >= 2 && numero == null
        ? (_guia?.procurar(q) ?? const <String, EncontradoPeloPrograma>{})
        : const <String, EncontradoPeloPrograma>{};
    final ja = pos.toSet();
    final extra = [
      if (achados.isNotEmpty)
        for (var i = 0; i < c.canais.length; i++)
          if (achados.containsKey(c.canais[i].id) && !ja.contains(i) && serve(i)) i,
    ];
    _pelPrograma = {for (final i in extra) c.canais[i].id: achados[c.canais[i].id]!};
    if (extra.isEmpty && _gruposAchados().isEmpty) return [for (final i in pos) c.canais[i]];
    List<Canal> parte(String titulo, Iterable<int> quais) =>
        quais.isEmpty ? const [] : [_titulo(titulo), for (final i in quais) c.canais[i]];
    bool aDar(int i) => _pelPrograma[c.canais[i].id]!.aDar;
    return [
      ...parte(tr('Canais'), pos),
      ...parte(tr('A dar agora'), extra.where(aDar)),
      ...parte(tr('A seguir'), extra.where((i) => !aDar(i))),
    ];
  }

  /// Um título no meio dos resultados, na forma dos que as listas trazem ([Canal.separador]).
  static Canal _titulo(String t) => Canal(id: '#titulo $t', nome: '#### $t ####', grupo: '');

  /// Quantos canais tem "Todos os canais" (sem os dos grupos escondidos, se não estão à vista).
  int _totalTodos(ConteudoLista c) {
    final escondidos = widget.lista.gruposEscondidos;
    if (_verEscondidos || escondidos.isEmpty) return c.totalCanais;
    var n = c.totalCanais;
    for (final g in escondidos) {
      n -= _contagens[g] ?? 0;
    }
    return n;
  }

  /// Os lugares dos separadores em `canais`, por ordem (guardados para a mesma lista: com 100 mil
  /// canais não se refazem a cada build).
  List<int> _separadores(List<Canal> canais) {
    if (identical(canais, _separadoresDe)) return _lugaresSeparadores;
    _separadoresDe = canais;
    return _lugaresSeparadores = [for (var i = 0; i < canais.length; i++) if (canais[i].separador) i];
  }

  List<Canal>? _separadoresDe;
  List<int> _lugaresSeparadores = const [];

  /// O primeiro que é mesmo um canal (−1 = não há nenhum).
  int _primeiroCanal(List<Canal> canais) => canais.indexWhere((c) => !c.separador);

  /// Guarda o canal para o "Continuar a ver", quando dá imagem (em segundo plano; uma falha não incomoda).
  void _registarVisto(Canal c) =>
      unawaited(widget.biblioteca.registarVisto(widget.lista.id, c).catchError((Object _) {}));

  Future<void> _abrirCanal(List<Canal> canais, int i) async {
    if (canais[i].separador) return;
    final volta = widget.abrir != null
        ? await widget.abrir!(canais, i)
        : await abrirCanal(context, widget.lista, canais, i,
            aoVer: _registarVisto,
            programasDe: _guia?.programasAgora,
            programaGuardado: (c) => _guia?.agoraESeguinteDe(c).$1);
    if (volta == null || volta < 0 || volta >= canais.length) return;
    if (!mounted) return;
    // a lista visível ainda é a mesma que foi para o player? Então foca o canal que tocava.
    if (!identical(canais, _canaisVisiveis())) return;
    _focarNoCanal(canais, volta);
  }

  /// Dá o foco ao canal `i`, já à vista. Com `ja`, sem esperar pela próxima imagem (a linha está
  /// construída); senão depois dela, que a lista pode ter acabado de mudar.
  void _darFoco(List<Canal> canais, int i, {bool ja = false, int tentativas = 2}) {
    _indice = i;
    _destacar(canais[i]);
    final no = _focosCanais[i];
    if (ja && no != null && no.context != null) return no.requestFocus();
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !identical(canais, _canaisVisiveis())) return;
        final no = _focosCanais[i];
        if (no != null && no.context != null) {
          no.requestFocus();
          // a ordem da lista pode ter mudado por baixo do foco: ninguém o anuncia outra vez
          _indice = i;
          _destacar(canais[i]);
        } else if (tentativas > 0 && _scrollCanais.hasClients) {
          _scrollCanais.jumpTo(_aoMeio(canais, i));
          _darFoco(canais, i, tentativas: tentativas - 1);
        }
      })
      ..ensureVisualUpdate();
  }

  double _aoMeio(List<Canal> canais, int i) =>
      _medidas.aoMeio(i: i, n: canais.length, altura: _scrollCanais.position.viewportDimension);

  /// Salta até ao canal `i` (deixa-o a meio) e dá-lhe o foco.
  void _focarNoCanal(List<Canal> canais, int i) {
    if (_scrollCanais.hasClients) _scrollCanais.jumpTo(_aoMeio(canais, i));
    _darFoco(canais, i);
  }

  /// ↑ (`d` −1) ou ↓ (1) num canal: o foco passa ao canal a seguir, por cima dos títulos do meio, e a
  /// lista desliza só o preciso. Não refaz o ecrã. Devolve false no primeiro (o foco sai da lista).
  bool _passar(int d) {
    final canais = _canaisVisiveis();
    var j = _indice + d;
    while (j >= 0 && j < canais.length && canais[j].separador) {
      j += d;
    }
    if (j < 0) return false;
    _andou();
    if (j >= canais.length) return true; // no último (ou só com títulos por baixo): fica onde está
    if (_scrollCanais.hasClients) {
      final p = _scrollCanais.position;
      andarSuave(p, _medidas.alvo(i: j, n: canais.length, altura: p.viewportDimension, andar: destinoDe(p),
          primeiro: _primeiroCanal(canais)));
    }
    _darFoco(canais, j, ja: true);
    return true;
  }

  /// BAIXO na pesquisa (e em «Ordem e filtros»): vai ao canal onde se estava, se está à vista; senão ao primeiro.
  bool _descerAosCanais() {
    final canais = _canaisVisiveis();
    final primeiro = _primeiroCanal(canais);
    if (primeiro < 0 || !_scrollCanais.hasClients) {
      if (!_noEcra(_focoGrupoAchado)) return false;
      _focoGrupoAchado.requestFocus();
      return true;
    }
    final p = _scrollCanais.position;
    bool aVista(int i) {
      final y = _medidas.inicioDaLinha(i) - p.pixels;
      return y >= -1 && y + _medidas.linha <= p.viewportDimension + 1;
    }

    final i = _indice < canais.length && !canais[_indice].separador ? _indice : primeiro;
    aVista(i) ? _darFoco(canais, i) : _focarNoCanal(canais, primeiro);
    return true;
  }

  void _atualizar() {
    if (_aCarregar) return; // fica ligado (não perde o foco); a meio do carregamento não faz nada
    _carregar();
  }

  void _cancelarCarregamento() {
    _cancelamento?.cancelar();
    setState(() {
      _aCarregar = false;
      // sem canais, o corpo mostra "Tentar de novo" (com o foco), em vez de ficar vazio
      if (_conteudo == null) _erro = tr('carregamento cancelado');
    });
    _devolverFoco();
  }

  @override
  Widget build(BuildContext context) {
    final largo = MediaQuery.sizeOf(context).width >= 720;
    // o Voltar com texto na pesquisa limpa-a em vez de sair
    return PopScope(
      canPop: !_comTexto,
      onPopInvokedWithResult: _voltar,
      child: Atalhos(
      teclas: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
          if (_focoPesquisa.context != null && !_aCarregar) _focoPesquisa.requestFocus();
        },
        const SingleActivator(LogicalKeyboardKey.f5): _atualizar,
      },
      child: Scaffold(
      body: SafeArea(
        child: Stack(children: [
          // com o loader por cima, nada de baixo recebe o foco
          ExcludeFocus(
            excluding: _aCarregar,
            // Menu (do comando) abre as opções dos canais
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              onKeyEvent: (_, e) {
                if (e is! KeyDownEvent) return KeyEventResult.ignored;
                if (e.logicalKey == LogicalKeyboardKey.contextMenu && _conteudo != null) {
                  _opcoes();
                  return KeyEventResult.handled;
                }
                // a tecla Voltar com texto na pesquisa limpa-a (a escrever, o campo fica com ela)
                if (_comTexto &&
                    (e.logicalKey == LogicalKeyboardKey.goBack || e.logicalKey == LogicalKeyboardKey.escape)) {
                  _limparPesquisa();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: Column(children: [
                if (largo)
                  Expanded(child: LayoutBuilder(builder: _corpoLargo))
                else ...[
                  _barraTopo(),
                  Expanded(child: _corpo()),
                ],
                BarraTeclas(_comTexto
                    ? const [('↑', 'pesquisa'), ('OK', 'abrir'), ('Voltar', 'limpar')]
                    : const [
                        ('OK', 'ver'),
                        ('OK mantido', 'favorito'),
                        ('←', 'grupos'),
                        ('0–9', 'ir para o canal'),
                        ('Menu', 'opções dos canais'),
                      ],
                    computador: _comTexto
                        ? const [('↑', 'pesquisa'), ('Enter', 'abrir'), ('Esc', 'limpar')]
                        : const [
                            ('Enter', 'ver'),
                            ('Botão direito', 'opções do canal'),
                            ('0–9', 'ir para o canal'),
                            ('Ctrl+F', 'pesquisar'),
                            ('F5', 'atualizar'),
                            ('Esc', 'voltar'),
                          ]),
              ]),
            ),
          ),
          // sem cache (ou ao atualizar): o loader em ecrã cheio
          if (_aCarregar)
            Positioned.fill(
              child: Builder(builder: (_) {
                final (passo, progresso) = passoCarregamento(_aviso);
                return CarregadorCanais(
                  passo: passo,
                  progresso: progresso,
                  focoCancelar: _focoCancelar,
                  aoCancelar: _cancelarCarregamento,
                  titulo: _conteudo == null ? tr('A carregar os canais') : tr('A atualizar os canais'),
                );
              }),
            ),
        ]),
      ),
    ),
    ),
    );
  }

  /// ‹ (sai sempre, mesmo com texto na pesquisa: pop() não passa pelo PopScope).
  Widget _botaoVoltar() => IconButton(
        key: const Key('voltar-inicio'),
        tooltip: tr('Voltar ao Início'),
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      );

  /// O nome da lista e, por baixo, se funciona e até quando.
  Widget _nomeEEstado(int linhas) {
    final tv = ecraTv(context);
    final u = widget.lista.ultima;
    final validade = textoValidade(u?.validade ?? '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(widget.lista.nomeMostrado,
          maxLines: linhas,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontFamily: Tokens.letraTitulos, fontSize: tv ? 22 : 18, fontWeight: FontWeight.w600, height: 1.2)),
      const SizedBox(height: 2),
      PilulaEstado(estadoDe(widget.lista), detalhe: validade.isEmpty ? null : validade, compacta: true, discreta: true),
    ]);
  }

  /// O menu ⋮: a ordem, os grupos escondidos e «Atualizar canais»; no fim, de quando é o que se vê.
  Widget _menuLista() {
    final l = widget.lista;
    final az = l.ordemCanais == OrdemCanais.az;
    final n = l.gruposEscondidos.length;
    final tv = ecraTv(context);
    final letra = TextStyle(fontSize: tv ? 17 : 15);
    PopupMenuItem<Object> item(OpcaoCanais o, String texto, {bool ativo = true, bool marcado = false}) =>
        PopupMenuItem(
          value: o,
          enabled: ativo,
          child: Row(children: [
            Expanded(child: Text(texto, style: letra)),
            if (marcado) const Padding(
              padding: EdgeInsets.only(left: Tokens.e8),
              child: Icon(Icons.check_rounded, color: Tokens.anelFoco),
            ),
          ]),
        );
    final u = l.ultima;
    final quando = u == null ? '' : dataRelativa(u.data);
    final notas = [
      u == null
          ? tr('Ainda não foi verificada')
          // "hoje às 14:05", "há 3 dias" ou uma data ("em 02/01/2026")
          : tr('Verificada {0}{1}', [quando.startsWith(RegExp('[0-9]')) ? tr('em ') : '', quando]),
      if (_daCache != null) tr('canais de {0}', [dataRelativa(_daCache!)]),
    ];
    return PopupMenuButton<Object>(
      key: const Key('menu-lista-aberta'),
      tooltip: tr('Mais opções'),
      enabled: _conteudo != null,
      icon: const Icon(Icons.more_vert),
      // «Atualizar canais» não é uma opção dos canais: vai como o próprio [_atualizar]
      onSelected: (o) => o is OpcaoCanais ? _aplicarOpcao(o, null) : _atualizar(),
      itemBuilder: (_) => [
        item(OpcaoCanais.ordemLista, tr('Ordem: da lista'), marcado: !az),
        item(OpcaoCanais.ordemAz, tr('Ordem: A–Z'), marcado: az),
        if (_verEscondidos)
          item(OpcaoCanais.ocultarEscondidos, tr('Ocultar grupos escondidos'))
        else
          item(OpcaoCanais.verEscondidos, tr('Mostrar grupos escondidos ({0})', [n]), ativo: n > 0),
        const PopupMenuDivider(),
        PopupMenuItem<Object>(value: _atualizar, child: Text(tr('Atualizar canais'), style: letra)),
        PopupMenuItem<Object>(
          key: const Key('notas-lista'),
          enabled: false,
          height: 36,
          child: Text(notas.join('\n'), style: TextStyle(color: Tokens.texto2, fontSize: tv ? 14 : 12.5, height: 1.5)),
        ),
      ],
    );
  }

  /// O topo fora do ecrã largo: ←, o nome com o estado, e ⋮.
  Widget _barraTopo() => Padding(
        padding: const EdgeInsets.fromLTRB(Tokens.e4, Tokens.e4, Tokens.e4, 0),
        child: Row(children: [
          _botaoVoltar(),
          const SizedBox(width: Tokens.e4),
          Expanded(child: _nomeEEstado(2)),
          _menuLista(),
        ]),
      );

  /// O ecrã na TV e no computador: os grupos, os canais e, à direita, a imagem com o programa por baixo.
  Widget _corpoLargo(BuildContext context, BoxConstraints c) {
    final f = MedidasColunas.fator(context);
    final m = MedidasColunas.de(context, c.biggest);
    final barra = (58 * f).ceilToDouble();
    Widget topo(List<Widget> filhos) => SizedBox(
          height: barra,
          child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: MedidasColunas.letraMaxima, child: Row(children: filhos)),
        );
    final nome = topo([_botaoVoltar(), const SizedBox(width: Tokens.e4), Expanded(child: _nomeEEstado(1))]);
    if (_conteudo == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const SizedBox(width: Tokens.e8),
          Expanded(child: nome),
          _menuLista(),
          const SizedBox(width: Tokens.e8),
        ]),
        Expanded(
          child: _erro != null
              ? _semLista()
              // os blocos no sítio onde os grupos e os canais vão aparecer
              : _entrou
                  ? _esqueleto(ecraTv(context), colunas: m)
                  : const SizedBox(),
        ),
      ]);
    }
    final canais = _canaisVisiveis();
    final achados = _gruposAchados();
    return Stack(children: [
      Positioned(
        right: 0,
        top: 0,
        width: m.imagem.width,
        height: m.imagem.height,
        child: ImagemDestaqueLista(child: _imagemDestaque(canais)),
      ),
      Positioned(
        right: 0,
        width: m.detalhe,
        top: m.imagem.height,
        bottom: Tokens.e8,
        child: Padding(
          padding: EdgeInsets.only(left: 22, right: m.detalhe < 340 ? Tokens.e16 : Tokens.e32),
          child: KeyedSubtree(key: const Key('destaque-lista'), child: _textoDestaque(canais)),
        ),
      ),
      Positioned(
        left: Tokens.e8,
        width: m.grupos - Tokens.e8,
        top: 0,
        bottom: 0,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [nome, Expanded(child: _colunaGrupos())]),
      ),
      Positioned(
        left: m.grupos,
        right: m.detalhe,
        top: 0,
        bottom: 0,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          topo([
            const SizedBox(width: Tokens.e16),
            Expanded(child: _campoPesquisa(folga: EdgeInsets.zero)),
            _menuLista(),
          ]),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: 46 * f),
            child: _cabecalhoCanais(canais, _pesquisaCanais),
          ),
          ?_notaGuiaPesquisa(),
          ?_filtrosAtivos(),
          if (achados.isNotEmpty) _gruposEncontrados(achados),
          Expanded(child: Padding(padding: const EdgeInsets.only(left: Tokens.e8), child: _listaCanais(canais))),
        ]),
      ),
    ]);
  }

  /// Os filtros e a ordem que não são os de origem, com um X em cada um (null = nenhum).
  Widget? _filtrosAtivos() {
    final az = widget.lista.ordemCanais == OrdemCanais.az;
    if (_so.isEmpty && !az) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tokens.e16, 2, Tokens.e16, Tokens.e8),
      child: FiltrosAtivos(az: az, ativos: _so, aoTirar: _filtrar, aoTirarOrdem: () => _mudarOrdem(OrdemCanais.lista)),
    );
  }

  /// Os grupos que a pesquisa encontrou: escolher um limpa a pesquisa e abre-o.
  Widget _gruposEncontrados(List<String> grupos) {
    final tv = ecraTv(context);
    final q = semAcentos(_q.trim());
    return Padding(
      key: const Key('grupos-encontrados'),
      padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e4, Tokens.e16, Tokens.e4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Grupos'),
            style: TextStyle(color: Tokens.anelFoco, fontSize: tv ? 16 : 13.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: Tokens.e8),
        Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
          for (final (i, g) in grupos.indexed)
            RealceFoco(
              raio: 18,
              construir: (_, aoMudarFoco) => Material(
                color: Tokens.vidroForte,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  focusNode: i == 0 ? _focoGrupoAchado : null,
                  borderRadius: BorderRadius.circular(18),
                  onFocusChange: aoMudarFoco,
                  onTap: () => _escolherGrupo(g),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: ecraTelemovel(context) ? 13 : 8),
                    child: _comRealce(_nomeGrupo(g), q,
                        TextStyle(fontSize: tv ? 17 : 14, fontWeight: FontWeight.w500, height: 1.25)),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

  /// O canal do destaque: o último por onde se passou, ou o primeiro à vista (null = não há canais).
  Canal? _canalDoDestaque(List<Canal> canais, [Canal? c]) {
    if (c ?? _canalDetalhe case final escolhido?) return escolhido;
    final primeiro = _primeiroCanal(canais);
    return primeiro < 0 ? null : canais[primeiro];
  }

  Widget _textoDestaque(List<Canal> canais) => ValueListenableBuilder(
        valueListenable: _canalTexto,
        builder: (context, escolhido, _) {
          final c = _canalDoDestaque(canais, escolhido);
          return AnimatedSwitcher(
            duration: duracaoAnimada(context),
            switchInCurve: Tokens.curva,
            layoutBuilder: (atual, antes) => Stack(fit: StackFit.expand, children: [...antes, ?atual]),
            child: c == null
                ? const SizedBox.shrink()
                : DestaqueLista(
                    key: ValueKey(c.id),
                    canal: c,
                    nome: lerQualidade(c.nome.substring(_comeco(canais).length)).$1,
                    semLogo: _eBandeira(c),
                    numero: '${c.numero ?? canais.indexOf(c) + 1}',
                    guia: _guia,
                    favorito: widget.lista.favoritos.contains(c.id),
                  ),
          );
        },
      );

  /// O começo repetido em todos os canais à vista («PT: »), que não se mostra. Guardado para a mesma
  /// lista.
  String _comeco(List<Canal> canais) {
    if (!identical(canais, _comecoDe)) {
      _comecoDe = canais;
      _comecoGuardado = comecoRepetido(canais);
    }
    return _comecoGuardado;
  }

  List<Canal>? _comecoDe;
  String _comecoGuardado = '';

  /// O logótipo do canal é o de quase todos os do grupo dele (uma bandeira): não o distingue.
  bool _eBandeira(Canal c) =>
      c.logo.isNotEmpty &&
      c.logo == _bandeiras.putIfAbsent(c.grupo, () => logotipoRepetido(_porGrupo[c.grupo] ?? const []));

  /// O vídeo (ou a última imagem, ou o logótipo) do canal do destaque; tocar nele abre o canal.
  Widget _imagemDestaque(List<Canal> canais) => ValueListenableBuilder(
        valueListenable: _canalImagem,
        builder: (context, escolhido, _) {
          final c = _canalDoDestaque(canais, escolhido);
          final l = widget.lista;
          return AnimatedSwitcher(
            duration: duracaoAnimada(context),
            layoutBuilder: (atual, antes) => Stack(fit: StackFit.expand, children: [...antes, ?atual]),
            child: c == null
                ? const SizedBox.shrink()
                : GestureDetector(
                    key: ValueKey(c.id),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final i = canais.indexOf(c);
                      if (i >= 0) unawaited(_abrirCanal(canais, i));
                    },
                    child: VideoDestaque(
                      chave: '${l.id}|${c.id}',
                      fonte: () => Protocolo.para(l.conta).fonte(l.conta, c),
                      semImagem: SemImagemDestaque(
                          CanalDestaque(lista: l, canal: c.id, nome: c.nome, grupo: c.grupo, logo: c.logo)),
                      verificacoes: widget.verificacoes,
                      emMovimento: _aAndar,
                    ),
                  ),
          );
        },
      );

  Widget _semLista() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Tokens.e24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SuperficieVidro(
              padding: const EdgeInsets.all(Tokens.e24),
              elevacao: 2,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline, size: 48, color: Tokens.mau),
                const SizedBox(height: Tokens.e12),
                Text(tr('Não foi possível abrir a lista: {0}', [_erro]), textAlign: TextAlign.center),
                const SizedBox(height: Tokens.e16),
                FilledButton(autofocus: true, onPressed: _carregar, child: Text(tr('Tentar de novo'))),
              ]),
            ),
          ),
        ),
      );

  /// O corpo fora do ecrã largo (telemóvel e janelas estreitas): a pesquisa, os grupos numa fila e os
  /// canais.
  Widget _corpo() {
    if (_conteudo == null) {
      if (_erro != null) return _semLista();
      // a ler a cache ou a carregar do servidor: o esqueleto a brilhar
      return _entrou ? _esqueleto(ecraTv(context)) : const SizedBox.expand();
    }
    final canais = _canaisVisiveis();
    final achados = _gruposAchados();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _campoPesquisa(folga: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e8, Tokens.e16, 0)),
      _filaGrupos(),
      _cabecalhoCanais(canais, _pesquisaCanais),
      ?_notaGuiaPesquisa(),
      ?_filtrosAtivos(),
      if (achados.isNotEmpty) _gruposEncontrados(achados),
      Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Tokens.e8), child: _listaCanais(canais))),
    ]);
  }

  /// Os grupos numa fila que desliza. À esquerda, sempre à mão, «Grupos» abre a lista toda, com
  /// pesquisa.
  Widget _filaGrupos() {
    final grupos = _gruposVisiveis();
    final f = math.max(1.0, fatorTexto(context));
    return SizedBox(
      height: 8 + Tokens.alvoToque * f,
      child: Padding(
        padding: const EdgeInsets.only(left: Tokens.e16, top: Tokens.e8),
        child: Row(children: [
          // liso, sem o azul dos botões cheios: ao lado dele só o grupo escolhido é azul
          OutlinedButton.icon(
            key: const Key('botao-grupo'),
            style: OutlinedButton.styleFrom(
              backgroundColor: Tokens.superficie3,
              foregroundColor: Tokens.texto,
              minimumSize: const Size(0, Tokens.alvoToque),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: _escolherNaFolha,
            icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
            label: Text(tr('Grupos')),
          ),
          const SizedBox(width: Tokens.e8),
          Expanded(
            child: FilaEsbatida(
              child: FilaGrupos(
                key: const Key('fila-grupos'),
                // o 1.º, «Todos», tira a escolha do grupo
                nomes: [tr('Todos'), for (final g in grupos) _nomeGrupo(g)],
                // a pesquisa é em toda a lista: nenhum grupo está marcado
                escolhido: _pesquisaCanais ? -1 : (_grupo == null ? 0 : grupos.indexOf(_grupo!) + 1),
                aoEscolher: (i) => _escolherGrupo(i == 0 ? null : grupos[i - 1]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// Com pesquisa e sem o guia de todos os canais, diz porque é que não aparece nada pelo programa.
  Widget? _notaGuiaPesquisa() {
    final g = _guia;
    if (g == null || !_pesquisaCanais || g.pesquisaDisponivel) return null;
    final texto = g.poupado
        ? tr('A programação de todos os canais ficou por descarregar (dados móveis): a pesquisa é só pelo nome.')
        : g.estado == EstadoGuia.aCarregar
            ? tr('A carregar a programação: a pesquisa pelo programa ainda não está completa.')
            : tr('Esta lista não tem a programação de todos os canais: a pesquisa é só pelo nome.');
    return Padding(
      key: const Key('nota-guia-pesquisa'),
      padding: const EdgeInsets.fromLTRB(Tokens.e16, 0, Tokens.e16, Tokens.e4),
      child: Text(texto, style: TextStyle(color: Tokens.texto2, fontSize: ecraTv(context) ? 14 : 12.5)),
    );
  }

  /// No telemóvel: os detalhes do canal numa folha, com «Ver» e os favoritos.
  Future<void> _detalhesNoTelemovel(List<Canal> canais, int i) async {
    final c = canais[i];
    final fav = widget.lista.favoritos.contains(c.id);
    final r = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        key: const Key('folha-detalhes'),
        padding: const EdgeInsets.fromLTRB(Tokens.e16, 0, Tokens.e16, Tokens.e16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PainelCanal(canal: c, numero: '${c.numero ?? i + 1}', grupo: _nomeGrupo(c.grupo), guia: _guia,
              favorito: fav, compacto: true),
          const SizedBox(height: Tokens.e24),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Tokens.alvoToque)),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded),
                label: Text(fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'), maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                onPressed: () => Navigator.pop(ctx, 'favorito'),
              ),
            ),
            const SizedBox(width: Tokens.e12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Tokens.alvoToque)),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(tr('Ver')),
                onPressed: () => Navigator.pop(ctx, 'ver'),
              ),
            ),
          ]),
        ]),
      ),
    );
    if (!mounted) return;
    if (r == 'ver') {
      unawaited(_abrirCanal(canais, i));
    } else if (r == 'favorito') {
      _alternarFavorito(canais, i);
    }
  }

  /// O nome de um grupo para mostrar (null = «Todos os canais»).
  String _nomeGrupo(String? g) {
    if (g == null) return tr('Todos os canais');
    if (g == grupoFavoritos) return tr('Favoritos');
    if (g == grupoVistos || g == semGrupo) return tr(g);
    return nomeComPais(_gruposLidos[g] ?? (pais: null, nome: g));
  }

  /// Quantos canais tem o grupo `g` (os virtuais incluídos).
  int _contagemGrupo(String g) => g == grupoFavoritos
      ? widget.lista.favoritos.length
      : g == grupoVistos ? _vistosExistentes(_conteudo!).length : (_contagens[g] ?? 0);

  /// A programação de um canal, por inteiro: a dar (com a descrição toda), a seguir e depois.
  Future<void> _verProgramacao(Canal c) async {
    final canais = _canaisVisiveis();
    await abrirJanela<void>(
      context,
      (ctx) => Janela(
        key: const Key('programacao-canal'),
        titulo: tr('Programação'),
        largura: 520,
        acoes: [
          FilledButton(autofocus: true, onPressed: () => Navigator.pop(ctx), child: Text(tr('Fechar'))),
        ],
        child: PainelCanal(
            canal: c,
            numero: '${c.numero ?? canais.indexOf(c) + 1}',
            grupo: _nomeGrupo(c.grupo),
            guia: _guia,
            favorito: widget.lista.favoritos.contains(c.id),
            compacto: true),
      ),
    );
  }

  /// A folha dos grupos (telemóvel): pesquisa, «Todos os canais», Favoritos e Vistos (se houver)
  /// e cada grupo com a contagem (os escondidos só com «Mostrar grupos escondidos»). Escolher um
  /// fecha-a e mostra-o; o toque longo num grupo abre o menu dele; arrastar para baixo fecha-a.
  Future<void> _escolherNaFolha() async {
    final c = _conteudo;
    if (c == null) return;
    final todos = _gruposVisiveis();
    final escondidos = widget.lista.gruposEscondidos;
    final altura = MediaQuery.sizeOf(context).height;
    // o grupo escolhido (que não «Todos os canais», sempre a 1.ª) fica à vista quando a folha abre
    final chaveEscolhido = GlobalKey();
    final rolar = ScrollController();
    if (_grupo != null) {
      var tentativas = 0;
      void mostrarEscolhido(Duration _) {
        final ctx = chaveEscolhido.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, alignment: .3);
          return;
        }
        // a linha ainda não foi construída (a lista só constrói o que está perto da vista):
        // desce-se uma folha e tenta-se no frame seguinte
        if (!rolar.hasClients || tentativas++ > 50) return;
        final p = rolar.position;
        if (p.pixels >= p.maxScrollExtent) return;
        rolar.jumpTo((p.pixels + p.viewportDimension).clamp(0, p.maxScrollExtent));
        WidgetsBinding.instance.addPostFrameCallback(mostrarEscolhido);
      }

      WidgetsBinding.instance.addPostFrameCallback(mostrarEscolhido);
    }
    // (grupo, false) = escolheu (null = «Todos os canais»); (grupo, true) = toque longo (o menu
    // do grupo); null = fechou sem escolher
    final r = await showModalBottomSheet<(String?, bool)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) {
        var q = '';
        // a altura da folha ao abrir: com a pesquisa nunca fica mais baixa (não salta a cada tecla)
        double? alturaInicial;
        final chaveFolha = GlobalKey();
        return StatefulBuilder(builder: (ctx, mudar) {
          final busca = semAcentos(q.trim());
          // com pesquisa, só os grupos encontrados (sem Favoritos nem Vistos, como no filtro da TV)
          final grupos = busca.isEmpty
              ? todos
              : [
                  for (final g in c.grupos)
                    if (todos.contains(g) && (_gruposSemAcentos[g] ?? semAcentos(g)).contains(busca)) g,
                ];
          Widget linha(String? g, int n) {
            final escondido = g != null && escondidos.contains(g);
            final real = g != null && g != grupoFavoritos && g != grupoVistos;
            return ListTile(
              key: g != null && g == _grupo ? chaveEscolhido : null,
              selected: g == _grupo,
              title: _comRealce(_nomeGrupo(g), g == null ? '' : busca,
                  TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: escondido ? Tokens.texto2 : null),
                  linhas: 2),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (escondido) ...[
                  Icon(Icons.visibility_off_outlined, size: 16, color: Tokens.texto2, semanticLabel: tr('escondido')),
                  const SizedBox(width: 6),
                ],
                if (real && widget.lista.gruposFixados.contains(g)) ...[
                  Icon(Icons.push_pin_rounded, size: 16, color: Tokens.anelFoco, semanticLabel: tr('Fixado')),
                  const SizedBox(width: 6),
                ],
                Text('$n', style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
              ]),
              onTap: () => Navigator.pop(ctx, (g, false)),
              onLongPress: real ? () => Navigator.pop(ctx, (g, true)) : null,
            );
          }

          if (alturaInicial == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final caixa = chaveFolha.currentContext?.findRenderObject();
              if (caixa is RenderBox && caixa.hasSize) alturaInicial = caixa.size.height;
            });
          }
          final maxima = altura * .85;
          final teclado = MediaQuery.viewInsetsOf(ctx).bottom;
          return ConstrainedBox(
            key: const Key('folha-grupos'),
            constraints: BoxConstraints(
              minHeight: alturaInicial == null ? 0 : math.min(alturaInicial! + teclado, maxima),
              maxHeight: maxima,
            ),
            child: Padding(
              // o teclado no ecrã não tapa a lista
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
              child: Column(key: chaveFolha, mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Tokens.e16, 0, Tokens.e16, Tokens.e8),
                  child: CampoTv(
                    decoration: InputDecoration(prefixIcon: Icon(Icons.search), hintText: tr('Pesquisar grupos')),
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => mudar(() => q = v),
                  ),
                ),
                Flexible(
                  child: ListView(
                    controller: rolar,
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: Tokens.e8),
                    children: [
                      // «Todos os canais» nunca é filtrada
                      linha(null, _totalTodos(c)),
                      for (final g in grupos) linha(g, _contagemGrupo(g)),
                      if (busca.isNotEmpty && grupos.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e12),
                          child: Text(tr('Nenhum grupo'), style: TextStyle(color: Tokens.texto2, fontSize: 15)),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          );
        });
      },
    );
    rolar.dispose();
    if (r == null || !mounted) return;
    final (g, menu) = r;
    if (menu) {
      unawaited(_opcoes(g));
    } else {
      _escolherGrupo(g);
    }
  }

  /// Enquanto carrega: blocos com a forma dos grupos e dos canais, com um brilho a passar.
  /// Com [colunas] (o ecrã largo) há também a coluna dos grupos.
  Widget _esqueleto(bool tv, {MedidasColunas? colunas}) {
    final h = _alturaCanal();
    final logo = LinhaCanal.tamanhoLogo(context);
    Widget canal(int i) => SizedBox(
          height: h,
          child: Row(children: [
            BlocoEsqueleto(largura: logo, altura: logo, raio: 10),
            const SizedBox(width: Tokens.e16),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                    widthFactor: .35 + (i * 37 % 40) / 100, child: const BlocoEsqueleto(altura: 14)),
              ),
            ),
          ]),
        );
    final canais = Column(children: [for (var i = 0; i < 14; i++) canal(i)]);
    final colunaGrupos = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const BlocoEsqueleto(altura: 40, raio: Tokens.raioCampo),
      const SizedBox(height: Tokens.e16),
      for (var i = 0; i < 12; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: FractionallySizedBox(
              widthFactor: .5 + (i * 29 % 40) / 100, child: const BlocoEsqueleto(altura: 14)),
        ),
    ]);
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.e16),
      // nunca rola nem transborda: corta o que não cabe
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: EsqueletoBrilho(
            child: Padding(
              padding: colunas == null
                  ? const EdgeInsets.fromLTRB(Tokens.e32, Tokens.e16, Tokens.e32, 0)
                  : EdgeInsets.only(left: Tokens.e24, right: colunas.detalhe + Tokens.e16),
              child: colunas == null
                  ? canais
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: colunas.grupos - Tokens.e32, child: colunaGrupos),
                      const SizedBox(width: Tokens.e24),
                      Expanded(child: canais),
                    ]),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _estiloCabecalho() =>
      TextStyle(color: Tokens.texto2, fontSize: ecraTv(context) ? 16.0 : 14.0);

  /// A pesquisa: um campo só, na lista inteira.
  Widget _campoPesquisa({required EdgeInsets folga}) => Padding(
        padding: folga,
        child: CampoTv(
          key: const Key('pesquisa-canais'),
          controller: _textoPesquisa,
          focusNode: _focoPesquisa,
          decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded), hintText: tr('Procurar canal, programa ou grupo'), hintMaxLines: 1),
          onChanged: _pesquisar,
          onSubmitted: _confirmarPesquisa,
          textInputAction: TextInputAction.search,
          aoSeta: _setaPesquisa,
          aoDescer: _descerAosCanais,
        ),
      );

  /// O texto com a parte encontrada (`q`, já sem acentos) em [Tokens.anelFoco]; sem ela, só o texto.
  Widget _comRealce(String texto, String q, TextStyle estilo, {int linhas = 1}) {
    final normal = q.isEmpty ? '' : semAcentos(texto);
    // só quando as posições batem certo (tirar os acentos quase nunca muda o comprimento)
    final i = normal.length == texto.length ? normal.indexOf(q) : -1;
    if (i < 0) return Text(texto, maxLines: linhas, overflow: TextOverflow.ellipsis, style: estilo);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: texto.substring(0, i)),
        TextSpan(text: texto.substring(i, i + q.length), style: const TextStyle(color: Tokens.anelFoco)),
        TextSpan(text: texto.substring(i + q.length)),
      ]),
      maxLines: linhas,
      overflow: TextOverflow.ellipsis,
      style: estilo,
    );
  }

  /// Por cima dos canais: o grupo (com pesquisa, «Resultados»), `i de n` (i = o canal com o foco; no
  /// telemóvel, quantos são) e «Ordem e filtros».
  Widget _cabecalhoCanais(List<Canal> canais, bool pesquisa) {
    // os títulos no meio dos canais não contam
    final separadores = _separadores(canais);
    final n = canais.length - separadores.length;
    final tv = ecraTv(context);
    final telemovel = ecraTelemovel(context);
    final estilo = _estiloCabecalho().copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final estiloBotao = TextStyle(fontSize: tv ? 16 : 14, fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.only(left: Tokens.e16, right: Tokens.e8),
      child: MediaQuery.withClampedTextScaling(maxScaleFactor: MedidasColunas.letraMaxima, child: LayoutBuilder(builder: (context, c) {
        // numa coluna estreita (ou com a letra grande) fica só o ícone: o grupo e o contador valem mais
        final contador = telemovel
            ? (n == 1 ? tr('1 canal') : tr('{0} canais', [n]))
            : tr('{0} de {1}', [n, n]);
        final botao = _larguraTexto(context, tr('Ordem e filtros'), estiloBotao) + (tv ? 22 : 19) + 32;
        final soIcone = c.maxWidth <
            botao + _larguraTexto(context, contador, estilo) + Tokens.e12 + 110 * math.max(1.0, fatorTexto(context));
        return Row(children: [
          Expanded(
            child: Row(children: [
              Flexible(
                child: Text(
                  pesquisa ? tr('Resultados') : _nomeGrupo(_grupo),
                  key: const Key('titulo-canais'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo.copyWith(
                      color: Tokens.texto, fontFamily: Tokens.letraTitulos, fontWeight: FontWeight.w600,
                      fontSize: tv ? 23 : 19),
                ),
              ),
              if (_aOrdenar) ...[
                const SizedBox(width: Tokens.e12),
                // numa coluna estreita encolhe esta nota, nunca o contador
                Flexible(
                  child: Text(tr('A ordenar…'), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: estilo.copyWith(fontWeight: FontWeight.w400)),
                ),
              ],
              if (n > 0) const SizedBox(width: Tokens.e12),
              // o «i de n» é para o comando e o rato: no telemóvel é só ruído
              if (n > 0 && telemovel) Text(contador, style: estilo),
              if (n > 0 && !telemovel)
                ValueListenableBuilder(
                  valueListenable: _noFoco,
                  builder: (_, indice, _) {
                    final i = indice - separadores.where((s) => s < indice).length;
                    return Text(tr('{0} de {1}', [i.clamp(0, n - 1) + 1, n]), key: const Key('contador-canais'), style: estilo);
                  },
                ),
            ]),
          ),
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, e) {
              if (e is KeyUpEvent) return KeyEventResult.ignored;
              if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
                return _descerAosCanais() ? KeyEventResult.handled : KeyEventResult.ignored;
              }
              return _subirPara(e, true, _focoPesquisa) ? KeyEventResult.handled : KeyEventResult.ignored;
            },
            child: Builder(
              builder: (ancora) => soIcone
                  ? IconButton(
                      key: const Key('ordem-canais'),
                      focusNode: _focoOrdem,
                      tooltip: tr('Ordem e filtros'),
                      onPressed: () => unawaited(_abrirOrdemEFiltros(ancora)),
                      icon: Icon(Icons.tune_rounded, size: tv ? 24 : 21, color: Tokens.texto2),
                    )
                  : TextButton.icon(
                      key: const Key('ordem-canais'),
                      focusNode: _focoOrdem,
                      onPressed: () => unawaited(_abrirOrdemEFiltros(ancora)),
                      style: TextButton.styleFrom(
                          foregroundColor: Tokens.texto2, padding: const EdgeInsets.symmetric(horizontal: 10)),
                      icon: Icon(Icons.tune_rounded, size: tv ? 22 : 19),
                      label: Text(tr('Ordem e filtros'), maxLines: 1, style: estiloBotao),
                    ),
            ),
          ),
        ]);
      })),
    );
  }

  /// ↑ na primeira linha de uma coluna vai para o que está por cima dela (a procura direcional podia
  /// ir parar à outra coluna).
  bool _subirPara(KeyEvent e, bool noPrimeiro, FocusNode cima) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.arrowUp || !noPrimeiro) return false;
    cima.requestFocus();
    return true;
  }

  Widget _colunaGrupos() {
    final c = _conteudo!;
    final altura = ((ecraTv(context) ? 48 : 40) * math.max(1.0, fatorTexto(context))).ceilToDouble();
    final linhas = linhasDosGrupos(
      proprias: [
        LinhaPropria(null, tr('Todos os canais'), Icons.grid_view_rounded),
        if (widget.lista.favoritos.isNotEmpty)
          LinhaPropria(grupoFavoritos, tr('Favoritos'), Icons.star_outline_rounded),
        if (_vistosExistentes(c).isNotEmpty) LinhaPropria(grupoVistos, tr(grupoVistos), Icons.history_rounded),
      ],
      grupos: [for (final g in _gruposVisiveis()) if (g != grupoFavoritos && g != grupoVistos) g],
      fixados: widget.lista.gruposFixados,
      abertos: _abertos,
      lidos: _gruposLidos,
    );
    // a pesquisa é em toda a lista: nenhum grupo está marcado
    final escolhido = _pesquisaCanais
        ? -1
        : linhas.indexWhere((l) => switch (l) {
              LinhaPropria(:final grupo) => grupo == _grupo,
              LinhaDaLista(:final grupo) => grupo == _grupo,
              _ => false,
            });
    return Focus(
      focusNode: _focoColunaGrupos,
      includeSemantics: false,
      // «Todos os canais» é sempre a primeira linha
      onKeyEvent: (_, e) =>
          _subirPara(e, _focoTodos.hasPrimaryFocus, _focoPesquisa) ? KeyEventResult.handled : _teclaGrupos(e),
      child: FocusTraversalGroup(
        policy: PoliticaSuave(),
        child: ColunaGrupos(
          linhas: linhas,
          escolhido: escolhido,
          altura: altura,
          margem: _margemLista,
          rolar: _scrollGrupos,
          contagem: (g) => g == null ? _totalTodos(c) : _contagemGrupo(g),
          escondido: widget.lista.gruposEscondidos.contains,
          foco: (g) => g == null ? _focoTodos : _focoGrupo(g),
          focoPais: _focoPais,
          aoEscolher: _escolherGrupo,
          aoAbrirPais: (p) => setState(() => _abertos.contains(p) ? _abertos.remove(p) : _abertos.add(p)),
          aoFixar: _fixarGrupo,
          aoMenu: (g) => unawaited(_opcoes(g)),
        ),
      ),
    );
  }

  Widget _listaCanais(List<Canal> canais) {
    if (canais.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Tokens.e24),
          child: Text(
              _pesquisaCanais
                  // com grupos encontrados (os botões por cima), só não há canais
                  ? (_gruposAchados().isEmpty ? tr('Nada com esse nome nesta lista.') : tr('Nenhum canal.'))
                  : _so.isNotEmpty ? tr('Nenhum canal com estes filtros.') : tr('Nenhum canal.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Tokens.texto2)),
        ),
      );
    }
    final tv = ecraTv(context);
    final telemovel = ecraTelemovel(context);
    final pesquisa = _pesquisaCanais;
    final q = pesquisa ? semAcentos(_q.trim()) : '';
    // o número tem a largura dos algarismos do maior, medida com a letra e o tamanho do sistema
    // (nunca se corta); fora do telemóvel há uma largura mínima, para os nomes ficarem alinhados
    final medido = _larguraAlgarismos(context, _algarismos(canais), tv ? 16 : 14) + Tokens.e8;
    final larguraNumero = tv
        ? math.max(46.0, medido)
        : telemovel
            ? medido
            : math.max(38.0, medido);
    final comeco = _comeco(canais);
    // no ecrã estreito (sem coluna de grupos) o foco começa no 1.º canal
    final focarPrimeiro = MediaQuery.sizeOf(context).width < 720 ? _primeiroCanal(canais) : -1;
    return Focus(
      focusNode: _focoColunaCanais,
      includeSemantics: false,
      onKeyEvent: _teclaCanais,
      child: FocusTraversalGroup(
        policy: PoliticaSuave(),
        child: Builder(builder: (context) {
            final altura = _alturaCanal();
            _medidas = MedidasLista(linha: altura, margem: _margemLista);
            // virtualizada (itemExtent fixo) e sem animar cada canal: listas de 100 mil
            return ListView.builder(
              key: const Key('lista-canais'),
              controller: _scrollCanais,
              padding: const EdgeInsets.all(_margemLista),
              itemCount: canais.length,
              itemExtent: altura,
              itemBuilder: (_, i) {
                final c = canais[i];
                if (c.separador) return _linhaSeparador(c, tv);
                final (nome, etiquetas) = lerQualidade(c.nome.substring(comeco.length));
                return LinhaCanal(
                  i: i,
                  canal: c,
                  numero: '${c.numero ?? i + 1}',
                  larguraNumero: larguraNumero,
                  altura: altura,
                  favorito: widget.lista.favoritos.contains(c.id),
                  titulo: _comRealce(
                      nome,
                      q,
                      TextStyle(
                          fontSize: tv ? 18 : 15,
                          fontWeight: telemovel ? FontWeight.w500 : FontWeight.w600,
                          height: telemovel ? null : 1.25,
                          letterSpacing: telemovel ? -.25 : null),
                      linhas: telemovel ? 2 : 1),
                  etiquetas: etiquetas,
                  semLogo: _eBandeira(c),
                  subtitulo: _subtitulo(c, pesquisa, q, tv: tv, telemovel: telemovel),
                  programa: _fimDoPrograma(c),
                  focos: _focosCanais,
                  autofocus: i == focarPrimeiro,
                  aoFocar: () {
                    _indice = i;
                    _destacar(c);
                  },
                  aoAbrir: () => _abrirCanal(canais, i),
                  aoFavorito: () => _alternarFavorito(canais, i),
                  aoMenu: (onde) => unawaited(_menuCanal(onde, canais, i)),
                  aoRato: (dentro) => _comRato(c, dentro),
                  aoDetalhes: telemovel ? () => _detalhesNoTelemovel(canais, i) : null,
                );
              },
            );
        }),
      ),
    );
  }

  /// Do programa a dar em `c`: quanto já passou e a hora a que acaba (null = não se sabe).
  (double, String)? _fimDoPrograma(Canal c) {
    final g = _guia;
    final p = g?.agoraESeguinteDe(c).$1;
    return p == null ? null : (p.progresso(g!.agora()), horaCurta(p.fim));
  }

  /// O clique direito num canal: as ações dele, ao pé do rato (como no Início e no Gestor).
  Future<void> _menuCanal(Offset onde, List<Canal> canais, int i) async {
    final c = canais[i];
    _destacar(c);
    final fav = widget.lista.favoritos.contains(c.id);
    final ecra = Overlay.of(context).context.findRenderObject()! as RenderBox;
    PopupMenuItem<VoidCallback> item(IconData icone, String texto, VoidCallback f) => PopupMenuItem(
        value: f,
        child: Row(children: [
          Icon(icone, size: 20, color: Tokens.texto2),
          const SizedBox(width: Tokens.e12),
          Flexible(child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]));
    final f = await showMenu<VoidCallback>(
      context: context,
      position: RelativeRect.fromRect(ecra.globalToLocal(onde) & Size.zero, Offset.zero & ecra.size),
      items: [
        item(Icons.play_arrow_rounded, tr('Ver'), () => unawaited(_abrirCanal(canais, i))),
        item(fav ? Icons.star_outline_rounded : Icons.star_rounded,
            fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'), () => _alternarFavorito(canais, i)),
        const PopupMenuDivider(),
        if (_guia != null)
          item(Icons.calendar_view_day_outlined, tr('Programação'), () => unawaited(_verProgramacao(c))),
        item(Icons.tune_rounded, tr('Opções dos canais'), () => unawaited(_opcoes())),
      ],
    );
    if (mounted) f?.call();
  }

  /// Um título que a lista traz no meio dos canais («##### Portugal #####»), sem os símbolos: não
  /// recebe o foco nem se abre.
  Widget _linhaSeparador(Canal c, bool tv) {
    final titulo = tituloSeparador(c.nome);
    const linha = Expanded(child: Divider(height: 1, thickness: 1, color: Tokens.bordaCartao));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tokens.e16),
      child: Row(children: [
        if (titulo.isNotEmpty) ...[
          Flexible(
            flex: 4,
            child: Semantics(
              header: true,
              child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: Tokens.letraTitulos, fontSize: tv ? 17 : 14, fontWeight: FontWeight.w600,
                      color: Tokens.texto2)),
            ),
          ),
          const SizedBox(width: Tokens.e12),
        ],
        linha,
      ]),
    );
  }

  /// Por baixo do nome: encontrado pelo programa, «A dar: …» ou «A seguir: …»; com pesquisa, o
  /// grupo; no telemóvel, o programa a dar («Agora: …»).
  Widget? _subtitulo(Canal c, bool pesquisa, String q, {required bool tv, required bool telemovel}) {
    final estilo = TextStyle(fontSize: tv ? 15.5 : (telemovel ? 12.5 : 13), height: telemovel ? null : 1.25, color: Tokens.texto2);
    final achado = pesquisa ? _pelPrograma[c.id] : null;
    if (achado != null) {
      final t = achado.programa.titulo;
      return _comRealce(achado.aDar ? tr('A dar: {0}', [t]) : tr('A seguir: {0}', [t]), q, estilo);
    }
    if (pesquisa) return Text(_nomeGrupo(c.grupo), maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo);
    final g = _guia;
    if (g == null) return null;
    final (atual, seguinte) = g.agoraESeguinteDe(c);
    // quanto já passou e a hora do fim estão no lado direito da linha ([_fimDoPrograma])
    if (atual != null && !telemovel) {
      return Text(atual.titulo,
          key: const Key('linha-agora'), maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo);
    }
    if (atual != null) {
      return Text(tr('Agora: {0}', [atual.titulo]), key: const Key('linha-agora'), maxLines: 1,
          overflow: TextOverflow.ellipsis, style: estilo);
    }
    if (seguinte != null) {
      return Text(tr('A seguir: {0}', [seguinte.titulo]), maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo);
    }
    return null;
  }

  /// Quantos algarismos tem o maior número de `canais` (o do portal ou a posição), pelo menos 2.
  /// Guardado para a mesma lista (com 100 mil canais não se refaz a cada build).
  int _algarismos(List<Canal> canais) {
    if (identical(canais, _algarismosDe)) return _nAlgarismos;
    var maior = canais.length;
    for (final c in canais) {
      final n = c.numero;
      if (n != null && n > maior) maior = n;
    }
    _algarismosDe = canais;
    return _nAlgarismos = '$maior'.length < 2 ? 2 : '$maior'.length;
  }

  List<Canal>? _algarismosDe;
  int _nAlgarismos = 2;

  /// A largura de `n` algarismos (em números tabulares) na letra do número do canal, com o
  /// tamanho do sistema.
  double _larguraAlgarismos(BuildContext context, int n, double tamanho) => _larguraTexto(
      context, '0' * n, TextStyle(fontSize: tamanho, fontFeatures: const [FontFeature.tabularFigures()]));

  double _larguraTexto(BuildContext context, String texto, TextStyle estilo) {
    final tp = TextPainter(
      text: TextSpan(
        text: texto,
        // o estilo do texto dentro do Scaffold (o do tema; este context está por fora dele)
        style: (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).merge(estilo),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = tp.width.ceilToDouble();
    tp.dispose();
    return w;
  }

  static const _teclasDigitos = [
    LogicalKeyboardKey.digit0, LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4, LogicalKeyboardKey.digit5, LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8, LogicalKeyboardKey.digit9,
  ];
  static const _teclasNumpad = [
    LogicalKeyboardKey.numpad0, LogicalKeyboardKey.numpad1, LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3, LogicalKeyboardKey.numpad4, LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6, LogicalKeyboardKey.numpad7, LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];

  int? _digito(LogicalKeyboardKey k) {
    final i = _teclasDigitos.indexOf(k);
    final j = _teclasNumpad.indexOf(k);
    return i >= 0 ? i : (j >= 0 ? j : null);
  }

  /// "0–9, ir para o canal": os dígitos carregados seguidos formam o número do canal (o do
  /// portal ou, sem número, a posição na lista) e o foco vai para ele.
  void _irParaNumero(int d) {
    _atrasoDigitos?.cancel();
    _atrasoDigitos = Timer(const Duration(milliseconds: 1500), () => _digitos = '');
    final canais = _canaisVisiveis();
    int? procurar(String t) {
      final n = int.tryParse(t);
      if (n == null) return null;
      final porNumero = canais.indexWhere((c) => c.numero == n && !c.separador);
      if (porNumero >= 0) return porNumero;
      return !canais.any((c) => c.numero != null) && n >= 1 && n <= canais.length && !canais[n - 1].separador
          ? n - 1
          : null;
    }

    var i = procurar('$_digitos$d');
    if (i != null) {
      _digitos += '$d';
    } else {
      // sem esse número: recomeça só com este dígito
      _digitos = '$d';
      i = procurar(_digitos);
    }
    if (i != null) _focarNoCanal(canais, i);
  }

  /// Nos canais: DIREITA fica no canal (à direita não há nada; a procura direcional saltava
  /// para o "Atualizar" lá em cima) e ESQUERDA volta ao grupo escolhido.
  KeyEventResult _teclaCanais(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final d = _digito(e.logicalKey);
    if (d != null) {
      if (e is KeyDownEvent) _irParaNumero(d);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowRight) return KeyEventResult.handled;
    if (e.logicalKey == LogicalKeyboardKey.arrowDown && _passar(1)) return KeyEventResult.handled;
    if (e.logicalKey == LogicalKeyboardKey.arrowUp && _passar(-1)) return KeyEventResult.handled;
    // por cima do primeiro canal: os grupos encontrados pela pesquisa, se há; senão «Ordem e filtros»
    final cima = [_focoGrupoAchado, _focoOrdem].firstWhere(_noEcra, orElse: () => _focoPesquisa);
    if (_subirPara(e, _indice <= _primeiroCanal(_canaisVisiveis()), cima)) return KeyEventResult.handled;
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      final g = _focoEscolhido;
      if (g != null && (g.context?.mounted ?? false) && g.canRequestFocus) {
        g.requestFocus();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// "Desfazer": repõe o canal como estava antes (só se ainda não foi mudado entretanto).
  void _desfazerFavorito(String id, bool tinhaPassadoAFavorito) {
    if (!mounted || widget.lista.favoritos.contains(id) != tinhaPassadoAFavorito) return;
    widget.biblioteca.alternarFavorito(widget.lista.id, id);
    setState(() {
      _versaoFavoritos++;
      _validarGrupo();
    });
  }

  /// Põe/tira o canal `i` dos favoritos (o conjunto muda logo; a gravação em disco segue em
  /// segundo plano). No grupo dos favoritos o canal sai da lista: o foco passa ao que fica no
  /// lugar dele (ou, sem favoritos, a "Todos os canais").
  void _alternarFavorito(List<Canal> canais, int i) {
    final c = canais[i];
    final agora = !widget.lista.favoritos.contains(c.id);
    widget.biblioteca.alternarFavorito(widget.lista.id, c.id);
    final noGrupoFav = _grupo == grupoFavoritos && !_pesquisaCanais;
    var saiu = false;
    setState(() {
      _versaoFavoritos++;
      // o último favorito: os Favoritos desaparecem (também com pesquisa) e fica "Todos os canais"
      saiu = _validarGrupo();
    });
    mostrarMensagem(context, agora ? tr('{0} está nos favoritos', [c.nome]) : tr('{0} saiu dos favoritos', [c.nome]),
        acao: tr('Desfazer'), aoAcao: () => _desfazerFavorito(c.id, agora));
    if (!noGrupoFav || agora) return;
    final restantes = _canaisVisiveis();
    if (saiu || restantes.isEmpty) {
      if (!saiu) setState(() => _grupo = null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focoEscolhido?.requestFocus();
      });
      return;
    }
    _darFoco(restantes, i.clamp(0, restantes.length - 1));
  }
}

// função de topo: a closure mandada para o isolate não pode levar o estado do ecrã
Future<IndiceNomes> _indexarNumIsolate(List<String> nomes) => Isolate.run(() => indexarNomes(nomes));

/// Os nomes sem acentos, as posições por ordem A–Z e o lugar de cada posição nessa ordem.
typedef IndiceNomes = ({List<String> nomes, Int32List ordem, Int32List lugar});

/// Indexa os `nomes` (ver [IndiceNomes]).
IndiceNomes indexarNomes(List<String> nomes) {
  final normal = [for (final n in nomes) semAcentos(n)];
  final ordem = Int32List.fromList(List<int>.generate(normal.length, (i) => i)
    ..sort((a, b) {
      final r = normal[a].compareTo(normal[b]);
      return r != 0 ? r : a - b;
    }));
  final lugar = Int32List(normal.length);
  for (var k = 0; k < ordem.length; k++) {
    lugar[ordem[k]] = k;
  }
  return (nomes: normal, ordem: ordem, lugar: lugar);
}
