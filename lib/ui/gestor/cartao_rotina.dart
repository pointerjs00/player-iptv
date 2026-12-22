import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart' show Lista;
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../modelo/conta.dart' show chave;
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
import 'fontes.dart' show textoDatas;
import 'placar.dart';
import 'textos_gestor.dart';
import '../../dados/preferencias.dart';

/// O que o cartão mostra agora.
enum MomentoRotina {
  parada,
  semFontes,
  aProcurar,
  aVerificar,

  /// Uma verificação pedida à mão, sem a rotina.
  aMao,

  /// Acabou a que se pediu à mão e há listas boas que ainda não estão em Ver TV.
  aMaoFeita,
  emPausa,
  interrompida,
  fim,

  /// Acabou e nenhuma lista serve.
  semNada,
}

MomentoRotina momentoDe(Rotina r, ServicoVerificacao s) {
  if (r.aLerFontes) return MomentoRotina.aProcurar;
  // o «Pronto» fica, com as difíceis a continuar por trás
  if (r.aInsistir) return MomentoRotina.fim;
  // à meta, as que já estavam a gravar o resultado ainda acabam
  if (r.naMeta && r.fase == FaseRotina.fim && s.passos.keys.every(r.ids.contains)) return MomentoRotina.fim;
  if (s.ocupado && s.emPausa) return MomentoRotina.emPausa;
  if (r.fase == FaseRotina.aVerificar) return MomentoRotina.aVerificar;
  // depois de Parar, as que estavam a meio ainda demoram um instante a sair
  if (s.ocupado && !(r.fase == FaseRotina.interrompida && s.parada)) return MomentoRotina.aMao;
  if (r.fase == FaseRotina.interrompida) return MomentoRotina.interrompida;
  if (r.fase == FaseRotina.fim) {
    return r.boasEmVerTv + r.inconclusivasEmVerTv == 0 ? MomentoRotina.semNada : MomentoRotina.fim;
  }
  if (boasPorEnviar(r, s).isNotEmpty) return MomentoRotina.aMaoFeita;
  return r.semFontes ? MomentoRotina.semFontes : MomentoRotina.parada;
}

/// As que funcionaram na última verificação pedida à mão e não estão em Ver TV.
List<Lista> boasPorEnviar(Rotina r, ServicoVerificacao s) {
  final la = {for (final l in r.biblioteca.listas) chave(l.conta)};
  return [
    for (final id in s.concluidas)
      if (s.colecao.porId(id) case final l? when estadoDe(l) == EstadoLista.funciona && !la.contains(chave(l.conta))) l,
  ];
}

enum AcaoRotina { fontes, detalhes, parar, atualizar, continuar, continuarJa, resto, tirarFalhadas, enviarBoas, verTv }

/// O cartão no topo do Gestor: «Atualizar tudo» com um OK e, a partir daí, o que se passa e o que se
/// pode fazer a cada momento. O último botão é o principal; se o que tem o foco sair, o foco passa
/// para ele.
class CartaoRotina extends StatefulWidget {
  const CartaoRotina({super.key, required this.rotina, required this.servico, required this.tarefas,
      required this.preferencias, required this.aoAgir});

  final Rotina rotina;
  final ServicoVerificacao servico;
  final ServicoTarefas tarefas;
  final Preferencias preferencias;
  final ValueChanged<AcaoRotina> aoAgir;

  @override
  State<CartaoRotina> createState() => CartaoRotinaState();
}

class CartaoRotinaState extends State<CartaoRotina> {
  final _focos = {for (final a in AcaoRotina.values) a: FocusNode(debugLabel: 'Rotina ${a.name}')};
  List<AcaoRotina> _acoes = const [];

  /// Onde estava «Atualizar tudo» quando se carregou nele: a barra de progresso nasce daí.
  Rect? _botaoAtualizar;

  Rotina get _r => widget.rotina;
  ServicoVerificacao get _s => widget.servico;

  @override
  void dispose() {
    for (final f in _focos.values) {
      f.dispose();
    }
    _zMeta.dispose();
    super.dispose();
  }

  void focarPrincipal() => _focos[_acoes.last]!.requestFocus();

  /// Há alguma coisa para ver em «Detalhes»?
  bool get _temDetalhes =>
      _r.aCorrer || _r.fontesFalhadas.isNotEmpty || _s.ocupado || _s.fimRonda != null ||
      widget.tarefas.emCurso.isNotEmpty || widget.tarefas.recentes.isNotEmpty;

