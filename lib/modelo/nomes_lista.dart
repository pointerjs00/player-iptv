/// Os nomes que as listas dão aos grupos e aos canais, arrumados para mostrar: o país, a qualidade e
/// os começos repetidos à parte. Sem certeza, o nome fica como vem. Só muda o que se mostra: os
/// nomes verdadeiros continuam a ser os da lista.
library;

import 'canal.dart';

/// Um grupo lido: o país (em português, chave de tradução; null = não se sabe) e o resto do nome.
typedef NomeGrupo = ({String? pais, String nome});

/// Os países (e as regiões que as listas usam como tal): os códigos e os nomes por extenso.
const _paises = <String, (List<String>, List<String>)>{
  'Portugal': (['PT', 'POR'], ['PORTUGAL']),
  'Brasil': (['BR', 'BRA'], ['BRASIL', 'BRAZIL']),
  'Espanha': (['ES', 'ESP'], ['ESPAÑA', 'ESPANA', 'SPAIN', 'ESPANHA']),
  'França': (['FR', 'FRA'], ['FRANCE', 'FRANÇA']),
  'Reino Unido': (['UK', 'GB'], ['UNITED KINGDOM', 'REINO UNIDO', 'UK']),
  'Irlanda': (['IE', 'IRE'], ['IRELAND', 'IRLANDA']),
  'Estados Unidos': (['US', 'USA'], ['UNITED STATES', 'ESTADOS UNIDOS', 'USA', 'U.S.A']),
  'Canadá': (['CA', 'CAN'], ['CANADA', 'CANADÁ']),
  'México': (['MX', 'MEX'], ['MEXICO', 'MÉXICO']),
  'Alemanha': (['DE', 'GER'], ['GERMANY', 'DEUTSCHLAND', 'ALEMANHA']),
  'Áustria': (['AT', 'AUT'], ['AUSTRIA', 'ÖSTERREICH', 'ÁUSTRIA']),
  'Suíça': (['CH'], ['SWITZERLAND', 'SWISS', 'SCHWEIZ', 'SUISSE', 'SUÍÇA']),
  'Itália': (['IT', 'ITA'], ['ITALY', 'ITALIA', 'ITÁLIA']),
  'Países Baixos': (['NL'], ['NETHERLANDS', 'NEDERLAND', 'HOLLAND', 'HOLANDA']),
  'Bélgica': (['BE', 'BEL'], ['BELGIUM', 'BELGIQUE', 'BELGIE', 'BÉLGICA']),
  'Suécia': (['SE', 'SWE'], ['SWEDEN', 'SVERIGE', 'SUÉCIA']),
  'Noruega': (['NO', 'NOR'], ['NORWAY', 'NORGE', 'NORUEGA']),
  'Dinamarca': (['DK', 'DEN'], ['DENMARK', 'DANMARK', 'DINAMARCA']),
  'Finlândia': (['FI', 'FIN'], ['FINLAND', 'SUOMI', 'FINLÂNDIA']),
  'Islândia': ([], ['ICELAND', 'ISLÂNDIA']),
  'Polónia': (['PL', 'POL'], ['POLAND', 'POLSKA', 'POLÓNIA']),
  'Chéquia': (['CZ'], ['CZECH REPUBLIC', 'CZECH', 'CZECHIA', 'CHÉQUIA']),
  'Eslováquia': (['SK'], ['SLOVAKIA', 'ESLOVÁQUIA']),
  'Hungria': (['HU', 'HUN'], ['HUNGARY', 'HUNGRIA']),
  'Roménia': (['RO', 'ROU'], ['ROMANIA', 'ROMÉNIA']),
  'Bulgária': (['BG', 'BUL'], ['BULGARIA', 'BULGÁRIA']),
  'Grécia': (['GR', 'GRE'], ['GREECE', 'GRÉCIA']),
  'Chipre': ([], ['CYPRUS', 'CHIPRE']),
  'Malta': (['MT'], ['MALTA']),
  'Turquia': (['TR', 'TUR'], ['TURKEY', 'TÜRKIYE', 'TURKIYE', 'TURQUIA']),
  'Albânia': (['AL', 'ALB'], ['ALBANIA', 'ALBÂNIA']),
  'Ex-Jugoslávia': (['EXYU', 'EX-YU', 'YU'], ['EX YU', 'EX-YU', 'EXYU']),
  'Sérvia': (['SR', 'RS', 'SRB'], ['SERBIA', 'SRBIJA', 'SÉRVIA']),
  'Croácia': (['HR', 'CRO'], ['CROATIA', 'HRVATSKA', 'CROÁCIA']),
  'Bósnia': (['BIH'], ['BOSNA HERCEGOVINA', 'BOSNIA', 'BOSNA', 'BÓSNIA']),
  'Eslovénia': (['SLO'], ['SLOVENIA', 'ESLOVÉNIA']),
  'Montenegro': (['CG'], ['MONTENEGRO']),
  'Macedónia do Norte': (['MK', 'MKD'], ['NORTH MACEDONIA', 'MACEDONIA']),
  'Ucrânia': (['UA', 'UKR'], ['UKRAINE', 'UCRÂNIA']),
  'Rússia': (['RU', 'RUS'], ['RUSSIA', 'RÚSSIA']),
  'Lituânia': (['LT'], ['LITHUANIA', 'LITUÂNIA']),
  'Letónia': (['LV'], ['LATVIA', 'LETÓNIA']),
  'Estónia': (['EE'], ['ESTONIA', 'ESTÓNIA']),
  'Arménia': ([], ['ARMENIA', 'ARMÉNIA']),
  'Azerbaijão': (['AZ'], ['AZERBAIJAN']),
  'Israel': (['IL'], ['ISRAEL']),
  'Irão': (['IR'], ['IRAN', 'IRÃO']),
  'Curdistão': (['KU', 'KURD'], ['KURDISTAN', 'KURDISH']),
  'Países árabes': (['AR', 'ARB', 'ARA'], ['ARABIC', 'ARAB COUNTRIES']),
  'Marrocos': (['MA'], ['MOROCCO', 'MAROC', 'MARROCOS']),
  'Índia': (['IN', 'IND'], ['INDIA', 'ÍNDIA']),
  'Paquistão': (['PK', 'PAK'], ['PAKISTAN']),
  'Bangladexe': ([], ['BANGLADESH']),
  'Filipinas': (['PH'], ['PHILIPPINES', 'FILIPINO']),
  'Indonésia': (['ID'], ['INDONESIA']),
  'Austrália': (['AU', 'AUS'], ['AUSTRALIA', 'AUSTRÁLIA']),
  'Nova Zelândia': (['NZ'], ['NEW ZEALAND']),
  'Quénia': ([], ['KENYA']),
  'Angola': ([], ['ANGOLA']),
  'Moçambique': ([], ['MOZAMBIQUE', 'MOÇAMBIQUE']),
  'Argentina': (['ARG'], ['ARGENTINA']),
  'Chile': ([], ['CHILE']),
  'Colômbia': ([], ['COLOMBIA', 'COLÔMBIA']),
  'Peru': ([], ['PERU', 'PERÚ']),
  'Equador': ([], ['ECUADOR', 'EQUADOR']),
  'Venezuela': (['VE'], ['VENEZUELA']),
  'Uruguai': ([], ['URUGUAY']),
  'Suriname': (['SU'], ['SURINAME']),
};

