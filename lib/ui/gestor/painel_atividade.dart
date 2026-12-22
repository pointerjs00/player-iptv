import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart' show Lista;
import '../../gestor/motivos.dart';
import '../../gestor/rotina.dart';
import '../../importar/pesquisa_fontes.dart';
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import 'avisos_juntos.dart';
import 'linha_gestor.dart';
import 'placar.dart';
import 'textos_gestor.dart';
import '../../idioma/idioma.dart';

/// O resumo da última ronda do Gestor ("3 funcionam, 1 não · 2 inconclusivas"), ou null se
/// nenhuma lista chegou ao fim.
String? resumoVerificacao(ServicoVerificacao v) {
  final estados = [for (final id in v.concluidas) if (v.colecao.porId(id) != null) estadoDe(v.colecao.porId(id)!)];
  if (estados.isEmpty) return null;
  int n(EstadoLista e) => estados.where((x) => x == e).length;
  final inconclusivas = n(EstadoLista.inconclusiva);
  final boas = n(EstadoLista.funciona), mas = n(EstadoLista.naoFunciona);
  final base = boas == 1 ? tr('1 funciona, {0} não', [mas]) : tr('{0} funcionam, {1} não', [boas, mas]);
  return switch (inconclusivas) {
    0 => base,
    1 => '$base · ${tr('1 inconclusiva')}',
    _ => '$base · ${tr('{0} inconclusivas', [inconclusivas])}',
  };
}

/// Abre os «Detalhes» do Gestor por cima do ecrã: encostados à direita ou, no telemóvel, a subir de
/// baixo. Voltar fecha-os e o foco regressa ao botão que os abriu. Escolher um motivo, um servidor ou
/// uma fonte fecha-os e devolve o que se deve ver na lista.
Future<EscolhaDetalhes?> abrirPainelAtividade(BuildContext context,
    {required ServicoVerificacao servico, required ServicoTarefas tarefas, Rotina? rotina}) {
  final telemovel = ecraTelemovel(context);
  return showGeneralDialog<EscolhaDetalhes>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar os detalhes'),
    barrierColor: const Color(0xB305070C),
    transitionDuration: duracaoAnimada(context, Tokens.duracaoMedia),
    pageBuilder: (c, _, _) => Align(
      alignment: telemovel ? Alignment.bottomCenter : Alignment.centerRight,
      child: PainelAtividade(
          servico: servico, tarefas: tarefas, rotina: rotina, aoFechar: ([e]) => Navigator.of(c).pop(e)),
    ),
    transitionBuilder: (_, a, _, filho) => SlideTransition(
        position: Tween(begin: telemovel ? const Offset(0, 1) : const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped)),
        child: filho),
  );
}

/// O que se quer ver na lista do Gestor: as que falharam por [motivo], ou o que esta pesquisa der.
class EscolhaDetalhes {
  const EscolhaDetalhes.motivo(Motivo this.motivo) : pesquisa = null;
  const EscolhaDetalhes.pesquisa(String this.pesquisa) : motivo = null;
  final Motivo? motivo;
  final String? pesquisa;
}

/// O painel «Detalhes»: como estão as listas, o que se está a fazer agora, porque é que as outras não
/// deram, que servidores e fontes valem a pena, e o que acabou há pouco.
class PainelAtividade extends StatefulWidget {
  const PainelAtividade({super.key, required this.servico, required this.tarefas, this.rotina, this.aoFechar});

  final ServicoVerificacao servico;
  final ServicoTarefas tarefas;
  final Rotina? rotina;
  final void Function([EscolhaDetalhes? escolha])? aoFechar;

  @override
  State<PainelAtividade> createState() => _PainelAtividadeState();
}

class _PainelAtividadeState extends State<PainelAtividade> {
  /// As tarefas com o detalhe aberto.
  final _abertas = <String>{};
  final _rolar = ScrollController();
  late final _avisos = AvisosJuntos(Listenable.merge([widget.servico, widget.tarefas, ?widget.rotina]),
      () => widget.servico.colecao.listas.length > 60 ? const Duration(milliseconds: 150) : Duration.zero);

  @override
  void dispose() {
    _avisos.dispose();
    _rolar.dispose();
    super.dispose();
  }