  /// Os botões, com o principal no fim.
  List<AcaoRotina> _acoesDe(MomentoRotina m) => [
        ...switch (m) {
          MomentoRotina.parada || MomentoRotina.semNada => [
              if (_temDetalhes) AcaoRotina.detalhes, AcaoRotina.fontes, AcaoRotina.atualizar],
          MomentoRotina.semFontes => [if (_temDetalhes) AcaoRotina.detalhes, AcaoRotina.fontes],
          // «Parar» nunca é o principal: dois OK seguidos em «Atualizar tudo» paravam-na
          MomentoRotina.aProcurar || MomentoRotina.aMao || MomentoRotina.aVerificar => [
              AcaoRotina.parar, AcaoRotina.detalhes],
          MomentoRotina.aMaoFeita => [AcaoRotina.detalhes, AcaoRotina.atualizar, AcaoRotina.enviarBoas],
          MomentoRotina.emPausa => [
              AcaoRotina.detalhes, AcaoRotina.parar, if (_r.boasEmVerTv > 0) AcaoRotina.verTv, AcaoRotina.continuarJa],
          MomentoRotina.interrompida => [
              AcaoRotina.detalhes, AcaoRotina.atualizar, if (_r.boasEmVerTv > 0) AcaoRotina.verTv, AcaoRotina.continuar],
          MomentoRotina.fim when _r.naMeta => [AcaoRotina.detalhes, AcaoRotina.resto, AcaoRotina.verTv],
          MomentoRotina.fim => [
              AcaoRotina.detalhes, AcaoRotina.atualizar,
              if (_r.deixaramDeFuncionar.isNotEmpty) AcaoRotina.tirarFalhadas, AcaoRotina.verTv],
        },
      ];

  (IconData, String) _rotulo(AcaoRotina a, MomentoRotina m) => switch (a) {
        AcaoRotina.fontes => (
            Icons.tune_rounded, m == MomentoRotina.semFontes ? tr('Escolher fontes') : tr('Mudar fontes')),
        AcaoRotina.detalhes => (Icons.list_alt_rounded, tr('Detalhes')),
        AcaoRotina.parar => (Icons.stop_circle_outlined, tr('Parar')),
        AcaoRotina.atualizar => (Icons.autorenew_rounded, tr('Atualizar tudo')),
        AcaoRotina.continuar => (Icons.play_arrow_rounded, tr('Continuar ({0})', [_r.porVerificar])),
        AcaoRotina.continuarJa => (Icons.play_arrow_rounded, tr('Continuar já')),
        AcaoRotina.resto => (Icons.play_arrow_rounded, tr('Verificar o resto')),
        AcaoRotina.tirarFalhadas => (
            Icons.playlist_remove_rounded,
            _r.deixaramDeFuncionar.length == 1
                ? tr('Tirar a que falhou')
                : tr('Tirar as {0} que falharam', [_r.deixaramDeFuncionar.length])),
        AcaoRotina.enviarBoas => (
            Icons.live_tv_rounded, tr('Enviar {0} para Ver TV', [nListas(boasPorEnviar(_r, _s).length)])),
        AcaoRotina.verTv => (Icons.live_tv_rounded, tr('Ver TV')),
      };