/// Depois destes vem muitas vezes o país («EU | BULGARIA NEWS»): só contam se ele não vier.
const _regioes = <String, List<String>>{
  'Europa': ['EU', 'EUROPE', 'EUROPA'],
  'América': ['AM'],
  'América Latina': ['LA', 'LAT'],
  'Ásia': ['ASIA', 'AS'],
  'África': ['AF', 'AFR'],
};

/// Todos os nomes de países e regiões que se podem mostrar (para o teste das traduções).
List<String> get nomesDePaises => [..._paises.keys, ..._regioes.keys];

final _porCodigo = {for (final e in _paises.entries) for (final c in e.value.$1) c: e.key};
final _porRegiao = {for (final e in _regioes.entries) for (final c in e.value) c: e.key};

/// Os nomes por extenso, os mais compridos primeiro.
final _porNome = [for (final e in _paises.entries) for (final n in e.value.$2) (n, e.key)]
  ..sort((a, b) => b.$1.length - a.$1.length);

/// O que separa o código do nome: «PT |», «PT:», «[PT]», «PT ▎», «PT -» (o traço só com um espaço
/// a seguir, que «AL-JAZEERA» é um nome).
const _corte = r'\s*(?:[|\]):┃▎║│•]+|[-–]+(?=\s))\s*';
final _codigo = RegExp(r'^[\s|\[(┃▎║│•]*(VIP\s+)?([A-Z]{2,6}(?:-YU)?)' '$_corte', caseSensitive: false);
final _codigoSolto = RegExp(r'^[\s|\[(┃▎║│•]*([A-Z]{2,4})\s+', caseSensitive: false);
final _separador = RegExp('^$_corte');
final _pontas = RegExp(r'^[\s|\-–:┃▎║│•]+|[\s|\-–:┃▎║│•]+$');
final _enfeiteTv = RegExp(r'^\s*TV\s*║\s*');

