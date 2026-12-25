/// «Juntar listas»: uma janela por origem (ficheiro, escrever ou colar, site, Telegram, Ver TV), cada
/// uma com «Juntar» e «Juntar e verificar». Cada importação corre como tarefa, sem prender o ecrã.
library;

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../idioma/idioma.dart';
import '../../importar/pesquisa_fontes.dart';
import '../../rede/http.dart';
import '../../tarefas/servico_tarefas.dart';
import '../adicionar.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../design/mensagens.dart';
import '../escolher_ficheiros.dart';
import '../poupanca_dados.dart';
import 'acoes_gestor.dart';
import 'fontes.dart';

enum OrigemJuntar {
  ficheiro('Ficheiro', Icons.file_open_outlined),
  escrever('Escrever ou colar', Icons.edit_note_rounded),
  site('Site', Icons.public_rounded),
  telegram('Telegram', Icons.send_outlined),
  verTv('De Ver TV', Icons.live_tv_rounded);

  const OrigemJuntar(this._rotulo, this.icone);
  final String _rotulo;
  final IconData icone;
  String get rotulo => tr(_rotulo);
}

/// Abre a janela da origem `o`.
Future<void> abrirJuntar(BuildContext context, AcoesGestor a, OrigemJuntar o) async {
  if (o == OrigemJuntar.verTv && a.biblioteca.listas.isEmpty) {
    return mostrarMensagem(context, tr('Ainda não há listas em Ver TV.'));
  }
  final pedido = await abrirJanela<_Pedido>(
      context,
      (_) => switch (o) {
            OrigemJuntar.ficheiro => const _JanelaFicheiro(),
            OrigemJuntar.escrever => _JanelaEscrever(a),
            OrigemJuntar.site => _JanelaPesquisa(a, telegram: false),
            OrigemJuntar.telegram => _JanelaPesquisa(a, telegram: true),
            OrigemJuntar.verTv => _JanelaVerTv(n: a.biblioteca.listas.length),
          });
  if (pedido == null || !context.mounted) return;
  if (o == OrigemJuntar.ficheiro) return _escolherFicheiros(context, a, verificar: pedido.verificar);
  if (o == OrigemJuntar.verTv) {
    final listas = [for (final l in a.biblioteca.listas) daVerTv(l)];
    return importarNoGestor(context, a, tr('Juntar as de Ver TV'), (_) => juntarAoGestor(a.area, listas),
        verificar: pedido.verificar);
  }
  return importarNoGestor(context, a, pedido.titulo, pedido.trabalho!, verificar: pedido.verificar);
}

/// O que se pediu numa janela: a importação a fazer e se é para verificar no fim.
class _Pedido {
  const _Pedido({required this.verificar, this.titulo = '', this.trabalho});
  final bool verificar;
  final String titulo;
  final Future<ResumoImportacao> Function(Progresso p)? trabalho;
}

/// Corre uma importação como tarefa. Com `verificar`, tudo o que ela trouxe (novo ou não) entra na
/// fila; sem isso, o aviso do fim oferece verificar as novas.
Future<void> importarNoGestor(
    BuildContext context, AcoesGestor a, String titulo, Future<ResumoImportacao> Function(Progresso p) trabalho,
    {required bool verificar}) async {
  // pergunta-se pelos dados móveis antes de começar: no fim, a pessoa já pode ter saído do ecrã
  if (verificar && !await PoupancaDados.atual.autorizar(context, AcaoDados.verificacao, quantas: 0)) return;
  if (!context.mounted) return;
  void lancar() {
    ResumoImportacao? r;
    List<Lista> porVerificar() => [
          for (final id in r?.idsNovas ?? const <String>[])
            if (a.area.porId(id) case final l? when l.ultima == null && !a.servico.aVerificar(id)) l,
        ];
    a.tarefas.iniciar(
      titulo,
      (p) async {
        final res = r = await trabalho(p);
        if (!verificar || res.ids.isEmpty) return res.texto;
        a.rotina.verificarPedidas([for (final id in res.ids) ?a.area.porId(id)], saltarFalhadas: true);
        return '${res.texto} ${tr('Já estão a ser verificadas.')}';
      },
      repetir: () async => lancar(),
      rotuloAcao: verificar ? null : tr('Verificar as novas'),
      acaoUtil: verificar ? null : () => porVerificar().isNotEmpty,
      aoAcao: verificar
          ? null
          : () {
              final novas = porVerificar();
              if (novas.isNotEmpty && context.mounted) unawaited(a.verificar(context, novas));
            },
    );
  }

  lancar();
}

