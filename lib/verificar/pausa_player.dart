import 'dart:async';

import '../janelas/sinal_player.dart';
import 'servico.dart';

/// Enquanto se vê um canal, a verificação faz pausa: não disputa a rede nem o MAC com a imagem.
/// Retoma [espera] depois de o player fechar, para sair de um canal e abrir logo outro não a
/// pôr a andar pelo meio. Se alguém a retomar à mão, fica a andar até ao próximo player.
class PausaDuranteOPlayer {
  PausaDuranteOPlayer(this._servico, this._sinal, {this.espera = const Duration(seconds: 10)}) {
    _sinal.addListener(_aoMudar);
    if (_sinal.aberto) _servico.pausar();
  }

  final ServicoVerificacao _servico;
  final SinalPlayer _sinal;
  final Duration espera;
  Timer? _retoma;

  void _aoMudar() {
    _retoma?.cancel();
    _retoma = null;
    if (_sinal.aberto) {
      _servico.pausar();
    } else {
      _retoma = Timer(espera, _servico.retomar);
    }
  }

  /// Larga o sinal; o serviço fica como está.
  void dispose() {
    _retoma?.cancel();
    _sinal.removeListener(_aoMudar);
  }
}
