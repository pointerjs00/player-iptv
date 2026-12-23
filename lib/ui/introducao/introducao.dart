/// A introdução: na primeira vez, sem listas, leva a pessoa até um canal a dar. Pergunta por onde quer
/// começar, testa a lista (ou procura listas) e abre o canal; as lições dos comandos vêm a seguir, no
/// player ([Dica]).
library;

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/copia_seguranca.dart';
import '../../dados/preferencias.dart';
import '../../desporto/preferencias_jogos.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../importar/importar.dart';
import '../../modelo/canal.dart';
import '../../modelo/conta.dart';
import '../../modelo/origem.dart';
import '../../rede/http.dart';
import '../adicionar.dart';
import '../campo_tv.dart';
import '../conteudo/tela_conteudo.dart';
import '../definicoes/aprender.dart' show CartaoAprender;
import '../definicoes/tela_definicoes.dart' show EscolherCopia, escolherCopiaNativa;
import '../design/design.dart';
import '../design/mensagens.dart';
import '../escolher_ficheiros.dart';
import '../gestor/fontes.dart' show abrirFontes;
import '../gestor/ver_ja.dart';
import '../poupanca_dados.dart';
import 'mira.dart';
import 'pecas_introducao.dart';

enum PassoIntroducao { como, colar, copia, teste, pronto, erro }

/// De onde vêm as listas que se estão a testar.
enum OrigemIntroducao { lista, busca, copia }

/// O que fazer depois de a introdução sair (abrir o canal ou a lista), já com o ecrã da app.
typedef DepoisDaIntroducao = Future<void> Function(BuildContext context);

/// Quanto a introdução fica por baixo do que se abriu: no Android, o player já a cobre quando ela sai.
const esperaDepoisDaIntroducao = Duration(milliseconds: 600);

/// Mostra a introdução por cima da app («Começar» em Ver TV, «Ver a introdução outra vez» nas Definições).
void abrirIntroducao(
    BuildContext context, Widget Function(void Function(DepoisDaIntroducao? depois) acabar) construir) {
  final navegador = Navigator.of(context);
  late final Route<void> rota;
  rota = rotaSuave<void>(construir((depois) async {
    if (depois != null && context.mounted) {
      unawaited(depois(context));
      await Future<void>.delayed(esperaDepoisDaIntroducao);
    }
    if (!rota.isActive) return;
    rota.isCurrent ? navegador.pop() : navegador.removeRoute(rota);
  }));
  unawaited(navegador.push(rota));
}

class Introducao extends StatefulWidget {
  const Introducao({
    super.key,
    required this.biblioteca,
    required this.area,
    required this.rotina,
    required this.preferencias,
    required this.aoAcabar,
    this.jogos,
    this.verCanal = verCanalJa,
    this.escolherListas,
    this.escolherCopia,
  });

  final Biblioteca biblioteca;
  final AreaGestor area;
  final Rotina rotina;
  final Preferencias preferencias;
  final PreferenciasJogos? jogos;

  /// A introdução acabou (ou saltou-se): quem a mostra tira-a e faz o que vier em `depois`.
  final void Function(DepoisDaIntroducao? depois) aoAcabar;

  /// Para testes: em vez de abrir o player, e em vez das janelas do sistema.
  final VerCanalJa verCanal;
  final Future<List<PlatformFile>> Function()? escolherListas;
  final EscolherCopia? escolherCopia;

  /// Há uma introdução à vista: ela diz como correu, e os avisos do fim da verificação calam-se.
  static bool get aVista => _abertas > 0;
  static int _abertas = 0;

  @override
  State<Introducao> createState() => _IntroducaoState();
}

class _IntroducaoState extends State<Introducao> {
  PassoIntroducao _passo = PassoIntroducao.como;
  OrigemIntroducao _origem = OrigemIntroducao.lista;

  final _link = TextEditingController();
  String? _erroLink;

  /// Muda a cada teste e ao voltar atrás: o que ficou para trás já não mexe em nada.
  int _teste = 0;

  /// Já se está a pedir alguma coisa (a janela dos ficheiros, onde procurar).
  bool _ocupado = false;

