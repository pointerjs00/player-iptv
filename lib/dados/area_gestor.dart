/// A área de trabalho do Gestor: listas para verificar, selecionar, exportar e enviar para o
/// Player, separadas das listas do Player. Um ficheiro próprio (gestor.json), escrito de forma
/// atómica e uma gravação de cada vez.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../importar/importar.dart';
import '../modelo/canal.dart';
import '../modelo/conta.dart';
import '../modelo/origem.dart';
import 'biblioteca.dart';

/// Uma lista de Ver TV a caminho do Gestor: leva o último resultado e a origem que já tinha.
Importada daVerTv(Lista l) => Importada(l.conta, l.ultima, l.origem ?? Origem.deVerTv());

class AreaGestor extends ChangeNotifier implements ColecaoListas {
  AreaGestor._(this._pasta);

  final Directory _pasta;
  final List<Lista> _listas = [];

  @override
  List<Lista> get listas => List.unmodifiable(_listas);

  File get _ficheiro => File('${_pasta.path}${Platform.pathSeparator}gestor.json');

  /// O ficheiro existia mas não se conseguiu ler: a 1.ª gravação guarda-o primeiro em .bak.
  bool _porLer = false;

  /// Abre (ou cria) o Gestor em `pasta`; nunca lança (o Gestor não impede a app de abrir).
  /// - um bloqueio passageiro ao ler (antivírus, cópia de segurança) é repetido, como na biblioteca;
  /// - bloqueado de vez: começa vazio e a 1.ª gravação muda o ficheiro antigo para .bak (nada se perde);
  /// - estragado: fica guardado como gestor.json.bak e o Gestor começa vazio.
  static Future<AreaGestor> abrir(Directory pasta,
      {@visibleForTesting Future<String> Function(File f) ler = _lerTexto}) async {
    await pasta.create(recursive: true);
    final g = AreaGestor._(pasta);
    if (await g._ficheiro.exists()) {
      String? texto;
      for (var tentativa = 1; texto == null; tentativa++) {
        try {
          texto = await ler(g._ficheiro);
        } on FileSystemException {
          if (tentativa >= 5) {
            g._porLer = true;
            return g;
          }
          await Future<void>.delayed(Duration(milliseconds: 200 * tentativa));
        }
      }
      try {
        for (final j in (jsonDecode(texto)['listas'] as List)) {
          final l = Lista.deJson(j);
          if (l != null) g._listas.add(l);
        }
      } catch (_) {
        g._listas.clear();
        try {
          await g._ficheiro.copy('${g._ficheiro.path}.bak');
        } on FileSystemException {
          g._porLer = true; // não se copiou: a 1.ª gravação tenta outra vez
        }
      }
    }
    // sem se saber que listas há, os canais delas ficam
    if (!g._porLer) await g._arrumarCanais();
    return g;
  }

  static Future<String> _lerTexto(File f) => f.readAsString();

  /// As listas por id (feito quando é preciso: com mil listas, procurar uma a uma pesava).
  Map<String, Lista>? _porId;

  @override
  Lista? porId(String id) => (_porId ??= {for (final l in _listas) l.id: l})[id];

  @override
  void notifyListeners() {
    _porId = null;
    super.notifyListeners();
  }

  /// Com mais listas do que isto, os resultados gravam-se juntos de [esperaGravar] em [esperaGravar]:
  /// cada gravação escreve o ficheiro inteiro.
  @visibleForTesting
  static int muitas = 200;
  static const esperaGravar = Duration(seconds: 2);
  Timer? _porGravar;

  /// Junta as listas novas (as repetidas, pela chave, só atualizam o resultado se este for
  /// mais recente). Devolve quantas eram novas.
  Future<int> adicionar(Iterable<Importada> importadas) async {
    final porChave = {for (final l in _listas) chave(l.conta): l};
    var novas = 0;
    var proxima = _listas.fold<int>(0, (m, l) => max(m, l.ordem)) + 1;
    for (final i in importadas) {
      final existente = porChave[chave(i.conta)];
      if (existente != null) {
        final u = i.ultima;
        if (u != null && (existente.ultima == null || u.data.isAfter(existente.ultima!.data))) {
          existente.ultima = u;
        }
        existente.origem ??= i.origem;
        continue;
      }
      final l = Lista(id: novoIdLista(), ordem: proxima++, conta: i.conta, ultima: i.ultima, origem: i.origem);
      _listas.add(l);
      porChave[chave(i.conta)] = l;
      novas++;
    }
    await _guardar();
    return novas;
  }

  /// Copia as listas atuais do Player, com o último resultado, sem duplicar.
  Future<int> importarDoPlayer(Biblioteca player) =>
      adicionar(player.listas.map(daVerTv));

  /// Aplica as listas do Gestor de uma cópia de segurança (ver [planearRestauro]). Se a gravação
  /// falhar, tudo volta a como estava; o resultado traz como desfazer.
  Future<ResultadoRestauro> restaurar(List<Lista> doFicheiro, {required bool substituir}) async {
    final plano = planearRestauro(_listas, doFicheiro, substituir: substituir);
    final antes = List.of(_listas);
    Future<void> desfazer() async {
      _listas
        ..clear()
        ..addAll(antes);
      await _guardar();
    }

    _listas
      ..clear()
      ..addAll(plano.listas);
    try {
      await _guardar();
    } catch (_) {
      _listas
        ..clear()
        ..addAll(antes);
      notifyListeners();
      rethrow;
    }
    await _apagarCanais(plano.idsSemCache);
    return ResultadoRestauro(plano, desfazer);
  }

