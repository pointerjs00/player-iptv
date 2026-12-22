import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'barra_teclas.dart';
import 'ecra.dart';
import 'movimento.dart';
import 'tokens.dart';
import '../../idioma/idioma.dart';

enum MensagemTipo { info, sucesso, erro, progresso }

/// Uma mensagem à vista no canto de cima.
class Mensagem {
  const Mensagem(this.id, this.texto, this.tipo, this.acao, this.aoAcao, [this.acaoUtil]);

  /// A mesma mensagem repetida guarda o número: não volta a entrar.
  final int id;
  final String texto;
  final MensagemTipo tipo;
  final String? acao;
  final VoidCallback? aoAcao;

  /// Se a ação ainda serve (null = sempre); ver [ControladorMensagens.reverAcao].
  final bool Function()? acaoUtil;
}

/// Guarda as mensagens à vista: no máximo uma com ação e uma simples por baixo dela, para um
/// «Guardado» não levar o «Desfazer» de há dois segundos. Dentro de cada espécie, a nova substitui a
/// anterior; uma com ação fica com o canto só para ela.
///
/// Vive no [AnfitriaoMensagens] da app (ou, sem ele, na `TelaPrincipal`). Enquanto uma mensagem com
/// ação está de facto à vista, a tecla Menu do comando ativa a ação antes de chegar ao ecrã (sem
/// passar pelo foco, por isso nunca o rouba); sem ela, a tecla Menu é do ecrã.
class ControladorMensagens extends ChangeNotifier {
  Mensagem? _simples, _comAcao;
  Timer? _fimSimples, _fimAcao;
  int _ultimo = 0;
  bool _ouve = false;

  /// A sobreposição está tapada por outra rota (só acontece com a da `TelaPrincipal`, quando a
  /// lista aberta ou o player estão por cima): a mensagem não se vê e a tecla Menu não é dela.
  bool tapada = false;

  Mensagem? get simples => _simples;
  Mensagem? get comAcao => _comAcao;

  /// Quanto tempo fica: o de ler o texto. Um erro fica mais, porque ninguém está à espera dele.
  static Duration tempoPara(String texto, MensagemTipo tipo) {
    final minimo = tipo == MensagemTipo.erro ? 7000 : 4000;
    return Duration(milliseconds: (2000 + texto.length * 60).clamp(minimo, 12000));
  }

  /// `duracao` null = o tempo de ler o texto ([tempoPara]); com ação, nunca menos de 8 s.
  void mostrar(String texto,
      {MensagemTipo tipo = MensagemTipo.info,
      String? acao,
      VoidCallback? aoAcao,
      bool Function()? acaoUtil,
      Duration? duracao}) {
    final temAcao = acao != null && aoAcao != null;
    var d = duracao ?? tempoPara(texto, tipo);
    if (temAcao && d < const Duration(seconds: 8)) d = const Duration(seconds: 8);
    final antes = temAcao ? _comAcao : _simples;
    final repetida = antes != null && antes.texto == texto && antes.tipo == tipo && antes.acao == (temAcao ? acao : null);
    final m = Mensagem(repetida ? antes.id : ++_ultimo, texto, tipo, temAcao ? acao : null, temAcao ? aoAcao : null, acaoUtil);
    // a que tinha uma ação que já não serve é uma simples: sai como elas
    if (temAcao || _comAcao?.aoAcao == null) _tirar(_comAcao);
    _tirar(_simples);
    if (temAcao) {
      _comAcao = m;
      if (!_ouve) {
        // antes do foco: se a tecla é da mensagem, o ecrã não a recebe
        FocusManager.instance.addEarlyKeyEventHandler(_tecla);
        _ouve = true;
      }
    } else {
      _simples = m;
    }
    _contar(m, d);
    notifyListeners();
  }

  void _contar(Mensagem m, Duration d) {
    final t = Timer(d, () => fechar(m));
    if (identical(m, _comAcao)) {
      _fimAcao?.cancel();
      _fimAcao = t;
    } else {
      _fimSimples?.cancel();
      _fimSimples = t;
    }
  }

  /// O rato está em cima: não some enquanto se lê ou se vai ao botão.
  void esperar(Mensagem m) {
    if (identical(m, _comAcao)) _fimAcao?.cancel();
    if (identical(m, _simples)) _fimSimples?.cancel();
  }

