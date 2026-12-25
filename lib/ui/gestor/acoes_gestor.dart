/// O que se faz às listas do Gestor: verificar, enviar para Ver TV, guardar em ficheiro, remover, e
/// tirar de Ver TV as que falharam. Tudo o que demora corre como tarefa, sem prender o ecrã.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/area_gestor.dart';
import '../../dados/biblioteca.dart';
import '../../dados/guardar_ficheiro.dart';
import '../../dados/preferencias.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../modelo/conta.dart';
import '../../rede/http.dart';
import '../../tarefas/servico_tarefas.dart';
import '../../verificar/exportar.dart';
import '../../verificar/servico.dart';
import '../design/design.dart';
import '../design/mensagens.dart';
import '../tema.dart' show botaoPerigo;
import '../poupanca_dados.dart';
import '../principal/tela_principal.dart';
import '../verificar/dialogos_gestor.dart';
import 'textos_gestor.dart';

/// Guarda um ficheiro exportado: no telemóvel e no Windows escolhe-se a pasta ("Guardar como");
/// na TV vai para Transferências.
Future<ResultadoGuardar> guardarNoAparelho(String nome, Uint8List bytes, String mimeType) =>
    guardarFicheiro(nome, bytes, mimeType, tv: EcraTv.nativo);

typedef GuardarFicheiro = Future<ResultadoGuardar> Function(String nome, Uint8List bytes, String mimeType);