/// Lê o nome de um grupo da lista (ver [NomeGrupo]).
NomeGrupo lerGrupo(String grupo) {
  final t = letrasNormais(grupo).replaceFirst(_enfeiteTv, '');
  final lido = _lerPais(t);
  if (lido == null) return (pais: null, nome: grupo);
  final (pais, resto) = lido;
  final nome = resto.replaceAll(_pontas, '');
  return (pais: pais, nome: nome.isEmpty ? pais : nomeSemGritar(nome));
}

(String, String)? _lerPais(String t) {
  final m = _codigo.firstMatch(t);
  if (m != null) {
    final codigo = m[2]!.toUpperCase(), depois = t.substring(m.end);
    final vip = m[1] == null ? '' : 'VIP ';
    if (_porCodigo[codigo] case final pais?) {
      // «SE| SWEDEN VIP»: o país não se repete
      final outra = _comNome(depois);
      return (pais, '$vip${outra != null && outra.$1 == pais ? outra.$2 : depois}');
    }
    if (_porRegiao[codigo] case final regiao?) {
      final dentro = _lerPais(depois) ?? _comNome(depois) ?? _comCodigoSolto(depois);
      return dentro == null ? (regiao, '$vip$depois') : (dentro.$1, '$vip${dentro.$2}');
    }
  }
  return _comNome(t);
}

/// «PORTUGAL», «BRAZIL | TV», «USA SPORTS». Um número a seguir faz parte do nome («FRANCE 24»).
(String, String)? _comNome(String t) {
  final s = t.trimLeft(), alto = s.toUpperCase();
  for (final (nome, pais) in _porNome) {
    if (!alto.startsWith(nome)) continue;
    final resto = s.substring(nome.length);
    if (resto.trim().isEmpty) return (pais, '');
    final c = _separador.firstMatch(resto);
    if (c != null) return (pais, resto.substring(c.end));
    return resto.startsWith(RegExp(r'\s+[^\d\s]')) ? (pais, resto.trimLeft()) : null;
  }
  return null;
}

/// Um código sem nada a separá-lo («EU- ES TIVIFY»): só vale depois de uma região.
(String, String)? _comCodigoSolto(String t) {
  final m = _codigoSolto.firstMatch(t);
  final pais = m == null ? null : _porCodigo[m[1]!.toUpperCase()];
  return pais == null ? null : (pais, t.substring(m!.end));
}

/// As letras pequenas, em círculo e em expoente com que as listas enfeitam os nomes («ᴛʀ», «ᴴᴰ»).
String letrasNormais(String s) {
  if (!s.runes.any(_enfeitadas.containsKey)) return s;
  final b = StringBuffer();
  for (final r in s.runes) {
    b.write(_enfeitadas[r] ?? String.fromCharCode(r));
  }
  return b.toString();
}