  /// O rato saiu: some daqui a pouco.
  void continuar(Mensagem m) {
    if (identical(m, _comAcao) || identical(m, _simples)) _contar(m, const Duration(seconds: 3));
  }

  /// Mudou-se de sítio: se a ação deixou de servir ("Ir para Ver TV" já em Ver TV), a mensagem
  /// fica só com o texto e a tecla Menu volta a ser do ecrã.
  void reverAcao() {
    final m = _comAcao;
    if (m == null || m.aoAcao == null || m.acaoUtil?.call() != false) return;
    _comAcao = Mensagem(m.id, m.texto, m.tipo, null, null);
    _contar(_comAcao!, const Duration(seconds: 3));
    _largarTecla();
    notifyListeners();
  }

  void _largarTecla() {
    if (!_ouve) return;
    FocusManager.instance.removeEarlyKeyEventHandler(_tecla);
    _ouve = false;
  }

  bool _tirar(Mensagem? m) {
    if (m == null) return false;
    if (identical(m, _comAcao)) {
      _fimAcao?.cancel();
      _comAcao = null;
      _largarTecla();
      return true;
    }
    if (identical(m, _simples)) {
      _fimSimples?.cancel();
      _simples = null;
      return true;
    }
    return false;
  }

  /// Fecha uma mensagem (null = todas).
  void fechar([Mensagem? m]) {
    final mudou = m == null ? [_tirar(_comAcao), _tirar(_simples)].contains(true) : _tirar(m);
    if (mudou) notifyListeners();
  }

  /// Executa a ação da mensagem (e fecha-a). Uma que já está a sair do ecrã não faz nada.
  void ativarAcao([Mensagem? m]) {
    final atual = _comAcao;
    if (atual == null || (m != null && !identical(m, atual))) return;
    fechar(atual);
    atual.aoAcao?.call();
  }

  /// No Windows a ação é do rato: a tecla Menu continua a abrir as opções do que tem o foco.
  static bool get _comComando => defaultTargetPlatform == TargetPlatform.android;

  KeyEventResult _tecla(KeyEvent e) {
    if (!_comComando ||
        e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.contextMenu || _comAcao?.aoAcao == null || tapada) {
      return KeyEventResult.ignored;
    }
    ativarAcao();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _fimSimples?.cancel();
    _fimAcao?.cancel();
    _largarTecla();
    super.dispose();
  }
}

/// Dá aos ecrãs o [ControladorMensagens] do [AnfitriaoMensagens] (ou da `TelaPrincipal`).
class MensagensHost extends InheritedWidget {
  const MensagensHost({super.key, required this.controlador, required super.child});
  final ControladorMensagens controlador;

  static ControladorMensagens? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MensagensHost>()?.controlador;

  @override
  bool updateShouldNotify(MensagensHost old) => controlador != old.controlador;
}

/// Onde começa o canto das mensagens: por baixo da barra do topo dos ecrãs (título, Voltar e o
/// indicador de atividade no canto direito), para nunca tapar o indicador.
const alturaBarraTopo = 64.0;

/// O anfitrião das mensagens da app inteira: vive no `MaterialApp.builder`, por cima do
/// Navigator, por isso todas as rotas (a casca, a lista aberta, o player do Android) partilham
/// o mesmo canto superior direito e a mesma tecla Menu.
class AnfitriaoMensagens extends StatefulWidget {
  const AnfitriaoMensagens({super.key, required this.child});
  final Widget child;

  @override
  State<AnfitriaoMensagens> createState() => _AnfitriaoMensagensState();
}

class _AnfitriaoMensagensState extends State<AnfitriaoMensagens> {
  final _controlador = ControladorMensagens();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MensagensHost(
        controlador: _controlador,
        child: Stack(children: [
          Positioned.fill(child: widget.child),
          SobreposicaoMensagens(controlador: _controlador),
        ]),
      );
}

typedef Mensageiro = void Function(String texto,
    {MensagemTipo tipo, String? acao, VoidCallback? aoAcao, Duration? duracao});

/// Mostra uma mensagem em cima (à direita; no telemóvel, à largura do ecrã). Fica o tempo de a ler. Com
/// `acao` (e `aoAcao`) dura pelo menos 8 s e tem um botão; na TV ativa-se com a tecla Menu do comando.
/// Sem anfitrião (a janela do player no Windows, um ecrã testado sozinho) cai numa SnackBar.
void mostrarMensagem(BuildContext context, String texto,
    {MensagemTipo tipo = MensagemTipo.info,
    String? acao,
    VoidCallback? aoAcao,
    Duration? duracao}) {
  mensageiroDe(context)(texto, tipo: tipo, acao: acao, aoAcao: aoAcao, duracao: duracao);
}