  /// As listas (ids do Gestor) deste teste, e as que entraram no Gestor por causa dele.
  Set<String> _ids = const {};
  final _novas = <String>{};
  bool _comecou = false;

  /// Uma procura de hoje sem listas repete-se nos últimos 7 dias, uma vez.
  bool _alargou = false;

  /// O que se encontrou: a lista já em Ver TV e o canal que deu imagem.
  Lista? _boa;
  Canal? _canal;
  int _nCanais = 0;
  int _vieram = 0;
  bool _aFechar = false;
  Timer? _espera, _limite;

  /// Não deu imagem de certeza, mas a lista respondeu.
  bool _inconclusiva = false;

  Rotina get _r => widget.rotina;

  /// Quanto se espera pela imagem do canal depois de se saber que funciona.
  static const _esperaImagem = Duration(milliseconds: 1500);

  /// Uma cópia traz listas que já se conheciam: ao fim disto entra-se na mesma.
  static const _limiteCopia = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    Introducao._abertas++;
    _r.addListener(_mudou);
    _r.servico.addListener(_mudou);
  }

  @override
  void dispose() {
    Introducao._abertas--;
    _r.removeListener(_mudou);
    _r.servico.removeListener(_mudou);
    _espera?.cancel();
    _limite?.cancel();
    _link.dispose();
    super.dispose();
  }

  void _ir(PassoIntroducao p) {
    if (mounted) setState(() => _passo = p);
  }

  /// Voltar, fora do começo: volta ao começo (com o canal já encontrado, entra na app).
  void _voltar() {
    if (_passo == PassoIntroducao.pronto) return _acabar(null);
    if (_passo == PassoIntroducao.teste) _largarTeste();
    _erroLink = null;
    _ir(PassoIntroducao.como);
  }

  void _acabar(DepoisDaIntroducao? depois, {bool comAjuda = true}) {
    if (_aFechar) return;
    _aFechar = true;
    final p = widget.preferencias..introducaoVista = true;
    if (comAjuda) p.armarDicas(Dica.values);
    p.guardar().catchError((Object _) {}); // fica por gravar e volta a tentar-se
    widget.aoAcabar(depois);
  }

  // ------------------------------------------------------------------ o teste

  void _preparar(OrigemIntroducao o) {
    _teste++;
    _espera?.cancel();
    _limite?.cancel();
    setState(() {
      _origem = o;
      _ids = const {};
      _comecou = _inconclusiva = false;
      _boa = null;
      _canal = null;
      _nCanais = 0;
      _passo = PassoIntroducao.teste;
    });
  }

  void _largarTeste() {
    _teste++;
    _espera?.cancel();
    _limite?.cancel();
    if (_origem == OrigemIntroducao.busca) {
      _r.parar();
    } else {
      for (final id in _ids) {
        if (_r.servico.aVerificar(id)) _r.servico.cancelar(id);
      }
    }
    _limparFalhadas();
  }

  /// As que só entraram no Gestor por causa disto e não funcionam saem de lá.
  void _limparFalhadas() {
    final fora = [
      for (final id in _novas)
        if (widget.area.porId(id) case final l? when l.ultima?.estado != 'funciona') id,
    ];
    _novas.clear();
    if (fora.isNotEmpty) unawaited(widget.area.remover(fora).then((_) {}, onError: (Object _) {}));
  }

  Future<bool> _podeGastar(int quantas) =>
      PoupancaDados.atual.autorizar(context, AcaoDados.verificacao, quantas: quantas);

  Future<void> _experimentar() async {
    final texto = _link.text.trim();
    var contas = lerLinhas(texto);
    // escrito com o comando, sem o «http://»
    if (contas.isEmpty && texto.contains('.') && !texto.contains('://')) contas = lerLinhas('http://$texto');
    if (contas.isEmpty) {
      setState(() => _erroLink = texto.isEmpty
          ? tr('Escreve primeiro o link.')
          : tr('Isto não parece o link de uma lista. Confirma se está completo.'));
      return;
    }
    await _testar(contas.length,
        () => juntarAoGestor(widget.area, [for (final c in contas) Importada(c, null, Origem.doTexto())]));
  }

  Future<void> _testar(int quantas, Future<ResumoImportacao> Function() juntar) async {
    if (!await _podeGastar(quantas) || !mounted) return;
    _preparar(OrigemIntroducao.lista);
    final minha = _teste;
    final ResumoImportacao r;
    try {
      r = await juntar();
    } catch (e) {
      if (minha == _teste && mounted) _naoDeu(tr('Não foi possível guardar ({0}).', [descreverErro(e)]));
      return;
    }
    if (minha != _teste || !mounted) return;
    if (r.ids.isEmpty) return _naoDeu(r.texto);
    _novas.addAll(r.idsNovas);
    _verificar(r.ids);
  }

  void _naoDeu(String texto) {
    mostrarMensagem(context, texto, tipo: MensagemTipo.erro);
    _ir(PassoIntroducao.colar);
  }

  void _verificar(List<String> ids) {
    _ids = {...ids};
    _r.verificarPedidas([for (final id in ids) ?widget.area.porId(id)]);
    _comecou = true;
    _mudou();
  }

  /// Uma janela do sistema de cada vez; o que correr mal diz-se.
  Future<T?> _doSistema<T>(Future<T?> Function() f) async {
    if (_ocupado) return null;
    _ocupado = true;
    void dizer(String t) {
      if (mounted) mostrarMensagem(context, t, tipo: MensagemTipo.erro);
    }

    try {
      return await f();
    } on SemEscolhaDeFicheiros catch (e) {
      dizer('$e');
    } on ErroCopia catch (e) {
      dizer(e.mensagem);
    } catch (e) {
      dizer(tr('Não foi possível abrir os ficheiros: {0}', [descreverErro(e)]));
    } finally {
      _ocupado = false;
    }
    return null;
  }

  Future<void> _abrirFicheiro() async {
    final fs = await _doSistema(widget.escolherListas ?? () => escolherFicheiros(tr('Escolher listas')));
    if (fs == null || fs.isEmpty || !mounted) return;
    await _testar(0, () => importarEscolhidos(widget.area, fs));
  }

  Future<void> _abrirCopia() async {
    final antes = _teste;
    final r = await _doSistema(() async {
      final texto = await (widget.escolherCopia ?? escolherCopiaNativa)();
      if (texto == null) return null;
      return restaurarCopia(lerCopia(texto), ModoRestauro.juntar,
          biblioteca: widget.biblioteca, area: widget.area, preferencias: widget.preferencias, jogos: widget.jogos);
    });
    if (r == null || !mounted || antes != _teste) return;
    _vieram = widget.biblioteca.listas.length;
    if (_vieram == 0) {
      return mostrarMensagem(context, tr('A cópia não tem listas de Ver TV.'), tipo: MensagemTipo.erro);
    }
    final testar = await _podeGastar(1);
    if (!mounted) return;
    _preparar(OrigemIntroducao.copia);
    if (!testar) return _ir(PassoIntroducao.pronto); // as listas já cá estão: não é preciso testá-las
    final minha = _teste;
    // a última que se viu, as que funcionavam e as outras
    final visto = widget.biblioteca.ultimoVisto?.lista;
    int peso(Lista l) => l.id == visto
        ? 0
        : l.ultima?.estado == 'funciona'
            ? 1
            : 2;
    final algumas = ([...widget.biblioteca.listas]..sort((a, b) => peso(a).compareTo(peso(b)))).take(6);
    final j = await juntarAoGestor(widget.area, [for (final l in algumas) daVerTv(l)]);
    if (minha != _teste || !mounted) return;
    _limite = Timer(_limiteCopia, () => _semImagem(minha));
    _verificar(j.ids);
  }

  Future<void> _procurar({bool maisDias = false}) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      // sem sítios onde procurar, escolhem-se primeiro
      if (_r.semFontes && !await abrirFontes(context, rotina: _r, preferencias: widget.preferencias)) return;
      if (!mounted || !await _podeGastar(0) || !mounted) return;
    } finally {
      _ocupado = false;
    }
    _alargou = maisDias;
    _preparar(OrigemIntroducao.busca);
    if (!_r.aCorrer) {
      if (maisDias) _r.soDestaVez = PeriodoFontes.seteDias.datas(DateTime.now());
      unawaited(_r.atualizarTudo());
    }
    _comecou = true;
    _mudou();
  }

  /// A rotina ou a verificação andaram.
  void _mudou() {
    if (!mounted || _aFechar) return;
    if (_passo == PassoIntroducao.pronto) {
      unawaited(_enviar());
      return setState(() {});
    }
    if (_passo != PassoIntroducao.teste || !_comecou) return;
    setState(() {});
    if (_boa case final l?) {
      // só falta a imagem do canal
      if (_canal != null && _r.imagemDe(l) != null) _abrirMira(_teste);
      return;
    }
    if (_primeiraBoa() case final l?) return unawaited(_achou(l));
    if (_acabouTudo()) _falhou();
  }

  Lista? _primeiraBoa() {
    final chaves = {for (final id in _ids) if (widget.area.porId(id) case final l?) chave(l.conta)};
    return _r.paraVer
        .where((l) => _origem == OrigemIntroducao.busca || chaves.contains(chave(l.conta)))
        .lastOrNull;
  }

  bool _acabouTudo() => _origem == OrigemIntroducao.busca
      ? !_r.aCorrer && !_r.aRepetir
      : _ids.every((id) => !_r.servico.aVerificar(id));

  Future<void> _achou(Lista l) async {
    final minha = _teste;
    _boa = l; // só se trata uma vez
    _limite?.cancel();
    final visto = _r.canalDe(l);
    await _enviar();
    if (minha != _teste || !mounted) return;
    setState(() {
      final k = chave(l.conta);
      _boa = widget.biblioteca.listas.where((x) => chave(x.conta) == k).firstOrNull ?? l;
      _canal = visto?.$1;
      _nCanais = visto?.$2 ?? 0;
    });
    if (_canal == null || _r.tirarImagem == null || _r.imagemDe(_boa!) != null) return _abrirMira(minha);
    _espera = Timer(_esperaImagem, () => _abrirMira(minha));
  }

  void _abrirMira(int minha) {
    if (minha != _teste || _passo != PassoIntroducao.teste) return;
    _espera?.cancel();
    _ir(PassoIntroducao.pronto);
  }

  bool _aEnviar = false;

  /// As que funcionam vão para Ver TV sem se perguntar: é o que se veio cá fazer.
  Future<void> _enviar() async {
    final listas = [for (final l in _r.porEnviar) if (_ids.contains(l.id)) l];
    if (listas.isEmpty || _aEnviar) return;
    _aEnviar = true;
    try {
      await _receber(listas);
    } finally {
      _aEnviar = false;
    }
  }

  Future<bool> _receber(List<Lista> listas) async {
    try {
      await widget.biblioteca.receber(listas, ModoEnvio.adicionar, canaisDe: widget.area.canaisGuardados);
      return true;
    } catch (e) {
      if (mounted) {
        mostrarMensagem(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
      }
      return false;
    }
  }

  /// Uma cópia sem nenhum canal a dar imagem: as listas já cá estão, entra-se na mesma.
  void _semImagem(int minha) {
    if (minha != _teste || _passo != PassoIntroducao.teste || _boa != null) return;
    _largarTeste();
    _ir(PassoIntroducao.pronto);
  }

  void _falhou() {
    switch (_origem) {
      case OrigemIntroducao.copia:
        _semImagem(_teste);
      case OrigemIntroducao.busca:
        if (!_alargou && _r.total == 0 && _r.fontesFalhadas.isEmpty) {
          _comecou = false;
          // fora do aviso da rotina, que ainda está a dizer que acabou
          scheduleMicrotask(() {
            if (mounted && _passo == PassoIntroducao.teste) unawaited(_procurar(maisDias: true));
          });
          return;
        }
        _ir(PassoIntroducao.erro);
      case OrigemIntroducao.lista:
        _inconclusiva = _ids.any((id) => _r.resultadoDe(id) == 'inconclusivo');
        _ir(PassoIntroducao.erro);
    }
  }

  /// Fica com as inconclusivas: podem funcionar com outros canais.
  Future<void> _ficarNaMesma() async {
    final ok = await _receber([
      for (final id in _ids)
        if (widget.area.porId(id) case final l? when _r.resultadoDe(id) == 'inconclusivo') l,
    ]);
    if (ok && mounted) _acabar(null);
  }

  void _corrigir() {
    _limparFalhadas();
    _ir(PassoIntroducao.colar);
  }

  void _verAgora() {
    final l = _boa!, c = _canal;
    _acabar((context) => widget.verCanal(context, widget.biblioteca, widget.area, l, c));
  }

  void _verLista() {
    final b = widget.biblioteca, l = _boa!;
    _acabar((context) => Navigator.of(context).push(rotaSuave<void>(TelaConteudo(biblioteca: b, lista: l))));
  }

  Future<void> _colar() async {
    final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (!mounted || t.isEmpty) return;
    setState(() {
      _link.text = t;
      _erroLink = null;
    });
  }

  // ------------------------------------------------------------------ o que se vê

  /// Em que passo vai o teste (0, 1 ou 2).
  int get _etapa {
    if (_boa != null) return 2;
    if (_origem == OrigemIntroducao.busca) return _r.fase == FaseRotina.aVerificar ? 1 : 0;
    var e = 0;
    for (final id in _ids) {
      final p = _r.servico.passos[id];
      if (p != null) e = e > etapaDoPasso(p) ? e : etapaDoPasso(p);
    }
    return e;
  }

  int get _acesas => switch (_passo) {
        PassoIntroducao.pronto => barrasMira,
        PassoIntroducao.erro => 2,
        PassoIntroducao.teste when _boa != null => barrasMira,
        PassoIntroducao.teste when _origem == OrigemIntroducao.busca =>
          _etapa == 0 ? (_r.encontradas > 0 ? 2 : 1) : 3 + (_r.feitas ~/ 4).clamp(0, 2),
        PassoIntroducao.teste => const [1, 3, 5][_etapa],
        _ => 0,
      };

  List<(String, String)> get _etapas {
    String numero(int n) => n > 0 ? '$n' : '';
    return switch (_origem) {
      OrigemIntroducao.lista => [
          (tr('A ligar ao servidor'), ''),
          (tr('A ler os canais'), numero(_nCanais)),
          (tr('A ver se dá imagem'), ''),
        ],
      OrigemIntroducao.busca => [
          (tr('A procurar listas'), numero(_etapa == 0 ? _r.encontradas : _r.total)),
          (tr('A testar cada uma'), _r.feitas > 0 ? '${_r.feitas}' : ''),
          (tr('A ver se dá imagem'), ''),
        ],
      OrigemIntroducao.copia => [
          (tr('A ler a cópia'), ''),
          (tr('A juntar as tuas listas'), numero(_vieram)),
          (tr('A ver se dá imagem'), ''),
        ],
    };
  }

  List<Widget> _conteudo(BuildContext context) => switch (_passo) {
        PassoIntroducao.como => _como(),
        PassoIntroducao.colar => _passoColar(ecraTv(context)),
        PassoIntroducao.copia => _passoCopia(),
        PassoIntroducao.teste => _passoTeste(),
        PassoIntroducao.pronto => _passoPronto(),
        PassoIntroducao.erro => _passoErro(),
      };

  Widget get _botaoVoltar => TextButton(onPressed: _voltar, child: Text(tr('Voltar')));

  List<Widget> _como() {
    Widget escolha(String k, IconData i, String t, String s, VoidCallback f, {bool foco = false}) => CartaoAprender(
        key: ValueKey('intro-$k'),
        icone: i,
        titulo: t,
        texto: s,
        aoCarregar: f,
        autofocus: foco,
        seta: true,
        cor: const Color(0xE616295A));
    return [
      TituloIntroducao(tr('Vamos pôr TV a dar')),
      FraseIntroducao(tr('A app mostra os canais das tuas listas. Por onde queres começar?')),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
        escolha('lista', Icons.link_rounded, tr('Já tenho uma lista'),
            tr('Um link, um ficheiro ou os dados que te deram'), () => _ir(PassoIntroducao.colar),
            foco: true),
        escolha('busca', Icons.search_rounded, tr('Procurar listas por mim'),
            tr('A app procura na internet e fica com as que funcionam'), () => unawaited(_procurar())),
        escolha('copia', Icons.swap_horiz_rounded, tr('Trazer de outro aparelho'),
            tr('As listas e os favoritos que já tens noutro lado'), () => _ir(PassoIntroducao.copia)),
      ]),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
            key: const ValueKey('intro-saltar'),
            onPressed: () => _acabar(null, comAjuda: false),
            child: Text(tr('Explorar sem ajuda'))),
      ),
    ];
  }

  List<Widget> _passoColar(bool tv) => [
        TituloIntroducao(tv ? tr('Escreve o link da tua lista') : tr('Cola o link da tua lista')),
        CampoTv(
          controller: _link,
          autofocus: true,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => unawaited(_experimentar()),
          onChanged: (_) {
            if (_erroLink != null) setState(() => _erroLink = null);
          },
          decoration: InputDecoration(
            labelText: tr('Link da lista'),
            hintText: 'http://servidor.com:8080/get.php?…',
            errorText: _erroLink,
            errorMaxLines: 3,
            suffixIcon: tv ? null : TextButton(onPressed: () => unawaited(_colar()), child: Text(tr('Colar'))),
          ),
        ),
        FraseIntroducao(tr('Serve M3U, Xtream ou portal com MAC. A app percebe qual é.'), pequena: true),
        AcoesIntroducao([
          FilledButton(onPressed: () => unawaited(_experimentar()), child: Text(tr('Experimentar'))),
          OutlinedButton.icon(
              onPressed: () => unawaited(_abrirFicheiro()),
              icon: const Icon(Icons.file_open_outlined),
              label: Text(tr('Abrir um ficheiro'))),
          _botaoVoltar,
        ]),
      ];

  List<Widget> _passoCopia() => [
        TituloIntroducao(tr('Trazer de outro aparelho')),
        FraseIntroducao(tr(
            'No aparelho onde já tens tudo, abre Definições, Dados guardados, Exportar cópia. Depois passa o ficheiro para aqui.')),
        FraseIntroducao(tr('Vêm as listas, os favoritos e as definições.'), pequena: true),
        AcoesIntroducao([
          FilledButton.icon(
              autofocus: true,
              onPressed: () => unawaited(_abrirCopia()),
              icon: const Icon(Icons.file_open_outlined),
              label: Text(tr('Abrir a cópia'))),
          _botaoVoltar,
        ]),
      ];

  List<Widget> _passoTeste() {
    final busca = _origem == OrigemIntroducao.busca;
    return [
      TituloIntroducao(busca ? tr('À procura de TV') : tr('A sintonizar')),
      FraseIntroducao(busca
          ? tr('Fica com as que derem imagem. O resto continua no Gestor.')
          : tr('Assim que houver imagem, aparece aqui.')),
      EtapasIntroducao(_etapas, atual: _etapa, pronto: _boa != null),
      AcoesIntroducao([TextButton(autofocus: true, onPressed: _voltar, child: Text(tr('Voltar')))]),
    ];
  }

  List<Widget> _passoPronto() {
    final irParaVerTv = tr('Ir para Ver TV');
    if (_boa == null) {
      return [
        TituloIntroducao(tr('As tuas listas já cá estão')),
        FraseIntroducao(_vieram == 1
            ? tr('Veio 1 lista. Escolhe um canal em Ver TV.')
            : tr('Vieram {0} listas. Escolhe um canal em Ver TV.', [_vieram])),
        AcoesIntroducao([FilledButton(autofocus: true, onPressed: () => _acabar(null), child: Text(irParaVerTv))]),
      ];
    }
    return [
      TituloIntroducao(tr('Já tens TV')),
      FraseIntroducao(_frasePronto()),
      AcoesIntroducao([
        FilledButton.icon(
            autofocus: true,
            onPressed: _verAgora,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(tr('Ver agora'))),
        if (_origem == OrigemIntroducao.lista && _ids.length == 1)
          OutlinedButton(onPressed: _verLista, child: Text(tr('Ver todos os canais')))
        else
          OutlinedButton(onPressed: () => _acabar(null), child: Text(irParaVerTv)),
      ]),
    ];
  }

  String _frasePronto() {
    final c = _canal?.nome, n = _r.funcionam;
    if (_origem == OrigemIntroducao.lista && _ids.length == 1) {
      if (c == null) return tr('A lista está a funcionar.');
      return _nCanais > 2
          ? tr('O {0} está a dar, e há mais {1} canais.', [c, _nCanais - 1])
          : tr('O {0} está a dar.', [c]);
    }
    return [
      if (_origem == OrigemIntroducao.copia)
        _vieram == 1 ? tr('Veio 1 lista.') : tr('Vieram {0} listas.', [_vieram])
      else
        n == 1 ? tr('Há 1 lista a funcionar.') : tr('Há {0} listas a funcionar.', [n]),
      if (c != null) tr('O {0} está a dar.', [c]),
      if (_origem == OrigemIntroducao.busca && _r.aCorrer) tr('A procura continua no Gestor.'),
    ].join(' ');
  }

  List<Widget> _passoErro() {
    if (_origem == OrigemIntroducao.busca) {
      final semRede = _r.total == 0 && _r.fontesFalhadas.isNotEmpty;
      return [
        TituloIntroducao(semRede ? tr('Não foi possível procurar') : tr('Nenhuma lista deu imagem')),
        FraseIntroducao(semRede
            ? tr('Os sítios onde a app procura não responderam. Confirma a ligação à internet.')
            : tr('Saem listas novas todos os dias: podes tentar mais tarde ou usar um link teu.')),
        AcoesIntroducao([
          FilledButton.icon(
              autofocus: true,
              onPressed: () => unawaited(_procurar(maisDias: true)),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(tr('Tentar de novo'))),
          OutlinedButton(onPressed: () => _ir(PassoIntroducao.colar), child: Text(tr('Já tenho uma lista'))),
          _botaoVoltar,
        ]),
      ];
    }
    final corrigir = tr('Corrigir o link');
    if (_inconclusiva) {
      return [
        TituloIntroducao(tr('A lista respondeu, mas sem imagem')),
        FraseIntroducao(
            tr('Os canais que a app experimentou não abriram. Outros podem abrir: podes ficar com ela e ver.')),
        AcoesIntroducao([
          FilledButton(
              autofocus: true, onPressed: () => unawaited(_ficarNaMesma()), child: Text(tr('Ficar com a lista'))),
          OutlinedButton(onPressed: _corrigir, child: Text(corrigir)),
          _botaoVoltar,
        ]),
      ];
    }
    return [
      TituloIntroducao(_ids.length > 1 ? tr('Nenhuma destas listas respondeu') : tr('Esta lista não respondeu')),
      FraseIntroducao(tr('Confirma se o link está completo e se a lista ainda está dentro do prazo.')),
      AcoesIntroducao([
        FilledButton(autofocus: true, onPressed: _corrigir, child: Text(corrigir)),
        OutlinedButton(
            onPressed: () {
              _limparFalhadas();
              unawaited(_procurar());
            },
            child: Text(tr('Procurar outras por mim'))),
        _botaoVoltar,
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final boa = _boa;
    return PopScope(
      canPop: _passo == PassoIntroducao.como,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _voltar();
      },
      child: PalcoIntroducao(
        passo: _passo,
        conteudo: _conteudo(context),
        mira: Mira(
          acesas: _acesas,
          aberta: _passo == PassoIntroducao.pronto && boa != null,
          aProcurar: _passo == PassoIntroducao.teste,
          canal: boa == null ? null : _canal ?? Canal(id: '', nome: boa.nomeMostrado, grupo: ''),
          imagem: boa == null ? null : _r.imagemDe(boa),
        ),
      ),
    );
  }
}
