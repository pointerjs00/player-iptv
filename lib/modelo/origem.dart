/// Por onde uma lista entrou na app.
enum TipoOrigem { ficheiro, texto, site, telegram, verTv }

/// De onde veio uma lista e quando. O `nome` nunca leva credenciais: é o nome do ficheiro (sem a
/// pasta), o host do site ou o @canal do Telegram.
class Origem {
  const Origem(this.tipo, this.data, {this.nome = ''});

  Origem.doFicheiro(String nome) : this(TipoOrigem.ficheiro, DateTime.now(), nome: nome.split(RegExp(r'[/\\]')).last);
  Origem.doTexto() : this(TipoOrigem.texto, DateTime.now());
  Origem.doSite(String url) : this(TipoOrigem.site, DateTime.now(), nome: Uri.tryParse(url)?.host ?? '');
  Origem.doTelegram(String canal) : this(TipoOrigem.telegram, DateTime.now(), nome: '@$canal');
  Origem.deVerTv() : this(TipoOrigem.verTv, DateTime.now());

  final TipoOrigem tipo;
  final DateTime data;
  final String nome;

  Map<String, dynamic> paraJson() =>
      {'tipo': tipo.name, 'data': data.toUtc().toIso8601String(), if (nome.isNotEmpty) 'nome': nome};

  /// null se não se reconhece (de outra versão ou estragada): a lista abre na mesma.
  static Origem? deJson(Object? j) {
    if (j is! Map) return null;
    final tipo = TipoOrigem.values.asNameMap()[j['tipo']];
    final data = DateTime.tryParse('${j['data']}');
    if (tipo == null || data == null) return null;
    return Origem(tipo, data.toLocal(), nome: j['nome'] is String ? j['nome'] as String : '');
  }
}
