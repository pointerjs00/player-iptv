import 'dart:async';

import '../dados/preferencias.dart';
import '../idioma/idioma.dart';
import '../janelas/sinal_player.dart';
import 'servico.dart';

/// Enquanto se vê um canal, a verificação não disputa o servidor, o MAC nem a rede com a imagem: larga
/// o servidor dessa lista e segue mais devagar com os outros (sem se saber de que lista é, pára).
/// Volta ao normal [espera] depois de o player fechar, para sair de um canal e abrir logo outro não a
/// pôr a andar pelo meio. Se alguém a retomar à mão, fica a andar até ao próximo player.
/// Desliga-se em «Como verificar» ([Preferencias.pausarAoVer]).
class PausaDuranteOPlayer {
  PausaDuranteOPlayer(this._servico, this._sinal, {this.espera = const Duration(seconds: 10), Preferencias? preferencias})
      : _prefs = preferencias ?? Preferencias.atual {
    _sinal.addListener(_aoMudar);
    _prefs.addListener(_aoMudarOpcao);
    if (_sinal.aberto && _ligada) _ceder();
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
      _continuar();
    } else if (_sinal.aberto) {
      _ceder();
    }
  }

  void _ceder() {
    final conta = _sinal.conta;
    if (conta == null) return _servico.pausar();
    _servico
      ..verCanalDe(conta)
      ..retomar();
  }

  void _continuar() => _servico
    ..verCanalDe(null)
    ..retomar();

  /// O que o player diz ao abrir com uma verificação a meio.
  String? _aviso() {
    if (!_servico.ocupado) return null;
    final faltam = _servico.total - _servico.feitas;
    return _servico.emPausa
        ? tr('Verificação em pausa enquanto vês · {0} por verificar', [faltam])
        : tr('A verificação continua nos outros servidores · {0} por verificar', [faltam]);
  }

  void _aoMudar() {
    _retoma?.cancel();
    _retoma = null;
    _sinal.aviso = null;
    if (!_ligada) return;
    if (_sinal.aberto) {
      _ceder();
      _sinal.aviso = _aviso();
    } else {
      _retoma = Timer(espera, _continuar);
    }
  }

  /// Larga o sinal; o serviço fica como está.
  void dispose() {
    _retoma?.cancel();
    _sinal.removeListener(_aoMudar);
    _prefs.removeListener(_aoMudarOpcao);
  }
}
