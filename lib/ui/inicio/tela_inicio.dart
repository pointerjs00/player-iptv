import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/estatisticas.dart';
import '../../dados/pesquisa_canais.dart';
import '../../gestor/rotina.dart';
import '../../guia/armazem.dart';
import '../../guia/programa.dart';
import '../../guia/servico_guia.dart';
import '../../verificar/servico.dart';
import '../../protocolos/protocolo.dart';
import '../../rede/http.dart';
import '../../modelo/conta.dart';
import '../../modelo/canal.dart';
import '../campo_tv.dart';
import '../conteudo/canais_do_grupo.dart';
import '../conteudo/painel_canal.dart' show LogoCanal;
import '../conteudo/linha_canal.dart' show NomeCanal;
import '../conteudo/tela_conteudo.dart';
import '../design/atalhos.dart';
import '../design/barra_teclas.dart';
import '../../dados/preferencias.dart';
import '../definicoes/aprender.dart' show ModoUso;
import '../design/design.dart';
import '../design/dica_ecra.dart';
import '../principal/tela_principal.dart';
import 'acoes_lista.dart';
import 'cartao_lista.dart';
import 'cartao_semana.dart';
import 'destaque.dart';
import 'tela_estatisticas.dart';
import 'video_destaque.dart';
import '../avanca_com_o_tempo.dart';
import 'favoritos_inicio.dart';
import 'rotina_inicio.dart';
import 'sem_salto.dart';
import '../design/mensagens.dart';
import '../../idioma/idioma.dart';
import '../player/abrir_canal.dart';
import '../poupanca_dados.dart';

/// Ver TV, o Início: "Continuar a ver" (o último canal visto), os favoritos de todas as listas e
/// as listas em cartões (com o estado da última verificação, pesquisa e filtro por estado). Sem
/// listas, explica como as trazer do Gestor. Não gere nada: adicionar, verificar, exportar e
/// enviar listas para o Player faz-se no Gestor. As secções, o Voltar e a confirmação da saída
/// são da casca ([TelaPrincipal]).
class TelaInicio extends StatefulWidget {
  const TelaInicio({super.key, required this.biblioteca, this.area, this.servico, this.abrirLista, this.abrirCanal,
      this.estatisticas, this.guiaGuardado, this.agora, this.filaJogos, this.rotina, this.verificacoes = const [], this.aoComecar});

  /// «Começar», sem listas: abre a introdução (null: só o caminho do Gestor).
  final void Function(BuildContext context)? aoComecar;

  /// As verificações da app: enquanto uma corre, o destaque fica só com a imagem.
  final List<ServicoVerificacao> verificacoes;

  /// «Atualizar tudo» do Gestor: o progresso e as listas acabadas de verificar.
  final Rotina? rotina;

  /// «Hoje há jogo» (os jogos de hoje das equipas favoritas; null na edição de partilha).
  final Widget? filaJogos;

  /// As listas do Player.
  final Biblioteca biblioteca;

  /// As listas do Gestor: o menu do cartão envia para aqui.
  final AreaGestor? area;

  /// A verificação do Player (grava nas listas do Player): sem ela não há "Verificar agora".
  final ServicoVerificacao? servico;

  /// Para testes: pede os canais de uma lista (em vez do protocolo da conta).
  final AbrirLista? abrirLista;

  /// Para testes: em vez de abrir o player (ver [TelaConteudo.abrir]).
  final FutureOr<int?> Function(List<Canal> canais, int i)? abrirCanal;

  /// O tempo de visualização («A tua semana»); por omissão o da app ([Estatisticas.atual]).
  final Estatisticas? estatisticas;

  /// Para testes: o guia guardado de uma lista (por omissão o do aparelho, [ArmazemGuia]).
  final Future<GuiaLista?> Function(Lista lista)? guiaGuardado;