/// O mesmo que [mostrarMensagem], mas apanha já o destino: serve para avisos que chegam
/// depois de um `await`, quando já não se pode usar o `context`.
Mensageiro mensageiroDe(BuildContext context) {
  final c = MensagensHost.maybeOf(context);
  if (c != null) return c.mostrar;
  final m = ScaffoldMessenger.maybeOf(context);
  return (texto, {tipo = MensagemTipo.info, acao, aoAcao, duracao}) {
    if (m == null) return;
    m
      ..clearSnackBars()
      ..removeCurrentSnackBar(); // uma de cada vez: a nova substitui a anterior
    m.showSnackBar(SnackBar(
      content: Text(texto),
      duration: duracao ?? ControladorMensagens.tempoPara(texto, tipo),
      action: acao != null && aoAcao != null ? SnackBarAction(label: acao, onPressed: aoAcao) : null,
    ));
  };
}

/// A sobreposição no canto superior direito. Não recebe foco. Dentro de uma rota (a da
/// `TelaPrincipal`, sem anfitrião na app), marca o controlador como tapado quando essa rota não
/// é a de cima.
class SobreposicaoMensagens extends StatefulWidget {
  const SobreposicaoMensagens({super.key, required this.controlador});
  final ControladorMensagens controlador;

  @override
  State<SobreposicaoMensagens> createState() => _SobreposicaoMensagensState();
}