Future<void> _escolherFicheiros(BuildContext context, AcoesGestor a, {required bool verificar}) async {
  final List<PlatformFile> ficheiros;
  try {
    ficheiros = await escolherFicheiros(tr('Escolher listas'));
  } on SemEscolhaDeFicheiros {
    if (!context.mounted) return;
    return mostrarMensagem(context,
        tr('Este aparelho não tem uma app para escolher ficheiros. Em «Escrever ou colar» podes juntar as listas.'));
  } catch (e) {
    if (!context.mounted) return;
    return mostrarMensagem(context, tr('Não foi possível abrir os ficheiros: {0}', [descreverErro(e)]),
        tipo: MensagemTipo.erro);
  }
  if (ficheiros.isEmpty || !context.mounted) return;
  return importarNoGestor(context, a, tr('Juntar de ficheiros'), (p) => importarEscolhidos(a.area, ficheiros, p: p),
      verificar: verificar);
}

/// Os dois botões de todas as janelas.
List<Widget> _botoes(void Function(bool verificar) aoEscolher,
        {String juntar = 'Juntar', String verificar = 'Juntar e verificar', bool autofocus = false}) =>
    [
      OutlinedButton(key: const Key('juntar'), onPressed: () => aoEscolher(false), child: Text(tr(juntar))),
      FilledButton(
          key: const Key('juntar-e-verificar'),
          autofocus: autofocus,
          onPressed: () => aoEscolher(true),
          child: Text(tr(verificar))),
    ];

class _JanelaFicheiro extends StatelessWidget {
  const _JanelaFicheiro();

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Juntar de um ficheiro'),
        explicacao: tr('Escolhe um ou mais ficheiros: Accounts.json, .ini, .m3u ou .txt.'),
        largura: 520,
        acoes: _botoes((v) => Navigator.pop(context, _Pedido(verificar: v)),
            juntar: 'Escolher e juntar', verificar: 'Escolher e verificar', autofocus: true),
      );
}

class _JanelaVerTv extends StatelessWidget {
  const _JanelaVerTv({required this.n});
  final int n;

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Juntar as de Ver TV'),
        explicacao: n == 1
            ? tr('Copia para o Gestor a lista que tens em Ver TV, sem a repetir. Em Ver TV não muda nada.')
            : tr('Copia para o Gestor as {0} listas que tens em Ver TV, sem as repetir. Em Ver TV não muda nada.', [n]),
        largura: 520,
        acoes: _botoes((v) => Navigator.pop(context, _Pedido(verificar: v)), autofocus: true),
      );
}

/// Site ou Telegram: as fontes guardadas com caixas, as datas e «Procurar».
class _JanelaPesquisa extends StatefulWidget {
  const _JanelaPesquisa(this.a, {required this.telegram});
  final AcoesGestor a;
  final bool telegram;

  @override
  State<_JanelaPesquisa> createState() => _JanelaPesquisaState();
}