  /// O botão com o foco saiu: o foco passa ao principal do novo momento.
  void _vigiarFoco(List<AcaoRotina> novas) {
    final saiu = _acoes.any((a) => _focos[a]!.hasFocus && !novas.contains(a));
    _acoes = novas;
    if (!saiu) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focarPrincipal();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_r, _s, widget.tarefas, widget.preferencias, _r.biblioteca]),
        builder: (context, _) {
          final m = momentoDe(_r, _s);
          final acoes = _acoesDe(m);
          _vigiarFoco(acoes);
          final telemovel = ecraTelemovel(context);
          final placar = _placar(m);
          final Widget cabeca;
          if (placar != null) {
            cabeca = placar;
          } else {
            final (titulo, linhas) = _titulo(m);
            cabeca = Semantics(
              liveRegion: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo,
                    style: TextStyle(
                        fontFamily: Tokens.letraTitulos,
                        fontSize: telemovel ? 21 : 23,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                        color: Tokens.texto)),
                for (final texto in linhas) _linhaTexto(texto, Tokens.texto2),
              ]),
            );
          }
          final barra = m == MomentoRotina.aProcurar
              ? LinearProgressIndicator(minHeight: 8, value: _r.aLer.length < 2 ? null : _r.fonteAtual / _r.aLer.length)
              : _pontos(m);
          final aAtualizar = m == MomentoRotina.aProcurar || m == MomentoRotina.aVerificar;
          final comMeta = _r.saoMuitas && (m == MomentoRotina.aVerificar || _r.naMeta);
          _vigiarMeta(comMeta);
          final frase = _frase(m);
          final avisos = _avisos(m);
          return SuperficieVidro(
            padding: EdgeInsets.all(telemovel ? Tokens.e16 : 20),
            child: LayoutBuilder(builder: (context, caixa) {
              // os botões ao lado do texto quando lhe deixam espaço que chegue
              final aoLado = caixa.maxWidth >= 900 || (caixa.maxWidth >= 640 && acoes.length <= 2);
              final botoes = _botoes(acoes, m, telemovel: telemovel);
              return AnimatedSize(
                duration: duracaoAnimada(context),
                curve: Tokens.curva,
                alignment: Alignment.topCenter,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (aoLado)
                    Row(children: [
                      Expanded(child: cabeca),
                      const SizedBox(width: Tokens.e24),
                      if (acoes.length > 3)
                        ConstrainedBox(constraints: BoxConstraints(maxWidth: caixa.maxWidth * .5), child: botoes)
                      else
                        botoes,
                    ])
                  else ...[
                    cabeca,
                    const SizedBox(height: Tokens.e16),
                    botoes,
                  ],
                  if (comMeta) ...[SizedBox(height: ecraTv(context) ? Tokens.e12 : Tokens.e16), _meta(telemovel)],
                  if (barra != null) ...[
                    const SizedBox(height: Tokens.e16),
                    NasceDe(key: const Key('barra-rotina'), origem: aAtualizar ? _botaoAtualizar : null, child: barra),
                  ],
                  if (frase.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(top: Tokens.e16, bottom: Tokens.e12),
                      child: Divider(height: 1, color: Tokens.bordaVidro),
                    ),
                    _Frase(frase),
                  ],
                  for (final (texto, cor) in avisos) _linhaTexto(texto, cor),
                ]),
              );
            }),
          );
        },
      );

  static Widget _linhaTexto(String texto, Color cor) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(texto, style: TextStyle(color: cor, fontSize: 14, height: 1.35)),
      );

  /// O bloco da meta: se sair com o foco lá dentro, o foco passa ao botão principal.
  final _zMeta = FocusNode(debugLabel: 'Meta', canRequestFocus: false, skipTraversal: true);

  void _vigiarMeta(bool aVista) {
    if (aVista || !_zMeta.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focarPrincipal();
    });
  }

  /// «Parar quando houver 50, 100, 200 / Verificar todas».
  Widget _meta(bool telemovel) => Focus(
        focusNode: _zMeta,
        includeSemantics: false,
        child: Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Padding(
            padding: const EdgeInsets.only(right: Tokens.e4),
            child: Text(tr('Parar quando houver'), style: const TextStyle(color: Tokens.texto2)),
          ),
          for (final n in Preferencias.metasListas)
            ChoiceChip(
              key: ValueKey('meta-$n'),
              showCheckmark: false,
              label: Text(n == 0 ? tr('Verificar todas') : '$n'),
              selected: _r.meta == n,
              onSelected: (_) => _r.meta = n,
            ),
        ]),
      );

  Widget _botoes(List<AcaoRotina> acoes, MomentoRotina m, {required bool telemovel}) {
    Widget botao(AcaoRotina a) {
      final (icone, rotulo) = _rotulo(a, m);
      final chave = ValueKey(a);
      void agir() {
        if (a == AcaoRotina.atualizar) _botaoAtualizar = _focos[a]!.rect;
        widget.aoAgir(a);
      }

      final texto = Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis);
      final principal = a == acoes.last && a != AcaoRotina.detalhes;
      return principal
          ? FilledButton.icon(
              key: chave, focusNode: _focos[a], onPressed: agir, icon: Icon(icone, size: 20), label: texto)
          : OutlinedButton.icon(
              key: chave,
              focusNode: _focos[a],
              onPressed: agir,
              icon: Icon(icone, size: 20, color: a == AcaoRotina.parar ? Tokens.mau : null),
              label: texto);
    }

    if (!telemovel) {
      return Wrap(spacing: Tokens.e12, runSpacing: Tokens.e8, alignment: WrapAlignment.end, children: [for (final a in acoes) botao(a)]);
    }
    Widget alto(Widget b) => SizedBox(height: Tokens.alvoToque, child: b);
    // ao toque: o principal à largura toda e os outros por baixo; os de nome curto, dois a dois
    final outros = acoes.reversed.skip(1).toList();
    final letra = MediaQuery.textScalerOf(context).scale(1) <= 1.1;
    bool curto(AcaoRotina a) => letra && _rotulo(a, m).$2.length <= 14;
    final linhas = <List<AcaoRotina>>[];
    for (final a in outros) {
      final u = linhas.lastOrNull;
      u != null && u.length == 1 && curto(a) && curto(u.single) ? u.add(a) : linhas.add([a]);
    }
    // «Parar» e «Detalhes»: nenhum é o principal
    if (acoes.length == 2 && acoes.last == AcaoRotina.detalhes && acoes.every(curto)) {
      return Row(children: [
        Expanded(child: alto(botao(acoes.first))),
        const SizedBox(width: Tokens.e8),
        Expanded(child: alto(botao(acoes.last))),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      alto(botao(acoes.last)),
      for (final l in linhas) ...[
        const SizedBox(height: Tokens.e8),
        Row(children: [
          for (final (i, a) in l.indexed) ...[
            if (i > 0) const SizedBox(width: Tokens.e8),
            Expanded(child: alto(botao(a))),
          ],
        ]),
      ],
    ]);
  }

  // ---------------------------------------------------------------- textos

  /// Os momentos em que há contas: mostram o placar em vez de um título.
  Placar? _placar(MomentoRotina m) {
    final (int boas, int feitas, int faltam)? n = switch (m) {
      MomentoRotina.aVerificar || MomentoRotina.interrompida || MomentoRotina.fim => _daRotina,
      MomentoRotina.emPausa => _r.fase == FaseRotina.aVerificar ? _daRotina : _daMao,
      MomentoRotina.aMao => _daMao,
      _ => null,
    };
    if (n == null) return null;
    return Placar(
        key: const Key('placar'), funcionam: n.$1, feitas: n.$2, porVerificar: n.$3, linha: _tempo(m));
  }

  (int, int, int) get _daRotina => (_r.funcionam, _r.feitas, _r.porVerificar);
  (int, int, int) get _daMao => (_funcionamDaRonda(), _s.feitas, _s.total - _s.feitas);

  /// A linha do tempo: um texto e o valor que nele se destaca.
  (String, String) _tempo(MomentoRotina m) {
    final (Duration, bool)? e;
    switch (m) {
      case MomentoRotina.interrompida:
        return ('{0}', tr('Parada'));
      case MomentoRotina.emPausa:
        return ('{0}', tr('Em pausa enquanto vês'));
      case MomentoRotina.fim:
        if (_r.naMeta) return (tr('{0}, as outras ficam guardadas'), tr('Pronto'));
        if (_r.aInsistir) {
          return (_r.porVerificar == 1 ? tr('{0}, só falta 1 difícil') : tr('{0}, só faltam as difíceis'), tr('Pronto'));
        }
        final d = _r.demorou;
        return d == null || d.inSeconds < 10
            ? ('{0}', tr('Pronto'))
            : (tr('{0}, em {1}', ['{0}', tempoCurto(d)]), tr('Pronto'));
      case MomentoRotina.aMao:
        final d = _s.estimativaRestante;
        e = d == null ? null : (d, false);
      default:
        e = _r.estimativa;
    }
    if (_s.esperaPeloCanal) return ('{0}', tr('À espera que feches o canal'));
    if (e == null) return ('{0}', tr('A começar'));
    final (d, ateMeta) = e;
    if (d.inSeconds < 10) return ('{0}', tr('Está quase'));
    return (
      ateMeta ? tr('Cerca de {0} para chegar às {1}', ['{0}', _r.meta]) : tr('Cerca de {0} para ficar pronto'),
      tempoCurto(d)
    );
  }

  /// O que se está a passar, numa frase ('' = nada a dizer).
  String _frase(MomentoRotina m) {
    switch (m) {
      case MomentoRotina.aMao:
        return tr('No fim podes enviar para Ver TV as que funcionam.');
      case MomentoRotina.emPausa:
        return _porVerificar(_r.fase == FaseRotina.aVerificar ? _r.porVerificar : _s.total - _s.feitas);
      case MomentoRotina.interrompida:
        return _r.funcionam > 0
            ? tr('As que já funcionam estão em Ver TV. As outras continuam quando quiseres.')
            : tr('Continua do ponto onde ficou, quando quiseres.');
      case MomentoRotina.fim:
        if (_r.naMeta) {
          return tr('Já tens {0} a funcionar. As outras {1} ficam guardadas para quando quiseres.',
              [_r.funcionam, _r.porVerificar]);
        }
        return [_resumo(), if (_r.aInsistir) _aInsistir(_r.porVerificar)].where((t) => t.isNotEmpty).join(' ');
      case MomentoRotina.aVerificar:
        break;
      default:
        return '';
    }
    if (_s.esperaPeloCanal) return tr('Só faltam as do servidor do canal que estás a ver.');
    if (_s.aVer != null) return tr('O servidor do canal que estás a ver espera. Os outros continuam, mais devagar.');
    if (_s.servidorAFalhar case (final h, final n)?) {
      return n == 1
          ? tr('O servidor {0} falha quase sempre. A lista que falta dele fica para o fim.', [h])
          : tr('O servidor {0} falha quase sempre. As outras {1} listas dele ficam para o fim.', [h, n]);
    }
    return switch (_s.aVezDe) {
      0 when _r.funcionam == 0 => tr('A começar pelas que funcionavam da última vez.'),
      0 => tr('As primeiras já dão imagem. Podes abrir uma enquanto o resto continua.'),
      1 => _r.saoMuitas
          ? tr('Agora as novas, das mais recentes para as mais antigas, uma de cada servidor primeiro.')
          : tr('Agora as novas. Podes sair daqui, continua sozinha.'),
      _ => tr('Agora as que não deram da última vez. Podes sair daqui, continua sozinha.'),
    };
  }

  /// O título e as linhas dos momentos sem contas.
  (String, List<String>) _titulo(MomentoRotina m) => switch (m) {
        MomentoRotina.semFontes => (
            tr('Escolhe onde procurar'), [tr('Junta um site ou um canal de Telegram e a app trata do resto.')]),
        MomentoRotina.aProcurar => (tr('A procurar listas'), [_aProcurar()]),
        MomentoRotina.aMaoFeita => (
            _funcionamDaRonda() == 1
                ? tr('1 de {0} funciona', [_s.concluidas.length])
                : tr('{0} de {1} funcionam', [_funcionamDaRonda(), _s.concluidas.length]),
            [tr('Envia para Ver TV as que funcionam e já as podes ver.')]),
        MomentoRotina.semNada when _r.total == 0 && _r.saltadas > 0 => (
            tr('Nenhuma lista nova para verificar'),
            [
              _r.saltadas == 1
                  ? tr('A única que apareceu falhou há menos de 3 dias. Em «Como verificar» podes repetir essas também.')
                  : tr('As {0} que apareceram falharam há menos de 3 dias. Em «Como verificar» podes repetir essas também.',
                      [_r.saltadas]),
            ]),
        MomentoRotina.semNada => (
            _r.total == 0 ? tr('Nenhuma lista encontrada') : tr('Nenhuma lista funcionou'),
            [
              _r.total == 0
                  ? tr('Experimenta outras fontes ou mais dias.')
                  : tr('{0} não funcionam e {1} ficaram inconclusivas. Experimenta outras fontes ou mais dias.',
                      [_r.falharam, _r.inconclusivas]),
            ]),
        _ => (tr('Arranjar listas para hoje'), [_ondeProcura()]),
      };

  /// O que corre ao lado e o que falhou.
  List<(String, Color)> _avisos(MomentoRotina m) {
    final falhadas = _r.fontesFalhadas.length;
    return [
      for (final t in widget.tarefas.emCurso)
        (t.detalhe.isEmpty ? t.titulo : '${t.titulo} · ${t.detalhe}', Tokens.anelFoco),
      if (_r.saltadas > 0 && (m == MomentoRotina.aVerificar || m == MomentoRotina.fim))
        (
          _r.saltadas == 1
              ? tr('1 que falhou há menos de 3 dias não se repetiu.')
              : tr('{0} que falharam há menos de 3 dias não se repetiram.', [_r.saltadas]),
          Tokens.texto2
        ),
      if (falhadas > 0 && !_r.aRepetir)
        (
          falhadas == 1
              ? tr('1 fonte falhou. Em Detalhes podes tentar outra vez.')
              : tr('{0} fontes falharam. Em Detalhes podes tentar outra vez.', [falhadas]),
          Tokens.aviso
        ),
      if (_r.erroEnvio case final e?) (tr('Não se conseguiu guardar em Ver TV: {0}', [e]), Tokens.mau),
    ];
  }

  /// «Procura listas de hoje em 2 sites, em 3 canais de Telegram e nas 18 de Ver TV…»
  String _ondeProcura() {
    final p = widget.preferencias;
    final sites = p.sitesDaRotina.length, canais = p.canaisDaRotina.length;
    final verTv = p.fontesVerTv ? _r.biblioteca.listas.length : 0;
    final procura = [
      if (sites > 0) sites == 1 ? tr('em 1 site') : tr('em {0} sites', [sites]),
      if (canais > 0) canais == 1 ? tr('em 1 canal de Telegram') : tr('em {0} canais de Telegram', [canais]),
    ];
    final asDeVerTv = verTv == 1 ? tr('a de Ver TV') : tr('as {0} de Ver TV', [verTv]);
    if (procura.isEmpty) return tr('Verifica outra vez {0}. Em Mudar fontes podes juntar sites e canais.', [asDeVerTv]);
    final onde = procura.join(tr(' e '));
    final quando = _r.soDestaVez != null
        ? tr('de {0}', [textoDatas(_r.soDestaVez!)])
        : switch (p.periodoFontes) {
            PeriodoFontes.hoje => tr('de hoje'),
            PeriodoFontes.ontemEHoje => tr('de ontem e hoje'),
            PeriodoFontes.seteDias => tr('dos últimos 7 dias'),
          };
    return verTv == 0
        ? tr('Procura listas {0} {1}, verifica-as e envia as boas para Ver TV.', [quando, onde])
        : tr('Procura listas {0} {1}, verifica-as com {2} e envia as boas.', [quando, onde, asDeVerTv]);
  }

  String _aProcurar() {
    final i = _r.fonteAtual;
    if (i >= _r.aLer.length) return tr('{0} encontradas', [_r.encontradas]);
    return tr('{0}, fonte {1} de {2}. {3} encontradas.', [_r.aLer[i].nome, i + 1, _r.aLer.length, _r.encontradas]);
  }

  static String _aInsistir(int n) => n == 1
      ? tr('Falta 1 lista difícil. A app continua a tentar sozinha e, se funcionar, junta-a.')
      : tr('Faltam {0} listas difíceis. A app continua a tentar sozinha e junta as que funcionarem.', [n]);

  static String _porVerificar(int n) =>
      n == 1 ? tr('1 por verificar. Continua quando fechares o canal.')
          : tr('{0} por verificar. Continua quando fechares o canal.', [n]);

  String _resumo() {
    final novas = _r.novas, inc = _r.inconclusivasEmVerTv, mas = _r.deixaramDeFuncionar.length;
    return [
      if (_r.boasEmVerTv == 0) tr('Nenhuma certa, mas há inconclusivas em Ver TV.'),
      if (novas > 0) novas == 1 ? tr('1 é nova.') : tr('{0} são novas.', [novas]),
      if (inc > 0) inc == 1 ? tr('Há mais 1 inconclusiva.') : tr('Há mais {0} inconclusivas.', [inc]),
      if (mas > 0)
        mas == 1
            ? tr('1 das que já tinhas deixou de funcionar.')
            : tr('{0} das que já tinhas deixaram de funcionar.', [mas]),
    ].join(' ');
  }

  // ---------------------------------------------------------------- pontos

  /// Um ponto por lista e a legenda (null = não há contas a mostrar).
  Widget? _pontos(MomentoRotina m) {
    final rotina = switch (m) {
      MomentoRotina.aVerificar || MomentoRotina.interrompida || MomentoRotina.fim => true,
      MomentoRotina.semNada when _r.total > 0 => true,
      MomentoRotina.emPausa => _r.fase == FaseRotina.aVerificar,
      MomentoRotina.aMao || MomentoRotina.aMaoFeita => false,
      _ => null,
    };
    if (rotina == null) return null;
    Ponto ponto(String id, String? estado) => switch (estado) {
          'funciona' => Ponto.funciona,
          'inconclusivo' => Ponto.inconclusiva,
          'nao_funciona' => Ponto.falhou,
          _ => passoEmEspera(_s.passos[id] ?? 'na fila') ? Ponto.falta : Ponto.aTestar,
        };
    final pontos = rotina
        ? [for (final id in _r.ids) ponto(id, _r.resultadoDe(id))]
        : [
            for (final id in _s.concluidas) ponto(id, _s.colecao.porId(id)?.ultima?.estado ?? 'inconclusivo'),
            if (m == MomentoRotina.aMao || m == MomentoRotina.emPausa)
              for (final id in _s.passos.keys) ponto(id, null),
          ];
    int n(Ponto p) => pontos.where((x) => x == p).length;
    final boas = n(Ponto.funciona), inc = n(Ponto.inconclusiva), mas = n(Ponto.falhou);
    return Semantics(
      label: tr('{0} de {1} verificadas: {2} funcionam, {3} inconclusivas, {4} não funcionam',
          [boas + inc + mas, pontos.length, boas, inc, mas]),
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PontosListas(pontos),
        const SizedBox(height: Tokens.e12),
        LegendaPontos(funcionam: boas, inconclusivas: inc, falharam: mas, total: pontos.length),
      ]),
    );
  }

  int _daRonda(EstadoLista e) => _s.concluidas.where((id) {
        final l = _s.colecao.porId(id);
        return l != null && estadoDe(l) == e;
      }).length;

  int _funcionamDaRonda() => _daRonda(EstadoLista.funciona);
}

