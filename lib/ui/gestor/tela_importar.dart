import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../importar/importar.dart';
import '../../importar/site.dart';
import '../../importar/posts_por_data.dart';
import '../../importar/telegram.dart';
import '../../modelo/conta.dart';
import '../../modelo/origem.dart';
import '../../rede/http.dart';
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../adicionar.dart';
import '../campo_tv.dart';
import '../conteudo/opcoes_conteudo.dart' show OkMantido;
import '../design/design.dart';
import '../design/mensagens.dart';
import '../navegacao_blocos.dart';
import '../realce_foco.dart';
import '../verificar/dialogos_gestor.dart';
import '../escolher_ficheiros.dart';
import 'calendario_intervalo.dart';
import 'indicador_atividade.dart';
import '../../idioma/idioma.dart';
import '../poupanca_dados.dart';
import '../../edicao.dart';

/// As origens de onde se importa.
enum OrigemImportacao { ficheiros, adicionar, site, telegram, doPlayer }

/// Uma pesquisa/importação que falhou: a mensagem é a que se mostra (sem "Exception:").
class _Falha implements Exception {
  const _Falha(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// As importações do Gestor: cada uma corre numa [Tarefa] e este registo guarda o [ResumoImportacao]
/// de cada uma e qual foi a última a arrancar (a que o painel "Resultado" mostra). Pertence ao
/// Gestor, não ao ecrã: sair e voltar a meio de uma pesquisa não perde nada.
class RegistoImportacoes extends ChangeNotifier {
  Tarefa? _ultima;
  final _frutos = <String, List<ResumoImportacao>>{};

  /// A importação mais recente (a decorrer ou acabada); null se ainda não houve nenhuma.
  Tarefa? get ultima => _ultima;

  /// O resumo de uma importação acabada (null enquanto decorre, ou se falhou).
  ResumoImportacao? resumoDe(Tarefa t) => (_frutos[t.id] ?? const []).firstOrNull;

  /// Arranca já a importação (devolve a tarefa sem esperar).
  Tarefa iniciar(ServicoTarefas tarefas, String titulo, Future<ResumoImportacao> Function(Progresso p) trabalho) {
    final fruto = <ResumoImportacao>[];
    final t = tarefas.iniciar(titulo, (p) async {
      final r = await trabalho(p);
      fruto.add(r);
      return r.texto;
    });
    _frutos[t.id] = fruto;
    _ultima = t;
    notifyListeners();
    return t;
  }
}

/// O sub-ecrã de importar (passo 1): quatro origens (Ficheiros · Adicionar lista · Listas do stbstalker ·
/// De Ver TV), o painel da origem escolhida e o painel "Resultado" da última importação, com
/// "Verificar as n novas". Cada importação é uma tarefa em segundo plano: o botão fica logo livre
/// (carregar outra vez inicia outra) e o ecrã só observa.
class TelaImportar extends StatefulWidget {
  const TelaImportar({
    super.key,
    required this.biblioteca,
    required this.area,
    required this.servico,
    required this.tarefas,
    required this.registo,
    required this.baseStb,
    required this.baseTelegram,
    required this.focoOrigens,
  });

  final Biblioteca biblioteca;
  final AreaGestor area;
  final ServicoVerificacao servico;
  final ServicoTarefas tarefas;
  final RegistoImportacoes registo;
  final String baseStb;
  final String baseTelegram;

  /// O foco da primeira origem (recebe o foco ao abrir o ecrã).
  final FocusNode focoOrigens;

  @override
  State<TelaImportar> createState() => _TelaImportarState();
}

class _TelaImportarState extends State<TelaImportar> {
  OrigemImportacao _origem = OrigemImportacao.ficheiros;
  late DateTime _inicio = _hoje(), _fim = _hoje();
  final _texto = TextEditingController();

  /// "Adicionar lista": o tipo escolhido e os campos (o MAC começa com o prefixo habitual).
  FormaLista _forma = FormaLista.portalMac;
  static const _prefixoMac = '00:1A:79:';
  final _endereco = TextEditingController();
  final _mac = TextEditingController(text: _prefixoMac);
  final _utilizador = TextEditingController();
  final _password = TextEditingController();
  final _focosFormas = [for (final f in FormaLista.values) FocusNode(debugLabel: 'Tipo ${f.nome}')];

  /// O campo para juntar um canal do Telegram à lista dos canais guardados.
  final _canalTg = TextEditingController();

  /// «Listas de um site»: o campo para juntar um site aos guardados.
  final _site = TextEditingController();

  /// O site escolhido ([_todosFavoritosSite] = todos os favoritos; null = o primeiro).
  String? _escolhaSite;
  static const _todosFavoritosSite = '\u2605';

  /// O canal do Telegram escolhido ([_todosFavoritosTg] = todos os favoritos; null = o primeiro).
  String? _escolhaTg;
  static const _todosFavoritosTg = '\u2605';

  Preferencias get _prefs => Preferencias.atual;

  /// Os canais guardados: os favoritos primeiro, depois os outros (pela ordem em que se juntaram).
  List<String> get _canaisTg {
    final fav = _prefs.favoritosTelegram;
    final todos = _prefs.canaisTelegram;
    return [for (final c in todos) if (fav.contains(c)) c, for (final c in todos) if (!fav.contains(c)) c];
  }

  List<String> get _favoritosTg => [for (final c in _prefs.canaisTelegram) if (_prefs.favoritosTelegram.contains(c)) c];

  /// Os sites guardados: os favoritos primeiro, depois os outros (pela ordem em que se juntaram).
  List<String> get _sitesGuardados {
    final fav = _prefs.favoritosSites;
    final todos = _prefs.sitesListas;
    return [for (final s in todos) if (fav.contains(s)) s, for (final s in todos) if (!fav.contains(s)) s];
  }

  List<String> get _favoritosSite => [for (final s in _prefs.sitesListas) if (_prefs.favoritosSites.contains(s)) s];

  /// O site escolhido que vale agora (o guardado pode ter saído da lista).
  String? get _escolhaValidaSite {
    final e = _escolhaSite;
    if (e == _todosFavoritosSite && _favoritosSite.length > 1) return e;
    final sites = _sitesGuardados;
    if (e != null && sites.contains(e)) return e;
    return sites.firstOrNull;
  }

  /// A escolha que vale agora (a guardada pode ter saído da lista).
  String? get _escolhaValidaTg {
    final e = _escolhaTg;
    if (e == _todosFavoritosTg && _favoritosTg.isNotEmpty) return e;
    final canais = _canaisTg;
    if (e != null && canais.contains(e)) return e;
    return canais.firstOrNull;
  }

  final _focoNovas = FocusNode(debugLabel: 'Verificar as novas');

  /// Os blocos para CIMA/BAIXO: origens, painel da origem, resultado e "Limpar o Gestor".
  final _blocos = [
    for (final b in ['Origens', 'Painel', 'Resultado', 'Limpar'])
      FocusNode(debugLabel: 'Bloco $b', canRequestFocus: false, skipTraversal: true),
  ];

  Biblioteca get _b => widget.biblioteca;
  AreaGestor get _g => widget.area;

  @override
  void initState() {
    super.initState();
    _focoNovas.addListener(_novasSemFoco);
    // o tipo com o foco fica escolhido: os campos dele aparecem logo (sem ter de carregar em OK)
    for (final (i, f) in _focosFormas.indexed) {
      f.addListener(() {
        final forma = FormaLista.values[i];
        if (mounted && f.hasPrimaryFocus && _forma != forma) setState(() => _forma = forma);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_texto, _endereco, _mac, _utilizador, _password, _canalTg, _site]) {
      c.dispose();
    }
    for (final f in _focosFormas) {
      f.dispose();
    }
    _focoNovas.dispose();
    for (final b in _blocos) {
      b.dispose();
    }
    super.dispose();
  }

  static DateTime _hoje() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static String _dd(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _n(int n, String um, String varios) => '$n ${tr(n == 1 ? um : varios)}';

  void _aviso(String t) {
    if (mounted) mostrarMensagem(context, t);
  }

  // ---------------------------------------------------------------- importar

  Future<void> _escolherFicheiros() async {
    final List<PlatformFile> ficheiros;
    try {
      ficheiros = await escolherFicheiros(tr('Escolher listas'));
    } on SemEscolhaDeFicheiros {
      return _aviso(tr('Este aparelho não tem uma app para escolher ficheiros. Em «Adicionar lista» podes escrever ou colar as listas.'));
    } catch (e) {
      return _aviso(tr('Não foi possível abrir os ficheiros: {0}', [descreverErro(e)]));
    }
    if (ficheiros.isEmpty) return;
    widget.registo.iniciar(
        widget.tarefas, tr('Importar ficheiros'), (p) => importarEscolhidos(_g, ficheiros, p: p));
  }

  /// "Juntar ao Gestor" do "Adicionar lista": a lista dos campos (ou as coladas, em "Várias").
  void _juntar() {
    if (_forma == FormaLista.varias) {
      final texto = _texto.text;
      if (texto.trim().isEmpty) return _aviso(tr('Cole primeiro as listas, uma por linha.'));
      widget.registo.iniciar(widget.tarefas, tr('Importar texto colado'), (p) => importarTexto(_g, texto));
      _texto.clear();
      return;
    }
    final r = contaManual(_forma,
        endereco: _endereco.text, mac: _mac.text, utilizador: _utilizador.text, password: _password.text);
    if (r.erro != null) return _aviso(r.erro!);
    final c = r.conta!;
    widget.registo.iniciar(widget.tarefas, tr('Adicionar lista · {0}', [c.nome]), (p) => importarConta(_g, c));
    _endereco.clear();
    _mac.text = _prefixoMac;
    _utilizador.clear();
    _password.clear();
  }

  void _procurarStb() {
    // com um site escrito no campo (e ainda não junto), junta-se e procura-se nele
    if (_site.text.trim().isNotEmpty && _juntarSite() == null) return;
    final escolha = _escolhaValidaSite;
    if (escolha == null) return _aviso(tr('Junte um site primeiro.'));
    if (escolha == _todosFavoritosSite) return _procurarVariosSites(_favoritosSite);
    final site = escolha;
    // o stbstalker tem um leitor próprio (os posts com a data no endereço)
    if (edicaoPartilha || !_eStb(site)) return _procurarSite(site);
    // as datas podem mudar durante a pesquisa: o resumo fala das que foram pesquisadas
    final inicio = _inicio, fim = _fim, base = widget.baseStb;
    final periodo = inicio == fim ? _dd(inicio) : '${_dd(inicio)} a ${_dd(fim)}';
    widget.registo.iniciar(widget.tarefas, '${tr(tituloTarefaStb)} · $periodo', (p) async {
      p(null, tr('a procurar os posts'));
      final parada = _Falha(tr('Pesquisa parada. Nenhuma lista foi junta ao Gestor.'));
      final ResultadoStb r;
      try {
        r = await importarEntre(inicio, fim,
            base: base,
            aoProgresso: (lidos, posts, linhas) => p(lidos / posts, tr('{0} encontradas', [linhas])),
            cancelado: () => p.cancelado);
      } on Cancelado {
        throw parada;
      } catch (e) {
        if (p.cancelado) throw parada;
        throw _Falha(tr('Não foi possível pesquisar: {0}', [descreverErro(e)]));
      }
      // o "Parar" pode chegar com o último post: nada entra no Gestor depois dele
      if (p.cancelado) throw parada;
      if (r.erro != null) return ResumoImportacao(erros: [r.erro!]);
      final origem = Origem.doSite(site);
      final contas = [
        for (final l in r.linhas)
          if (contaDeLinha(l) case final c?) Importada(c, null, origem),
      ];
      return juntarAoGestor(_g, () => _g.adicionar(contas), encontradas: contas.length);
    });
  }

  /// O stbstalker tem um leitor próprio; a edição de partilha não o tem (lê-o como outro site qualquer).
  bool _eStb(String site) => !edicaoPartilha && Uri.parse(site).host.toLowerCase() == Uri.parse(stbBase).host;

  /// Lê um site (o stbstalker pelo leitor dele) e devolve as listas e o erro (nenhum post…).
  Future<(List<Conta>, String?)> _lerSite(String site, DateTime inicio, DateTime fim, bool Function() cancelado) async {
    if (!edicaoPartilha && _eStb(site)) {
      final r = await importarEntre(inicio, fim, base: widget.baseStb, cancelado: cancelado);
      return ([for (final l in r.linhas) ?contaDeLinha(l)], r.erro);
    }
    final r = await importarSite(site, inicio, fim, cancelado: cancelado);
    return (r.contas, r.erro);
  }

  /// «Todos os favoritos» (sites): um de cada vez, sem duplicar; um que falha não pára os outros.
  void _procurarVariosSites(List<String> sites) {
    final inicio = _inicio, fim = _fim;
    final periodo = inicio == fim ? _dd(inicio) : '${_dd(inicio)} a ${_dd(fim)}';
    final titulo = '${tr('Listas de um site')} · ${tr('{0} sites favoritos', [sites.length])} · $periodo';
    widget.registo.iniciar(widget.tarefas, titulo, (p) async {
      final parada = _Falha(tr('Pesquisa parada. Nenhuma lista foi junta ao Gestor.'));
      final contas = <Importada>[];
      final vistos = <String>{};
      final erros = <String>[];
      for (final (i, site) in sites.indexed) {
        if (p.cancelado) throw parada;
        final host = Uri.parse(site).host;
        p(i / sites.length, tr('{0} ({1} de {2}) · {3} encontradas', [host, i + 1, sites.length, contas.length]));
        try {
          final (lidas, erro) = await _lerSite(site, inicio, fim, () => p.cancelado);
          if (erro != null && lidas.isEmpty) {
            erros.add('$host: $erro');
            continue;
          }
          final origem = Origem.doSite(site);
          for (final c in lidas) {
            if (vistos.add(chave(c))) contas.add(Importada(c, null, origem));
          }
        } on Cancelado {
          throw parada;
        } catch (e) {
          if (p.cancelado) throw parada;
          erros.add('$host: ${tr('Não foi possível ler o site: {0}', [descreverErro(e)])}');
        }
      }
      if (p.cancelado) throw parada;
      if (contas.isEmpty) return ResumoImportacao(erros: erros);
      return juntarAoGestor(_g, () => _g.adicionar(contas), encontradas: contas.length, erros: erros);
    });
  }

  /// Junta o site escrito no campo aos guardados (e escolhe-o). Devolve-o (null = inválido).
  String? _juntarSite() {
    final site = siteDeTexto(_site.text);
    if (site == null) {
      _aviso(tr('Escreva o endereço do site (por exemplo https://blog.exemplo.pt).'));
      return null;
    }
    if (!_prefs.sitesListas.contains(site)) {
      _prefs.juntarSiteListas(site);
      _gravarPrefs();
    }
    _site.clear();
    setState(() => _escolhaSite = site);
    return site;
  }

  void _alternarFavoritoSite(String site) {
    _prefs.alternarFavoritoSite(site);
    _gravarPrefs();
    setState(() {});
  }

  void _removerSite(String site) {
    final eraFavorito = _prefs.favoritosSites.contains(site);
    _prefs.removerSiteListas(site);
    _gravarPrefs();
    setState(() {});
    mostrarMensagem(context, tr('{0} saiu dos sites', [nomeDoSite(site)]), acao: tr('Desfazer'), aoAcao: () {
      if (!mounted) return;
      _prefs.juntarSiteListas(site);
      if (eraFavorito && !_prefs.favoritosSites.contains(site)) _prefs.alternarFavoritoSite(site);
      _gravarPrefs();
      setState(() {});
    });
  }

  /// Editar o endereço de um site guardado (fica no mesmo lugar, e favorito se era).
  Future<void> _editarSite(String site) async {
    final novo = await showDialog<String>(
        context: context, builder: (_) => EditarSite(site: site, guardados: _prefs.sitesListas));
    if (novo == null || !mounted) return;
    if (_prefs.editarSiteListas(site, novo)) {
      _gravarPrefs();
      setState(() {
        if (_escolhaSite == site) _escolhaSite = novo;
      });
    }
  }

  /// OK mantido (ou toque longo) num site: favorito, editar ou remover.
  Future<void> _menuSite(String site) async {
    final fav = _prefs.favoritosSites.contains(site);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(nomeDoSite(site)),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'favorito'),
            child: Row(children: [
              Icon(fav ? Icons.star_outline_rounded : Icons.star_rounded, color: Tokens.aviso),
              const SizedBox(width: Tokens.e12),
              Text(fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos')),
            ]),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'editar'),
            child: Row(children: [
              const Icon(Icons.edit_outlined),
              const SizedBox(width: Tokens.e12),
              Text(tr('Editar o endereço')),
            ]),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'remover'),
            child: Row(children: [
              const Icon(Icons.delete_outline_rounded, color: Tokens.mau),
              const SizedBox(width: Tokens.e12),
              Text(tr('Remover o site')),
            ]),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (r) {
      case 'favorito':
        _alternarFavoritoSite(site);
      case 'editar':
        await _editarSite(site);
      case 'remover':
        _removerSite(site);
    }
  }

  void _gravarPrefs() => unawaited(_prefs.guardar().catchError((Object e) {
        if (mounted) _aviso(tr('Não foi possível guardar ({0}).', [descreverErro(e)]));
      }));

  /// Junta o canal escrito no campo aos canais guardados (e escolhe-o). Devolve-o (null = inválido).
  String? _juntarCanalTg() {
    final canal = canalDeTexto(_canalTg.text);
    if (canal == null) {
      _aviso(tr('Escreva o nome do canal (por exemplo @nome_do_canal).'));
      return null;
    }
    final existente = _prefs.canaisTelegram.where((c) => c.toLowerCase() == canal.toLowerCase()).firstOrNull;
    if (existente == null) {
      _prefs.juntarCanalTelegram(canal);
      _gravarPrefs();
    }
    _canalTg.clear();
    setState(() => _escolhaTg = existente ?? canal);
    return existente ?? canal;
  }

  void _alternarFavoritoTg(String canal) {
    _prefs.alternarFavoritoTelegram(canal);
    _gravarPrefs();
    setState(() {});
  }

  void _removerCanalTg(String canal) {
    final eraFavorito = _prefs.favoritosTelegram.contains(canal);
    _prefs.removerCanalTelegram(canal);
    _gravarPrefs();
    setState(() {});
    mostrarMensagem(context, tr('@{0} saiu dos canais', [canal]), acao: tr('Desfazer'), aoAcao: () {
      if (!mounted) return;
      _prefs.juntarCanalTelegram(canal);
      if (eraFavorito && !_prefs.favoritosTelegram.contains(canal)) _prefs.alternarFavoritoTelegram(canal);
      _gravarPrefs();
      setState(() {});
    });
  }

  /// OK mantido (ou toque longo) num canal: favorito ou remover.
  Future<void> _menuCanalTg(String canal) async {
    final fav = _prefs.favoritosTelegram.contains(canal);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('@$canal'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'favorito'),
            child: Row(children: [
              Icon(fav ? Icons.star_outline_rounded : Icons.star_rounded, color: Tokens.aviso),
              const SizedBox(width: Tokens.e12),
              Text(fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos')),
            ]),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'remover'),
            child: Row(children: [
              const Icon(Icons.delete_outline_rounded, color: Tokens.mau),
              const SizedBox(width: Tokens.e12),
              Text(tr('Remover o canal')),
            ]),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (r == 'favorito') _alternarFavoritoTg(canal);
    if (r == 'remover') _removerCanalTg(canal);
  }

  /// Um site que não é o stbstalker: Blogger ou WordPress entre as datas, ou só a página.
  void _procurarSite(String site) {
    final inicio = _inicio, fim = _fim;
    final periodo = inicio == fim ? _dd(inicio) : '${_dd(inicio)} a ${_dd(fim)}';
    final host = Uri.parse(site).host;
    widget.registo.iniciar(widget.tarefas, '${tr('Pesquisa em {0}', [host])} · $periodo', (p) async {
      p(null, tr('a ler o site'));
      final parada = _Falha(tr('Pesquisa parada. Nenhuma lista foi junta ao Gestor.'));
      final ResultadoSite r;
      try {
        r = await importarSite(site, inicio, fim,
            aoProgresso: (lidas, encontradas) => p(null, tr('{0} encontradas', [encontradas])),
            cancelado: () => p.cancelado);
      } on Cancelado {
        throw parada;
      } catch (e) {
        if (p.cancelado) throw parada;
        throw _Falha(tr('Não foi possível ler o site: {0}', [descreverErro(e)]));
      }
      if (p.cancelado) throw parada;
      if (r.erro != null) return ResumoImportacao(erros: [r.erro!]);
      final origem = Origem.doSite(site);
      final contas = [for (final c in r.contas) Importada(c, null, origem)];
      return juntarAoGestor(_g, () => _g.adicionar(contas), encontradas: contas.length);
    });
  }

  void _procurarTelegram() {
    // com um canal escrito no campo (e ainda não junto), junta-se e procura-se nele
    if (_canalTg.text.trim().isNotEmpty && _juntarCanalTg() == null) return;
    final escolha = _escolhaValidaTg;
    if (escolha == null) return _aviso(tr('Junte um canal do Telegram primeiro.'));
    final canais = escolha == _todosFavoritosTg ? _favoritosTg : [escolha];
    final inicio = _inicio, fim = _fim, base = widget.baseTelegram;
    final periodo = inicio == fim ? _dd(inicio) : '${_dd(inicio)} a ${_dd(fim)}';
    if (canais.length > 1) return _procurarVariosTelegram(canais, inicio, fim, base, periodo);
    final canal = canais.single;
    widget.registo.iniciar(widget.tarefas, '${tr(tituloTarefaTelegram)} · @$canal · $periodo', (p) async {
      p(null, tr('a procurar as mensagens'));
      final parada = _Falha(tr('Pesquisa parada. Nenhuma lista foi junta ao Gestor.'));
      final ResultadoTelegram r;
      try {
        r = await importarTelegram(canal, inicio, fim,
            base: base,
            aoProgresso: (lidas, encontradas) => p(null, tr('{0} encontradas', [encontradas])),
            cancelado: () => p.cancelado);
      } on Cancelado {
        throw parada;
      } catch (e) {
        if (p.cancelado) throw parada;
        throw _Falha(tr('Não foi possível pesquisar: {0}', [descreverErro(e)]));
      }
      if (p.cancelado) throw parada;
      if (r.erro != null) return ResumoImportacao(erros: [r.erro!]);
      final origem = Origem.doTelegram(canal);
      final contas = [for (final c in r.contas) Importada(c, null, origem)];
      return juntarAoGestor(_g, () => _g.adicionar(contas), encontradas: contas.length);
    });
  }

  /// «Todos os favoritos»: um canal de cada vez, sem duplicar; um canal que falha não pára os outros.
  void _procurarVariosTelegram(List<String> canais, DateTime inicio, DateTime fim, String base, String periodo) {
    final titulo = '${tr(tituloTarefaTelegram)} · ${tr('{0} canais favoritos', [canais.length])} · $periodo';
    widget.registo.iniciar(widget.tarefas, titulo, (p) async {
      final parada = _Falha(tr('Pesquisa parada. Nenhuma lista foi junta ao Gestor.'));
      final contas = <Importada>[];
      final vistos = <String>{};
      final erros = <String>[];
      for (final (i, canal) in canais.indexed) {
        if (p.cancelado) throw parada;
        p(null, tr('@{0} ({1} de {2}) · {3} encontradas', [canal, i + 1, canais.length, contas.length]));
        try {
          final r = await importarTelegram(canal, inicio, fim, base: base, cancelado: () => p.cancelado);
          if (r.erro != null) {
            erros.add('@$canal: ${r.erro}');
            continue;
          }
          final origem = Origem.doTelegram(canal);
          for (final c in r.contas) {
            if (vistos.add(chave(c))) contas.add(Importada(c, null, origem));
          }
        } on Cancelado {
          throw parada;
        } catch (e) {
          if (p.cancelado) throw parada;
          erros.add('@$canal: ${tr('Não foi possível pesquisar: {0}', [descreverErro(e)])}');
        }
      }
      if (contas.isEmpty) return ResumoImportacao(erros: erros);
      return juntarAoGestor(_g, () => _g.adicionar(contas), encontradas: contas.length, erros: erros);
    });
  }

  void _importarDoPlayer() {
    final n = _b.listas.length;
    if (n == 0) return _aviso(tr('Ainda não há listas em Ver TV.'));
    widget.registo.iniciar(widget.tarefas, tr('Importar de Ver TV'), (p) async {
      p(null, _n(n, 'lista', 'listas'));
      return juntarAoGestor(_g, () => _g.importarDoPlayer(_b), encontradas: n);
    });
  }

  /// As novas da importação [t] que ainda estão no Gestor e não foram verificadas desde então.
  List<Lista> _porVerificar(ResumoImportacao r, Tarefa t) => [
        for (final id in r.idsNovas)
          if (_g.porId(id) case final l? when !(l.ultima?.data.isAfter(t.inicio) ?? false)) l,
      ];

  /// O botão "Verificar as n novas" tinha o foco e saiu (já estão todas verificadas): o foco
  /// passa às origens (senão perdia-se).
  void _novasSemFoco() {
    if (_focoNovas.hasFocus || _focoNovas.context != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final atual = FocusManager.instance.primaryFocus;
      if (mounted && (atual == null || atual is FocusScopeNode)) widget.focoOrigens.requestFocus();
    });
  }

  /// "Verificar as n novas": só as novas desta importação entram na fila (as que já lá estão ou
  /// que entretanto saíram do Gestor ficam de fora).
  Future<void> _verificarNovas(List<Lista> novas) async {
    final listas = [for (final l in novas) if (!widget.servico.aVerificar(l.id)) l];
    if (listas.isEmpty) return _aviso(tr('As listas novas já estão na fila.'));
    if (!await PoupancaDados.atual.autorizar(context, AcaoDados.verificacao, quantas: listas.length) || !mounted) {
      return;
    }
    widget.servico.verificarVarias(listas);
    _aviso(listas.length == 1 ? tr('1 lista entrou na fila.') : tr('{0} listas entraram na fila.', [listas.length]));
  }

  Future<void> _limpar() async {
    final n = _g.listas.length;
    if (n == 0) return _aviso(tr('O Gestor já está vazio.'));
    final ok = await confirmar(context,
        icone: Icons.delete_sweep_outlined,
        titulo: tr('Limpar o Gestor?'),
        texto: tr('{0}. As listas de Ver TV não mudam.', [n == 1 ? tr('A lista do Gestor sai') : tr('As {0} listas do Gestor saem', [n])]),
        acao: tr('Limpar'));
    if (!ok) return;
    if (widget.servico.ocupado) widget.servico.parar();
    await _g.limpar();
  }

  /// O calendário no próprio ecrã (o seletor do sistema não deixava o OK do comando confirmar o dia).
  /// Ao voltar com um intervalo, guarda-o e inicia a pesquisa.
  Future<void> _escolherDatas() async {
    final r = await escolherIntervalo(context, inicio: _inicio, fim: _fim, hoje: _hoje());
    if (r == null || !mounted) return;
    setState(() {
      _inicio = r.start;
      _fim = r.end;
    });
    if (_origem == OrigemImportacao.telegram) {
      _procurarTelegram();
    } else {
      _procurarStb();
    }
  }

  // ---------------------------------------------------------------- construção

  Widget _bloco(int i, Widget filho, {bool vidro = true}) => Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e16),
        child: Focus(
          focusNode: _blocos[i],
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          child: vidro ? SuperficieVidro(padding: const EdgeInsets.all(Tokens.e16 + 4), child: filho) : filho,
        ),
      );

  /// Os cartões das origens: quatro numa linha (ou dois e dois num ecrã estreito); no telemóvel,
  /// uma por linha (ícone, título e descrição lado a lado: nada se parte a meio da palavra).
  Widget _origens() => LayoutBuilder(builder: (context, caixa) {
        final telemovel = ecraTelemovel(context);
        final nPlayer = _b.listas.length;
        final origens = <(OrigemImportacao, IconData, String, String)>[
          (OrigemImportacao.ficheiros, Icons.file_open_outlined, tr('Ficheiros'), tr('Accounts.json, .ini, .m3u, .txt')),
          (OrigemImportacao.adicionar, Icons.playlist_add_rounded, tr('Adicionar lista'), tr('Portal MAC, Xtream ou M3U')),
          (OrigemImportacao.site, Icons.public_rounded, tr('Listas de um site'),
              edicaoPartilha ? tr('Blogger, WordPress…') : tr('stbstalker, Blogger, WordPress…')),
          (OrigemImportacao.telegram, Icons.send_outlined, tr('Listas do Telegram'), tr('De um canal público')),
          (OrigemImportacao.doPlayer, Icons.download_for_offline_outlined, tr('De Ver TV'),
              switch (nPlayer) {
                0 => tr('Ainda não há listas em Ver TV'),
                1 => tr('A lista que já tens'),
                _ => tr('As {0} listas que já tens', [nPlayer]),
              }),
        ];
        // todas as origens numa só linha (assim, BAIXO de qualquer uma vai ao painel, não a outra
        // origem); num ecrã estreito (telemóvel) ficam uma por linha
        final colunas = telemovel ? 1 : origens.length;
        final cartoes = [
          for (final (i, (o, icone, titulo, sub)) in origens.indexed)
            _CartaoOrigem(
              focusNode: i == 0 ? widget.focoOrigens : null,
              icone: icone,
              titulo: titulo,
              subtitulo: sub,
              escolhida: _origem == o,
              aoEscolher: () => setState(() => _origem = o),
              deitado: telemovel,
            ),
        ];
        // linhas de cartões com a mesma altura (o comando trata-os como uma só linha)
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < cartoes.length; i += colunas) ...[
            if (i > 0) const SizedBox(height: Tokens.e8),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var j = i; j < i + colunas && j < cartoes.length; j++) ...[
                  if (j > i) const SizedBox(width: Tokens.e8),
                  Expanded(child: cartoes[j]),
                ],
              ]),
            ),
          ],
        ]);
      });

  static Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  static Widget _explicacao(String t) => Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e12),
        child: Text(t, style: const TextStyle(color: Tokens.texto2)),
      );

  /// O painel da origem escolhida.
  Widget _painel() {
    switch (_origem) {
      case OrigemImportacao.ficheiros:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo(tr('Ficheiros')),
          _explicacao(tr('Escolha um ou mais ficheiros: Accounts.json, .ini, .m3u ou .txt.')),
          FilledButton.icon(
            onPressed: _escolherFicheiros,
            icon: const Icon(Icons.file_open_outlined),
            label: Text(tr('Escolher ficheiros')),
          ),
        ]);
      case OrigemImportacao.adicionar:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _titulo(tr('Nova lista')),
          _explicacao(tr('Escolha o tipo de lista e preencha os dados.')),
          // os tipos: ESQUERDA/DIREITA passam de um ao outro pela ordem, mesmo partidos em duas linhas;
          // o que tem o foco fica escolhido
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, e) => _teclaFormas(e),
            child: Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
              for (final (i, f) in FormaLista.values.indexed)
                ChoiceChip(
                  focusNode: _focosFormas[i],
                  label: Text(f.nome),
                  selected: _forma == f,
                  onSelected: (_) => setState(() => _forma = f),
                ),
            ]),
          ),
          const SizedBox(height: Tokens.e16),
          ..._campos(),
          const SizedBox(height: Tokens.e12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _juntar,
              icon: const Icon(Icons.playlist_add_rounded),
              label: Text(tr('Juntar ao Gestor')),
            ),
          ),
        ]);
      case OrigemImportacao.site:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo(tr('Listas de um site')),
          _explicacao(edicaoPartilha
              ? tr('Junta as listas publicadas num site entre duas datas, sem duplicar. Nos blogs Blogger ou WordPress lêem-se os posts das datas; noutro site, ou no endereço de um post, lê-se só essa página.')
              : tr('Junta as listas publicadas num site entre duas datas, sem duplicar. No stbstalker e nos blogs Blogger ou WordPress lêem-se os posts das datas; noutro site, ou no endereço de um post, lê-se só essa página.')),
          ..._sitesGuardadosUi(),
          const SizedBox(height: Tokens.e8),
          Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, crossAxisAlignment: WrapCrossAlignment.end, children: [
            OutlinedButton.icon(
              onPressed: _escolherDatas,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(tr('Escolher datas · {0} – {1}', [dataCurta(_inicio), dataCurta(_fim)])),
            ),
            // fica sempre ligado: carregar durante uma pesquisa inicia outra tarefa
            FilledButton.icon(
              onPressed: _procurarStb,
              icon: const Icon(Icons.search),
              label: Text(tr('Procurar e juntar')),
            ),
          ]),
        ]);
      case OrigemImportacao.telegram:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo(tr('Listas do Telegram')),
          _explicacao(tr('Junta as listas de um canal público do Telegram, entre duas datas. '
              'Lê o texto das mensagens (Xtream, M3U e portal MAC); não lê ficheiros anexados.')),
          ..._canaisTelegram(),
          const SizedBox(height: Tokens.e8),
          Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, crossAxisAlignment: WrapCrossAlignment.end, children: [
            OutlinedButton.icon(
              onPressed: _escolherDatas,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(tr('Escolher datas · {0} – {1}', [dataCurta(_inicio), dataCurta(_fim)])),
            ),
            FilledButton.icon(
              onPressed: _procurarTelegram,
              icon: const Icon(Icons.search),
              label: Text(tr('Procurar e juntar')),
            ),
          ]),
        ]);
      case OrigemImportacao.doPlayer:
        final n = _b.listas.length;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo(tr('De Ver TV')),
          _explicacao(n == 0
              ? tr('Ainda não há listas em Ver TV.')
              : tr('Copia {0} de Ver TV para o Gestor, sem duplicar.', [n == 1 ? tr('a lista') : tr('as {0} listas', [n])])),
          FilledButton.icon(
            onPressed: _importarDoPlayer,
            icon: const Icon(Icons.download_for_offline_outlined),
            label: Text(tr('Importar de Ver TV')),
          ),
        ]);
    }
  }

  /// Os sites usados há pouco (tocar escolhe; o × tira-o da lista).
  /// Os sites guardados (favoritos primeiro), «Todos os favoritos» e o campo para juntar outro.
  /// OK escolhe o site; OK mantido (ou toque longo) abre o menu dele (favorito, editar, remover);
  /// a estrela, o lápis e o caixote respondem ao toque e ao rato.
  List<Widget> _sitesGuardadosUi() {
    final sites = _sitesGuardados;
    final favoritos = _favoritosSite;
    final escolha = _escolhaValidaSite;
    Widget linha(String? site) {
      final valor = site ?? _todosFavoritosSite;
      final escolhido = escolha == valor;
      final fav = site != null && favoritos.contains(site);
      void escolher() => setState(() => _escolhaSite = valor);
      final tile = RealceFoco(
        raio: Tokens.raioBotao,
        construir: (_, aoMudarFoco) => ListTile(
          key: Key('site-${site ?? '*'}'),
          onFocusChange: aoMudarFoco,
          dense: true,
          selected: escolhido,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.raioBotao)),
          leading: Icon(
              site == null
                  ? Icons.star_rounded
                  : escolhido
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
              color: site == null ? Tokens.aviso : null),
          title: Text(site == null ? tr('Todos os favoritos ({0})', [favoritos.length]) : nomeDoSite(site),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: site == null || raizDoSite(site)
              ? null
              : Text(site, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Tokens.texto2)),
          trailing: site == null
              ? null
              : ExcludeFocus(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      key: Key('favorito-site-$site'),
                      tooltip: fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'),
                      icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: fav ? Tokens.aviso : Tokens.texto2),
                      onPressed: () => _alternarFavoritoSite(site),
                    ),
                    IconButton(
                      key: Key('editar-site-$site'),
                      tooltip: tr('Editar o endereço'),
                      icon: const Icon(Icons.edit_outlined, color: Tokens.texto2),
                      onPressed: () => unawaited(_editarSite(site)),
                    ),
                    IconButton(
                      key: Key('remover-site-$site'),
                      tooltip: tr('Remover o site'),
                      icon: const Icon(Icons.delete_outline_rounded, color: Tokens.texto2),
                      onPressed: () => _removerSite(site),
                    ),
                  ]),
                ),
          onTap: escolher,
          onLongPress: site == null ? null : () => unawaited(_menuSite(site)),
        ),
      );
      return site == null ? tile : OkMantido(aoCarregar: escolher, aoManter: () => unawaited(_menuSite(site)), child: tile);
    }

    return [
      if (sites.isEmpty)
        _explicacao(tr('Ainda não há sites guardados: junte um em baixo.'))
      else ...[
        Text(tr('Os seus sites'), style: const TextStyle(color: Tokens.texto2, fontWeight: FontWeight.w600)),
        const SizedBox(height: Tokens.e4),
        if (favoritos.length > 1) linha(null),
        for (final s in sites) linha(s),
        const SizedBox(height: Tokens.e8),
      ],
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _campo(_site, tr('Juntar um site'), 'https://blog.exemplo.pt', aoConfirmar: _juntarSite)),
        const SizedBox(width: Tokens.e8),
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e8),
          child: OutlinedButton.icon(
            key: const Key('juntar-site'),
            onPressed: _juntarSite,
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Juntar')),
          ),
        ),
      ]),
    ];
  }

  /// Os canais do Telegram guardados (favoritos primeiro), «Todos os favoritos» e o campo para
  /// juntar outro. OK escolhe o canal; OK mantido (ou toque longo) abre o menu dele; a estrela e
  /// o caixote respondem ao toque e ao rato.
  List<Widget> _canaisTelegram() {
    final canais = _canaisTg;
    final favoritos = _favoritosTg;
    final escolha = _escolhaValidaTg;
    Widget linha(String? canal) {
      final valor = canal ?? _todosFavoritosTg;
      final escolhido = escolha == valor;
      final fav = canal != null && favoritos.contains(canal);
      void escolher() => setState(() => _escolhaTg = valor);
      final tile = RealceFoco(
        raio: Tokens.raioBotao,
        construir: (_, aoMudarFoco) => ListTile(
          key: Key('canal-tg-${canal ?? '*'}'),
          onFocusChange: aoMudarFoco,
          dense: true,
          selected: escolhido,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.raioBotao)),
          leading: Icon(
              canal == null
                  ? Icons.star_rounded
                  : escolhido
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
              color: canal == null ? Tokens.aviso : null),
          title: Text(canal == null ? tr('Todos os favoritos ({0})', [favoritos.length]) : '@$canal',
              maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: canal == null
              ? null
              : ExcludeFocus(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      key: Key('favorito-tg-$canal'),
                      tooltip: fav ? tr('Tirar dos favoritos') : tr('Pôr nos favoritos'),
                      icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: fav ? Tokens.aviso : Tokens.texto2),
                      onPressed: () => _alternarFavoritoTg(canal),
                    ),
                    IconButton(
                      key: Key('remover-tg-$canal'),
                      tooltip: tr('Remover o canal'),
                      icon: const Icon(Icons.delete_outline_rounded, color: Tokens.texto2),
                      onPressed: () => _removerCanalTg(canal),
                    ),
                  ]),
                ),
          onTap: escolher,
          onLongPress: canal == null ? null : () => _menuCanalTg(canal),
        ),
      );
      return canal == null ? tile : OkMantido(aoCarregar: escolher, aoManter: () => _menuCanalTg(canal), child: tile);
    }

    return [
      if (canais.isEmpty)
        _explicacao(tr('Ainda não há canais guardados: junte um em baixo.'))
      else ...[
        Text(tr('Os seus canais'), style: const TextStyle(color: Tokens.texto2, fontWeight: FontWeight.w600)),
        const SizedBox(height: Tokens.e4),
        if (favoritos.length > 1) linha(null),
        for (final c in canais) linha(c),
        const SizedBox(height: Tokens.e8),
      ],
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _campo(_canalTg, tr('Juntar um canal'), '@nome_do_canal', aoConfirmar: _juntarCanalTg)),
        const SizedBox(width: Tokens.e8),
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e8),
          child: OutlinedButton.icon(
            key: const Key('juntar-canal-tg'),
            onPressed: _juntarCanalTg,
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Juntar')),
          ),
        ),
      ]),
    ];
  }

  /// Um campo de uma linha com rótulo (o comando da TV só abre o teclado com OK: ver CampoTv).
  /// [aoConfirmar] (Enter) é só do último campo: nos outros, o teclado passa ao campo seguinte.
  Widget _campo(TextEditingController c, String rotulo, String exemplo, {VoidCallback? aoConfirmar}) => Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e8),
        child: CampoTv(
          controller: c,
          decoration: InputDecoration(labelText: rotulo, hintText: exemplo),
          textInputAction: aoConfirmar == null ? TextInputAction.next : TextInputAction.done,
          onSubmitted: aoConfirmar == null ? null : (_) => aoConfirmar(),
        ),
      );

  KeyEventResult _teclaFormas(KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final i = _focosFormas.indexWhere((f) => f.hasPrimaryFocus);
    if (i < 0) return KeyEventResult.ignored;
    final j = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowRight => i + 1,
      LogicalKeyboardKey.arrowLeft => i - 1,
      _ => null,
    };
    if (j == null || j < 0 || j >= _focosFormas.length) return KeyEventResult.ignored;
    _focosFormas[j].requestFocus();
    return KeyEventResult.handled;
  }

  /// Os campos do tipo escolhido em "Adicionar lista".
  List<Widget> _campos() => switch (_forma) {
        FormaLista.portalMac => [
            _campo(_endereco, tr('Endereço do portal'), 'http://portal.com:8080/c/'),
            _campo(_mac, tr('Endereço MAC'), '00:1A:79:12:34:56', aoConfirmar: _juntar),
          ],
        FormaLista.xtreamLink => [
            _campo(_endereco, tr('Link Xtream'), 'http://servidor.com:8080/get.php?username=…&password=…',
                aoConfirmar: _juntar),
          ],
        FormaLista.xtreamConta => [
            _campo(_endereco, tr('Servidor'), 'http://servidor.com:8080'),
            _campo(_utilizador, tr('Utilizador'), ''),
            _campo(_password, tr('Palavra-passe'), '', aoConfirmar: _juntar),
          ],
        FormaLista.m3u => [
            _campo(_endereco, tr('Endereço da lista'), 'http://servidor.com/lista.m3u', aoConfirmar: _juntar),
          ],
        FormaLista.varias => [
            _explicacao(tr('Cole as listas, uma por linha (portal e MAC, ligação Xtream ou M3U).')),
            CampoTv(
              controller: _texto,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText:
                    'http://portal.com/c/ 00:1A:79:00:00:01\nhttp://servidor:8080/get.php?username=…\nhttp://…/lista.m3u',
              ),
            ),
          ],
      };

  Widget _numero(String rotulo, int n) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(rotulo, style: const TextStyle(color: Tokens.texto2))),
          Text('$n', style: const TextStyle(color: Tokens.texto, fontWeight: FontWeight.w700)),
        ]),
      );

  /// O painel "Resultado" da última importação: o progresso enquanto decorre; depois os números.
  Widget _resultado(Tarefa t) {
    final Widget corpo;
    switch (t.estado) {
      case EstadoTarefa.aDecorrer:
        corpo = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LinearProgressIndicator(value: t.progresso, minHeight: 6),
          const SizedBox(height: Tokens.e4),
          Text(t.detalhe.isEmpty ? tr('A importar…') : tr('A importar · {0}', [t.detalhe]),
              style: const TextStyle(color: Tokens.texto2)),
        ]);
      case EstadoTarefa.falhou:
        corpo = Text(tr('Com erro ({0})', [t.resultado ?? 'falhou']), style: const TextStyle(color: Tokens.texto));
      case EstadoTarefa.cancelada:
        corpo = Text(tr('Cancelada.'), style: TextStyle(color: Tokens.texto2));
      case EstadoTarefa.terminada:
        final r = widget.registo.resumoDe(t);
        if (r == null) {
          corpo = Text(t.resultado ?? '', style: const TextStyle(color: Tokens.texto));
          break;
        }
        final novas = _porVerificar(r, t);
        corpo = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _numero(tr('Encontradas'), r.encontradas),
          _numero(tr('Novas no Gestor'), r.novas),
          _numero(tr('Já estavam no Gestor'), r.repetidas),
          for (final e in r.erros)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(tr('Com erro ({0})', [e]), style: const TextStyle(color: Tokens.texto)),
            ),
          if (novas.isNotEmpty) ...[
            const SizedBox(height: Tokens.e12),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                focusNode: _focoNovas,
                onPressed: () => _verificarNovas(novas),
                icon: const Icon(Icons.playlist_add_check),
                label: Text(novas.length == 1 ? tr('Verificar a 1 nova') : tr('Verificar as {0} novas', [novas.length])),
              ),
            ),
          ],
        ]);
    }
    return Semantics(
      liveRegion: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Resultado'), style: TextStyle(fontWeight: FontWeight.w600)),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: Tokens.e8),
          child: Text(t.titulo, style: const TextStyle(color: Tokens.texto2, fontSize: 12.5)),
        ),
        corpo,
      ]),
    );
  }

  /// «Limpar o Gestor»: no telemóvel uma ação secundária e destrutiva (texto vermelho, separada
  /// por um traço, no fim do ecrã); na TV e no Windows o botão de contorno de sempre.
  Widget _botaoLimpar() {
    const icone = Icon(Icons.delete_sweep_outlined);
    final rotulo = Text(tr('Limpar o Gestor'));
    if (!ecraTelemovel(context)) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(onPressed: _limpar, icon: icone, label: rotulo),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Divider(height: Tokens.e16, color: Tokens.bordaVidro),
      TextButton.icon(
        onPressed: _limpar,
        style: TextButton.styleFrom(foregroundColor: Tokens.mau, minimumSize: const Size(0, Tokens.alvoToque)),
        icon: icone,
        label: rotulo,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_g, _b, widget.tarefas, widget.registo]),
        builder: (context, _) {
          final ultima = widget.registo.ultima;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(Tokens.e16),
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              onKeyEvent: (_, e) => moverEntreBlocos(_blocos, e),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // sem cabeçalho: a faixa dos passos, por cima, já diz «1 · Importar»
                _bloco(0, _origens(), vidro: false),
                _bloco(1, _painel()),
                if (ultima != null) _bloco(2, _resultado(ultima)) else const SizedBox.shrink(),
                // fica ligado com o Gestor vazio (um botão desligado perde o foco do comando)
                _bloco(3, _botaoLimpar(), vidro: false),
              ]),
            ),
          );
        },
      );
}