class _JanelaPesquisaState extends State<_JanelaPesquisa> {
  final _fontes = GlobalKey<FontesGuardadasState>();
  late Set<String> _marcadas;
  late (DateTime, DateTime) _datas;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final p = widget.a.preferencias;
    final guardadas = widget.telegram ? p.canaisTelegram : p.sitesListas;
    final favoritas = widget.telegram ? p.favoritosTelegram : p.favoritosSites;
    // as favoritas; sem favoritas, a primeira
    _marcadas = {for (final g in guardadas) if (favoritas.contains(g)) g};
    if (_marcadas.isEmpty) _marcadas = {...guardadas.take(1)};
    final hoje = DateTime.now();
    final dia = DateTime(hoje.year, hoje.month, hoje.day);
    _datas = (dia, dia);
  }

  Future<void> _mudarDatas() async {
    final d = await escolherDatas(context, _datas);
    if (d != null && mounted) setState(() => _datas = d);
  }

  void _procurar(bool verificar) {
    // um endereço escrito e ainda não junto junta-se e procura-se nele também
    if (!_fontes.currentState!.juntarEscrito()) return;
    if (_marcadas.isEmpty) {
      setState(() => _erro = widget.telegram ? tr('Marca pelo menos um canal.') : tr('Marca pelo menos um site.'));
      return;
    }
    final a = widget.a, datas = _datas;
    final p = a.preferencias;
    final fontes = [
      if (widget.telegram)
        for (final c in p.canaisTelegram) if (_marcadas.contains(c)) Fonte.telegram(c),
      if (!widget.telegram)
        for (final s in p.sitesListas) if (_marcadas.contains(s)) Fonte.site(s),
    ];
    final onde = fontes.length == 1
        ? fontes.single.nome
        : widget.telegram
            ? tr('{0} canais de Telegram', [fontes.length])
            : tr('{0} sites', [fontes.length]);
    Navigator.pop(
        context,
        _Pedido(
          verificar: verificar,
          titulo: tr('Procurar em {0}, {1}', [onde, textoDatas(datas)]),
          trabalho: (p) => _pesquisar(a, fontes, datas, p),
        ));
  }

  static Future<ResumoImportacao> _pesquisar(
      AcoesGestor a, List<Fonte> fontes, (DateTime, DateTime) datas, Progresso p) async {
    p(null, tr('a procurar'));
    final rs = await a.rotina.pesquisa.procurar(fontes, datas.$1, datas.$2,
        aoProgresso: (i, f, n) => p(
            fontes.length == 1 ? null : i / fontes.length,
            fontes.length == 1
                ? tr('{0} encontradas', [n])
                : tr('{0} ({1} de {2}) · {3} encontradas', [f.nome, i + 1, fontes.length, n])),
        cancelado: () => p.cancelado);
    // o "Parar" pode chegar com a última resposta: nada entra no Gestor depois dele
    if (p.cancelado) throw Cancelado();
    final (listas, erros) = juntarResultados(rs);
    if (listas.isEmpty) {
      if (rs.any((r) => r.falhou)) throw ErroTarefa(erros.join('; '));
      return ResumoImportacao(erros: erros);
    }
    return juntarAoGestor(a.area, listas, erros: erros);
  }

  @override
  Widget build(BuildContext context) => Janela(
        titulo: widget.telegram ? tr('Procurar no Telegram') : tr('Procurar em sites'),
        explicacao: explicacaoFontes(telegram: widget.telegram),
        largura: 620,
        acoes: _botoes(_procurar, juntar: 'Procurar', verificar: 'Procurar e verificar'),
        teclas: teclasFontes('procurar e verificar'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FontesGuardadas(
            key: _fontes,
            telegram: widget.telegram,
            autofocus: true,
            preferencias: widget.a.preferencias,
            marcadas: _marcadas,
            aoMudar: (m) => setState(() {
              _marcadas = m;
              _erro = null;
            }),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: Tokens.e8),
              child: Text(_erro!, style: const TextStyle(color: Tokens.mau)),
            ),
          const SizedBox(height: Tokens.e16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('mudar-datas'),
              onPressed: _mudarDatas,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(tr('Mudar datas: {0}', [textoDatas(_datas)])),
            ),
          ),
        ]),
      );
}

/// «Escrever ou colar»: o tipo de lista e os campos dele, ou várias de uma vez.
class _JanelaEscrever extends StatefulWidget {
  const _JanelaEscrever(this.a);
  final AcoesGestor a;

  @override
  State<_JanelaEscrever> createState() => _JanelaEscreverState();
}

class _JanelaEscreverState extends State<_JanelaEscrever> {
  FormaLista _forma = FormaLista.portalMac;
  static const _prefixoMac = '00:1A:79:';
  final _texto = TextEditingController();
  final _endereco = TextEditingController();
  final _mac = TextEditingController(text: _prefixoMac);
  final _utilizador = TextEditingController();
  final _password = TextEditingController();
  final _focos = [for (final f in FormaLista.values) FocusNode(debugLabel: 'Tipo ${f.nome}')];
  String? _erro;

  @override
  void initState() {
    super.initState();
    // o tipo com o foco fica escolhido: os campos dele aparecem logo (sem ter de carregar em OK)
    for (final (i, f) in _focos.indexed) {
      f.addListener(() {
        if (mounted && f.hasPrimaryFocus) _mudar(FormaLista.values[i]);
      });
    }
  }

  void _mudar(FormaLista f) {
    if (_forma == f) return;
    setState(() {
      _forma = f;
      _erro = null;
    });
  }