  Future<void> remover(Iterable<String> ids) async {
    final s = ids.toSet();
    _listas.removeWhere((l) => s.contains(l.id));
    await _guardar();
    await _apagarCanais(s);
  }

  Future<void> limpar() => remover([for (final l in _listas) l.id]);

  @override
  Future<void> registarVerificacao(String id, UltimaVerificacao v) async {
    final l = porId(id);
    if (l == null) return;
    l.ultima = v;
    if (_listas.length <= muitas) {
      await _guardar();
    } else {
      _porGravar ??= Timer(esperaGravar, () => _guardar().catchError((Object _) {}));
      notifyListeners();
    }
    // não vai para Ver TV: os canais dela só ocupavam espaço
    if (v.estado == 'nao_funciona') await _apagarCanais([id]);
  }

  // Os canais que a verificação leu, até a lista ir para Ver TV (ver [Biblioteca.receber]).

  Directory get _pastaCanais => Directory('${_pasta.path}${Platform.pathSeparator}canais_gestor');
  File _ficheiroCanais(String id) => File('${_pastaCanais.path}${Platform.pathSeparator}$id.json');

  /// Quanto tempo se guardam os canais de uma lista que não chegou a ser enviada.
  static const validadeCanais = Duration(days: 7);

  /// Quanto podem ocupar todos juntos (uma lista de 100 mil canais tem uns 17 MB): encher o disco
  /// de uma TV impedia de gravar os resultados e as listas.
  @visibleForTesting
  int limiteCanais = 200 * 1024 * 1024;

  /// Uma escrita de cada vez: várias listas grandes a acabar juntas não se codificam ao mesmo tempo.
  Future<void> _escritasCanais = Future.value();

  /// Guarda os canais lidos ao verificar `lista`. Se ela já não estiver no Gestor (ou sair a meio
  /// da escrita), não fica nada.
  Future<void> guardarCanais(Lista lista, ConteudoLista c) {
    final r = _escritasCanais.then((_) => _guardarCanais(lista, c));
    _escritasCanais = r.catchError((_) {});
    return r;
  }

  Future<void> _guardarCanais(Lista lista, ConteudoLista c) async {
    if (porId(lista.id) == null) return;
    final texto = await textoCanais(c);
    if (texto.length > limiteCanais) return;
    await _pastaCanais.create(recursive: true);
    await escreverAtomico(_ficheiroCanais(lista.id), texto);
    if (porId(lista.id) == null) await _apagarCanais([lista.id]);
    await _caberNoLimite();
  }

  /// Acima de [limiteCanais] saem primeiro os das que não funcionam bem e depois os mais antigos
  /// (só se perde a poupança: pedem-se ao abrir a lista).
  Future<void> _caberNoLimite() async {
    try {
      final fs = <({String id, bool funciona, DateTime data, int tamanho})>[];
      var total = 0;
      for (final l in List.of(_listas)) {
        final s = await _ficheiroCanais(l.id).stat();
        if (s.type != FileSystemEntityType.file) continue;
        total += s.size;
        fs.add((id: l.id, funciona: l.ultima?.estado == 'funciona', data: s.modified, tamanho: s.size));
      }
      fs.sort((a, b) => a.funciona != b.funciona ? (a.funciona ? 1 : -1) : a.data.compareTo(b.data));
      for (final f in fs) {
        if (total <= limiteCanais) break;
        await _apagarCanais([f.id]);
        total -= f.tamanho;
      }
    } on FileSystemException {
      // tenta outra vez na próxima escrita
    }
  }

  /// O ficheiro com os canais guardados desta lista (null = não há).
  Future<File?> canaisGuardados(String id) async {
    final f = _ficheiroCanais(id);
    return await f.exists() ? f : null;
  }

  Future<void> _apagarCanais(Iterable<String> ids) async {
    for (final id in ids) {
      try {
        final f = _ficheiroCanais(id);
        if (await f.exists()) await f.delete();
      } on FileSystemException {
        // sai na próxima arrumação
      }
    }
  }

  /// Ao abrir: saem os canais de listas que já não existem, os antigos e os restos de escritas.
  Future<void> _arrumarCanais() async {
    try {
      if (!await _pastaCanais.exists()) return;
      final ficam = {for (final l in _listas) _ficheiroCanais(l.id).path};
      final limite = DateTime.now().subtract(validadeCanais);
      await for (final f in _pastaCanais.list()) {
        if (f is! File) continue;
        if (!ficam.contains(f.path) || (await f.lastModified()).isBefore(limite)) await f.delete();
      }
    } on FileSystemException {
      // fica para a próxima: o Gestor abre na mesma
    }
  }

  Future<void> _gravacoes = Future.value();

  Future<void> _guardar() {
    _porGravar?.cancel();
    _porGravar = null;
    _porId = null;
    // o texto é tirado agora; a escrita espera pela anterior
    final texto = const JsonEncoder.withIndent(' ').convert({
      'versao': 1,
      'listas': [for (final l in _listas) l.paraJson()],
    });
    notifyListeners();
    final r = _gravacoes.then((_) async {
      if (_porLer) {
        // o ficheiro que não se leu não é reescrito por cima: vai para .bak
        await _ficheiro.rename('${_ficheiro.path}.bak');
        _porLer = false;
      }
      await escreverAtomico(_ficheiro, texto);
    });
    _gravacoes = r.catchError((_) {});
    return r;
  }
}
