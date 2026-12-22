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
import '../../protocolos/protocolo.dart';
import '../../rede/http.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../player/abrir_canal.dart';
import '../poupanca_dados.dart';
import '../realce_foco.dart';
import '../inicio/destaque.dart' show CanalDestaque, SemImagemDestaque;
import '../inicio/video_destaque.dart';
import 'destaque_lista.dart';
import 'linha_canal.dart';
import 'medidas_lista.dart';
import 'opcoes_conteudo.dart';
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

/// O conteúdo de uma lista. Na TV e no computador: os grupos à esquerda e os canais à direita, com o
/// canal em destaque por cima deles; ao descer, o destaque encolhe para uma faixa ([MedidasLista]).
/// No telemóvel: os grupos numa fila e os canais por baixo. «Filtrar grupos» só mexe nos grupos;
/// «Pesquisar canais ou número» procura em todos (sem acentos nem maiúsculas).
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

  /// O grupo escolhido (null = nenhum: "Todos os canais"). A pesquisa dos canais procura só nele.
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

  /// A pesquisa dos canais (já com o atraso de [_pesquisar]) e o filtro dos grupos (idem).
  String _q = '';
  String _qGrupos = '';
  final _textoPesquisa = TextEditingController();
  final _focoPesquisa = FocusNode(debugLabel: 'Pesquisa dos canais');
  final _textoGrupos = TextEditingController();
  final _focoFiltroGrupos = FocusNode(debugLabel: 'Filtro dos grupos');

  /// Há texto num campo (já, sem o atraso): o Voltar limpa-o e a barra de teclas muda.
  bool _comTexto = false;
  bool _comTextoGrupos = false;

  bool get _pesquisaCanais => _q.trim().isNotEmpty;
  bool get _pesquisaGrupos => _qGrupos.trim().isNotEmpty;
  Map<String, int> _contagens = const {};

  // feitos uma vez por lista (com 100 mil canais, refazê-los a cada build congela a TV)
  Map<String, List<Canal>> _porGrupo = const {};
  Map<String, List<int>> _posicoesPorGrupo = const {}; // as posições em `canais` (para os nomes sem acentos)
  Map<String, String> _gruposSemAcentos = const {}; // para a pesquisa nos grupos
  List<String>? _nomes; // os nomes sem acentos, pela ordem de `canais`
  Int32List? _ordemAz; // as posições em `canais` por ordem A–Z (dos nomes sem acentos)
  Int32List? _lugarAz; // o lugar de cada posição na ordem A–Z (para ordenar um grupo sem refazer nomes)

  /// A lista à vista devia estar A–Z mas a ordem ainda não está feita: mostra-se a original.
  bool _aOrdenar = false;
  Timer? _atrasoPesquisa;
  Timer? _atrasoFiltro;
  int _versaoFavoritos = 0;
  String? _chaveVisiveis;
  List<Canal> _visiveis = const [];

  final _scrollCanais = ScrollController();
  final _scrollGrupos = ScrollController();

  /// O foco de cada canal construído, pela posição na lista à vista (ver [LinhaCanal]).
  final _focosCanais = <int, FocusNode>{};

  /// As contas da lista à vista e do destaque por cima dela (feitas com o tamanho do ecrã).
  MedidasLista _medidas = const MedidasLista(curso: 0, linha: 56, margem: _margemLista);

  /// Quanto o destaque já encolheu: 0 inteiro, 1 em faixa. Só isto muda enquanto a lista anda.
  final _encolhido = ValueNotifier<double>(0);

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

  /// O foco da linha "Todos os canais" (sem grupo escolhido).
  final _focoTodos = FocusNode(debugLabel: 'Todos os canais');

  /// O foco da linha do grupo escolhido ("Todos os canais", sem grupo); null se não estiver à vista.
  FocusNode? get _focoEscolhido => _grupo == null ? _focoTodos : _focosGrupos[_grupo];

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
    if (!ecraTelemovel(context)) return ((ecraTv(context) ? 60 : 52) * math.max(1, fatorTexto(context))).ceilToDouble();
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

  void _aoRolar() {
    _andou();
    if (_scrollCanais.hasClients) _encolhido.value = _medidas.progresso(_scrollCanais.offset);
  }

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
    _atrasoFiltro?.cancel();
    _atrasoDigitos?.cancel();
    _atrasoRato?.cancel();
    _parada?.cancel();
    _guia?.removeListener(_aoMudarGuia);
    _guia?.dispose();
    _noFoco.dispose();
    _canalTexto.dispose();
    _canalImagem.dispose();
    _emDestaque.dispose();
    _encolhido.dispose();
    _aAndar.dispose();
    _scrollCanais.dispose();
    _scrollGrupos.dispose();
    _textoGrupos.dispose();
    _focoFiltroGrupos.dispose();
    _focoColunaGrupos.dispose();
    _focoColunaCanais.dispose();
    _focoCancelar.dispose();
    _textoPesquisa.dispose();
    _focoPesquisa.dispose();
    _focoTodos.dispose();
    for (final f in _focosGrupos.values) {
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
      _gruposSemAcentos = {for (final g in c.grupos) g: semAcentos(g)};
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
      case OpcaoCanais.esconderGrupo:
        final escondido = grupo!;
        final eraAtual = _grupo == escondido;
        unawaited(gravar(widget.biblioteca.esconderGrupo(l.id, escondido, true)));
        if (!_verEscondidos && eraAtual) _grupo = null;
        mostrarMensagem(context, tr('Grupo "{0}" escondido', [escondido]), acao: tr('Desfazer'), aoAcao: () {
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

  void _filtrarGrupos(String v) {
    if (_comTextoGrupos != v.isNotEmpty) setState(() => _comTextoGrupos = v.isNotEmpty);
    _atrasoFiltro?.cancel();
    _atrasoFiltro = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _qGrupos = v);
    });
  }

  /// Confirmar o filtro dos grupos: aplica-o já e o foco vai ao 1.º grupo encontrado (a seguir a
  /// «Todos os canais», que nunca é filtrada); sem resultados fica no campo.
  void _confirmarFiltroGrupos(String v) {
    _atrasoFiltro?.cancel();
    setState(() {
      _comTextoGrupos = v.isNotEmpty;
      _qGrupos = v;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final grupos = _gruposVisiveis();
      if (grupos.isEmpty) {
        if (_focoFiltroGrupos.context != null) _focoFiltroGrupos.requestFocus();
        return;
      }
      // o 1.º grupo pode estar fora do que a lista construiu: volta-se ao topo e foca-se no frame seguinte
      if (_scrollGrupos.hasClients) _scrollGrupos.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final f = _focosGrupos[grupos.first];
        if (f != null && f.context != null && f.canRequestFocus) {
          f.requestFocus();
        } else if (_focoFiltroGrupos.context != null) {
          _focoFiltroGrupos.requestFocus();
        }
      });
    });
  }

  /// Nos grupos: DIREITA vai sempre ao primeiro canal do grupo escolhido (a lista volta ao topo).
  KeyEventResult _teclaGrupos(KeyEvent e) {
    if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowRight) return KeyEventResult.ignored;
    final canais = _canaisVisiveis();
    final primeiro = _primeiroCanal(canais);
    if (primeiro < 0 || _focoColunaCanais.context == null) return KeyEventResult.ignored;
    _focarNoCanal(canais, primeiro);
    return KeyEventResult.handled;
  }

  /// O cursor do campo está no fim (ou no início) do texto, sem seleção.
  bool _cursorNoFim(TextEditingController c) =>
      !c.selection.isValid || (c.selection.isCollapsed && c.selection.extentOffset >= c.text.length);
  bool _cursorNoInicio(TextEditingController c) =>
      !c.selection.isValid || (c.selection.isCollapsed && c.selection.extentOffset <= 0);

  /// → no filtro dos grupos vai à pesquisa dos canais: sempre, em modo de leitura (comando); a
  /// escrever, só com o cursor no fim do texto.
  bool _setaFiltroGrupos(LogicalKeyboardKey k, bool aEscrever) {
    if (k != LogicalKeyboardKey.arrowRight || (aEscrever && !_cursorNoFim(_textoGrupos))) return false;
    if (_focoPesquisa.context == null) return false;
    _focoPesquisa.requestFocus();
    return true;
  }

  /// ← na pesquisa dos canais volta ao filtro dos grupos (se há coluna de grupos): sempre, em
  /// modo de leitura; a escrever, só com o cursor no início.
  bool _setaPesquisaCanais(LogicalKeyboardKey k, bool aEscrever) {
    if (k != LogicalKeyboardKey.arrowLeft || (aEscrever && !_cursorNoInicio(_textoPesquisa))) return false;
    if (_focoFiltroGrupos.context == null) return false;
    _focoFiltroGrupos.requestFocus();
    return true;
  }

  /// Apaga o filtro dos grupos. Com o foco num grupo, o foco vai ao grupo escolhido (ou, se ele
  /// não estiver à vista, ao campo): a linha focada pode deixar de existir.
  void _limparFiltroGrupos() {
    _atrasoFiltro?.cancel();
    _textoGrupos.clear();
    final nosGrupos = _focoColunaGrupos.hasFocus;
    setState(() {
      _qGrupos = '';
      _comTextoGrupos = false;
    });
    if (!nosGrupos) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final g = _focoEscolhido;
      if (g != null && g.context != null && g.canRequestFocus) {
        g.requestFocus();
      } else {
        _focoFiltroGrupos.requestFocus();
      }
    });
  }

  /// Escolhe o grupo `g` (null = "Todos os canais"), com os canais a partir do primeiro. Com
  /// pesquisa de canais, apaga-a e abre o grupo, com o foco nele.
  void _escolherGrupo(String? g) {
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

  /// O Voltar com texto limpa um campo: o da coluna onde está o foco, se tiver texto; senão o outro.
  void _limparComVoltar() {
    final nosGrupos = _focoFiltroGrupos.hasFocus || _focoColunaGrupos.hasFocus;
    if (nosGrupos && _comTextoGrupos) {
      _limparFiltroGrupos();
    } else if (_comTexto) {
      _limparPesquisa();
    } else if (_comTextoGrupos) {
      _limparFiltroGrupos();
    }
  }

  /// O Voltar do sistema com texto num campo limpa-o; sem texto, sai.
  void _voltar(bool saiu, Object? _) {
    if (saiu || !(_comTexto || _comTextoGrupos)) return;
    if (_aEscreverEm(_focoPesquisa) || _aEscreverEm(_focoFiltroGrupos)) return;
    _limparComVoltar();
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

  /// Os grupos à vista; com o filtro (`filtrar`), só os encontrados (sem os virtuais, como os
  /// favoritos, e sem os escondidos).
  List<String> _gruposVisiveis({bool filtrar = true}) {
    final c = _conteudo;
    if (c == null) return const [];
    final escondidos = widget.lista.gruposEscondidos;
    if (filtrar && _pesquisaGrupos) {
      final q = semAcentos(_qGrupos.trim());
      return [
        for (final g in c.grupos)
          if ((_gruposSemAcentos[g] ?? semAcentos(g)).contains(q) && (_verEscondidos || !escondidos.contains(g))) g,
      ];
    }
    return [
      if (widget.lista.favoritos.isNotEmpty) grupoFavoritos,
      if (_vistosExistentes(c).isNotEmpty) grupoVistos,
      for (final g in c.grupos)
        if (_verEscondidos || !escondidos.contains(g)) g,
    ];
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
    final chave = '${ordem.name}|${_verEscondidos ? '' : escondidos.join('\u0000')}|$grupo|'
        '${q.isNotEmpty ? 'q:$q|g:${_guia?.versaoDados}' : ''}';
    if (chave == _chaveVisiveis) return _visiveis;
    _chaveVisiveis = chave;
    _indice = 0;
    _aOrdenar = false;
    _pelPrograma = const {};
    _canalDetalhe = null;
    // sem grupo, os grupos escondidos ficam de fora (também da pesquisa)
    final semEscondidos = _verEscondidos || escondidos.isEmpty;
    bool visivel(int i) => semEscondidos || !escondidos.contains(c.canais[i].grupo);
    final favoritos = widget.lista.favoritos;
    final numero = int.tryParse(q); // um número escrito também encontra o canal com esse número

    if (_grupo == grupoVistos) {
      // poucos (até maxVistos), pela ordem em que se viram
      final vistos = _vistosExistentes(c);
      return _visiveis = q.isEmpty
          ? vistos
          : [
              for (final x in vistos)
                if (semAcentos(x.nome).contains(q) || (numero != null && x.numero == numero)) x,
            ];
    }
    final az = ordem == OrdemCanais.az;
    if (q.isEmpty && !az) {
      // pela ordem da lista: as listas já feitas, sem copiar
      if (_grupo == grupoFavoritos) {
        return _visiveis = [for (final x in c.canais) if (favoritos.contains(x.id) && !x.separador) x];
      }
      if (_grupo != null) return _visiveis = _porGrupo[_grupo] ?? const [];
      return _visiveis = semEscondidos ? c.canais : [for (final x in c.canais) if (!escondidos.contains(x.grupo)) x];
    }

    // as posições em `canais` do que fica à vista
    final List<int> pos;
    var jaAz = false;
    if (q.isEmpty) {
      if (_grupo == grupoFavoritos) {
        pos = [for (var i = 0; i < c.canais.length; i++) if (favoritos.contains(c.canais[i].id)) i];
      } else if (_grupo != null) {
        pos = List.of(_posicoesPorGrupo[_grupo] ?? const <int>[]);
      } else if (_ordemAz != null) {
        // "Todos os canais" A–Z: a ordem já feita (com 100 mil, ordenar aqui congelava a TV)
        pos = [for (final i in _ordemAz!) if (visivel(i)) i];
        jaAz = true;
      } else {
        pos = [for (var i = 0; i < c.canais.length; i++) if (visivel(i)) i];
      }
    } else {
      final nomes = _nomes ??= [for (final x in c.canais) semAcentos(x.nome)];
      bool encontra(int i) => nomes[i].contains(q) || (numero != null && c.canais[i].numero == numero);
      if (_grupo == grupoFavoritos) {
        pos = [for (var i = 0; i < c.canais.length; i++) if (favoritos.contains(c.canais[i].id) && encontra(i)) i];
      } else if (_grupo != null) {
        // só as posições do grupo: com 100 mil canais não se percorre a lista toda
        pos = [for (final i in _posicoesPorGrupo[_grupo] ?? const <int>[]) if (encontra(i)) i];
      } else {
        pos = [for (var i = 0; i < c.canais.length; i++) if (encontra(i) && visivel(i)) i];
      }
    }
    if (az && !jaAz) {
      final lugar = _lugarAz;
      if (lugar != null) {
        // pelo lugar na ordem A–Z já feita: sem refazer os nomes sem acentos
        pos.sort((a, b) => lugar[a] - lugar[b]);
      } else {
        _aOrdenar = true; // ainda não está pronta: a ordem original, troca-se depois
      }
    }
    // depois dos encontrados pelo nome, os encontrados pelo programa a dar ou o seguinte (no
    // mesmo grupo e sem os grupos escondidos, como a pesquisa pelo nome)
    final extra = <int>[];
    final achados = q.length >= 2 && numero == null
        ? (_guia?.procurar(q) ?? const <String, EncontradoPeloPrograma>{})
        : const <String, EncontradoPeloPrograma>{};
    if (achados.isNotEmpty) {
      final ja = pos.toSet();
      bool serve(int i) => !ja.contains(i) && achados.containsKey(c.canais[i].id);
      if (_grupo == grupoFavoritos) {
        extra.addAll([for (var i = 0; i < c.canais.length; i++) if (favoritos.contains(c.canais[i].id) && serve(i)) i]);
      } else if (_grupo != null) {
        extra.addAll([for (final i in _posicoesPorGrupo[_grupo] ?? const <int>[]) if (serve(i)) i]);
      } else {
        extra.addAll([for (var i = 0; i < c.canais.length; i++) if (visivel(i) && serve(i)) i]);
      }
      _pelPrograma = {for (final i in extra) c.canais[i].id: achados[c.canais[i].id]!};
    }
    // fora da ordem da lista, um separador já não separa nada (nem é um resultado da pesquisa)
    return _visiveis = [
      for (final i in pos) if (!c.canais[i].separador) c.canais[i],
      for (final i in extra) if (!c.canais[i].separador) c.canais[i],
    ];
  }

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

  /// BAIXO na pesquisa: vai ao canal onde se estava, se está à vista; senão ao primeiro.
  bool _descerAosCanais() {
    final canais = _canaisVisiveis();
    final primeiro = _primeiroCanal(canais);
    if (primeiro < 0 || !_scrollCanais.hasClients) return false;
    final p = _scrollCanais.position;
    bool aVista(int i) {
      final y = _medidas.inicioDaLinha(i) - p.pixels;
      return y >= -1 && y + _medidas.linha <= p.viewportDimension + 1;
    }

    final i = _indice < canais.length && !canais[_indice].separador ? _indice : primeiro;
    aVista(i) ? _darFoco(canais, i) : _focarNoCanal(canais, primeiro);
    return true;
  }

  /// A lista parou: com o destaque a meio, acaba de encolher ou volta ao tamanho inteiro.
  bool _parou(ScrollEndNotification n) {
    if (n.depth != 0) return false;
    final aqui = n.metrics.pixels, para = _medidas.pousar(aqui);
    if (para == aqui) return false;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !_scrollCanais.hasClients) return;
        final p = _scrollCanais.position;
        if (!p.isScrollingNotifier.value && p.pixels == aqui) andarSuave(p, para);
      })
      ..ensureVisualUpdate();
    return false;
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
    // sem coluna dos grupos o filtro não se vê: limpa-se (depois do frame) e o Voltar não o conta
    if (!largo && (_comTextoGrupos || _qGrupos.isNotEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && MediaQuery.sizeOf(context).width < 720) _limparFiltroGrupos();
      });
    }
    final filtroAtivo = largo && _comTextoGrupos;
    // o Voltar com texto num campo limpa-o em vez de sair
    return PopScope(
      canPop: !(_comTexto || filtroAtivo),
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
                // a tecla Voltar com texto num campo limpa-o (a escrever, o campo fica com ela)
                if ((_comTexto || filtroAtivo) &&
                    (e.logicalKey == LogicalKeyboardKey.goBack || e.logicalKey == LogicalKeyboardKey.escape)) {
                  _limparComVoltar();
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
                BarraTeclas(_comTexto || filtroAtivo
                    ? const [('↑', 'pesquisa'), ('OK', 'abrir'), ('Voltar', 'limpar')]
                    : const [
                        ('OK', 'ver'),
                        ('OK mantido', 'favorito'),
                        ('←', 'grupos'),
                        ('0–9', 'ir para o canal'),
                        ('Menu', 'opções dos canais'),
                      ],
                    computador: _comTexto || filtroAtivo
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

  /// O ecrã na TV e no computador. O destaque é uma camada por cima da lista, que tem sempre o mesmo
  /// tamanho; ao andar, só se desloca o que está por cima ([_encolhido]).
  Widget _corpoLargo(BuildContext context, BoxConstraints c) {
    final tv = ecraTv(context);
    final f = MedidasDestaque.fator(context);
    final largura = c.maxWidth;
    final margem = largura < 1000 ? 16.0 : (tv ? 32.0 : 24.0);
    final colunaGrupos = largura < 900 ? 200.0 : (largura < 1100 ? 220.0 : (tv ? 262.0 : 236.0));
    const entre = 20.0;
    final barra = ((tv ? 70 : 62) * f).ceilToDouble();
    final larguraPesquisa = largura < 1000 ? 200.0 : 270.0;
    final topo = Positioned(
      left: margem - Tokens.e12,
      right: margem - Tokens.e12,
      top: 0,
      height: barra,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: MedidasDestaque.letraMaxima,
        child: Row(children: [
          _botaoVoltar(),
          const SizedBox(width: Tokens.e4),
          SizedBox(width: colunaGrupos - 40, child: _nomeEEstado(1)),
          const Spacer(),
          SizedBox(width: larguraPesquisa, child: _campoPesquisaCanais(folga: EdgeInsets.zero, porCimaDaImagem: true)),
          const SizedBox(width: Tokens.e4),
          _menuLista(),
        ]),
      ),
    );
    final d = MedidasDestaque.de(context, c.maxHeight);
    if (_conteudo == null) {
      return Stack(children: [
        Positioned.fill(
          top: barra,
          child: _erro != null
              ? _semLista()
              // os blocos no sítio onde os grupos, o destaque e os canais vão aparecer
              : _entrou
                  ? _esqueleto(tv,
                      margem: margem, grupos: colunaGrupos - Tokens.e24, entre: entre + Tokens.e24,
                      destaque: d.inteiro + d.cabecalho - barra)
                  : const SizedBox(),
        ),
        topo,
      ]);
    }
    final canais = _canaisVisiveis();
    final nota = _notaGuiaPesquisa();
    final cabecalho = d.cabecalho + (nota == null ? 0 : (tv ? 42 : 38) * f);
    final colunaCanais = largura - 2 * margem - colunaGrupos - entre + Tokens.e12;
    return Stack(children: [
      Positioned(
        right: 0,
        top: 0,
        width: largura * .58,
        height: d.inteiro + 84,
        child: ImagemDestaqueLista(p: _encolhido, curso: d.curso, child: _imagemDestaque(canais)),
      ),
      Positioned(
        left: margem - Tokens.e12,
        top: barra,
        bottom: 0,
        width: colunaGrupos,
        child: _colunaGrupos(),
      ),
      Positioned(
        right: margem,
        width: colunaCanais,
        top: 0,
        bottom: 0,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(top: d.faixa + cabecalho, child: _listaCanais(canais, curso: d.curso)),
          Positioned(
            left: Tokens.e16,
            top: 0,
            height: d.inteiro,
            // ao lado da pesquisa e do menu, que estão no topo
            width: (colunaCanais - Tokens.e16 - larguraPesquisa - 72).clamp(200.0, 560.0),
            child: IgnorePointer(key: const Key('destaque-lista'), child: _textoDestaque(canais, d)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: d.inteiro,
            height: cabecalho,
            child: DeslizarCom(
              p: _encolhido,
              distancia: -d.curso,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(height: d.cabecalho, child: _cabecalhoCanais(canais, _pesquisaCanais)),
                if (nota != null) Expanded(child: nota),
              ]),
            ),
          ),
        ]),
      ),
      topo,
    ]);
  }

  /// O canal do destaque: o último por onde se passou, ou o primeiro à vista (null = não há canais).
  Canal? _canalDoDestaque(List<Canal> canais, [Canal? c]) {
    if (c ?? _canalDetalhe case final escolhido?) return escolhido;
    final primeiro = _primeiroCanal(canais);
    return primeiro < 0 ? null : canais[primeiro];
  }

  Widget _textoDestaque(List<Canal> canais, MedidasDestaque d) => ValueListenableBuilder(
        valueListenable: _canalTexto,
        builder: (_, escolhido, _) {
          final c = _canalDoDestaque(canais, escolhido);
          if (c == null) return const SizedBox.shrink();
          return DestaqueLista(
            p: _encolhido,
            medidas: d,
            canal: c,
            numero: '${c.numero ?? canais.indexOf(c) + 1}',
            grupo: _nomeGrupo(c.grupo),
            guia: _guia,
            favorito: widget.lista.favoritos.contains(c.id),
          );
        },
      );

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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _campoPesquisaCanais(folga: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e8, Tokens.e16, 0)),
      _filaGrupos(),
      _cabecalhoCanais(canais, _pesquisaCanais),
      ?_notaGuiaPesquisa(),
      Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Tokens.e8), child: _listaCanais(canais))),
    ]);
  }

  /// Os grupos numa fila que desliza. À esquerda, sempre à mão, «Grupos» abre a lista toda, com
  /// pesquisa.
  Widget _filaGrupos() {
    final grupos = _gruposVisiveis(filtrar: false);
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
                // a pesquisa procura no grupo escolhido: ele continua marcado
                escolhido: _grupo == null ? 0 : grupos.indexOf(_grupo!) + 1,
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
  static String _nomeGrupo(String? g) =>
      g == null ? tr('Todos os canais') : (g == grupoFavoritos || g == grupoVistos || g == semGrupo ? tr(g) : g);

  /// Quantos canais tem o grupo `g` (os virtuais incluídos).
  int _contagemGrupo(String g) => g == grupoFavoritos
      ? widget.lista.favoritos.length
      : g == grupoVistos ? _vistosExistentes(_conteudo!).length : (_contagens[g] ?? 0);

  /// A programação de um canal, por inteiro: a dar (com a descrição toda), a seguir e depois.
  Future<void> _verProgramacao(Canal c) async {
    final canais = _canaisVisiveis();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('programacao-canal'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Tokens.e24),
                child: PainelCanal(
                    canal: c,
                    numero: '${c.numero ?? canais.indexOf(c) + 1}',
                    grupo: _nomeGrupo(c.grupo),
                    guia: _guia,
                    favorito: widget.lista.favoritos.contains(c.id),
                    compacto: true),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Tokens.e24, 0, Tokens.e24, Tokens.e16),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                    autofocus: true, onPressed: () => Navigator.pop(ctx), child: Text(tr('Fechar'))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// A folha dos grupos (telemóvel): pesquisa, «Todos os canais», Favoritos e Vistos (se houver)
  /// e cada grupo com a contagem (os escondidos só com «Mostrar grupos escondidos»). Escolher um
  /// fecha-a e mostra-o; o toque longo num grupo abre o menu dele; arrastar para baixo fecha-a.
  Future<void> _escolherNaFolha() async {
    final c = _conteudo;
    if (c == null) return;
    final todos = _gruposVisiveis(filtrar: false);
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
  /// Com [grupos] (o ecrã largo) há a coluna deles e, por cima dos canais, o destaque.
  Widget _esqueleto(bool tv, {double margem = Tokens.e32, double? grupos, double entre = 0, double destaque = 0}) {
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
    Widget bloco(double largura, double altura) => FractionallySizedBox(
        alignment: Alignment.centerLeft, widthFactor: largura, child: BlocoEsqueleto(altura: altura));
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.e16),
      // nunca rola nem transborda: corta o que não cabe
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: EsqueletoBrilho(
            child: Padding(
              padding: grupos == null
                  ? EdgeInsets.fromLTRB(margem, Tokens.e16, margem, 0)
                  : EdgeInsets.symmetric(horizontal: margem),
              child: grupos != null
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: grupos, child: colunaGrupos),
                      SizedBox(width: entre),
                      Expanded(
                        child: Column(children: [
                          SizedBox(
                            height: math.max(0, destaque),
                            child: ClipRect(
                              child: OverflowBox(
                                alignment: Alignment.topLeft,
                                maxHeight: double.infinity,
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  bloco(.34, 26),
                                  const SizedBox(height: Tokens.e12),
                                  bloco(.22, 12),
                                ]),
                              ),
                            ),
                          ),
                          canais,
                        ]),
                      ),
                    ])
                  : canais,
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _estiloCabecalho() =>
      TextStyle(color: Tokens.texto2, fontSize: ecraTv(context) ? 16.0 : 14.0);

  /// Um campo no topo de uma coluna.
  Widget _campoColuna(Key chave, TextEditingController texto, FocusNode foco, IconData icone, String dica,
          ValueChanged<String> aoMudar, ValueChanged<String> aoConfirmar,
          bool Function(LogicalKeyboardKey, bool) aoSeta,
          {EdgeInsets folga = const EdgeInsets.fromLTRB(Tokens.e8, Tokens.e8, Tokens.e8, Tokens.e4),
          bool porCimaDaImagem = false,
          bool Function()? aoDescer}) =>
      Padding(
        padding: folga,
        child: CampoTv(
          key: chave,
          controller: texto,
          focusNode: foco,
          decoration: InputDecoration(
              prefixIcon: Icon(icone), hintText: dica, fillColor: porCimaDaImagem ? const Color(0xB8040A19) : null),
          onChanged: aoMudar,
          onSubmitted: aoConfirmar,
          textInputAction: TextInputAction.search,
          aoSeta: aoSeta,
          aoDescer: aoDescer,
        ),
      );

  /// A pesquisa dos canais: sem grupo, em todos; com grupo, só nele ("Pesquisar em Desporto").
  Widget _campoPesquisaCanais({required EdgeInsets folga, bool porCimaDaImagem = false}) {
    final g = _grupo;
    final dica = g == null ? tr('Pesquisar canais ou número') : tr('Pesquisar em {0}', [g == grupoFavoritos ? tr('Favoritos') : _nomeGrupo(g)]);
    return _campoColuna(const Key('pesquisa-canais'), _textoPesquisa, _focoPesquisa, Icons.search, dica, _pesquisar,
        _confirmarPesquisa, _setaPesquisaCanais,
        folga: folga, porCimaDaImagem: porCimaDaImagem, aoDescer: _descerAosCanais);
  }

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

  /// Por cima dos canais: o grupo (com pesquisa, "Desporto · n", ou sem grupo "Canais · n") e
  /// `i de n` (i = o canal com o foco); no telemóvel, quantos são. No computador, a ordem à direita.
  Widget _cabecalhoCanais(List<Canal> canais, bool pesquisa) {
    // os títulos no meio dos canais não contam
    final separadores = _separadores(canais);
    final n = canais.length - separadores.length;
    final estilo = _estiloCabecalho();
    final telemovel = ecraTelemovel(context);
    final az = widget.lista.ordemCanais == OrdemCanais.az;
    void mudarOrdem() => _aplicarOpcao(az ? OpcaoCanais.ordemLista : OpcaoCanais.ordemAz, null);
    return Padding(
      padding: telemovel
          ? const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e8, Tokens.e16, 0)
          : const EdgeInsets.only(left: Tokens.e16),
      child: Row(children: [
        Expanded(
          child: Row(children: [
            Flexible(
              child: Text(
                pesquisa
                    ? '${_grupo == null ? tr('Canais') : _nomeGrupo(_grupo)} · $n'
                        '${_pelPrograma.isEmpty ? '' : ' · ${tr('{0} pelo programa', [_pelPrograma.length])}'}'
                    : _nomeGrupo(_grupo),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: estilo.copyWith(
                    color: Tokens.texto, fontFamily: Tokens.letraTitulos, fontSize: ecraTv(context) ? 20 : 17),
              ),
            ),
            if (_aOrdenar) ...[
              const SizedBox(width: Tokens.e12),
              // na TV a coluna dos canais pode ser estreita: encolhe esta nota,
              // nunca o contador
              Flexible(
                child: Text(tr('A ordenar…'), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: estilo.copyWith(fontWeight: FontWeight.w400)),
              ),
            ],
            // o «i de n» é para o comando: no telemóvel é só ruído
            if (n > 0 && telemovel && !pesquisa) ...[
              const SizedBox(width: Tokens.e12),
              Text(n == 1 ? tr('1 canal') : tr('{0} canais', [n]), style: estilo),
            ],
            if (n > 0 && !telemovel) ...[
              const SizedBox(width: Tokens.e12),
              ValueListenableBuilder(
                valueListenable: _noFoco,
                builder: (_, indice, _) {
                  final i = indice - separadores.where((s) => s < indice).length;
                  return Text(tr('{0} de {1}', [i.clamp(0, n - 1) + 1, n]), key: const Key('contador-canais'), style: estilo);
                },
              ),
            ],
          ]),
        ),
        // na TV está no menu ⋮ (e no do comando): aqui era mais uma paragem entre a pesquisa e a lista
        if (!telemovel && !ecraTv(context)) ...[
          // numa janela estreita (ou com a letra grande) fica só o ícone: o grupo e o contador valem mais
          if (MediaQuery.sizeOf(context).width < 900 * math.max(1.0, fatorTexto(context)))
            IconButton(
              key: const Key('ordem-canais'),
              tooltip: az ? tr('Ordem: A–Z') : tr('Ordem: da lista'),
              onPressed: mudarOrdem,
              icon: Icon(az ? Icons.sort_by_alpha_rounded : Icons.sort_rounded, size: 20, color: Tokens.texto2),
            )
          else
            TextButton.icon(
              key: const Key('ordem-canais'),
              onPressed: mudarOrdem,
              style: TextButton.styleFrom(
                  foregroundColor: Tokens.texto2, padding: const EdgeInsets.symmetric(horizontal: 12)),
              icon: const Icon(Icons.sort_rounded, size: 20),
              label: Text(az ? 'A–Z' : tr('Ordem da lista'), maxLines: 1),
            ),
        ],
      ]),
    );
  }

  /// ↑ no primeiro grupo ou no primeiro canal vai ao campo dessa coluna (a procura direcional podia
  /// ir parar à ordem ou aos grupos escondidos, que estão mais perto).
  bool _subirParaCampo(KeyEvent e, bool noPrimeiro, FocusNode campo) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.arrowUp || !noPrimeiro) return false;
    campo.requestFocus();
    return true;
  }

  Widget _colunaGrupos() {
    final grupos = _gruposVisiveis();
    final tv = ecraTv(context);
    final q = _pesquisaGrupos ? semAcentos(_qGrupos.trim()) : '';
    final altura = ((tv ? 52 : 42) * math.max(1.0, fatorTexto(context))).ceilToDouble();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _campoColuna(const Key('filtro-grupos'), _textoGrupos, _focoFiltroGrupos, Icons.filter_list,
          tr('Filtrar grupos'), _filtrarGrupos, _confirmarFiltroGrupos, _setaFiltroGrupos),
      Expanded(
        child: Focus(
          focusNode: _focoColunaGrupos,
          includeSemantics: false,
          // "Todos os canais" é sempre a primeira linha
          onKeyEvent: (_, e) => _subirParaCampo(e, _focoTodos.hasPrimaryFocus, _focoFiltroGrupos)
              ? KeyEventResult.handled
              : _teclaGrupos(e),
          child: FocusTraversalGroup(
            policy: PoliticaSuave(),
          child: PilulaGrupo(
            escolhido: _grupo == null ? 0 : (grupos.contains(_grupo) ? grupos.indexOf(_grupo!) + 1 : -1),
            altura: altura,
            margem: _margemLista,
            rolar: _scrollGrupos,
            child: ListView.builder(
            key: const Key('lista-grupos'),
            controller: _scrollGrupos,
            // margem para a borda de realce não ser cortada pelo vidro
            padding: const EdgeInsets.all(_margemLista),
            itemExtent: altura,
            // a 1.ª linha, "Todos os canais", nunca é filtrada
            itemCount: grupos.length + 1,
            itemBuilder: (_, j) {
              if (j == 0) return _linhaTodos(tv, altura);
              final g = grupos[j - 1];
              final n = _contagemGrupo(g);
              final fav = g == grupoFavoritos || g == grupoVistos;
              final escondido = !fav && widget.lista.gruposEscondidos.contains(g);
              void escolher() => _escolherGrupo(g);
              final tile = RealceFoco(
                construir: (_, aoMudarFoco) => ListTile(
                  focusNode: _focoGrupo(g),
                  onFocusChange: aoMudarFoco,
                  dense: true,
                  minTileHeight: altura,
                  contentPadding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
                  // o fundo do escolhido é a [PilulaGrupo], que desliza de um para outro
                  selectedTileColor: Colors.transparent,
                  // o foco começa no grupo escolhido
                  autofocus: g == _grupo,
                  // a pesquisa procura no grupo escolhido: ele continua marcado
                  selected: g == _grupo,
                  title: _comRealce(g, q, TextStyle(fontSize: tv ? 17 : 14, fontWeight: FontWeight.w500,
                      color: escondido ? Tokens.texto2 : null)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (escondido) ...[
                      Icon(Icons.visibility_off_outlined,
                          key: const Key('grupo-escondido'), size: tv ? 18 : 16, color: Tokens.texto2,
                          semanticLabel: tr('escondido')),
                      const SizedBox(width: 6),
                    ],
                    Text('$n', style: TextStyle(color: g == _grupo ? Colors.white : Tokens.texto2, fontSize: tv ? 15 : 12.5)),
                  ]),
                  onTap: escolher,
                  // o menu do grupo: toque longo (o OK mantido vem do OkMantido)
                  onLongPress: fav ? null : () => _opcoes(g),
                ),
              );
              return fav ? tile : OkMantido(aoCarregar: escolher, aoManter: () => _opcoes(g), child: tile);
            },
          ),
          ),
          ),
        ),
      ),
    ]);
  }

  /// "Todos os canais", com o total: escolhê-la tira a escolha do grupo.
  Widget _linhaTodos(bool tv, double altura) => RealceFoco(
        construir: (_, aoMudarFoco) => ListTile(
          focusNode: _focoTodos,
          onFocusChange: aoMudarFoco,
          dense: true,
          minTileHeight: altura,
          contentPadding: const EdgeInsets.symmetric(horizontal: Tokens.e12),
          selectedTileColor: Colors.transparent,
          autofocus: _grupo == null,
          selected: _grupo == null,
          title: Text(tr('Todos os canais'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: tv ? 17 : 14, fontWeight: FontWeight.w500)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${_totalTodos(_conteudo!)}',
                style: TextStyle(color: _grupo == null ? Colors.white : Tokens.texto2, fontSize: tv ? 15 : 12.5)),
          ]),
          onTap: () => _escolherGrupo(null),
        ),
      );

  Widget _listaCanais(List<Canal> canais, {double curso = 0}) {
    if (canais.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_scrollCanais.hasClients) _encolhido.value = 0;
      });
      return Center(child: Text(tr('Nenhum canal.'), style: TextStyle(color: Tokens.texto2)));
    }
    final tv = ecraTv(context);
    final telemovel = ecraTelemovel(context);
    final pesquisa = _pesquisaCanais;
    final q = pesquisa ? semAcentos(_q.trim()) : '';
    // o número tem a largura dos algarismos do maior, medida com a letra e o tamanho do sistema
    // (nunca se corta); fora do telemóvel há uma largura mínima, para os nomes ficarem alinhados
    final medido = _larguraAlgarismos(context, _algarismos(canais), tv ? 16 : 14) + Tokens.e8;
    final larguraNumero = tv
        ? math.max(48.0, medido)
        : telemovel
            ? medido
            : math.max(44.0, medido);
    // no ecrã estreito (sem coluna de grupos) o foco começa no 1.º canal
    final focarPrimeiro = MediaQuery.sizeOf(context).width < 720 ? _primeiroCanal(canais) : -1;
    return Focus(
      focusNode: _focoColunaCanais,
      includeSemantics: false,
      onKeyEvent: _teclaCanais,
      child: FocusTraversalGroup(
        policy: PoliticaSuave(),
        child: NotificationListener<ScrollEndNotification>(
          onNotification: _parou,
          child: LayoutBuilder(builder: (context, c) {
            final altura = _alturaCanal();
            final m = _medidas = MedidasLista(curso: curso, linha: altura, margem: _margemLista);
            // virtualizada (itemExtent fixo) e sem animar cada canal: listas de 100 mil
            return ListView.builder(
              key: const Key('lista-canais'),
              controller: _scrollCanais,
              padding: EdgeInsets.fromLTRB(_margemLista, m.curso + m.margem, _margemLista,
                  m.margem + m.folgaFinal(c.maxHeight, canais.length)),
              itemCount: canais.length,
              itemExtent: altura,
              itemBuilder: (_, i) {
                final c = canais[i];
                if (c.separador) return _linhaSeparador(c, tv);
                return LinhaCanal(
                  i: i,
                  canal: c,
                  numero: '${c.numero ?? i + 1}',
                  larguraNumero: larguraNumero,
                  altura: altura,
                  favorito: widget.lista.favoritos.contains(c.id),
                  titulo: _comRealce(
                      c.nome,
                      q,
                      TextStyle(
                          fontSize: tv ? 18 : 15,
                          fontWeight: FontWeight.w500,
                          height: telemovel ? null : 1.25,
                          letterSpacing: telemovel ? -.25 : null),
                      linhas: telemovel ? 2 : 1),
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
    final estilo = TextStyle(fontSize: tv ? 15 : 12.5, height: telemovel ? null : 1.25, color: Tokens.texto2);
    final achado = pesquisa ? _pelPrograma[c.id] : null;
    if (achado != null) {
      final t = achado.programa.titulo;
      return _comRealce(achado.aDar ? tr('A dar: {0}', [t]) : tr('A seguir: {0}', [t]), q, estilo);
    }
    if (pesquisa) return Text(c.grupo, maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo);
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
  double _larguraAlgarismos(BuildContext context, int n, double tamanho) {
    final tp = TextPainter(
      text: TextSpan(
        text: '0' * n,
        // o estilo do texto dentro do Scaffold (o do tema; este context está por fora dele)
        style: (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
            .merge(TextStyle(fontSize: tamanho, fontFeatures: const [FontFeature.tabularFigures()])),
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
  /// para o "Atualizar" lá em cima) e ESQUERDA volta ao grupo escolhido (não ao filtro dos
  /// grupos de cima, que pode estar mais perto).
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
    if (_subirParaCampo(e, _indice <= _primeiroCanal(_canaisVisiveis()), _focoPesquisa)) return KeyEventResult.handled;
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      final g = _focoEscolhido;
      if (g != null && (g.context?.mounted ?? false) && g.canRequestFocus) {
        g.requestFocus();
        return KeyEventResult.handled;
      }
      // sem grupos à vista (filtro sem resultados): vai ao filtro, que está na coluna dos grupos
      if (_focoFiltroGrupos.context?.mounted ?? false) {
        _focoFiltroGrupos.requestFocus();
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
