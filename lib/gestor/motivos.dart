/// Porque é que uma lista não deu, em poucas palavras e sempre com as mesmas, para se poderem contar,
/// juntar por servidor e filtrar. O texto inteiro continua no menu da lista.
library;

import '../dados/biblioteca.dart';
import '../idioma/idioma.dart';

enum Motivo {
  macEmUso,
  limite,
  naoExiste,
  semResposta,
  semLigacao,
  semCanais,
  faltaTeste,
  recusado,
  semVideo,
  erroServidor,
  outro;

  /// «MAC em uso noutro aparelho».
  String get texto => switch (this) {
        macEmUso => tr('MAC em uso noutro aparelho'),
        limite => tr('Ligações a mais ao mesmo tempo'),
        naoExiste => tr('O endereço já não existe'),
        semResposta => tr('Sem resposta a tempo'),
        semLigacao => tr('O servidor não atende'),
        semCanais => tr('A lista não tem canais'),
        faltaTeste => tr('Falta o canal de teste'),
        recusado => tr('Acesso recusado'),
        semVideo => tr('Os canais não dão imagem'),
        erroServidor => tr('Erro do servidor'),
        outro => tr('Outro motivo'),
      };

  /// «17 com o MAC em uso», para um servidor.
  String quantas(int n) => switch (this) {
        macEmUso => tr('{0} com o MAC em uso', [n]),
        limite => tr('{0} com ligações a mais', [n]),
        naoExiste => tr('{0} sem endereço', [n]),
        semResposta => tr('{0} sem resposta a tempo', [n]),
        semLigacao => tr('{0} sem ligação', [n]),
        semCanais => tr('{0} sem canais', [n]),
        faltaTeste => tr('{0} sem o canal de teste', [n]),
        recusado => tr('{0} com o acesso recusado', [n]),
        semVideo => tr('{0} sem imagem', [n]),
        erroServidor => tr('{0} com erro do servidor', [n]),
        outro => tr('{0} por outro motivo', [n]),
      };
}

/// O texto fica guardado na língua em que se verificou: conta a frase nas duas. Vale a primeira que
/// servir (o 456 também traz «recusa»; «limite de ligações (1) — tempo esgotado» é o limite).
final _frases = <(Motivo, RegExp)>[
  for (final (m, r) in const [
    (Motivo.macEmUso, r'\b456\b|MAC em uso|MAC in use'),
    (Motivo.limite, r'limite de ligações|connection limit|\b(429|458|459|461)\b'),
    (Motivo.naoExiste, r'^DNS: .* (não existe|does not exist)|: DNS: |\b(404|410)\b|portal não encontrado'),
    (Motivo.semResposta, r'tempo esgotado|timed out|não respondeu|did not reply|sem resposta|no reply|demorou'),
    (Motivo.semLigacao,
        r'não foi possível ligar|could not connect|recusou a ligação|refused the connection|cortada|was cut|cut by|ligação segura|secure connection|sem rede|no network'),
    (Motivo.semCanais, r'sem canais|without channels|vazia ou inválida|empty or invalid'),
    (Motivo.faltaTeste, r'não existe na|does not exist in the|lista de canais incompleta|incomplete channel list'),
    (Motivo.recusado, r'\b(401|403)\b|recusad|recusou o acesso|refused|proibido|forbidden|expirad|expired|bloquead|blocked'),
    (Motivo.semVideo, r'não é vídeo|not video|curta demais|too short|playlist'),
    (Motivo.erroServidor, r'erro do servidor|server error|API respondeu|API replied|API responded'),
  ])
    (m, RegExp(r, caseSensitive: false)),
];

Motivo motivoDoTexto(String t) => _frases.where((f) => f.$2.hasMatch(t)).firstOrNull?.$1 ?? Motivo.outro;

final _lidos = <String, Motivo>{};

/// Null se a lista funciona ou ainda não se verificou.
Motivo? motivoDe(Lista l) {
  final u = l.ultima;
  if (u == null || u.estado == 'funciona') return null;
  // (com centenas de listas, quase todos os textos se repetem)
  if (_lidos.length > 2000) _lidos.clear();
  return _lidos[u.motivo] ??= motivoDoTexto(u.motivo);
}

/// Quantas listas por motivo, o mais frequente primeiro.
List<(Motivo, int)> contarMotivos(Iterable<Lista> listas) {
  final n = <Motivo, int>{};
  for (final l in listas) {
    if (motivoDe(l) case final m?) n[m] = (n[m] ?? 0) + 1;
  }
  return [for (final e in n.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
}