  /// Para testes: o relógio.
  final DateTime Function()? agora;

  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> with AvancaComOTempo {
  String _q = '';

  /// O texto da pesquisa (fica ao mudar de disposição, estreita ↔ larga).
  final _pesquisa = TextEditingController();
  final _focoPesquisa = FocusNode(debugLabel: 'Pesquisar listas e canais');
  final _chavePesquisa = GlobalKey();
  final _scroll = ScrollController();

  /// Os canais com o texto da pesquisa, em todas as listas (com 2 letras ou mais).
  late PesquisaCanais _pesquisaCanais = PesquisaCanais(widget.biblioteca);
  List<CanalEncontrado> _achados = const [];
  bool _aProcurar = false;
  Timer? _atraso;
  static const atrasoPesquisa = Duration(milliseconds: 300);

  /// Tira o registo do Voltar na casca ([_voltarAoTopo]).
  VoidCallback _largarVoltar = () {};

  /// O resumo da cache de cada lista (pelo id): contagens, favoritos e o número do canal visto.
  Map<String, ResumoLista> _resumos = const {};

  Estatisticas get _estatisticas => widget.estatisticas ?? Estatisticas.atual;
  DateTime _agora() => (widget.agora ?? DateTime.now)();

  /// O favorito em foco na TV, em destaque em vez do último visto (null = o último visto).
  FavoritoInicio? _favoritoEmDestaque;

  /// O comando passa pelos favoritos sem o destaque andar atrás de cada um.
  Timer? _atrasoDestaque;
  static const atrasoDestaque = Duration(milliseconds: 350);

  /// O programa a dar no canal em destaque (do guia guardado; null = sem guia) e de que canal é.
  (String, Programa?)? _programaDestaque;

  /// O último guia lido do disco (o da lista em destaque): andar pelos favoritos não o relê.
  (String, Future<GuiaLista?>)? _guiaLido;

  /// O guia do canal que se abriu daqui (o player pede-lhe os programas).
  ServicoGuia? _guiaDoPlayer;
  late ResumosInicio _resumidor = ResumosInicio(widget.biblioteca);
  int _geracao = 0;

  /// Se o Início está à vista (a rota dele é a de cima e a secção está ativa). Tapado (lista
  /// aberta, player, outra secção), as mudanças só marcam [_pendente]: lê-se ao voltar.
  bool _visivel = false;
  bool _pendente = true;

  /// O foco de cada cartão (pelo id da lista): depois de eliminar, o foco passa ao cartão ao lado.
  final _focos = <String, FocusNode>{};

  /// A imagem do destaque: o player cresce daí.
  final _chaveImagem = GlobalKey();

  /// «Ver» do destaque.
  final _focoVer = FocusNode(debugLabel: 'Ver do destaque');
  final _focoChipFavoritas = FocusNode(debugLabel: 'Filtro Favoritas');
  FocusNode _focoCartao(String id) => _focos.putIfAbsent(id, () => FocusNode(debugLabel: 'Cartão $id'));

  @override
  void initState() {
    super.initState();
    widget.biblioteca.addListener(_mudou);
    _estatisticas.addListener(_mudouEstatisticas);
  }

  void _mudouEstatisticas() {
    if (mounted && _visivel) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visivel = TickerMode.valuesOf(context).enabled && (ModalRoute.of(context)?.isCurrent ?? true);
    if (_visivel && _pendente) _carregar();
    _largarVoltar();
    _largarVoltar = TelaPrincipal.aoVoltar(context, _voltarAoTopo);
  }

  /// Voltar, antes de sair da app: primeiro limpa a pesquisa, depois volta ao topo.
  bool _voltarAoTopo() {
    if (_q.isNotEmpty) {
      _limparPesquisa();
      return true;
    }
    if (!_scroll.hasClients || _scroll.offset < 200) return false;
    unawaited(_irAoTopo());
    return true;
  }

  Future<void> _irAoTopo() async {
    final d = duracaoAnimada(context);
    if (d == Duration.zero) {
      _scroll.jumpTo(0);
      await WidgetsBinding.instance.endOfFrame;
    } else {
      await _scroll.animateTo(0, duration: d, curve: Tokens.curva);
    }
    if (mounted) TelaPrincipal.focarPrimeiro(context);
  }

  void _procurar(String v) {
    final antes = _q.trim().isEmpty;
    setState(() => _q = v);
    _atraso?.cancel();
    _pesquisaCanais.parar();
    final texto = v.trim();
    if (texto.length < 2) {
      setState(() {
        _achados = const [];
        _aProcurar = false;
      });
      if (texto.isEmpty) _pesquisaCanais.largar();
      return;
    }
    // os resultados ficam por baixo da pesquisa: ela sobe para o cimo do ecrã
    if (antes) _pesquisaAoCimo();
    setState(() => _aProcurar = true);
    _atraso = Timer(atrasoPesquisa, () {
      _pesquisaCanais.procurar(texto, (achados, {required acabou}) {
        if (!mounted) return;
        // só agora a página pode ter altura para a pesquisa subir
        if ((acabou || _achados.isEmpty) && achados.isNotEmpty && _focoPesquisa.hasFocus) _pesquisaAoCimo();
        setState(() {
          _achados = achados;
          _aProcurar = !acabou;
        });
      });
    });
  }

  void _limparPesquisa() {
    _pesquisa.clear();
    _procurar('');
  }

  void _pesquisaAoCimo() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _chavePesquisa.currentContext;
        if (c == null || !c.mounted) return;
        Scrollable.ensureVisible(c, alignment: .02, duration: duracaoAnimada(c), curve: Tokens.curva);
      });

  /// Ctrl+F: a pesquisa à vista e com o cursor.
  void _irAPesquisa() {
    if (widget.biblioteca.listas.isEmpty) return;
    _focoPesquisa.requestFocus();
    _pesquisaAoCimo();
  }

  /// A lista do cartão com o foco (F2 e Del).
  void _comAFocada(void Function(Lista l) f) {
    for (final MapEntry(key: id, value: no) in _focos.entries) {
      if (!no.hasFocus) continue;
      final l = widget.biblioteca.porId(id);
      if (l != null) f(l);
      return;
    }
  }

  Future<void> _editar(Lista l) async {
    final m = await mostrarEditarLista(context, widget.biblioteca, l);
    if (m != null) _avisar(m);
  }

  @override
  void didUpdateWidget(TelaInicio old) {
    super.didUpdateWidget(old);
    if (old.biblioteca != widget.biblioteca) {
      old.biblioteca.removeListener(_mudou);
      widget.biblioteca.addListener(_mudou);
      _resumidor = ResumosInicio(widget.biblioteca);
      _pesquisaCanais.parar();
      _pesquisaCanais = PesquisaCanais(widget.biblioteca);
      _mudou();
    }
  }

  @override
  void dispose() {
    widget.biblioteca.removeListener(_mudou);
    _estatisticas.removeListener(_mudouEstatisticas);
    _largarVoltar();
    _atraso?.cancel();
    _atrasoDestaque?.cancel();
    _guiaDoPlayer?.dispose();
    _pesquisaCanais.largar();
    _pesquisa.dispose();
    _focoPesquisa.dispose();
    _scroll.dispose();
    _focoChipFavoritas.dispose();
    _focoVer.dispose();
    for (final f in _focos.values) {
      f.dispose();
    }
    super.dispose();
  }

  /// Os resumos vêm das caches de canais, lidas fora do build; só se relêem as listas que mudaram
  /// ([ResumosInicio]).
  Future<void> _carregar() async {
    _pendente = false;
    final b = widget.biblioteca;
    final minha = ++_geracao;
    final resumos = await _resumidor.atualizar(visto: b.ultimoVisto);
    if (!mounted || minha != _geracao) return;
    setState(() => _resumos = resumos);
    // no Windows o player (outra janela) escreveu o tempo visto: relê-se
    unawaited(_estatisticas.recarregar());
    _guiaLido = null; // pode haver um mais novo
    await _lerPrograma();
  }

  /// O canal em destaque: o favorito em foco (na TV) ou o último visto.
  CanalDestaque? _emDestaque() {
    final b = widget.biblioteca;
    final f = _favoritoEmDestaque;
    if (f != null) {
      if (b.porId(f.lista.id) case final l?) return CanalDestaque.favorito(f, lista: l);
    }
    final visto = b.ultimoVisto;
    final lista = visto == null ? null : b.porId(visto.lista);
    if (visto == null || lista == null) return null;
    return CanalDestaque.visto(visto, lista, numero: _resumos[lista.id]?.numeroVisto);
  }

  /// O programa a dar agora no canal em destaque, do guia guardado dessa lista (sem rede: se não
  /// houver guia guardado, não há programa).
  Future<void> _lerPrograma() async {
    final c = _emDestaque();
    if (c == null) return;
    Programa? programa;
    try {
      final lido = _guiaLido?.$1 == c.lista.id
          ? _guiaLido!.$2
          : (_guiaLido = (c.lista.id, (widget.guiaGuardado ?? _guiaDoAparelho)(c.lista))).$2;
      final ps = (await lido)?.porCanal[c.canal];
      if (ps != null) programa = agoraESeguinte(ps, _agora().millisecondsSinceEpoch ~/ 1000).$1;
    } catch (_) {/* sem guia */}
    if (!mounted || !c.mesmo(_emDestaque())) return;
    if (_programaDestaque != (c.chave, programa)) setState(() => _programaDestaque = (c.chave, programa));
  }

  /// Na TV, o destaque muda para o favorito onde o comando pára.
  void _focouFavorito(FavoritoInicio f) {
    if (!ecraTv(context)) return;
    _atrasoDestaque?.cancel();
    _atrasoDestaque = Timer(atrasoDestaque, () {
      if (!mounted || (_emDestaque()?.mesmo(CanalDestaque.favorito(f)) ?? true)) return;
      setState(() => _favoritoEmDestaque = f);
      unawaited(_lerPrograma());
    });
  }

  /// O destaque deixa o favorito e volta ao último visto, com o programa dele.
  void _voltarAoVisto() {
    if (!mounted || _favoritoEmDestaque == null) return;
    setState(() => _favoritoEmDestaque = null);
    unawaited(_lerPrograma());
  }

  static Future<GuiaLista?> _guiaDoAparelho(Lista l) async => (await ArmazemGuia.doAparelho())?.ler(chaveGuia(l));

  void _abrirEstatisticas() => Navigator.of(context)
      .push(rotaSuave<void>(TelaEstatisticas(estatisticas: _estatisticas, agora: widget.agora)));

  /// «A tua semana» (só com tempo visto nas últimas duas semanas).
  /// «Listas · N» e, ao lado, as horas vistas esta semana (que abrem as Estatísticas).
  Widget _tituloListas(int n, bool tv) {
    final semana = _estatisticas.semana(_agora());
    final margem = margemFila(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(margem, Tokens.e8, margem - Tokens.e4, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: Text(tr('Listas · {0}', [n]), maxLines: 1, overflow: TextOverflow.ellipsis, style: _estiloTitulo(tv)),
          ),
          // o foco, ao entrar, não começa aqui
          if (!semana.vazia)
            Flexible(child: ForaDaEntrada(child: BotaoSemana(resumo: semana, aoAbrir: _abrirEstatisticas))),
        ]),
      ),
    );
  }

  void _mudou() {
    if (_visivel) {
      _carregar();
    } else {
      _pendente = true;
    }
  }

  String? _filtro; // null = todas; 'por_verificar' = sem resultado

  static const _filtros = [
    (null, 'Todas'),
    ('funciona', 'Funcionam'),
    ('inconclusivo', 'Inconclusivas'),
    ('nao_funciona', 'Não funcionam'),
    ('por_verificar', 'Por verificar'),
    (_filtroFavoritas, 'Favoritas'),
  ];

  static const _filtroFavoritas = 'favoritas';

  /// As listas filtradas, pela ordem escolhida (as favoritas primeiro).
  List<Lista> _visiveis() {
    final q = semAcentos(_q.trim());
    return ordenarListas([
      for (final l in widget.biblioteca.listas)
        if ((_filtro == null ||
                (_filtro == _filtroFavoritas ? l.favorita : (l.ultima?.estado ?? 'por_verificar') == _filtro)) &&
            (q.isEmpty || semAcentos('${l.nomeVisto} ${l.nomeMostrado} ${l.conta.endereco} ${l.conta.nome}').contains(q)))
          l,
    ], widget.biblioteca.ordemListas);
  }

  /// «Ordenar»: escolhe a ordem das listas (guardada; as favoritas ficam sempre à frente).
  Future<void> _escolherOrdem() async {
    final b = widget.biblioteca;
    final o = await mostrarOrdemListas(context, b.ordemListas);
    if (o != null) await b.definirOrdemListas(o);
  }

  void _avisar(String texto, {MensagemTipo tipo = MensagemTipo.sucesso}) {
    if (!mounted) return;
    mostrarMensagem(context, texto, tipo: tipo);
  }

  Future<void> _eliminar(Lista l) async {
    if (!await confirmarEliminar(context, l)) return;
    final i = _visiveis().indexWhere((x) => x.id == l.id);
    final Future<void> Function() desfazer;
    try {
      desfazer = await widget.biblioteca.tirar([l.id]);
    } catch (e) {
      return _avisar(tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
    }
    if (mounted) {
      mostrarMensagem(context, tr('{0} saiu de Ver TV', [l.nomeVisto]),
          acao: tr('Desfazer'), aoAcao: () => unawaited(desfazer().catchError((Object _) {})));
    }
    _focos.remove(l.id)?.dispose();
    // o cartão com o foco desapareceu: o foco passa ao que ficou no lugar dele (ou ao anterior)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vis = _visiveis();
      if (vis.isEmpty || i < 0) return;
      _focos[vis[i.clamp(0, vis.length - 1)].id]?.requestFocus();
    });
  }

  /// Um cartão saiu da vista (estava na posição [i]): o foco vai ao que ficou no lugar dele (ou ao
  /// anterior); com a vista vazia, ao chip «Favoritas».
  void _focarDepoisDeSair(int i) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vis = _visiveis();
      final no = vis.isEmpty
          ? _focoChipFavoritas
          : i >= 0
              ? _focos[vis[i.clamp(0, vis.length - 1)].id]
              : null;
      no?.requestFocus();
      // `requestFocus()` não desliza: leva o chip (fila horizontal) ou o cartão à vista
      final c = no?.context;
      if (c != null) Scrollable.ensureVisible(c);
    });
  }

  /// O menu de ações do cartão (pressão longa, clique direito ou OK mantido).
  Future<void> _menu(Lista l) async {
    final area = widget.area;
    final acao = await mostrarMenuLista(context, l, comGestor: area != null, comVerificar: widget.servico != null);
    if (acao == null || !mounted) return;
    switch (acao) {
      case AcaoLista.atualizar:
        unawaited(_atualizarCanais(l));
      case AcaoLista.verificar:
        unawaited(_verificar(l));
      case AcaoLista.editar:
        await _editar(l);
      case AcaoLista.favorita:
        final i = _visiveis().indexWhere((x) => x.id == l.id);
        await widget.biblioteca.alternarFavorita(l.id);
        // sob o filtro «Favoritas» o cartão sai da vista: o foco passa ao que ficou no lugar dele
        // (ou, com a vista vazia, ao chip do filtro)
        if (_filtro == _filtroFavoritas && mounted) {
          setState(() {}); // a vista já perde o cartão neste frame
          _focarDepoisDeSair(i);
        }
      case AcaoLista.copiarLink:
        // nunca se mostra o link (pode ter credenciais)
        await Clipboard.setData(ClipboardData(text: linkParaCopiar(l.conta)));
        _avisar(tr('Link copiado'));
      case AcaoLista.enviarGestor:
        final novas = await area!.adicionar([daVerTv(l)]);
        novas > 0
            ? _avisar(tr('Enviada para o Gestor'))
            : _avisar(tr('Já estava no Gestor'), tipo: MensagemTipo.info);
      case AcaoLista.eliminar:
        await _eliminar(l);
    }
  }

  /// "Atualizar canais": pede os canais ao servidor sem sair do Início; o progresso e o fim vão
  /// em mensagens e a navegação continua livre.
  Future<void> _atualizarCanais(Lista l) async {
    final avisar = mensageiroDe(context);
    final nome = l.nomeVisto;
    avisar(tr('A atualizar os canais de {0}…', [nome]), tipo: MensagemTipo.progresso, duracao: const Duration(minutes: 2));
    try {
      final c = await (widget.abrirLista ?? _abrirPeloProtocolo)(l.conta);
      await widget.biblioteca.guardarCanais(l.id, c);
      avisar(tr('Canais de {0} atualizados · {1}', [nome, c.totalCanais]), tipo: MensagemTipo.sucesso);
    } catch (e) {
      avisar(tr('Não foi possível atualizar {0}: {1}', [nome, e is ErroLista ? e.mensagem : descreverErro(e)]),
          tipo: MensagemTipo.erro);
    }
  }

  /// "Verificar agora": testa a lista pelo serviço do Player; o estado novo aparece no cartão.
  Future<void> _verificar(Lista l) async {
    final servico = widget.servico;
    if (servico == null) return;
    if (!await PoupancaDados.atual.autorizar(context, AcaoDados.verificacao) || !mounted) return;
    final avisar = mensageiroDe(context);
    final nome = l.nomeVisto;
    avisar(tr('A verificar {0}…', [nome]), tipo: MensagemTipo.progresso, duracao: const Duration(minutes: 2));
    await servico.verificar(l);
    final atual = widget.biblioteca.porId(l.id);
    if (atual == null) return;
    final e = estadoDe(atual);
    avisar('$nome: ${e.rotulo}',
        tipo: switch (e) {
          EstadoLista.funciona => MensagemTipo.sucesso,
          EstadoLista.naoFunciona => MensagemTipo.erro,
          _ => MensagemTipo.info,
        });
  }

  static Future<ConteudoLista> _abrirPeloProtocolo(Conta conta) => Protocolo.para(conta).abrir(conta);

  void _abrir(Lista l, {bool atualizar = false, String? continuar, String? mostrar}) => Navigator.of(context).push(rotaSuave<void>(
        TelaConteudo(biblioteca: widget.biblioteca, lista: l, atualizar: atualizar, abrirLista: widget.abrirLista,
            abrir: widget.abrirCanal, continuar: continuar, mostrar: mostrar, verificacoes: widget.verificacoes),
      ));

  /// Abre o player por cima de Ver TV, no canal [canal] e com os canais do grupo dele (Voltar volta
  /// aqui). Sem os canais guardados, ou sem o canal neles, abre a lista, que os vai buscar.
  Future<void> _verCanal(Lista l, String canal) async {
    final doDestaque = _emDestaque()?.canal == canal && _emDestaque()?.lista.id == l.id;
    if (_aAbrirCanal) return;
    _aAbrirCanal = true;
    try {
      final c = await widget.biblioteca.canaisEmCache(l.id);
      if (!mounted) return;
      final achado = c == null ? null : canaisDoGrupoDe(c, l, canal);
      if (achado == null) return _abrir(l, continuar: canal);
      final (canais, i) = achado;
      if (widget.abrirCanal case final abrir?) {
        await abrir(canais, i);
        _voltarAoVisto();
        return;
      }
      _guiaDoPlayer?.dispose();
      _guiaDoPlayer = guiaDaLista(l, manter: {for (final x in widget.biblioteca.listas) chaveGuia(x)})
        ?..autorizarTodos =
            () async => mounted && await PoupancaDados.atual.autorizar(context, AcaoDados.guia, automatico: true);
      unawaited(_guiaDoPlayer?.usarCanais(c!.canais));
      await abrirCanal(context, l, canais, i,
          aoVer: (x) => unawaited(widget.biblioteca.registarVisto(l.id, x).catchError((Object _) {})),
          programasDe: _guiaDoPlayer?.programasAgora,
          programaGuardado: (x) => _guiaDoPlayer?.agoraESeguinteDe(x).$1,
          imagem: doDestaque ? _chaveImagem : null);
      // o canal que se acabou de ver passa a ser o do destaque
      _voltarAoVisto();
    } finally {
      _aAbrirCanal = false;
    }
  }

  bool _aAbrirCanal = false;

  Widget _titulo(String texto, bool tv) => Padding(
        padding: EdgeInsets.fromLTRB(margemFila(context), Tokens.e16, margemFila(context), Tokens.e4),
        child: Text(texto, style: _estiloTitulo(tv)),
      );

  TextStyle _estiloTitulo(bool tv) =>
      TextStyle(fontFamily: Tokens.letraTitulos, color: Tokens.texto, fontSize: tv ? 20 : 17, fontWeight: FontWeight.w600);

  /// Quantas listas tem cada filtro (sem a pesquisa).
  int _contagem(String? filtro) {
    final todas = widget.biblioteca.listas;
    if (filtro == null) return todas.length;
    if (filtro == _filtroFavoritas) return todas.where((l) => l.favorita).length;
    return todas.where((l) => (l.ultima?.estado ?? 'por_verificar') == filtro).length;
  }

  Widget _destaque() {
    final c = _emDestaque();
    if (c == null) return const SizedBox.shrink();
    return Destaque(
      canal: c,
      programa: _programaDestaque?.$1 == c.chave ? _programaDestaque!.$2 : null,
      agora: _agora(),
      favorito: c.lista.favoritos.contains(c.canal),
      autofocus: true,
      focoVer: _focoVer,
      chaveImagem: _chaveImagem,
      imagem: VideoDestaque(
          chave: c.chave,
          fonte: () => _fonteDestaque(c),
          semImagem: SemImagemDestaque(c),
          verificacoes: widget.verificacoes),
      aoVer: () => unawaited(_verCanal(c.lista, c.canal)),
      aoLista: () => _abrir(c.lista, mostrar: c.canal),
      aoFavorito: () => unawaited(widget.biblioteca.alternarFavorito(c.lista.id, c.canal)),
    );
  }

  /// O link do canal em destaque (dos canais guardados: sem eles não há vídeo).
  Future<FonteVideo?> _fonteDestaque(CanalDestaque c) async {
    final canal = (await widget.biblioteca.canaisEmCache(c.lista.id))?.canais.where((x) => x.id == c.canal).firstOrNull;
    return canal == null || canal.separador ? null : Protocolo.para(c.lista.conta).fonte(c.lista.conta, canal);
  }

  /// CIMA num favorito vai a «Ver» (o destaque mostra esse canal), e não ao botão que calhar por cima.
  KeyEventResult _teclaFavoritos(KeyEvent e) {
    if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowUp || _focoVer.context == null) {
      return KeyEventResult.ignored;
    }
    pedirFocoSuave(_focoVer);
    return KeyEventResult.handled;
  }

  Widget _filaFavoritos(bool tv) {
    final f = favoritosDeResumos(widget.biblioteca.listas, _resumos);
    if (f.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _titulo(tr('Favoritos · {0}', [f.length]), tv),
      SizedBox(
        // com margem para o cartão focado crescer; cresce com a letra do sistema
        height: (tv ? 84 : 76) * fatorTexto(context) + 16,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: (_, e) => _teclaFavoritos(e),
          child: FilaEsbatida(child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: margemFila(context), vertical: Tokens.e8),
          itemCount: f.length,
          separatorBuilder: (_, _) => const SizedBox(width: Tokens.e12),
          itemBuilder: (_, i) => SizedBox(
            width: tv ? 340 : 300,
            child: letraPresa(CartaoModerno(
              onTap: () => unawaited(_verCanal(f[i].lista, f[i].canal.id)),
              aoFocar: () => _focouFavorito(f[i]),
              padding: EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: tv ? 10 : 8),
              // o logótipo do canal e, ao lado, o nome e a lista
              child: Row(children: [
                LogoCanal(f[i].canal.logo, f[i].canal.nome, tamanho: tv ? 48 : 40, chave: const Key('logo-favorito')),
                const SizedBox(width: Tokens.e12),
                Expanded(
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NomeCanal(f[i].canal.nome,
                        linhas: 2,
                        estilo: TextStyle(fontSize: tv ? 16.5 : 14.5, fontWeight: FontWeight.w600, height: 1.2)),
                    Text(f[i].lista.nomeVisto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Tokens.texto2, fontSize: tv ? 14 : 12.5)),
                  ]),
                ),
              ]),
            )),
          ),
        ))),
      ),
    ]);
  }

  /// A pesquisa e os filtros por estado, numa só fila (com scroll para o lado quando não cabem).
  /// No telemóvel a fila não tem «Ordenar» (é um botão ao lado da pesquisa) e é mais baixa.
  /// Na TV, partidos em duas linhas, do último filtro da primeira linha → não tinha nada à direita e ↓ saltava para os cartões (por baixo dele não há outro
  /// filtro), e o comando nunca chegava aos da segunda linha («Por verificar»). Ao lado da
  /// pesquisa quando há largura; por baixo dela no ecrã estreito.
  Widget _pesquisaEFiltros() {
    final pesquisa = CampoTv(
      key: _chavePesquisa,
      controller: _pesquisa,
      focusNode: _focoPesquisa,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: tr('Pesquisar listas e canais'),
        suffixIcon: _q.isEmpty
            ? null
            : IconButton(
                key: const Key('limpar-pesquisa'),
                tooltip: tr('Limpar a pesquisa'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _limparPesquisa();
                  _focoPesquisa.requestFocus();
                },
              ),
      ),
      textInputAction: TextInputAction.search,
      onChanged: _procurar,
    );
    final telemovel = ecraTelemovel(context);
    final espaco = telemovel ? 6.0 : Tokens.e8;
    final chips = [
      for (final (v, t) in _filtros)
        ChoiceChip(
          focusNode: v == _filtroFavoritas ? _focoChipFavoritas : null,
          // o nome e, ao lado, quantas listas tem (um texto à parte)
          // (o nome encolhe num telemóvel com a letra grande; a contagem é RichText: não faz parte
          // do nome do filtro, só se vê)
          label: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text(tr(t), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            RichText(
              key: ValueKey('contagem-$v'),
              textScaler: MediaQuery.textScalerOf(context),
              text: TextSpan(
                text: '${_contagem(v)}',
                style: DefaultTextStyle.of(context).style.copyWith(
                    color: _filtro == v ? Tokens.texto : Tokens.texto2, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ]),
          selected: _filtro == v,
          onSelected: (_) => setState(() => _filtro = v),
        ),
    ];
    final fila = [
      FiltrosDeslizantes(
        escolhido: _filtros.indexWhere((f) => f.$1 == _filtro),
        chips: chips,
        dispor: (c) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, f) in c.indexed) ...[if (i > 0) SizedBox(width: espaco), f],
        ]),
      ),
      // a ordem: no fim da fila dos filtros (o comando chega lá com DIREITA); no telemóvel, ao lado
      // da pesquisa
      if (!telemovel)
        ActionChip(
        key: const Key('ordenar-listas'),
        avatar: const Icon(Icons.sort_rounded, size: 18),
        label: Text(tr('Ordenar: {0}', [widget.biblioteca.ordemListas.rotulo])),
        tooltip: tr('Ordenar as listas'),
        onPressed: _escolherOrdem,
      ),
    ];
    final filtros = FilaEsbatida(child: SingleChildScrollView(
      key: const Key('fila-filtros'),
      scrollDirection: Axis.horizontal,
      // margem para o anel do foco não ser cortado
      padding: telemovel ? const EdgeInsets.only(top: Tokens.e8) : const EdgeInsets.all(Tokens.e4),
      child: Row(children: [
        for (final (i, c) in fila.indexed) ...[if (i > 0) SizedBox(width: espaco), c],
      ]),
    ));
    if (telemovel) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: pesquisa),
          const SizedBox(width: Tokens.e4),
          IconButton(
            key: const Key('ordenar-listas'),
            tooltip: tr('Ordenar: {0}', [widget.biblioteca.ordemListas.rotulo]),
            icon: const Icon(Icons.sort_rounded),
            color: Tokens.texto2,
            style: IconButton.styleFrom(minimumSize: const Size(Tokens.alvoToque, Tokens.alvoToque)),
            onPressed: _escolherOrdem,
          ),
        ]),
        filtros,
      ]);
    }
    return LayoutBuilder(
      builder: (_, c) => c.maxWidth < 560
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [pesquisa, filtros])
          : Row(children: [
              SizedBox(width: 280, child: pesquisa),
              const SizedBox(width: Tokens.e8),
              Expanded(child: filtros),
            ]),
    );
  }

  Widget _listas() => ListenableBuilder(
        listenable: widget.biblioteca,
        builder: (context, _) {
          final todas = widget.biblioteca.listas;
          if (todas.isEmpty) return _vazio(context);
          final vis = _visiveis();
          final tv = ecraTv(context);
          // só os primeiros entram em cascata (entradaEmCascata ignora índices > 30)
          Widget cartao(int i, {bool emGrelha = true}) => entradaEmCascata(i, CartaoLista(
                lista: vis[i],
                agora: _agora(),
                resumo: _resumos[vis[i].id],
                emGrelha: emGrelha,
                // com o destaque o foco começa nele
                autofocus: i == 0 && widget.biblioteca.ultimoVisto == null,
                aoAbrir: () => _abrir(vis[i]),
                focusNode: _focoCartao(vis[i].id),
                aoMenu: () => _menu(vis[i]),
              ));
          final aPesquisarCanais = _q.trim().length >= 2;
          return CustomScrollView(controller: _scroll, slivers: [
            if (widget.rotina case final r?) SliverSemSalto(child: PastilhaRotina(r)),
            SliverToBoxAdapter(child: _destaque()),
            SliverToBoxAdapter(child: _filaFavoritos(tv)),
            if (widget.rotina case final r?)
              SliverSemSalto(child: FilaAcabadas(rotina: r, titulo: (s) => _titulo(s, tv), aoAbrir: _abrir)),
            if (widget.filaJogos != null) SliverToBoxAdapter(child: widget.filaJogos!),
            SliverToBoxAdapter(child: _tituloListas(todas.length, tv)),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: margemFila(context)),
                // o foco, ao entrar, vai para a primeira lista
                child: ForaDaEntrada(child: _pesquisaEFiltros()),
              ),
            ),
            if (vis.isEmpty) ...[
              // com canais encontrados (ou a caminho), a falta de listas não é a notícia
              if (_achados.isEmpty && !_aProcurar)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(Tokens.e32),
                    child: Center(
                        child: Text(
                            aPesquisarCanais
                                ? tr('Nada com «{0}» nas listas nem nos canais.', [_q.trim()])
                                : tr('Nenhuma lista com este filtro.'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Tokens.texto2))),
                  ),
                )
            ] else
              SliverPadding(
                // margem para o cartão focado crescer (1.04) e brilhar sem ser cortado; no telemóvel
                // (toque, sem foco a crescer) alinhada com a pesquisa
                padding: ecraTelemovel(context)
                    ? const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e12, Tokens.e16, Tokens.e24)
                    : const EdgeInsets.fromLTRB(Tokens.e24, Tokens.e16, Tokens.e24, Tokens.e24),
                // no telemóvel, um cartão por linha (com o nome inteiro), cada um com a altura do
                // que mostra; na grelha, todos com a mesma altura (que cresce com a letra)
                sliver: MediaQuery.sizeOf(context).width < 600
                    ? SliverList.separated(
                        itemCount: vis.length,
                        separatorBuilder: (_, _) => const SizedBox(height: Tokens.e12),
                        itemBuilder: (_, i) => cartao(i, emGrelha: false),
                      )
                    : SliverGrid(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: tv ? 340 : 320,
                          mainAxisExtent: CartaoLista.altura(tv, fatorTexto(context)),
                          crossAxisSpacing: Tokens.e12,
                          mainAxisSpacing: Tokens.e12,
                        ),
                        delegate: SliverChildBuilderDelegate(childCount: vis.length, (_, i) => cartao(i)),
                      ),
              ),
            // na primeira vez; nunca a meio de uma pesquisa
            if (_q.isEmpty)
              SliverToBoxAdapter(
                child: DicaEcra(
                  Dica.verTv,
                  margem: EdgeInsets.fromLTRB(ecraTelemovel(context) ? Tokens.e16 : Tokens.e24, 0,
                      ecraTelemovel(context) ? Tokens.e16 : Tokens.e24, Tokens.e24),
                  titulo: switch (ModoUso.de(context)) {
                    ModoUso.toque => tr('Mantém o dedo na lista'),
                    ModoUso.teclado => tr('Botão direito na lista'),
                    ModoUso.comando => tr('OK mantido na lista'),
                  },
                  texto: tr('para a editar, pôr nos favoritos ou remover.'),
                ),
              ),
            if (aPesquisarCanais && (_achados.isNotEmpty || _aProcurar)) ..._canaisEncontrados(tv),
            SliverToBoxAdapter(child: SizedBox(height: margemFundo(context))),
          ]);
        },
      );

  /// «Canais · N»: os da pesquisa, em todas as listas (primeiro nas que funcionam). OK abre o player.
  List<Widget> _canaisEncontrados(bool tv) {
    // uma lista removida entretanto leva os canais dela
    final achados = [for (final c in _achados) if (widget.biblioteca.porId(c.lista.id) != null) c];
    final telemovel = ecraTelemovel(context);
    final margem = telemovel ? Tokens.e16 : Tokens.e24;
    return [
      SliverToBoxAdapter(
        child: Row(children: [
          Flexible(child: _titulo(achados.isEmpty ? tr('Canais') : tr('Canais · {0}', [achados.length]), tv)),
          if (_aProcurar)
            const Padding(
              padding: EdgeInsets.only(top: Tokens.e8),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ]),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(margem, Tokens.e4, margem, Tokens.e24),
        sliver: SliverGrid(
          key: const Key('canais-encontrados'),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: telemovel ? 600 : 360,
            mainAxisExtent: (tv ? 76 : 66) * fatorTexto(context),
            crossAxisSpacing: Tokens.e12,
            mainAxisSpacing: Tokens.e8,
          ),
          delegate: SliverChildBuilderDelegate(childCount: achados.length, (_, i) {
            final c = achados[i];
            return letraPresa(CartaoModerno(
              key: ValueKey('achado-${c.lista.id}-${c.id}'),
              onTap: () => unawaited(_verCanal(c.lista, c.id)),
              padding: const EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: Tokens.e8),
              child: Row(children: [
                Icon(Icons.live_tv_rounded, size: tv ? 24 : 20, color: estadoDe(c.lista).cor),
                const SizedBox(width: Tokens.e12),
                Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: tv ? 16 : 14.5, fontWeight: FontWeight.w600)),
                        Text('${c.lista.nomeVisto} · ${estadoDe(c.lista).rotulo}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Tokens.texto2, fontSize: tv ? 13.5 : 12.5)),
                      ]),
                ),
              ]),
            ));
          }),
        ),
      ),
    ];
  }

  Widget _passo(int n, String titulo, String texto, bool tv) {
    final numero = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Tokens.gradienteAcento),
      child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
    );
    final textos = [
      Text(titulo, style: TextStyle(fontSize: tv ? 19 : 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: Tokens.e4),
      Text(texto, style: TextStyle(color: Tokens.texto2, fontSize: tv ? 15 : 13.5)),
    ];
    // no telemóvel, uma linha por passo (a largura toda), para o botão caber no ecrã
    final telemovel = ecraTelemovel(context);
    return Container(
        width: telemovel ? double.infinity : (tv ? 250 : 220),
        padding: const EdgeInsets.all(Tokens.e16),
        decoration: BoxDecoration(
          color: Tokens.superficie2,
          borderRadius: BorderRadius.circular(Tokens.raioCartao),
          border: Border.all(color: Tokens.bordaVidro),
        ),
        child: telemovel
            ? Row(children: [
                numero,
                const SizedBox(width: Tokens.e16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: textos)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [numero, const SizedBox(height: Tokens.e12), ...textos]),
      );
  }

  /// A primeira vez (sem listas): para onde ir e o que acontece lá.
  Widget _vazio(BuildContext context) {
    final tv = ecraTv(context);
    final passos = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Tokens.e24) + EdgeInsets.only(bottom: margemFundo(context)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: entradaEmCascata(0, Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('Ainda não há listas para ver'),
                textAlign: TextAlign.center, style: TextStyle(fontFamily: Tokens.letraTitulos, fontSize: 26, fontWeight: FontWeight.w600)),
            const SizedBox(height: Tokens.e8),
            Text(
                tr('No Gestor, «Atualizar tudo» procura listas, vê quais funcionam e põe-nas aqui.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Tokens.texto2)),
            const SizedBox(height: Tokens.e24),
            Wrap(spacing: Tokens.e16, runSpacing: Tokens.e16, alignment: WrapAlignment.center, children: [
              _passo(1, tr('Escolhe onde procurar'), tr('Sites, canais de Telegram ou as listas que já tens'), tv),
              _passo(2, tr('Atualizar tudo'), tr('Cada lista é testada com canais a sério'), tv),
              _passo(3, tr('Ver TV'), tr('As que funcionam aparecem aqui'), tv),
            ]),
            // dentro da casca: muda para o Gestor e o foco vai para "Adicionar listas". A cópia de
            // segurança não se importa a partir daqui (é nas Definições): não há segundo botão.
            if (context.getInheritedWidgetOfExactType<SeccaoAtual>() != null) ...[
              const SizedBox(height: Tokens.e24),
              Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                if (widget.aoComecar case final f?) ...[
                  FilledButton.icon(
                      autofocus: true,
                      onPressed: () => f(context),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(tr('Começar'))),
                  OutlinedButton(
                      onPressed: () => TelaPrincipal.irPara(context, Seccao.gestor),
                      child: Text(tr('Ir para o Gestor'))),
                ] else
                  FilledButton.icon(
                    autofocus: true,
                    onPressed: () => TelaPrincipal.irPara(context, Seccao.gestor),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(tr('Ir para o Gestor')),
                  ),
              ]),
            ],
          ])),
        ),
      ),
    );
    final r = widget.rotina;
    return r == null ? passos : Column(children: [PastilhaRotina(r), Expanded(child: passos)]);
  }

  // sem barra própria: a marca e as secções estão na casca
  @override
  Widget build(BuildContext context) => Atalhos(
        teclas: {
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): _irAPesquisa,
          const SingleActivator(LogicalKeyboardKey.f2): () => _comAFocada((l) => unawaited(_editar(l))),
          const SingleActivator(LogicalKeyboardKey.delete): () => _comAFocada((l) => unawaited(_eliminar(l))),
        },
        child: Scaffold(
          body: Column(children: [
            Expanded(child: _listas()),
            const BarraTeclas([('OK', 'abrir'), ('OK mantido', 'opções da lista'), ('←', 'menu')], computador: [
              ('Enter', 'abrir'),
              ('Botão direito', 'opções da lista'),
              ('Ctrl+F', 'pesquisar'),
              ('F2', 'editar'),
              ('Del', 'remover'),
            ]),
          ]),
        ),
      );
}