  /// Com o comando, BAIXO e CIMA também mostram o que não tem onde pôr o foco.
  KeyEventResult _tecla(KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final baixo = e.logicalKey == LogicalKeyboardKey.arrowDown;
    if (!baixo && e.logicalKey != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
    final f = FocusManager.instance.primaryFocus;
    if (f != null && f.focusInDirection(baixo ? TraversalDirection.down : TraversalDirection.up)) {
      return KeyEventResult.handled;
    }
    if (_rolar.hasClients) {
      final p = _rolar.position;
      andarSuave(p, (p.pixels + (baixo ? 240 : -240)).clamp(0.0, p.maxScrollExtent));
    }
    return KeyEventResult.handled;
  }

  bool get _tv => ecraTv(context);
  TextStyle get _forte => TextStyle(fontSize: _tv ? 17 : 15, fontWeight: FontWeight.w500, height: 1.3, color: Tokens.texto);
  TextStyle get _fraco => TextStyle(fontSize: _tv ? 16 : 13.5, height: 1.35, color: Tokens.texto2);
  TextStyle get _numeros => _fraco.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  @override
  Widget build(BuildContext context) {
    final ecra = MediaQuery.sizeOf(context);
    final telemovel = ecraTelemovel(context);
    final largura = _tv ? 580.0 : 500.0;
    return SizedBox(
      width: telemovel || ecra.width < largura ? ecra.width : largura,
      height: telemovel ? ecra.height * .9 : double.infinity,
      child: Material(
        color: Tokens.superficie,
        clipBehavior: Clip.antiAlias,
        borderRadius: telemovel ? const BorderRadius.vertical(top: Radius.circular(26)) : null,
        child: SafeArea(
          top: !telemovel,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, e) => _tecla(e),
            child: ListenableBuilder(listenable: _avisos, builder: (context, _) => _tudo()),
          ),
        ),
      ),
    );
  }

  Widget _tudo() {
    final emCurso = widget.tarefas.emCurso, recentes = widget.tarefas.recentes;
    final s = widget.servico, r = widget.rotina;
    // a última ronda do Gestor (terminada ou parada) fica com o relatório
    final rondaAcabada = !s.ocupado && s.fimRonda != null;
    final aLer = r != null && (r.fase == FaseRotina.aProcurar || r.aRepetir);
    final falhadas = aLer ? const <ResultadoFonte>[] : r?.fontesFalhadas ?? const <ResultadoFonte>[];
    final aDecorrer = emCurso.length + (s.ocupado ? 1 : 0) + (aLer ? 1 : 0);
    final terminadas = recentes.length + (rondaAcabada ? 1 : 0);
    final listas = s.colecao.listas;
    final todas = GrupoGestor('', listas, s.passos);
    final motivos = contarMotivos(listas);
    final servidores = _servidores(listas);
    final fontes = _fontes(listas);
    final seccoes = [
      if (todas.verificadas > 0) _resumo(todas),
      if (aLer) _seccao(tr('A procurar listas'), _aLerFontes(r)),
      if (s.ocupado) _seccao(tr('Agora'), _agora()),
      if (emCurso.isNotEmpty) _seccao(tr('Também a decorrer'), [for (final t in emCurso) _tarefa(t)]),
      if (motivos.isNotEmpty) _seccao(tr('Porque não deram'), _motivos(motivos)),
      if (servidores.length > 1) _seccao(tr('Servidores'), _servidoresUi(servidores)),
      if (fontes.isNotEmpty || falhadas.isNotEmpty) _seccao(tr('Fontes'), _fontesUi(fontes, falhadas)),
      if (rondaAcabada || recentes.isNotEmpty)
        _seccao(tr('Antes disto'), [if (rondaAcabada) _relatorio(), for (final t in recentes) _tarefa(t)]),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, Tokens.e12, Tokens.e12, Tokens.e8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Detalhes'),
                  style: TextStyle(
                      fontFamily: Tokens.letraTitulos,
                      fontSize: _tv ? 26 : 22,
                      fontWeight: FontWeight.w600,
                      color: Tokens.texto)),
              Semantics(
                liveRegion: true,
                child: Text(tr('{0} a decorrer · {1} terminadas', [aDecorrer, terminadas]), style: _fraco),
              ),
            ]),
          ),
          IconButton(
            autofocus: true,
            tooltip: tr('Fechar'),
            onPressed: () => widget.aoFechar?.call(),
            icon: const Icon(Icons.close),
          ),
        ]),
      ),
      Expanded(
        child: ListView(controller: _rolar, padding: const EdgeInsets.fromLTRB(22, 0, 22, Tokens.e24), children: [
          for (final (i, x) in seccoes.indexed) ...[
            if (i > 0) const Divider(height: 1, color: Tokens.bordaVidro),
            Padding(padding: EdgeInsets.fromLTRB(0, i == 0 ? Tokens.e8 : Tokens.e16, 0, Tokens.e16), child: x),
          ],
          if (seccoes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Tokens.e24),
              child: Text(tr('Nada a decorrer.'), style: _fraco),
            ),
          Text(tr('Podes fechar isto e continuar a usar a app: tudo segue sozinho e avisa quando termina.'),
              style: _fraco),
        ]),
      ),
    ]);
  }

  Widget _seccao(String titulo, List<Widget> corpo) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Text(titulo,
              style: TextStyle(
                  fontFamily: Tokens.letraTitulos,
                  fontSize: _tv ? 21 : 17,
                  fontWeight: FontWeight.w600,
                  color: Tokens.texto)),
        ),
        const SizedBox(height: Tokens.e8),
        ...corpo,
      ]);

  /// «48 de 83 verificadas funcionam», com a barra.
  Widget _resumo(GrupoGestor g) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text('${g.funcionam}',
              key: const Key('detalhes-boas'),
              style: TextStyle(
                  fontFamily: Tokens.letraTitulos,
                  fontSize: _tv ? 56 : 48,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: Tokens.ok,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(width: Tokens.e12),
          Expanded(
            child: Text(
                g.funcionam == 1
                    ? tr('de {0} verificadas funciona', [g.verificadas])
                    : tr('de {0} verificadas funcionam', [g.verificadas]),
                style: _fraco.copyWith(fontSize: _tv ? 18 : 15)),
          ),
        ]),
        const SizedBox(height: 10),
        BarraEstados(
            funcionam: g.funcionam,
            inconclusivas: g.inconclusivas,
            falharam: g.falharam,
            total: g.listas.length,
            altura: 10),
      ]);

  /// Uma linha que leva à lista do Gestor.
  Widget _escolher(EscolhaDetalhes e, Widget filho, {Key? key}) => RealceFoco(
        key: key,
        raio: Tokens.raioCampo,
        construir: (_, aoMudarFoco) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Tokens.raioCampo),
            onFocusChange: aoMudarFoco,
            onTap: () => widget.aoFechar?.call(e),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Tokens.e8, horizontal: Tokens.e4), child: filho),
            ),
          ),
        ),
      );

  List<Widget> _motivos(List<(Motivo, int)> motivos) => [
        for (final (m, n) in motivos)
          _escolher(
            EscolhaDetalhes.motivo(m),
            key: ValueKey('motivo-${m.name}'),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(m.texto, style: _forte)),
                Text('$n',
                    style: _forte.copyWith(
                        fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: 6),
              AnimatedFractionallySizedBox(
                duration: duracaoAnimada(context, Tokens.duracaoLenta),
                curve: Tokens.curva,
                alignment: Alignment.centerLeft,
                widthFactor: (n / motivos.first.$2).clamp(.02, 1.0),
                child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                        color: Tokens.aviso.withValues(alpha: .75), borderRadius: BorderRadius.circular(3))),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e4),
          child: Text(tr('Escolhe um motivo para ver essas listas.'), style: _fraco),
        ),
      ];

  /// Os servidores já verificados, os que mais valem a pena primeiro.
  List<GrupoGestor> _servidores(List<Lista> listas) {
    final de = <String, List<Lista>>{};
    for (final l in listas) {
      (de[servidorDe(l)] ??= []).add(l);
    }
    final v = [for (final e in de.entries) GrupoGestor(e.key, e.value, const {})]
      ..removeWhere((g) => g.verificadas == 0);
    double parte(GrupoGestor g) => g.funcionam / g.verificadas;
    return v
      ..sort((a, b) {
        final p = parte(b).compareTo(parte(a));
        if (p != 0) return p;
        // entre os que nunca dão, no fim o que gastou mais tentativas
        return a.funcionam == 0 ? a.verificadas.compareTo(b.verificadas) : b.funcionam.compareTo(a.funcionam);
      });
  }

  List<Widget> _servidoresUi(List<GrupoGestor> v) {
    const pontas = 3;
    final corta = v.length > 2 * pontas + 1;
    Widget um(GrupoGestor g) => _escolher(
          EscolhaDetalhes.pesquisa(g.servidor),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(g.servidor, maxLines: 1, overflow: TextOverflow.ellipsis, style: _forte)),
              const SizedBox(width: Tokens.e12),
              Text(tr('{0} de {1}', [g.funcionam, g.verificadas]), style: _numeros),
            ]),
            const SizedBox(height: 6),
            BarraEstados(
                funcionam: g.funcionam,
                inconclusivas: g.inconclusivas,
                falharam: g.falharam,
                total: g.listas.length,
                altura: 6),
          ]),
        );
    return [
      for (final g in corta ? v.take(pontas) : v) um(g),
      if (corta) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Tokens.e8, horizontal: Tokens.e4),
          child: Text(tr('Mais {0} pelo meio', [v.length - 2 * pontas]), style: _fraco),
        ),
        for (final g in v.skip(v.length - pontas)) um(g),
      ],
    ];
  }

  /// De onde vieram as listas: quantas e quantas funcionam.
  List<GrupoGestor> _fontes(List<Lista> listas) {
    final de = <String, List<Lista>>{};
    for (final l in listas) {
      final n = nomeOrigem(l.origem);
      if (n.isNotEmpty) (de[n] ??= []).add(l);
    }
    return [for (final e in de.entries) GrupoGestor(e.key, e.value, const {})]
      ..sort((a, b) => b.funcionam.compareTo(a.funcionam));
  }

  List<Widget> _fontesUi(List<GrupoGestor> fontes, List<ResultadoFonte> falhadas) => [
        for (final f in falhadas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: Tokens.e4),
            child: Row(children: [
              const Icon(Icons.error_outline_rounded, size: 20, color: Tokens.aviso),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.fonte.nome, style: _forte.copyWith(color: Tokens.aviso)),
                  if (f.aviso case final a?) Text(a, style: _fraco),
                ]),
              ),
            ]),
          ),
        if (falhadas.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                key: const Key('repetir-fontes'),
                onPressed: () => unawaited(widget.rotina!.repetirFalhadas()),
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: Text(tr('Tentar outra vez'))),
          ),
        for (final g in fontes)
          _escolher(
            EscolhaDetalhes.pesquisa(g.servidor),
            Row(children: [
              Expanded(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g.servidor, maxLines: 1, overflow: TextOverflow.ellipsis, style: _forte),
                  Text(nListas(g.listas.length), style: _fraco),
                ]),
              ),
              const SizedBox(width: Tokens.e12),
              Text(
                  g.verificadas == 0
                      ? tr('Por verificar')
                      : g.funcionam == 1
                          ? tr('1 funciona')
                          : tr('{0} funcionam', [g.funcionam]),
                  style: _fraco.copyWith(color: g.funcionam > 0 ? Tokens.ok : null)),
            ]),
          ),
      ];

  /// A rotina está a ler as fontes.
  List<Widget> _aLerFontes(Rotina r) {
    final i = r.fonteAtual, n = r.aLer.length;
    return [
      LinearProgressIndicator(value: n < 2 ? null : i / n, minHeight: 6, borderRadius: BorderRadius.circular(3)),
      const SizedBox(height: Tokens.e8),
      for (final (j, f) in r.aLer.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Icon(j < i ? Icons.check_rounded : j == i ? Icons.autorenew_rounded : Icons.schedule_rounded,
                size: 18, color: j == i ? Tokens.anelFoco : Tokens.texto2),
            const SizedBox(width: Tokens.e8),
            Expanded(
              child: Text(f.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: j == i ? _forte : _fraco),
            ),
          ]),
        ),
      if (r.aLerFontes) _botoes([TextButton(onPressed: r.parar, child: Text(tr('Parar')))]),
    ];
  }

  Widget _botoes(List<Widget> b) => Align(alignment: Alignment.centerLeft, child: Wrap(spacing: Tokens.e8, children: b));

  /// A verificação: quantas já se viram, cada lista que está a ser vista agora e quantas esperam.
  List<Widget> _agora() {
    final s = widget.servico;
    final aVer = [
      for (final e in s.passos.entries)
        if (!passoEmEspera(e.value)) if (s.colecao.porId(e.key) case final l?) (l, e.value),
    ];
    final espera = s.passos.length - aVer.length;
    final falta = s.estimativaRestante;
    return [
      Text(
          [
            if (s.emPausa) tr('Em pausa enquanto vês'),
            tr('{0} de {1} verificadas', [s.feitas, s.total]),
            if (falta != null) textoEstimativa(falta),
          ].join(', '),
          style: _fraco),
      const SizedBox(height: Tokens.e4),
      for (final (l, passo) in aVer)
        Padding(
          key: ValueKey('agora-${l.id}'),
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: Tokens.e4),
          child: Row(children: [
            _Etapas(etapaDoPasso(passo)),
            const SizedBox(width: Tokens.e12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nomeNoGestor(l), maxLines: 1, overflow: TextOverflow.ellipsis, style: _forte),
                Text(textoEtapa(etapaDoPasso(passo)), maxLines: 1, overflow: TextOverflow.ellipsis, style: _fraco),
              ]),
            ),
            IconButton(
              tooltip: tr('Cancelar esta verificação'),
              onPressed: () => s.cancelar(l.id),
              color: Tokens.texto2,
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ]),
        ),
      if (espera > 0)
        Padding(
          padding: const EdgeInsets.only(top: Tokens.e4),
          child: Text(espera == 1 ? tr('Mais 1 à espera') : tr('Mais {0} à espera', [espera]), style: _fraco),
        ),
      _botoes([TextButton(onPressed: s.parar, child: Text(tr('Parar')))]),
    ];
  }

  Widget _acabado(String titulo, IconData icone, Color cor, String texto,
          {List<Widget> mais = const [], int? linhas = 2}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: Tokens.e4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icone, size: 18, color: cor)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo, style: _forte),
                if (texto.isNotEmpty)
                  Text(texto,
                      maxLines: linhas,
                      overflow: linhas == null ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: _fraco),
              ]),
            ),
          ]),
          ...mais,
        ]),
      );

  /// A última ronda acabou (ou foi parada): o resumo.
  Widget _relatorio() {
    final s = widget.servico, f = s.fimRonda!;
    final hora = '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
    return _acabado(
        tr('Verificação das listas'),
        s.parada ? Icons.stop_circle_outlined : Icons.check_circle_outline,
        s.parada ? Tokens.texto2 : Tokens.ok,
        '${tr('{0} às {1}', [s.parada ? tr('Parada') : tr('Terminada'), hora])}. '
        '${resumoVerificacao(s) ?? tr('Nenhuma lista chegou ao fim.')}');
  }

  Widget _tarefa(Tarefa t) {
    final aDecorrer = t.estado == EstadoTarefa.aDecorrer;
    final aberta = _abertas.contains(t.id);
    final botoes = [
      if (!aDecorrer)
        TextButton(
          onPressed: () => setState(() => aberta ? _abertas.remove(t.id) : _abertas.add(t.id)),
          child: Text(aberta ? tr('Fechar detalhe') : tr('Ver detalhe')),
        ),
      if (aDecorrer && t.cancelavel)
        TextButton(onPressed: () => widget.tarefas.cancelar(t.id), child: Text(tr('Parar'))),
      if (t.estado == EstadoTarefa.falhou && t.repetir != null)
        TextButton(onPressed: () => t.repetir!(), child: Text(tr('Tentar de novo'))),
    ];
    if (aDecorrer) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: Tokens.e4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.titulo, style: _forte),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: t.progresso, minHeight: 6, borderRadius: BorderRadius.circular(3)),
          const SizedBox(height: Tokens.e4),
          Text(t.detalhe.isEmpty ? tr('A decorrer…') : t.detalhe, style: _fraco),
          if (botoes.isNotEmpty) _botoes(botoes),
        ]),
      );
    }
    final (icone, cor, estado) = switch (t.estado) {
      EstadoTarefa.terminada => (Icons.check_circle_outline, Tokens.ok, tr('Terminada')),
      EstadoTarefa.falhou => (Icons.error_outline, Tokens.mau, tr('Falhou')),
      _ => (Icons.cancel_outlined, Tokens.texto2, tr('Cancelada')),
    };
    return _acabado(
        t.titulo,
        icone,
        cor,
        [
          '$estado. ${t.resultado ?? ''}'.trim(),
          if (aberta && t.fim != null) tr('Durou {0}', [_duracao(t.fim!.difference(t.inicio))]),
        ].join('\n'),
        linhas: aberta ? null : 2,
        mais: [_botoes(botoes)]);
  }

  static String _duracao(Duration d) => d.inSeconds < 60 ? '${d.inSeconds} s' : '${d.inMinutes} min ${d.inSeconds % 60} s';
}

/// Em que etapa vai uma lista: três traços, os feitos cheios.
class _Etapas extends StatelessWidget {
  const _Etapas(this.etapa);
  final int etapa;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: 54,
          child: Row(children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: AnimatedContainer(
                  duration: duracaoAnimada(context),
                  height: 8,
                  decoration: BoxDecoration(
                    color: i < etapa
                        ? Tokens.anelFoco
                        : i == etapa
                            ? Tokens.anelFoco.withValues(alpha: .55)
                            : Tokens.vidroForte,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
}
