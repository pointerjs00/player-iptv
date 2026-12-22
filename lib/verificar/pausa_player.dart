import 'dart:async';

import '../dados/preferencias.dart';
import '../idioma/idioma.dart';
import '../janelas/sinal_player.dart';
import 'servico.dart';

/// Enquanto se vê um canal, a verificação faz pausa: não disputa a rede nem o MAC com a imagem.
/// Retoma [espera] depois de o player fechar, para sair de um canal e abrir logo outro não a
/// pôr a andar pelo meio. Se alguém a retomar à mão, fica a andar até ao próximo player.
/// Desliga-se em «Como verificar» ([Preferencias.pausarAoVer]).
class PausaDuranteOPlayer {
  PausaDuranteOPlayer(this._servico, this._sinal, {this.espera = const Duration(seconds: 10), Preferencias? preferencias})
      : _prefs = preferencias ?? Preferencias.atual {
    _sinal.addListener(_aoMudar);
    _prefs.addListener(_aoMudarOpcao);
    if (_sinal.aberto && _ligada) _servico.pausar();
  }

  final ServicoVerificacao _servico;
  final SinalPlayer _sinal;
  final Duration espera;
  final Preferencias _prefs;
  late bool _ligada = _prefs.pausarAoVer;
  Timer? _retoma;

  void _aoMudarOpcao() {
    if (_prefs.pausarAoVer == _ligada) return;
    _ligada = _prefs.pausarAoVer;
    _retoma?.cancel();
    if (!_ligada) {
      _servico.retomar();
    } else if (_sinal.aberto) {
      _servico.pausar();
    }
  }

  /// O que o player diz ao abrir com uma verificação a meio.
  String? _aviso() {
    if (!_servico.ocupado) return null;
    return tr('Verificação em pausa enquanto vês · {0} por verificar', [_servico.total - _servico.feitas]);
  }

  void _aoMudar() {
    _retoma?.cancel();
    _retoma = null;
    _sinal.aviso = null;
    if (!_ligada) return;
    if (_sinal.aberto) {
      _servico.pausar();
      _sinal.aviso = _aviso();
    } else {
      _retoma = Timer(espera, _servico.retomar);
    }
  }

  /// Larga o sinal; o serviço fica como está.
  void dispose() {
    _retoma?.cancel();
    _sinal.removeListener(_aoMudar);
    _prefs.removeListener(_aoMudarOpcao);
  }
}
