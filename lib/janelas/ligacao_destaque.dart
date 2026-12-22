/// O vídeo do destaque de Ver TV ocupa uma ligação ao servidor, e muitas listas só dão uma. Quem
/// vai abrir um canal pede-a primeiro ([largar]), como quando se troca de canal no player.
class LigacaoDestaque {
  LigacaoDestaque({this.limite = const Duration(milliseconds: 1500)});

  /// A da app.
  static final instancia = LigacaoDestaque();

  /// O máximo que se espera pelo fecho: um vídeo preso nunca impede um canal de abrir.
  final Duration limite;

  final _abertos = <Object, void Function()>{};
  final _aFechar = <Future<void>>{};

  /// Há um vídeo no destaque (ou a abrir)?
  bool get ocupada => _abertos.isNotEmpty;

  /// `dono` vai abrir um vídeo; `largar` tem de acabar em [deixar].
  void ocupar(Object dono, void Function() largar) => _abertos[dono] = largar;

  /// `dono` deixou o vídeo; `fecho` acaba quando a ligação estiver fechada (null: não chegou a abrir).
  void deixar(Object dono, Future<void>? fecho) {
    _abertos.remove(dono);
    if (fecho == null) return;
    late final Future<void> f;
    f = fecho.then<void>((_) {}, onError: (_) {}).whenComplete(() => _aFechar.remove(f));
    _aFechar.add(f);
  }

  /// Fecha o vídeo do destaque e espera (no máximo [limite]) que a ligação fique livre.
  Future<void> largar() async {
    for (final fechar in _abertos.values.toList()) {
      fechar();
    }
    if (_aFechar.isEmpty) return;
    await Future.wait(_aFechar.toList()).timeout(limite, onTimeout: () => const []);
  }
}
