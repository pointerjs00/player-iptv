import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../gestor/rotina.dart';
import '../../importar/pesquisa_fontes.dart';
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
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

/// Abre os «Detalhes» do Gestor por cima do ecrã, encostados à direita. Voltar fecha-os e o foco
/// regressa ao botão que os abriu.
Future<void> abrirPainelAtividade(BuildContext context,
        {required ServicoVerificacao servico, required ServicoTarefas tarefas, Rotina? rotina}) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr('Fechar os detalhes'),
      barrierColor: const Color(0xB305070C),
      transitionDuration: duracaoAnimada(context, Tokens.duracaoMedia),
      pageBuilder: (c, _, _) => Align(
        alignment: Alignment.centerRight,
        child: PainelAtividade(
            servico: servico, tarefas: tarefas, rotina: rotina, aoFechar: () => Navigator.of(c).pop()),
      ),
      transitionBuilder: (_, a, _, filho) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Tokens.curva, reverseCurve: Tokens.curvaSaida.flipped)),
          child: filho),
    );

/// O painel «Detalhes»: as fontes que falharam (com «Tentar outra vez»), a verificação com cada lista
/// que está a ser vista agora, as tarefas, e o que acabou há pouco.
class PainelAtividade extends StatefulWidget {
  const PainelAtividade({super.key, required this.servico, required this.tarefas, this.rotina, this.aoFechar});

  final ServicoVerificacao servico;
  final ServicoTarefas tarefas;
  final Rotina? rotina;
  final VoidCallback? aoFechar;

  @override
  State<PainelAtividade> createState() => _PainelAtividadeState();
}

