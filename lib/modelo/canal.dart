/// Conteúdo de uma lista: grupos (categorias) e canais.
library;

class Canal {
  const Canal({
    required this.id,
    required this.nome,
    required this.grupo,
    this.url = '',
    this.logo = '',
    this.cmd = '',
    this.userAgent,
    this.referer,
    this.numero,
    this.epg = '',
  });

  /// Identificador estável dentro da lista (id do portal ou o URL).
  final String id;
  final String nome;
  final String grupo;

  /// M3U / Xtream: o URL do stream. Stalker: vazio (o link vem do create_link).
  final String url;
  final String logo;

  /// Stalker: o `cmd` do canal (pede-se o link com ele).
  final String cmd;
  final String? userAgent;
  final String? referer;

  /// O número do canal no portal/lista (Stalker `number`, Xtream `num`, M3U `tvg-chno`); null = sem.
  final int? numero;

  /// O id do canal no guia (Xtream `epg_channel_id`); '' = sem (no Stalker o guia usa o [id]).
  final String epg;

  /// Uma linha de título no meio dos canais («##### Portugal #####»): não se abre nem conta.
  bool get separador => eSeparador(nome);

  Map<String, dynamic> paraJson() => {
        'id': id, 'nome': nome, 'grupo': grupo, 'url': url, 'logo': logo, 'cmd': cmd,
        if (userAgent != null) 'ua': userAgent,
        if (referer != null) 'referer': referer,
        if (numero != null) 'num': numero,
        if (epg.isNotEmpty) 'epg': epg,
      };

  static Canal deJson(Map<String, dynamic> j) => Canal(
        id: '${j['id']}', nome: '${j['nome']}', grupo: '${j['grupo']}', url: '${j['url'] ?? ''}',
        logo: '${j['logo'] ?? ''}', cmd: '${j['cmd'] ?? ''}',
        userAgent: j['ua'] as String?, referer: j['referer'] as String?,
        numero: numeroCanal(j['num']),
        epg: j['epg'] is String ? j['epg'] as String : '',
      );
}

class ConteudoLista {
  ConteudoLista(this.grupos, this.canais, {this.validade = '', this.completa = true, this.limiteLigacoes = ''});

  /// False se o portal não deixou ler a lista inteira (limite de páginas, página vazia ou com
  /// erro antes do fim, `total_items` maior do que os canais recebidos): um canal que não
  /// aparece não prova nada.
  final bool completa;

  /// Xtream: "ativas/máximo" quando `active_cons >= max_connections` (explica uma falha).
  final String limiteLigacoes;

  /// "AAAA-MM-DD", "sem limite" ou "" (desconhecida).
  final String validade;

  /// Pela ordem do portal/lista.
  final List<String> grupos;
  final List<Canal> canais;

  List<Canal> doGrupo(String g) => [for (final c in canais) if (c.grupo == g) c];

  /// Quantos canais tem, sem os separadores.
  late final int totalCanais = canais.where((c) => !c.separador).length;

  Map<String, int> contagens() {
    final m = <String, int>{};
    for (final c in canais) {
      if (c.separador) continue;
      m[c.grupo] = (m[c.grupo] ?? 0) + 1;
    }
    return m;
  }

  Map<String, dynamic> paraJson() => {
        'grupos': grupos, 'canais': [for (final c in canais) c.paraJson()], 'validade': validade,
      };

  static ConteudoLista deJson(Map<String, dynamic> j) => ConteudoLista(
        [for (final g in (j['grupos'] as List? ?? const [])) '$g'],
        [for (final c in (j['canais'] as List? ?? const [])) Canal.deJson(Map<String, dynamic>.from(c as Map))],
        validade: '${j['validade'] ?? ''}',
      );
}

/// O que o player precisa para abrir um canal.
class FonteVideo {
  const FonteVideo(this.url, [this.headers = const {}]);
  final String url;
  final Map<String, String> headers;
}

/// Um número de canal vindo do portal ("7", 7, "007"); null se não for um número positivo.
int? numeroCanal(Object? v) {
  final n = v is num ? v.toInt() : int.tryParse('${v ?? ''}'.trim());
  return n != null && n > 0 ? n : null;
}