/// O cartão de uma origem: o escolhido tem o contorno de destaque.
class _CartaoOrigem extends StatelessWidget {
  const _CartaoOrigem({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.escolhida,
    required this.aoEscolher,
    this.focusNode,
    this.deitado = false,
  });

  final IconData icone;
  final String titulo, subtitulo;
  final bool escolhida;
  final VoidCallback aoEscolher;
  final FocusNode? focusNode;

  /// Numa linha (telemóvel): o ícone à esquerda, o título e a descrição ao meio e o ✓ à direita.
  final bool deitado;

  Widget _textos({required int linhasSubtitulo}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Tokens.texto)),
          const SizedBox(height: 2),
          Text(subtitulo,
              maxLines: linhasSubtitulo,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Tokens.texto2)),
        ],
      );

  @override
  Widget build(BuildContext context) => Semantics(
        selected: escolhida,
        // a escolhida tem fundo azul e um ✓; o contorno azul-claro é só do foco (do CartaoModerno)
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: escolhida ? Tokens.superficie3 : null,
            borderRadius: BorderRadius.circular(Tokens.raioBotao),
          ),
          child: CartaoModerno(
            focusNode: focusNode,
            escalaFoco: 1.02,
            raio: Tokens.raioBotao,
            padding: const EdgeInsets.all(Tokens.e12),
            onTap: aoEscolher,
            child: deitado
                ? ConstrainedBox(
                    // (com o padding de 12: 56 de altura, no mínimo)
                    constraints: const BoxConstraints(minHeight: Tokens.alturaLinhaTelemovel - 2 * Tokens.e12),
                    child: Row(children: [
                      Icon(icone, color: escolhida ? Tokens.acento : Tokens.texto2),
                      const SizedBox(width: Tokens.e12),
                      Expanded(child: _textos(linhasSubtitulo: 2)),
                      const SizedBox(width: Tokens.e8),
                      // o ✓ ocupa sempre o seu lugar: escolher não mexe nos textos
                      SizedBox(
                        width: 18,
                        child: escolhida
                            ? const Icon(Icons.check_circle,
                                key: Key('origem-escolhida'),
                                size: 18,
                                color: Tokens.acento,
                                semanticLabel: 'escolhida')
                            : null,
                      ),
                    ]),
                  )
                : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Icon(icone, color: escolhida ? Tokens.acento : Tokens.texto2),
                      const Spacer(),
                      if (escolhida)
                        const Icon(Icons.check_circle, key: Key('origem-escolhida'), size: 18, color: Tokens.acento,
                            semanticLabel: 'escolhida'),
                    ]),
                    const SizedBox(height: Tokens.e8),
                    _textos(linhasSubtitulo: 3),
                  ]),
          ),
        ),
      );
}

/// Como um site aparece na lista: o domínio, e o caminho se não for a página inicial.
String nomeDoSite(String site) {
  final u = Uri.parse(site);
  return raizDoSite(site) ? u.host : '${u.host}${u.path}';
}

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
      setState(() => _erro = tr('Escreva o endereço do site (por exemplo https://blog.exemplo.pt).'));
      return;
    }
    if (novo != widget.site && widget.guardados.contains(novo)) {
      setState(() => _erro = tr('Esse site já está guardado.'));
      return;
    }
    Navigator.of(context).pop(novo);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        icon: const Icon(Icons.edit_outlined),
        title: Text(tr('Editar o site')),
        content: SizedBox(
          width: 480,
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
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: _guardar, child: Text(tr('Guardar'))),
        ],
      );
}
