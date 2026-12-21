import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../idioma/idioma.dart';

const _canal = MethodChannel('player_iptv/ficheiros');

/// O aparelho não tem com que escolher ficheiros (muitas Android TV): o Android abria um
/// substituto que só mostra um aviso em inglês e devolvia «nada escolhido».
class SemEscolhaDeFicheiros implements Exception {
  const SemEscolhaDeFicheiros();
  @override
  String toString() => tr('Este aparelho não tem uma app para escolher ficheiros. Instala um gestor de ficheiros e tenta outra vez.');
}

/// A janela do sistema para escolher ficheiros (vazia = cancelada). Lança
/// [SemEscolhaDeFicheiros] se o Android não tiver nenhuma app para isso.
Future<List<PlatformFile>> escolherFicheiros(String titulo) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    bool? tem;
    try {
      tem = await _canal.invokeMethod<bool>('temEscolha');
    } catch (_) {/* sem resposta: tenta-se abrir na mesma */}
    if (tem == false) throw const SemEscolhaDeFicheiros();
  }
  return FilePicker.pickFiles(dialogTitle: titulo);
}