/// Uma falha de uma tarefa, com a mensagem já pronta para mostrar.
class ErroTarefa implements Exception {
  const ErroTarefa(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class AcoesGestor {
  AcoesGestor({required this.biblioteca, required this.area, required this.servico, required this.tarefas,
      required this.rotina, Preferencias? preferencias, this.guardar = guardarNoAparelho})
      : _prefs = preferencias;

  /// As listas de Ver TV.
  final Biblioteca biblioteca;
  final AreaGestor area;
  final ServicoVerificacao servico;
  final ServicoTarefas tarefas;
  final Rotina rotina;
  final Preferencias? _prefs;
  final GuardarFicheiro guardar;

  Preferencias get preferencias => _prefs ?? Preferencias.atual;

  /// As listas como estão agora no Gestor (as que saíram ficam de fora).
  List<Lista> _atuais(Iterable<Lista> listas) => [for (final l in listas) ?area.porId(l.id)];

  static void _aviso(BuildContext context, String t, {MensagemTipo tipo = MensagemTipo.info}) {
    if (context.mounted) mostrarMensagem(context, t, tipo: tipo);
  }

  /// Juntam-se à fila, mesmo a meio de uma verificação.
  Future<void> verificar(BuildContext context, List<Lista> listas) async {
    final novas = [for (final l in _atuais(listas)) if (!servico.aVerificar(l.id)) l];
    if (novas.isEmpty) {
      return _aviso(context, listas.length == 1 ? tr('A lista já está na fila.') : tr('As listas já estão na fila.'));
    }
    if (!await PoupancaDados.atual.autorizar(context, AcaoDados.verificacao, quantas: novas.length)) return;
    rotina.verificarPedidas(novas);
  }

  /// As que estão a ser verificadas ficam de fora (a mensagem final diz quantas são). A janela
  /// só pergunta o que acontece às que já lá estão; depois corre como tarefa.
  Future<void> enviar(BuildContext context, List<Lista> listas) async {
    (List<Lista>, int) ponto() {
      final ls = _atuais(listas);
      return ([for (final l in ls) if (!servico.aVerificar(l.id)) l], ls.where((l) => servico.aVerificar(l.id)).length);
    }

    final (prontas, emCurso) = ponto();
    if (prontas.isEmpty) return _aviso(context, tr('Ainda estão a ser verificadas. Espera pelo resultado para as enviar.'));
    final falham = prontas.where((l) => estadoDe(l) == EstadoLista.naoFunciona).length;
    // Ver TV vazio e todas a funcionar (ou por saber): não há nada a escolher
    if (biblioteca.listas.isEmpty && falham == 0) return enviarJa(context, prontas, aDecorrer: emCurso);
    final tirar = await perguntarEnvio(context, enviar: prontas, emVerTv: biblioteca.listas);
    if (tirar == null || !context.mounted) return;
    // o estado pode ter mudado com a janela aberta: conta-se de novo
    final (enviar, aDecorrer) = ponto();
    if (enviar.isEmpty) return _aviso(context, tr('Já não há listas para enviar.'));
    enviarJa(context, enviar, tirar: tirar, aDecorrer: aDecorrer);
  }

  /// `tirar`: as (ids) que saem de Ver TV no mesmo passo; saindo alguma, o aviso final deixa desfazer.
  void enviarJa(BuildContext context, List<Lista> listas, {Set<String> tirar = const {}, int aDecorrer = 0}) {
    final n = listas.length;
    late final Tarefa tarefa;
    tarefa = tarefas.iniciar(
      tr('Enviar {0} para Ver TV', [nListas(n)]),
      (p) async {
        final ResumoEnvio r;
        try {
          r = await biblioteca.receber(listas, ModoEnvio.adicionar, tirar: tirar, canaisDe: area.canaisGuardados);
        } catch (e) {
          throw ErroTarefa(tr('Não foi possível enviar ({0}). As listas de Ver TV não mudaram.', [descreverErro(e)]));
        }
        if (r.removidas > 0) {
          tarefa
            ..rotuloAcao = tr('Desfazer')
            ..acaoUtil = null
            ..aoAcao = () => unawaited(r.desfazer!().catchError((_) {}));
        }
        return textoResultadoEnvio(n, r, aDecorrer: aDecorrer);
      },
      rotuloAcao: tr('Ir para Ver TV'),
      // já em Ver TV, a ação não leva a lado nenhum
      acaoUtil: () =>
          context.mounted && context.getInheritedWidgetOfExactType<SeccaoAtual>()?.seccao != Seccao.verTv,
      aoAcao: () {
        if (context.mounted) TelaPrincipal.irPara(context, Seccao.verTv);
      },
      // Ver TV muda de uma vez: não há meio envio para parar
      cancelavel: false,
    );
  }

  /// A escolha do formato faz-se antes; depois o ficheiro é guardado numa tarefa (a janela "Guardar
  /// como" do sistema é a única espera). Se falhar, "Tentar de novo" volta a perguntar onde.
  Future<void> exportar(BuildContext context, List<Lista> marcadas) async {
    final listas = _atuais(marcadas);
    final n = listas.length;
    if (n == 0) return;
    final formato = await perguntarExportacao(context, n);
    if (formato == null || !context.mounted) return;
    final String nome, mime, texto;
    final Uint8List bytes;
    if (formato == 'json') {
      (nome, mime, texto) = (
        'Accounts.json',
        'application/json',
        n == 1 ? tr('1 lista guardada.') : tr('{0} listas guardadas.', [n]),
      );
      bytes = exportarAccountsJson(listas);
    } else {
      final (zip, ignoradas) = exportarZipIni(listas);
      if (zip == null) return _aviso(context, tr('Nenhuma destas listas é Stalker (portal + MAC).'));
      (nome, mime, bytes) = ('listas_stalker.zip', 'application/zip', zip);
      texto = tr('Listas guardadas.{0}',
          [ignoradas > 0 ? tr(' {0} sem MAC (Xtream/M3U) ficaram de fora.', [ignoradas]) : '']);
    }
    void lancar() {
      tarefas.iniciar(
        tr('Guardar {0} em ficheiro', [nListas(n)]),
        (p) async {
          final ResultadoGuardar r;
          // a partir daqui o ficheiro está a ser gravado: já não se pode parar
          p.naoCancelavel();
          try {
            r = await guardar(nome, bytes, mime);
          } on ErroGuardar catch (e) {
            throw ErroTarefa(e.mensagem);
          } catch (e) {
            throw ErroTarefa(mensagemErroGuardar(e));
          }
          return r.cancelado ? tr('Não se guardou nada.') : tr('{0} Estão em {1}', [texto, r.destino]);
        },
        repetir: () async => lancar(),
      );
    }

    lancar();
  }

  /// Pede confirmação; as que estão a ser verificadas têm a verificação cancelada (só essas). true =
  /// removeu.
  Future<bool> remover(BuildContext context, List<Lista> listas) async {
    if (listas.isEmpty) return false;
    final chaves = {for (final l in listas) chave(l.conta)};
    final emVerTv = [for (final l in biblioteca.listas) if (chaves.contains(chave(l.conta))) l.id];
    final tambem = await abrirJanela<bool>(
        context,
        (_) => _JanelaRemover(
            n: listas.length,
            aVerificar: listas.where((l) => servico.aVerificar(l.id)).length,
            emVerTv: emVerTv.length));
    if (tambem == null) return false;
    // o estado pode ter mudado enquanto a janela estava aberta
    for (final l in listas) {
      if (servico.aVerificar(l.id)) servico.cancelar(l.id);
    }
    try {
      await area.remover([for (final l in listas) l.id]);
    } catch (e) {
      if (context.mounted) _aviso(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
    }
    if (tambem && context.mounted) await tirarDeVerTv(context, emVerTv);
    return true;
  }

  /// Tira de Ver TV, com «Desfazer».
  Future<void> tirarDeVerTv(BuildContext context, List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      final desfazer = await biblioteca.tirar(ids);
      if (!context.mounted) return;
      mostrarMensagem(
          context, ids.length == 1 ? tr('1 lista saiu de Ver TV') : tr('{0} listas saíram de Ver TV', [ids.length]),
          acao: tr('Desfazer'), aoAcao: () => unawaited(desfazer().catchError((_) {})));
    } catch (e) {
      if (context.mounted) _aviso(context, tr('Não foi possível guardar ({0}).', [descreverErro(e)]), tipo: MensagemTipo.erro);
    }
  }

  /// «Tirar as que falharam»: escolhem-se com caixas; as favoritas vêm desmarcadas.
  Future<void> tirarFalhadas(BuildContext context) async {
    final listas = rotina.deixaramDeFuncionar;
    if (listas.isEmpty) return;
    final ids = await abrirJanela<List<String>>(context, (_) => _JanelaTirar(listas));
    if (ids != null && context.mounted) await tirarDeVerTv(context, ids);
  }
}

class _JanelaRemover extends StatefulWidget {
  const _JanelaRemover({required this.n, required this.aVerificar, required this.emVerTv});
  final int n, aVerificar, emVerTv;

  @override
  State<_JanelaRemover> createState() => _JanelaRemoverState();
}

class _JanelaRemoverState extends State<_JanelaRemover> {
  var _tambem = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.aVerificar;
    return Janela(
      titulo: tr('Remover {0} do Gestor?', [nListas(widget.n)]),
      explicacao: [
        if (a > 0)
          a == 1
              ? tr('Uma está a ser verificada: essa verificação é cancelada.')
              : tr('{0} estão a ser verificadas: essas verificações são canceladas.', [a]),
        tr('As listas de Ver TV só mudam se o pedires aqui.'),
      ].join(' '),
      largura: 480,
      acoes: [
        TextButton(autofocus: true, onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton.icon(
          key: const Key('confirmar-remover'),
          style: botaoPerigo,
          onPressed: () => Navigator.pop(context, _tambem),
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(tr('Remover {0}', [nListas(widget.n)])),
        ),
      ],
      child: widget.emVerTv == 0
          ? null
          : OpcaoJanela(
              key: const Key('tirar-de-ver-tv'),
              titulo: tr('Tirar também de Ver TV'),
              explicacao: widget.emVerTv == 1
                  ? tr('1 destas está em Ver TV')
                  : tr('{0} destas estão em Ver TV', [widget.emVerTv]),
              valor: _tambem,
              aoMudar: (v) => setState(() => _tambem = v),
            ),
    );
  }
}

class _JanelaTirar extends StatefulWidget {
  const _JanelaTirar(this.listas);
  final List<Lista> listas;

  @override
  State<_JanelaTirar> createState() => _JanelaTirarState();
}

class _JanelaTirarState extends State<_JanelaTirar> {
  late final _marcadas = {for (final l in widget.listas) if (!l.favorita) l.id};

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    return Janela(
      titulo: tr('Tirar de Ver TV as que falharam'),
      explicacao: tr('Estavam em Ver TV e agora não funcionam. As inconclusivas não estão aqui.'),
      acoes: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: _marcadas.isEmpty ? null : () => Navigator.pop(context, _marcadas.toList()),
          child: Text(tr('Tirar {0}', [nListas(_marcadas.length)])),
        ),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, l) in widget.listas.indexed)
          OpcaoJanela(
            autofocus: i == 0,
            titulo: l.nomeVisto,
            explicacao:
                l.favorita ? '${tr('Favorita')} · ${detalheEstado(l, agora)}' : detalheEstado(l, agora),
            icone: l.favorita ? const Icon(Icons.star_rounded, size: 18, color: Tokens.aviso) : null,
            valor: _marcadas.contains(l.id),
            aoMudar: (v) => setState(() => v ? _marcadas.add(l.id) : _marcadas.remove(l.id)),
          ),
      ]),
    );
  }
}