/// O progresso às cores: verde as que funcionam, amarelo as inconclusivas, vermelho as que não, e o
/// que falta em neutro. Cada troço cresce até ao novo valor.
class BarraEstados extends StatelessWidget {
  const BarraEstados({super.key, required this.funcionam, required this.inconclusivas, required this.falharam,
      required this.total});

  final int funcionam, inconclusivas, falharam, total;

  @override
  Widget build(BuildContext context) {
    final feitas = funcionam + inconclusivas + falharam;
    return Semantics(
      label: tr('{0} de {1} verificadas: {2} funcionam, {3} inconclusivas, {4} não funcionam',
          [feitas, total, funcionam, inconclusivas, falharam]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Tokens.raioPilula),
        child: SizedBox(
          height: 10,
          child: ColoredBox(
            color: Tokens.fundoNeutro,
            child: LayoutBuilder(builder: (context, caixa) {
              // uns por cima dos outros, do mais comprido para o mais curto
              Widget troco(int n, Color cor) => AnimatedContainer(
                    duration: duracaoAnimada(context, Tokens.duracaoLenta),
                    curve: Tokens.curva,
                    width: total == 0 ? 0 : caixa.maxWidth * (n / total).clamp(0.0, 1.0),
                    color: cor,
                  );
              return Stack(children: [
                troco(feitas, Tokens.mau),
                troco(funcionam + inconclusivas, Tokens.aviso),
                troco(funcionam, Tokens.ok),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// O que se está a passar, com uma troca suave quando muda. Ocupa sempre pelo menos duas linhas no
/// telemóvel, para o cartão não mudar de altura a cada frase.
class _Frase extends StatelessWidget {
  const _Frase(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context), tv = ecraTv(context);
    return Row(children: [
      const Icon(Icons.info_outline_rounded, size: 20, color: Tokens.anelFoco),
      const SizedBox(width: 10),
      Expanded(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (telemovel ? 40 : 24) * fatorTexto(context)),
          child: Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: duracaoAnimada(context, Tokens.duracaoLenta),
              // a que sai desaparece logo: duas frases por cima uma da outra não se leem
              switchInCurve: const Interval(.25, 1, curve: Tokens.curva),
              switchOutCurve: const Interval(.7, 1),
              layoutBuilder: (atual, antes) =>
                  Stack(alignment: Alignment.centerLeft, children: [...antes, ?atual]),
              transitionBuilder: (filho, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                    position: Tween(begin: const Offset(0, .35), end: Offset.zero).animate(a), child: filho),
              ),
              child: Text(texto,
                  // só com outra conta («Faltam 9…») muda sem animação
                  key: ValueKey(texto.replaceAll(RegExp(r'\d+'), '')),
                  style: TextStyle(fontSize: telemovel ? 14 : tv ? 17 : 15, height: 1.35, color: Tokens.texto)),
            ),
          ),
        ),
      ),
    ]);
  }
}