final _enfeitadas = () {
  const de = 'ᴀʙᴄᴅᴇꜰɢʜɪᴊᴋʟᴍɴᴏᴘʀꜱᴛᴜᴠᴡʏᴢᴬᴮᴰᴱᴳᴴᴵᴶᴷᴸᴹᴺᴼᴾᴿᵀᵁⱽᵂᶠᵖˢ⁰¹²³⁴⁵⁶⁷⁸⁹';
  const para = 'ABCDEFGHIJKLMNOPRSTUVWYZABDEGHIJKLMNOPRTUVWFPS0123456789';
  return <int, String>{
    for (final (i, r) in de.runes.indexed) r: para[i],
    for (var i = 0; i < 26; i++) 0x24B6 + i: String.fromCharCode(0x41 + i), // Ⓐ
    for (var i = 0; i < 26; i++) 0x24D0 + i: String.fromCharCode(0x41 + i), // ⓐ
  };
}();

const _siglas = {
  'ESPN', 'MILB', 'DAZN', 'HEVC', 'WWE', 'UEFA', 'FIFA', 'NASCAR', 'NCAA', 'AMC', 'IPTV', 'NRJ', 'TOD', //
};
const _curtas = {
  'DE', 'DA', 'DO', 'DAS', 'DOS', 'E', 'EM', 'A', 'O', 'AS', 'OS', 'AND', 'THE', 'OF', 'FOR', 'IN', 'Y', //
  'DEL', 'EN', 'ET', 'DU', 'DES', 'UND', 'DER', 'DIE', 'DI',
};
const _palavras = {
  'SKY', 'FOX', 'NEW', 'MAX', 'ONE', 'TWO', 'DAY', 'ART', 'KID', 'GO', 'ALL', 'TOP', 'BIG', 'MIX', 'SUN', 'RED', 'LA', 'LE', 'EL', 'LOS', 'LAS', 'LES', //
};
final _letrasLatinas = RegExp(r"[A-ZÀ-ÖØ-ÞŒŠŽĞİŞ']+");

/// «FILMES E SÉRIES» → «Filmes e Séries». As siglas ficam; um nome com minúsculas não muda.
String nomeSemGritar(String nome) {
  if (nome != nome.toUpperCase()) return nome;
  return nome.replaceAllMapped(_letrasLatinas, (m) {
    final p = m[0]!;
    final inicio = nome.substring(0, m.start).trim().isEmpty;
    if (_curtas.contains(p)) return p.length > 1 && !inicio ? p.toLowerCase() : (inicio ? _inicial(p) : p.toLowerCase());
    if (_palavras.contains(p)) return _inicial(p);
    final sigla = p.length <= 3 || _siglas.contains(p) || !p.contains(RegExp('[AEIOUYÀ-ÖØ-Ýİ]'));
    return sigla ? p : _inicial(p);
  });
}

String _inicial(String p) => '${p[0]}${p.substring(1).toLowerCase()}';

final _comeco = RegExp(r'^[\s|\[(┃▎║│•]*[A-Z]{2,5}' '$_corte', caseSensitive: false);

/// O começo igual em todos os [canais] («PT: », «|PT| »), que não se mostra; '' se não houver.
String comecoRepetido(List<Canal> canais) {
  String? comeco;
  var n = 0;
  for (final c in canais) {
    if (c.separador) continue;
    if (comeco == null) {
      comeco = _comeco.stringMatch(c.nome);
      if (comeco == null) return '';
    }
    if (c.nome.length <= comeco.length || !c.nome.startsWith(comeco)) return '';
    n++;
  }
  return n < 2 ? '' : comeco!;
}

final _qualidade = RegExp(
    r'^(.*\S)[\s|\-_]+[\[(]?(4K\+?|UHD|FHD|HD\+?|SD|HEVC|H\.?265|RAW|1080P|720P)[\])]?\s*$', caseSensitive: false, dotAll: true);

/// O nome sem a qualidade do fim, e ela à parte: «Sport TV 1 FHD» → («Sport TV 1», [FHD]).
(String, List<String>) lerQualidade(String nome) {
  var t = letrasNormais(nome);
  final e = <String>[];
  while (true) {
    final m = _qualidade.firstMatch(t);
    if (m == null) break;
    t = m[1]!;
    final q = m[2]!.toUpperCase().replaceAll('.', '');
    final s = switch (q) { 'UHD' => '4K', '1080P' => 'FHD', '720P' => 'HD', 'H265' => 'HEVC', _ => q };
    if (!e.contains(s)) e.insert(0, s);
  }
  return e.isEmpty ? (nome, e) : (t.trim(), e);
}