class _PainelAtividadeState extends State<PainelAtividade> {
  /// As tarefas com o detalhe aberto.
  final _abertas = <String>{};

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return SizedBox(
      width: largura < 460 ? largura : 420,
      height: double.infinity,
      child: Material(
        color: Tokens.superficie,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.servico, widget.tarefas, ?widget.rotina]),
            builder: (context, _) {
              final emCurso = widget.tarefas.emCurso;
              final recentes = widget.tarefas.recentes;
              final s = widget.servico;
              // a última ronda do Gestor (terminada ou parada) fica com o relatório
              final rondaAcabada = !s.ocupado && s.fimRonda != null;
              final r = widget.rotina;
              final aLer = r != null && (r.fase == FaseRotina.aProcurar || r.aRepetir);
              final falhadas = aLer ? const <ResultadoFonte>[] : r?.fontesFalhadas ?? const <ResultadoFonte>[];
              final aDecorrer = emCurso.length + (s.ocupado ? 1 : 0) + (aLer ? 1 : 0);
              final terminadas = recentes.length + (rondaAcabada ? 1 : 0);
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Tokens.e16, Tokens.e16, Tokens.e8, Tokens.e8),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('Detalhes'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Tokens.texto)),
                        Semantics(
                          liveRegion: true,
                          child: Text(tr('{0} a decorrer · {1} terminadas', [aDecorrer, terminadas]),
                              style: const TextStyle(fontSize: 13, color: Tokens.texto2)),
                        ),
                      ]),
                    ),
                    IconButton(
                      autofocus: true,
                      tooltip: tr('Fechar'),
                      onPressed: widget.aoFechar,
                      icon: const Icon(Icons.close),
                    ),
                  ]),
                ),
                Expanded(
                  child: ListView(padding: const EdgeInsets.symmetric(horizontal: Tokens.e16), children: [
                    if (aLer) _cartaoFontes(r),
                    if (falhadas.isNotEmpty) _cartaoFalhadas(r!, falhadas),
                    if (s.ocupado) _cartaoVerificacao(),
                    for (final t in emCurso) _cartaoTarefa(t),
                    if (rondaAcabada) _cartaoRelatorio(),
                    for (final t in recentes) _cartaoTarefa(t),
                    if (aDecorrer == 0 && terminadas == 0 && falhadas.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: Tokens.e24),
                        child: Text(tr('Nada a decorrer.'), style: TextStyle(color: Tokens.texto2)),
                      ),
                  ]),
                ),
                Padding(
                  padding: EdgeInsets.all(Tokens.e16),
                  child: Text(tr('Podes fechar isto e continuar a usar a app: tudo segue sozinho e avisa quando termina.'),
                      style: TextStyle(fontSize: 12, color: Tokens.texto2)),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _cartao(String titulo, List<Widget> corpo, List<Widget> botoes) => Container(
        margin: const EdgeInsets.only(bottom: Tokens.e12),
        padding: const EdgeInsets.all(Tokens.e12),
        decoration: BoxDecoration(
          color: Tokens.superficie2,
          borderRadius: BorderRadius.circular(Tokens.raioBotao),
          border: Border.all(color: Tokens.bordaVidro),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600, color: Tokens.texto)),
          const SizedBox(height: Tokens.e8),
          ...corpo,
          if (botoes.isNotEmpty) Wrap(spacing: Tokens.e8, children: botoes),
        ]),
      );

  /// A rotina está a ler as fontes.
  Widget _cartaoFontes(Rotina r) {
    final i = r.fonteAtual, n = r.aLer.length;
    return _cartao(tr('A procurar listas'), [
      LinearProgressIndicator(value: n < 2 ? null : i / n, minHeight: 6),
      const SizedBox(height: Tokens.e8),
      for (final (j, f) in r.aLer.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Icon(j < i ? Icons.check_rounded : j == i ? Icons.autorenew_rounded : Icons.schedule_rounded,
                size: 16, color: j == i ? Tokens.anelFoco : Tokens.texto2),
            const SizedBox(width: Tokens.e8),
            Expanded(
              child: Text(f.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: j == i ? Tokens.texto : Tokens.texto2)),
            ),
          ]),
        ),
    ], [
      if (r.fase == FaseRotina.aProcurar) TextButton(onPressed: r.parar, child: Text(tr('Parar'))),
    ]);
  }

  Widget _cartaoFalhadas(Rotina r, List<ResultadoFonte> falhadas) => _cartao(
        falhadas.length == 1 ? tr('1 fonte falhou') : tr('{0} fontes falharam', [falhadas.length]),
        [
          for (final f in falhadas)
            Padding(
              padding: const EdgeInsets.only(bottom: Tokens.e8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.fonte.nome, style: const TextStyle(color: Tokens.texto)),
                if (f.aviso case final a?)
                  Text(a, style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
              ]),
            ),
        ],
        [
          TextButton.icon(
              key: const Key('repetir-fontes'),
              onPressed: () => unawaited(r.repetirFalhadas()),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text(tr('Tentar outra vez'))),
        ],
      );

  /// A verificação: o progresso, cada lista que está a ser vista agora e quantas esperam.
  Widget _cartaoVerificacao() {
    final s = widget.servico;
    final aVer = [
      for (final e in s.passos.entries)
        if (!passoEmEspera(e.value)) if (s.colecao.porId(e.key) case final l?) (l, e.value),
    ];
    final espera = s.passos.length - aVer.length;
    final falta = s.estimativaRestante;
    return _cartao(
      tr('Verificação das listas'),
      [
        LinearProgressIndicator(value: s.total == 0 ? null : s.feitas / s.total, minHeight: 6),
        const SizedBox(height: Tokens.e4),
        Text(
            [
              if (s.emPausa) tr('Em pausa enquanto vês'),
              tr('{0} de {1} verificadas', [s.feitas, s.total]),
              if (falta != null) textoEstimativa(falta),
            ].join(' · '),
            style: const TextStyle(color: Tokens.texto2)),
        const SizedBox(height: Tokens.e8),
        for (final (l, passo) in aVer)
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nomeNoGestor(l),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Tokens.texto)),
                Text([textoPasso(passo), detalhePasso(passo)].where((t) => t.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Tokens.texto2, fontSize: 13)),
              ]),
            ),
            IconButton(
              tooltip: tr('Cancelar esta verificação'),
              onPressed: () => s.cancelar(l.id),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ]),
        if (espera > 0)
          Text(espera == 1 ? tr('Mais 1 à espera') : tr('Mais {0} à espera', [espera]),
              style: const TextStyle(color: Tokens.texto2)),
      ],
      [TextButton(onPressed: s.parar, child: Text(tr('Parar')))],
    );
  }

  /// A última ronda acabou (ou foi parada): o resumo.
  Widget _cartaoRelatorio() {
    final s = widget.servico;
    final resumo = resumoVerificacao(s);
    final f = s.fimRonda!;
    final hora = '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
    return _cartao(
      tr('Verificação das listas'),
      [
        Row(children: [
          Icon(s.parada ? Icons.stop_circle_outlined : Icons.check_circle_outline,
              size: 16, color: s.parada ? Tokens.texto2 : Tokens.ok),
          const SizedBox(width: Tokens.e8),
          Expanded(
            child: Text(tr('{0} às {1}', [s.parada ? tr('Parada') : tr('Terminada'), hora]),
                style: const TextStyle(color: Tokens.texto)),
          ),
        ]),
        const SizedBox(height: Tokens.e4),
        Text(resumo ?? tr('Nenhuma lista chegou ao fim.'), style: const TextStyle(color: Tokens.texto2)),
      ],
      const [],
    );
  }

  Widget _cartaoTarefa(Tarefa t) {
    final aDecorrer = t.estado == EstadoTarefa.aDecorrer;
    final aberta = _abertas.contains(t.id);
    final corpo = <Widget>[
      if (aDecorrer) ...[
        LinearProgressIndicator(value: t.progresso, minHeight: 6),
        const SizedBox(height: Tokens.e4),
        Text(t.detalhe.isEmpty ? tr('A decorrer…') : t.detalhe, style: const TextStyle(color: Tokens.texto2)),
      ] else ...[
        Row(children: [
          Icon(
            switch (t.estado) {
              EstadoTarefa.terminada => Icons.check_circle_outline,
              EstadoTarefa.falhou => Icons.error_outline,
              _ => Icons.cancel_outlined,
            },
            size: 16,
            color: switch (t.estado) {
              EstadoTarefa.terminada => Tokens.ok,
              EstadoTarefa.falhou => Tokens.mau,
              _ => Tokens.texto2,
            },
          ),
          const SizedBox(width: Tokens.e8),
          Expanded(
            child: Text(
              switch (t.estado) {
                EstadoTarefa.terminada => tr('Terminada'),
                EstadoTarefa.falhou => tr('Falhou'),
                _ => tr('Cancelada'),
              },
              style: const TextStyle(color: Tokens.texto),
            ),
          ),
        ]),
        const SizedBox(height: Tokens.e4),
        Text(t.resultado ?? '',
            maxLines: aberta ? null : 2,
            overflow: aberta ? TextOverflow.visible : TextOverflow.ellipsis,
            style: const TextStyle(color: Tokens.texto2)),
      ],
      if (aberta && t.fim != null) ...[
        const SizedBox(height: Tokens.e4),
        Text(tr('Durou {0}', [_duracao(t.fim!.difference(t.inicio))]), style: const TextStyle(color: Tokens.texto2, fontSize: 12)),
      ],
    ];
    return _cartao(t.titulo, corpo, [
      TextButton(
        onPressed: () => setState(() => aberta ? _abertas.remove(t.id) : _abertas.add(t.id)),
        child: Text(tr('Ver detalhe')),
      ),
      if (aDecorrer && t.cancelavel)
        TextButton(onPressed: () => widget.tarefas.cancelar(t.id), child: Text(tr('Parar'))),
      if (t.estado == EstadoTarefa.falhou && t.repetir != null)
        TextButton(onPressed: () => t.repetir!(), child: Text(tr('Tentar de novo'))),
    ]);
  }

  static String _duracao(Duration d) => d.inSeconds < 60 ? '${d.inSeconds} s' : '${d.inMinutes} min ${d.inSeconds % 60} s';
}
