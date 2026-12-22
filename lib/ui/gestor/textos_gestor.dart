/// Como o Gestor diz as coisas: o nome, a origem e o estado de uma lista, e o passo de uma verificação.
library;

import '../../dados/biblioteca.dart';
import '../../idioma/idioma.dart';
import '../../modelo/conta.dart';
import '../../modelo/origem.dart';
import '../../verificar/estado.dart';
import '../tema.dart' show textoValidade;

String nListas(int n) => n == 1 ? tr('1 lista') : tr('{0} listas', [n]);

/// «012 · exemplo.net» (ou o nome que se lhe deu). O nome guardado e o exportado não mudam.
String nomeNoGestor(Lista l) {
  if (l.nomeProprio.trim().isNotEmpty) return l.nomeProprio.trim();
  return '${numeroNoGestor(l)} · ${servidorDe(l)}';
}

/// «012».
String numeroNoGestor(Lista l) => l.ordem.toString().padLeft(3, '0');

final _servidores = <String, String>{};

/// «exemplo.net», como se mostra; sem servidor, o nome da conta.
String servidorDe(Lista l) {
  final e = l.conta.endereco;
  if (_servidores.length > 5000) _servidores.clear();
  final h = _servidores[e] ??= hostDe(e).toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  return h.isEmpty ? l.conta.nome : h;
}

/// «agora», «há 5 min», «há 2 h», «ontem», «há 3 dias» ou a data.
String haQuanto(DateTime d, DateTime agora) {
  final dif = agora.difference(d);
  if (dif.inMinutes < 1) return tr('agora');
  if (dif.inMinutes < 60) return tr('há {0} min', [dif.inMinutes]);
  final dias = _dias(d, agora);
  if (dias == 0) return tr('há {0} h', [dif.inHours]);
  if (dias == 1) return tr('ontem');
  if (dias < 30) return tr('há {0} dias', [dias]);
  return _data(d);
}

/// «@canal, hoje», «blog.pt, ontem», «Ficheiro, há 3 dias»; '' sem origem conhecida.
String textoOrigem(Origem? o, DateTime agora) {
  if (o == null) return '';
  final onde = nomeOrigem(o);
  final dias = _dias(o.data, agora);
  final quando = dias <= 0
      ? tr('hoje')
      : dias == 1
          ? tr('ontem')
          : dias < 30
              ? tr('há {0} dias', [dias])
              : _data(o.data);
  return '$onde, $quando';
}

/// O que se junta ao estado: porquê (ou até quando vale a conta) e há quanto tempo se viu.
String detalheEstado(Lista l, DateTime agora) {
  final u = l.ultima;
  if (u == null) return '';
  final porque = u.estado == EstadoV.funciona.valor ? textoValidade(u.validade) : tr(u.motivo);
  return [if (porque.isNotEmpty) porque, haQuanto(u.data, agora)].join(' · ');
}

/// «Com imagem: RTP 1, DAZN 1» e «Sem imagem: SportTV 1», pelo último teste.
List<String> canaisTestados(Lista l) {
  final canais = l.ultima?.canais ?? const [];
  String nomes(bool bons) =>
      [for (final c in canais) if ((c['estado'] == EstadoV.funciona.valor) == bons) c['nome']].join(', ');
  final com = nomes(true), sem = nomes(false);
  return [if (com.isNotEmpty) tr('Com imagem: {0}', [com]), if (sem.isNotEmpty) tr('Sem imagem: {0}', [sem])];
}

int _dias(DateTime d, DateTime agora) =>
    DateTime.utc(agora.year, agora.month, agora.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;

String _data(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// «faltam cerca de 3 min» (de 1 min para cima) ou «faltam cerca de 40 s».
String textoEstimativa(Duration d) {
  final s = d.inSeconds;
  if (s < 10) return tr('está quase');
  // de 10 em 10: um número que salta a cada segundo não diz mais
  if (s <= 50) return tr('faltam cerca de {0} s', [(s / 10).ceil() * 10]);
  if (s < 90) return tr('falta cerca de 1 min');
  return tr('faltam cerca de {0} min', [(s / 60).round()]);
}

/// «40 s», «3 min» ou «1 h 5 min».
String tempoCurto(Duration d) {
  final s = d.inSeconds;
  if (s <= 50) return tr('{0} s', [(s / 10).ceil() * 10]);
  final min = (s / 60).round();
  if (min < 60) return tr('{0} min', [min < 1 ? 1 : min]);
  return tr('{0} h {1} min', [min ~/ 60, min % 60]);
}

/// O passo do serviço («canal 2/3 · a pedir os canais») como «A testar canal 2 de 3».
String textoPasso(String passo) {
  final m = RegExp(r'^canal (\d+)/(\d+)(?: · (.*))?$').firstMatch(passo);
  if (m != null) return tr('A testar canal {0} de {1}', [m[1], m[2]]);
  final t = tr(passo);
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// Em que etapa vai uma verificação: 0 a ligar, 1 a ler os canais, 2 a ver se dá imagem. O texto do
/// passo pode vir em português ou em inglês.
int etapaDoPasso(String passo) {
  final p = passo.toLowerCase();
  if (p.contains(' · variante ') || p.contains(' · variant ')) return 2;
  return RegExp('os canais|lista de canais|categorias|descarregar|channels|channel list|categories|download').hasMatch(p) ? 1 : 0;
}

String textoEtapa(int e) =>
    switch (e) { 0 => tr('A ligar ao servidor'), 1 => tr('A ler os canais'), _ => tr('A ver se dá imagem') };

/// De onde veio, sem a data: «@canal», «blog.pt», «Ficheiro»… ('' = não se sabe).
String nomeOrigem(Origem? o) => switch (o?.tipo) {
      null => '',
      TipoOrigem.verTv => tr('Ver TV'),
      _ when o!.nome.isNotEmpty => o.nome,
      TipoOrigem.ficheiro => tr('Ficheiro'),
      TipoOrigem.texto => tr('Escrita à mão'),
      TipoOrigem.site => tr('Site'),
      TipoOrigem.telegram => 'Telegram',
    };

/// O detalhe do passo (depois de «canal i/n · »).
String detalhePasso(String passo) {
  final m = RegExp(r'^canal \d+/\d+ · (.*)$').firstMatch(passo);
  return m == null ? '' : tr(m[1]!);
}

/// Está só à espera de vez (na fila, ou da 2.ª volta)?
bool passoEmEspera(String passo) => passo == 'na fila' || passo.startsWith('inconclusiva: à espera');