final _hd = RegExp(r'(?:^|[^A-Z0-9])(?:4K|UHD|FHD|HD|1080P|720P)\+?(?:$|[^A-Z0-9])', caseSensitive: false);

/// O nome diz que o canal é HD ou mais?
bool dizHd(String nome) => _hd.hasMatch(letrasNormais(nome));

/// O logótipo que quase todos os [canais] têm (a bandeira do país, a marca do vendedor): não
/// distingue nada. '' se não houver.
String logotipoRepetido(List<Canal> canais) {
  final n = <String, int>{};
  var total = 0;
  for (final c in canais) {
    if (c.separador) continue;
    total++;
    if (c.logo.isNotEmpty) n[c.logo] = (n[c.logo] ?? 0) + 1;
  }
  if (total < 5) return '';
  for (final e in n.entries) {
    if (e.value >= total * .8) return e.key;
  }
  return '';
}

/// Uma linha da coluna dos grupos.
sealed class EntradaGrupo {
  const EntradaGrupo();
}

/// Um grupo da lista: [grupo] é o nome verdadeiro e [nome] o que se mostra.
class UmGrupo extends EntradaGrupo {
  const UmGrupo(this.grupo, this.nome, {this.dentro = false});
  final String grupo, nome;

  /// Por baixo do país dele.
  final bool dentro;
}

/// Um país com vários grupos, que abre e fecha.
class UmPais extends EntradaGrupo {
  const UmPais(this.pais, this.quantos, {required this.aberto});
  final String pais;
  final int quantos;
  final bool aberto;
}

/// O nome de cada um dos [grupos] para mostrar por baixo do país dele. Dois que ficassem iguais no
/// mesmo país ficam como vêm.
Map<String, NomeGrupo> lerGrupos(List<String> grupos) {
  final lidos = {for (final g in grupos) g: lerGrupo(g)};
  final vezes = <NomeGrupo, int>{};
  for (final n in lidos.values) {
    vezes[n] = (vezes[n] ?? 0) + 1;
  }
  return {for (final e in lidos.entries) e.key: vezes[e.value]! > 1 ? (pais: e.value.pais, nome: e.key) : e.value};
}

/// Os [grupos] pela ordem da lista, com os do mesmo país juntos onde estava o primeiro. Um país só com
/// um grupo não precisa de linha; se a lista é quase toda de um país, também não. [traduzir] dá o nome
/// do país na língua da app; [lidos] evita voltar a ler os nomes.
List<EntradaGrupo> arrumarGrupos(List<String> grupos,
    {required Set<String> abertos, String Function(String)? traduzir, Map<String, NomeGrupo>? lidos}) {
  lidos ??= lerGrupos(grupos);
  String t(String s) => traduzir?.call(s) ?? s;
  final porPais = <String, List<String>>{};
  for (final g in grupos) {
    if (lidos[g]?.pais case final p?) (porPais[p] ??= []).add(g);
  }
  final varios = [for (final e in porPais.entries) if (e.value.length > 1) e.key];
  final soUm = varios.length == 1 && porPais.length == 1 ? varios.single : null;
  final r = <EntradaGrupo>[];
  final postos = <String>{};
  String nome(NomeGrupo n) => n.nome == n.pais ? t(n.nome) : nomeSemGritar(letrasNormais(n.nome));
  for (final g in grupos) {
    final n = lidos[g] ?? (pais: null, nome: g);
    final p = n.pais;
    if (p == null || p == soUm) {
      r.add(UmGrupo(g, nome(n)));
    } else if (porPais[p]!.length == 1) {
      r.add(UmGrupo(g, n.nome == p || n.nome == g ? nome(n) : '${nome(n)}, ${t(p)}'));
    } else if (postos.add(p)) {
      final aberto = abertos.contains(p);
      r.add(UmPais(p, porPais[p]!.length, aberto: aberto));
      if (aberto) r.addAll([for (final x in porPais[p]!) UmGrupo(x, nome(lidos[x]!), dentro: true)]);
    }
  }
  return r;
}