  @override
  void dispose() {
    for (final c in [_texto, _endereco, _mac, _utilizador, _password]) {
      c.dispose();
    }
    for (final f in _focos) {
      f.dispose();
    }
    super.dispose();
  }

  void _juntar(bool verificar) {
    final area = widget.a.area;
    if (_forma == FormaLista.varias) {
      final texto = _texto.text;
      if (texto.trim().isEmpty) return setState(() => _erro = tr('Cola primeiro as listas, uma por linha.'));
      return Navigator.pop(
          context,
          _Pedido(verificar: verificar, titulo: tr('Juntar listas coladas'), trabalho: (_) => importarTexto(area, texto)));
    }
    final r = contaManual(_forma,
        endereco: _endereco.text, mac: _mac.text, utilizador: _utilizador.text, password: _password.text);
    if (r.erro != null) return setState(() => _erro = r.erro);
    final c = r.conta!;
    Navigator.pop(context,
        _Pedido(verificar: verificar, titulo: tr('Juntar {0}', [c.nome]), trabalho: (_) => importarConta(area, c)));
  }

  KeyEventResult _teclaTipos(KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final i = _focos.indexWhere((f) => f.hasPrimaryFocus);
    final j = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowRight => i + 1,
      LogicalKeyboardKey.arrowLeft => i - 1,
      _ => -1,
    };
    if (i < 0 || j < 0 || j >= _focos.length) return KeyEventResult.ignored;
    _focos[j].requestFocus();
    return KeyEventResult.handled;
  }

  /// Um campo de uma linha. Só o `ultimo` confirma com Enter; nos outros passa-se ao seguinte.
  Widget _campo(TextEditingController c, String rotulo, String exemplo, {bool ultimo = false}) => Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e12),
        child: CampoTv(
          controller: c,
          decoration: InputDecoration(labelText: rotulo, hintText: exemplo),
          textInputAction: ultimo ? TextInputAction.done : TextInputAction.next,
          onChanged: (_) {
            if (_erro != null) setState(() => _erro = null);
          },
          onSubmitted: ultimo ? (_) => _juntar(false) : null,
        ),
      );

  List<Widget> _campos() => switch (_forma) {
        FormaLista.portalMac => [
            _campo(_endereco, tr('Endereço do portal'), 'http://portal.com:8080/c/'),
            _campo(_mac, tr('Endereço MAC'), '00:1A:79:12:34:56', ultimo: true),
          ],
        FormaLista.xtreamLink => [
            _campo(_endereco, tr('Link Xtream'), 'http://servidor.com:8080/get.php?username=…&password=…', ultimo: true),
          ],
        FormaLista.xtreamConta => [
            _campo(_endereco, tr('Servidor'), 'http://servidor.com:8080'),
            _campo(_utilizador, tr('Utilizador'), ''),
            _campo(_password, tr('Palavra-passe'), '', ultimo: true),
          ],
        FormaLista.m3u => [
            _campo(_endereco, tr('Endereço da lista'), 'http://servidor.com/lista.m3u', ultimo: true),
          ],
        FormaLista.varias => [
            CampoTv(
              controller: _texto,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) {
                if (_erro != null) setState(() => _erro = null);
              },
              decoration: InputDecoration(
                labelText: tr('Uma lista por linha'),
                alignLabelWithHint: true,
                hintText:
                    'http://portal.com/c/ 00:1A:79:00:00:01\nhttp://servidor:8080/get.php?username=…\nhttp://…/lista.m3u',
              ),
            ),
          ],
      };

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Escrever ou colar'),
        largura: 620,
        acoes: _botoes(_juntar),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ESQUERDA/DIREITA passam de um tipo ao outro pela ordem, mesmo partidos em duas linhas
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, e) => _teclaTipos(e),
            child: FiltrosDeslizantes.partidos(escolhido: _forma.index, chips: [
              for (final (i, f) in FormaLista.values.indexed)
                ChoiceChip(
                  autofocus: i == 0,
                  focusNode: _focos[i],
                  label: Text(f.nome),
                  selected: _forma == f,
                  onSelected: (_) => _mudar(f),
                ),
            ]),
          ),
          const SizedBox(height: Tokens.e16),
          ..._campos(),
          if (_erro != null)
            Semantics(liveRegion: true, child: Text(_erro!, style: const TextStyle(color: Tokens.mau))),
        ]),
      );
}