/// Texto sem acentos e em minúsculas, para pesquisar ("joao" encontra "João").
String semAcentos(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    b.writeCharCode(_semAcento[r] ?? r);
  }
  return b.toString();
}

final Map<int, int> _semAcento = () {
  const de = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const para = 'aaaaaaceeeeiiiinooooouuuuyy';
  return {for (var i = 0; i < de.length; i++) de.codeUnitAt(i): para.codeUnitAt(i)};
}();

/// Um nome que é só um título no meio dos canais («##### Portugal #####»): ver [Canal.separador].
bool eSeparador(String nome) => _corte(nome) != null;

/// O título de um separador sem os símbolos à volta («Portugal»); '' se só tiver símbolos.
String tituloSeparador(String nome) {
  final c = _corte(nome);
  return c == null ? nome : nome.substring(c.$1, c.$2).trim();
}

/// Os símbolos com que as listas enfeitam os títulos (setas, linhas, blocos, formas e estrelas
/// incluídos). Ficam de fora os que fazem parte de nomes de canais: + & | ( [ . !
bool _enfeite(int u) =>
    const {0x23, 0x2A, 0x2D, 0x3C, 0x3D, 0x3E, 0x5E, 0x5F, 0x7E, 0xAB, 0xB7, 0xBB, 0x2013, 0x2014, 0x2022}.contains(u) ||
    (u >= 0x2190 && u <= 0x21FF) ||
    (u >= 0x2500 && u <= 0x27BF) ||
    (u >= 0x2B00 && u <= 0x2BFF);

const _barra = 0x7C, _asterisco = 0x2A;

bool _vazio(int u) => u == 0x20 || u == 0x09 || u == 0xA0 || u == 0xFE0F;

/// null: não é um separador. Senão, onde começa e acaba o título em `nome`. É separador o que tem
/// símbolos repetidos dos dois lados (pode vir depois do país: «TR| ----- HABER -----»), só
/// símbolos, ou pelo menos quatro à cabeça.
(int, int)? _corte(String nome) {
  final n = nome.length;
  var i = 0;
  while (i < n && _vazio(nome.codeUnitAt(i))) {
    i++;
  }
  if (i == n) return null;
  if (!_enfeite(nome.codeUnitAt(i))) {
    // só com um país curto antes («TR|», «SOM:»)
    var j = i;
    while (j < n && j - i <= 4 && nome.codeUnitAt(j) != _barra && nome.codeUnitAt(j) != 0x3A) {
      j++;
    }
    if (j == i || j - i > 4 || j >= n) return null;
    i = j + 1;
    while (i < n && _vazio(nome.codeUnitAt(i))) {
      i++;
    }
    if (i == n || !_enfeite(nome.codeUnitAt(i))) return null;
  }
  // de um lado: quantos símbolos (e quantos são asteriscos), e onde param
  (int, int, int) lado(int de, int passo) {
    var simbolos = 0, asteriscos = 0, k = de, fim = de;
    while (k >= i && k < n) {
      final u = nome.codeUnitAt(k);
      if (_enfeite(u)) {
        simbolos++;
        if (u == _asterisco) asteriscos++;
        fim = k + passo;
      } else if (!_vazio(u) && u != _barra) {
        break;
      }
      k += passo;
    }
    return (simbolos, asteriscos, fim);
  }

  final (antes, asteriscosAntes, inicio) = lado(i, 1);
  if (inicio >= n || nome.substring(inicio).trim().isEmpty) return antes >= 3 ? (n, n) : null;
  if (antes >= 4) {
    final (_, _, f) = lado(n - 1, -1);
    return (inicio, f + 1);
  }
  final (depois, asteriscosDepois, fim) = lado(n - 1, -1);
  // «**RTP 1**» é uma marca de alguns canais: só com asteriscos são precisos três
  bool chega(int s, int a) => s >= 2 && (a < s || s >= 3);
  return chega(antes, asteriscosAntes) && chega(depois, asteriscosDepois) ? (inicio, fim + 1) : null;
}
