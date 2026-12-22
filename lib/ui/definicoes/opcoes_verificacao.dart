import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../idioma/idioma.dart';
import '../../verificar/canais_teste.dart';
import '../design/ecra.dart';
import '../design/mensagens.dart';
import '../design/tokens.dart';
import 'linha_opcao.dart';
import 'seletor_numero.dart';

/// As opções da verificação: as mesmas em Definições › Verificação e em «Como verificar», no Gestor.
/// `mudar` aplica e grava uma mudança.
List<Widget> opcoesVerificacao(
        BuildContext context, Preferencias p, Biblioteca b, void Function(VoidCallback f) mudar) =>
    [
      InterruptorOpcao(
          key: const Key('pausar-ao-ver'),
          titulo: tr('Dar prioridade ao canal que vês'),
          explicacao: tr('O servidor dessa lista fica só para o canal. As outras continuam, mais devagar.'),
          valor: p.pausarAoVer,
          aoMudar: (v) => mudar(() => p.pausarAoVer = v)),
      InterruptorOpcao(
          key: const Key('comecar-pelas-boas'),
          titulo: tr('Começar pelas que têm mais hipóteses'),
          explicacao: tr('Primeiro as que funcionaram há pouco e as novas; as que falharam ficam para o fim.'),
          valor: p.comecarPelasBoas,
          aoMudar: (v) => mudar(() => p.comecarPelasBoas = v)),
      InterruptorOpcao(
          key: const Key('retestar-inconclusivas'),
          titulo: tr('Voltar a testar as inconclusivas'),
          explicacao: tr('Uma segunda volta no fim, com mais tempo para cada lista.'),
          valor: p.retestarInconclusivas,
          aoMudar: (v) => mudar(() => p.retestarInconclusivas = v)),
      SeletorNumero(
          titulo: tr('Listas ao mesmo tempo'),
          descricao: tr('Quantas listas se verificam em simultâneo (1 a 20). Mais é mais rápido, mas pesa na rede. '
              'No computador, com mais de 200 listas, o 8 passa a 16.'),
          valor: p.listasEmSimultaneo,
          min: Preferencias.minListasEmSimultaneo,
          max: Preferencias.maxListasEmSimultaneo,
          aoMudar: (v) => mudar(() => p.listasEmSimultaneo = v)),
      SeletorNumero(
          titulo: tr('Tempo limite por lista'),
          descricao: tr('Se uma lista não acabar neste tempo, fica inconclusiva e passa à seguinte.'),
          valor: p.tempoLimiteLista,
          min: Preferencias.minTempoLimiteLista,
          max: Preferencias.maxTempoLimiteLista,
          passo: 10,
          formatar: (v) => '$v s',
          aoMudar: (v) => mudar(() => p.tempoLimiteLista = v)),
      SeletorNumero(
          titulo: tr('Tempo por canal'),
          descricao: tr('Quanto se espera por cada canal de teste.'),
          valor: p.timeoutVerificacao,
          min: Preferencias.minTimeoutVerificacao,
          max: Preferencias.maxTimeoutVerificacao,
          formatar: (v) => '$v s',
          aoMudar: (v) => mudar(() => p.timeoutVerificacao = v)),
      LinhaOpcao(
        titulo: tr('Canais de teste'),
        explicacao: tr('A lista funciona se um deles abrir.'),
        empilhar: true,
        controlo: Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
          for (final c in perfisCanais.values)
            FilterChip(
              label: Text(c.nome),
              selected: b.canaisTeste.contains(c.id),
              onSelected: (on) {
                final novo = [
                  for (final id in perfisCanais.keys) if (id == c.id ? on : b.canaisTeste.contains(id)) id,
                ];
                if (novo.isEmpty) return mostrarMensagem(context, tr('Escolhe pelo menos um canal.'));
                mudar(() => b.definirCanaisTeste(novo));
              },
            ),
        ]),
      ),
      InterruptorOpcao(
          key: const Key('saltar-falhadas'),
          titulo: tr('Saltar as que falharam há pouco'),
          explicacao: tr('«Atualizar tudo» não repete as que falharam nos últimos 3 dias. As de Ver TV verificam-se sempre.'),
          valor: p.saltarFalhadas,
          aoMudar: (v) => mudar(() => p.saltarFalhadas = v)),
      LinhaOpcao(
        titulo: tr('Parar quando houver'),
        explicacao: tr('Só com mais de 200 listas. As outras ficam guardadas por verificar.'),
        empilhar: true,
        controlo: Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
          for (final n in Preferencias.metasListas)
            ChoiceChip(
              label: Text(n == 0 ? tr('Verificar todas') : tr('{0} a funcionar', [n])),
              selected: p.metaListas == n,
              onSelected: (_) => mudar(() => p.metaListas = n),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Tokens.e8, Tokens.e12, Tokens.e8, 0),
        child: Text(
            tr('Com uma verificação a decorrer, as mudanças valem para as próximas listas.{0}',
                [mostrarDicasComando(context) ? tr(' OK para mudar um valor, depois ← →; ↑ ↓ mudam de opção.') : '']),
            style: const TextStyle(fontSize: 13, color: Tokens.texto2)),
      ),
    ];
