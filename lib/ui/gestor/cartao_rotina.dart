import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart' show Lista;
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../modelo/conta.dart' show chave;
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
import 'fontes.dart' show textoDatas;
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

enum AcaoRotina { fontes, detalhes, parar, atualizar, continuar, continuarJa, tirarFalhadas, enviarBoas, verTv }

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
          MomentoRotina.aProcurar || MomentoRotina.aMao => [AcaoRotina.parar, AcaoRotina.detalhes],
          MomentoRotina.aMaoFeita => [AcaoRotina.detalhes, AcaoRotina.atualizar, AcaoRotina.enviarBoas],
          MomentoRotina.aVerificar => _r.boasEmVerTv > 0
              ? [AcaoRotina.detalhes, AcaoRotina.parar, AcaoRotina.verTv]
              : [AcaoRotina.parar, AcaoRotina.detalhes],
          MomentoRotina.emPausa => [
              AcaoRotina.detalhes, AcaoRotina.parar, if (_r.boasEmVerTv > 0) AcaoRotina.verTv, AcaoRotina.continuarJa],
          MomentoRotina.interrompida => [
              AcaoRotina.atualizar, if (_r.boasEmVerTv > 0) AcaoRotina.verTv, AcaoRotina.continuar],
          MomentoRotina.fim => [
              if (_r.fontesFalhadas.isNotEmpty || _r.aInsistir) AcaoRotina.detalhes, AcaoRotina.atualizar,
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
        AcaoRotina.tirarFalhadas => (
            Icons.playlist_remove_rounded,
            _r.deixaramDeFuncionar.length == 1
                ? tr('Tirar a que falhou')
                : tr('Tirar as {0} que falharam', [_r.deixaramDeFuncionar.length])),
        AcaoRotina.enviarBoas => (
            Icons.live_tv_rounded, tr('Enviar {0} para Ver TV', [nListas(boasPorEnviar(_r, _s).length)])),
        AcaoRotina.verTv => (Icons.live_tv_rounded, m == MomentoRotina.aVerificar ? tr('Ver TV já') : tr('Ver TV')),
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
          final (titulo, linhas) = _textos(m);
          final textos = Semantics(
            liveRegion: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo,
                  style: TextStyle(
                      fontFamily: Tokens.letraTitulos,
                      fontSize: telemovel ? 21 : 23,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                      color: Tokens.texto)),
              for (final (texto, cor) in linhas)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(texto, style: TextStyle(color: cor, fontSize: 14, height: 1.35)),
                ),
            ]),
          );
          final barra = _barra(m);
          final aAtualizar = m == MomentoRotina.aProcurar || m == MomentoRotina.aVerificar;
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
                    Row(children: [Expanded(child: textos), const SizedBox(width: Tokens.e24), botoes])
                  else
                    textos,
                  if (barra != null) ...[
                    const SizedBox(height: Tokens.e16),
                    NasceDe(key: const Key('barra-rotina'), origem: aAtualizar ? _botaoAtualizar : null, child: barra),
                  ],
                  if (!aoLado) ...[const SizedBox(height: Tokens.e16), botoes],
                ]),
              );
            }),
          );
        },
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
      return Wrap(spacing: Tokens.e12, runSpacing: Tokens.e8, children: [for (final a in acoes) botao(a)]);
    }
    Widget alto(Widget b) => SizedBox(height: Tokens.alvoToque, child: b);
    // ao toque: o principal à largura toda e os outros por baixo; dois de nome curto cabem lado a lado
    final outros = acoes.reversed.skip(1).toList();
    if (outros.length == 2 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.1 &&
        outros.every((a) => _rotulo(a, m).$2.length <= 14)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        alto(botao(acoes.last)),
        const SizedBox(height: Tokens.e8),
        Row(children: [
          Expanded(child: alto(botao(outros[0]))),
          const SizedBox(width: Tokens.e8),
          Expanded(child: alto(botao(outros[1]))),
        ]),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      alto(botao(acoes.last)),
      for (final a in outros) ...[const SizedBox(height: Tokens.e8), alto(botao(a))],
    ]);
  }

  // ---------------------------------------------------------------- textos

  (String, List<(String, Color)>) _textos(MomentoRotina m) {
    final (titulo, linhas) = switch (m) {
      MomentoRotina.parada => (tr('Arranjar listas para hoje'), [_ondeProcura()]),
      MomentoRotina.semFontes => (
          tr('Escolhe onde procurar'), [tr('Junta um site ou um canal de Telegram e a app trata do resto.')]),
      MomentoRotina.aProcurar => (tr('A procurar listas'), [_aProcurar()]),
      MomentoRotina.aVerificar => (_boasAteAgora(), [_progresso(_r.feitas, _r.total, _r.funcionam > 0 ? _s.estimativaSemDificeis : _s.estimativaRestante)]),
      MomentoRotina.aMao => (
          tr('A verificar listas'),
          [
            _progresso(_s.feitas, _s.total, _s.estimativaRestante),
            tr('No fim podes enviar para Ver TV as que funcionam.'),
          ]),
      MomentoRotina.aMaoFeita => (
          _funcionamDaRonda() == 1
              ? tr('1 de {0} funciona', [_s.concluidas.length])
              : tr('{0} de {1} funcionam', [_funcionamDaRonda(), _s.concluidas.length]),
          [tr('Envia para Ver TV as que funcionam e já as podes ver.')]),
      MomentoRotina.emPausa => (
          tr('Em pausa enquanto vês'),
          [
            _porVerificar(_r.fase == FaseRotina.aVerificar ? _r.porVerificar : _s.total - _s.feitas),
          ]),
      MomentoRotina.interrompida => (
          tr('Parada: {0} de {1} verificadas', [_r.feitas, _r.total]),
          [
            if (_r.boasEmVerTv == 1) tr('1 funciona e está em Ver TV.'),
            if (_r.boasEmVerTv > 1) tr('{0} funcionam e estão em Ver TV.', [_r.boasEmVerTv]),
          ]),
      MomentoRotina.fim => (
          _r.boasEmVerTv == 0
              ? tr('Pronto: nenhuma certa, mas há inconclusivas')
              : _r.boasEmVerTv == 1
                  ? tr('Pronto: 1 lista a funcionar em Ver TV')
                  : tr('Pronto: {0} listas a funcionar em Ver TV', [_r.boasEmVerTv]),
          [_resumo(), if (_r.aInsistir) _aInsistir(_r.porVerificar)]),
      MomentoRotina.semNada => (
          _r.total == 0 ? tr('Nenhuma lista encontrada') : tr('Nenhuma lista funcionou'),
          [
            _r.total == 0
                ? tr('Experimenta outras fontes ou mais dias.')
                : tr('{0} não funcionam e {1} ficaram inconclusivas. Experimenta outras fontes ou mais dias.',
                    [_r.falharam, _r.inconclusivas]),
          ]),
    };
    final falhadas = _r.fontesFalhadas.length;
    return (
      titulo,
      [
        for (final l in linhas) if (l.isNotEmpty) (l, Tokens.texto2),
        for (final t in widget.tarefas.emCurso)
          (t.detalhe.isEmpty ? t.titulo : '${t.titulo} · ${t.detalhe}', Tokens.anelFoco),
        if (falhadas > 0 && !_r.aRepetir)
          (
            falhadas == 1
                ? tr('1 fonte falhou. Em Detalhes podes tentar outra vez.')
                : tr('{0} fontes falharam. Em Detalhes podes tentar outra vez.', [falhadas]),
            Tokens.aviso
          ),
        if (_r.erroEnvio case final e?) (tr('Não se conseguiu guardar em Ver TV: {0}', [e]), Tokens.mau),
      ],
    );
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

  String _boasAteAgora() {
    final n = _r.boasEmVerTv;
    if (n == 0) return _r.funcionam > 0 ? tr('A enviar as primeiras para Ver TV') : tr('Ainda nenhuma a funcionar');
    return n == 1 ? tr('1 já funciona e está em Ver TV') : tr('{0} já funcionam e estão em Ver TV', [n]);
  }

  static String _progresso(int feitas, int total, Duration? e) {
    final base = tr('{0} de {1} verificadas', [feitas, total]);
    return tr('{0}. Podes sair deste ecrã, continua sozinha.', [e == null ? base : '$base, ${textoEstimativa(e)}']);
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
      if (novas > 0) novas == 1 ? tr('1 é nova.') : tr('{0} são novas.', [novas]),
      if (inc > 0) inc == 1 ? tr('Há mais 1 inconclusiva.') : tr('Há mais {0} inconclusivas.', [inc]),
      if (mas > 0)
        mas == 1
            ? tr('1 das que já tinhas deixou de funcionar.')
            : tr('{0} das que já tinhas deixaram de funcionar.', [mas]),
    ].join(' ');
  }

  // ---------------------------------------------------------------- barra

  Widget? _barra(MomentoRotina m) => switch (m) {
        MomentoRotina.aProcurar => LinearProgressIndicator(
            minHeight: 8, value: _r.aLer.length < 2 ? null : _r.fonteAtual / _r.aLer.length),
        MomentoRotina.aVerificar || MomentoRotina.interrompida || MomentoRotina.fim => BarraEstados(
            funcionam: _r.funcionam, inconclusivas: _r.inconclusivas, falharam: _r.falharam, total: _r.total),
        MomentoRotina.emPausa when _r.fase == FaseRotina.aVerificar => BarraEstados(
            funcionam: _r.funcionam, inconclusivas: _r.inconclusivas, falharam: _r.falharam, total: _r.total),
        MomentoRotina.aMao || MomentoRotina.emPausa => _barraDaRonda(),
        MomentoRotina.aMaoFeita => _barraDaRonda(total: _s.concluidas.length),
        _ => null,
      };

  int _daRonda(EstadoLista e) => _s.concluidas.where((id) {
        final l = _s.colecao.porId(id);
        return l != null && estadoDe(l) == e;
      }).length;

  int _funcionamDaRonda() => _daRonda(EstadoLista.funciona);

  Widget _barraDaRonda({int? total}) => BarraEstados(
      funcionam: _funcionamDaRonda(),
      inconclusivas: _daRonda(EstadoLista.inconclusiva),
      falharam: _daRonda(EstadoLista.naoFunciona),
      total: total ?? _s.total);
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