class _SobreposicaoMensagensState extends State<SobreposicaoMensagens> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.controlador.tapada = !(ModalRoute.of(context)?.isCurrent ?? true);
  }

  @override
  void didUpdateWidget(SobreposicaoMensagens antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.controlador != widget.controlador) {
      widget.controlador.tapada = !(ModalRoute.of(context)?.isCurrent ?? true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context);
    final alinhar = telemovel ? Alignment.topCenter : Alignment.topRight;
    return Positioned(
      // por baixo da barra do topo: o indicador de atividade está no canto e não fica tapado
      top: alturaBarraTopo,
      left: Tokens.e16,
      right: Tokens.e16,
      child: SafeArea(
        child: ExcludeFocus(
          child: Align(
            alignment: alinhar,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: telemovel ? 480 : (ecraTv(context) ? 420 : 380)),
              child: ListenableBuilder(
                listenable: widget.controlador,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: telemovel ? CrossAxisAlignment.stretch : CrossAxisAlignment.end,
                  children: [
                    for (final m in [widget.controlador.comAcao, widget.controlador.simples])
                      _Lugar(m, widget.controlador, alinhar),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O lugar de uma mensagem: a nova entra a deslizar e a que sai desvanece-se, mais depressa.
class _Lugar extends StatelessWidget {
  const _Lugar(this.m, this.controlador, this.alinhar);
  final Mensagem? m;
  final ControladorMensagens controlador;
  final Alignment alinhar;

  @override
  Widget build(BuildContext context) {
    final m = this.m;
    // vem do lado de que está mais perto: da direita, ou de cima no telemóvel
    final de = alinhar == Alignment.topRight ? const Offset(.12, 0) : const Offset(0, -.3);
    return AnimatedSwitcher(
      duration: duracaoAnimada(context),
      reverseDuration: duracaoAnimada(context, Tokens.duracaoSaidaRapida),
      switchInCurve: Tokens.curva,
      switchOutCurve: Tokens.curvaSaida.flipped,
      layoutBuilder: (atual, saem) => Stack(alignment: alinhar, children: [...saem, ?atual]),
      transitionBuilder: (filho, a) => FadeTransition(
          opacity: a, child: SlideTransition(position: a.drive(Tween(begin: de, end: Offset.zero)), child: filho)),
      child: m == null
          ? const SizedBox.shrink(key: ValueKey(0))
          : Padding(
              key: ValueKey(m.id),
              padding: const EdgeInsets.only(bottom: Tokens.e8),
              child: RepaintBoundary(
                  child: Semantics(liveRegion: true, container: true, child: _Cartao(m, controlador))),
            ),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao(this.m, this.controlador);
  final Mensagem m;
  final ControladorMensagens controlador;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context), telemovel = ecraTelemovel(context);
    final (cor, fundo, icone) = switch (m.tipo) {
      MensagemTipo.sucesso => (Tokens.ok, Tokens.fundoOk, Icons.check_rounded),
      MensagemTipo.erro => (Tokens.mau, Tokens.fundoMau, Icons.priority_high_rounded),
      _ => (Tokens.anelFoco, Tokens.superficie3, Icons.info_outline_rounded),
    };
    // o que se pode fazer com ela: a ação ou, num erro, fechá-la
    final fecha = !tv && (m.acao != null || m.tipo == MensagemTipo.erro);
    Widget passar(Widget w) => m.aoAcao == null ? IgnorePointer(child: w) : w;
    final corpo = Container(
      key: const Key('mensagem'),
      padding: EdgeInsets.fromLTRB(Tokens.e12, Tokens.e12, fecha ? Tokens.e4 : Tokens.e16, Tokens.e12),
      decoration: BoxDecoration(
        color: Tokens.superficie2,
        borderRadius: BorderRadius.circular(Tokens.raioBotao),
        border: Border.all(color: Tokens.bordaCartao),
        boxShadow: Tokens.sombra2,
      ),
      child: Row(mainAxisSize: telemovel ? MainAxisSize.max : MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        passar(Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: fundo, shape: BoxShape.circle),
          child: m.tipo == MensagemTipo.progresso
              ? SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: cor))
              : Icon(icone, size: 18, color: cor),
        )),
        const SizedBox(width: Tokens.e12),
        Flexible(
          fit: telemovel ? FlexFit.tight : FlexFit.loose,
          child: passar(Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              // a primeira linha fica ao meio do ícone
              padding: const EdgeInsets.only(top: Tokens.e4),
              child: Text(m.texto,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Tokens.texto, fontSize: 15, height: 1.35)),
            ),
            if (m.acao != null)
              Padding(padding: const EdgeInsets.only(top: Tokens.e8), child: tv ? _teclaMenu(m.acao!) : _botao(m.acao!)),
          ])),
        ),
        if (fecha)
          Padding(
            padding: const EdgeInsets.only(left: Tokens.e4),
            child: InkResponse(
              key: const Key('fechar-mensagem'),
              onTap: () => controlador.fechar(m),
              radius: 18,
              child: Padding(
                padding: const EdgeInsets.all(Tokens.e4),
                child: Icon(Icons.close_rounded, size: 20, color: Tokens.texto2, semanticLabel: tr('Fechar')),
              ),
            ),
          ),
      ]),
    );
    return Material(
      type: MaterialType.transparency,
      child: MouseRegion(
        opaque: fecha,
        hitTestBehavior: fecha ? null : HitTestBehavior.translucent,
        onEnter: (_) => controlador.esperar(m),
        onExit: (_) => controlador.continuar(m),
        child: m.aoAcao == null && !fecha
            // só informa: os toques e os cliques passam para o que está por baixo
            ? IgnorePointer(child: corpo)
            : GestureDetector(
                behavior: m.aoAcao == null ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
                onTap: m.aoAcao == null ? null : () => controlador.ativarAcao(m),
                // com o dedo atira-se para cima
                onVerticalDragEnd:
                    telemovel ? (d) => (d.primaryVelocity ?? 0) < -150 ? controlador.fechar(m) : null : null,
                child: corpo,
              ),
      ),
    );
  }

  /// O clique é do cartão todo: o botão mostra o que ele faz.
  Widget _botao(String acao) => Semantics(
        button: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: Tokens.e12, vertical: 6),
          decoration: BoxDecoration(
              color: Tokens.filtroEscolhido, borderRadius: BorderRadius.circular(Tokens.raioPequeno)),
          child: Text(acao, style: const TextStyle(color: Tokens.texto, fontSize: 14, fontWeight: FontWeight.w600)),
        ),
      );

  Widget _teclaMenu(String acao) => Row(mainAxisSize: MainAxisSize.min, children: [
        TeclaDica(tr('Menu')),
        const SizedBox(width: Tokens.e8),
        Flexible(
          child: Text(acao,
              style: const TextStyle(color: Tokens.anelFoco, fontSize: 14, fontWeight: FontWeight.w600)),
        ),
      ]);
}
