import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'barra_teclas.dart';
import 'ecra.dart';
import 'movimento.dart';
import 'tokens.dart';
import '../../idioma/idioma.dart';

enum MensagemTipo { info, sucesso, erro, progresso }

/// Uma mensagem à vista, em cima ao centro.
class Mensagem {
  const Mensagem(this.id, this.lugar, this.texto, this.tipo, this.acao, this.aoAcao, [this.acaoUtil]);

  /// A mesma mensagem repetida guarda o número: não volta a entrar.
  final int id;

  /// A pílula em que está: a que substitui outra fica na dela, que muda de tamanho e de conteúdo.
  final int lugar;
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
    // «A verificar…» passa a «Terminou» na mesma pílula, tenha ou não ação
    final sai = antes ?? (temAcao ? _simples : (_comAcao?.aoAcao == null ? _comAcao : null));
    final id = repetida ? antes.id : ++_ultimo;
    final m = Mensagem(id, sai?.lugar ?? id, texto, tipo, temAcao ? acao : null, temAcao ? aoAcao : null, acaoUtil);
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
    _comAcao = Mensagem(m.id, m.lugar, m.texto, m.tipo, null, null);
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

/// O anfitrião das mensagens da app inteira: vive no `MaterialApp.builder`, por cima do
/// Navigator, por isso todas as rotas (a casca, a lista aberta, o player do Android) partilham
/// o mesmo sítio, em cima ao centro, e a mesma tecla Menu.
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

/// Mostra uma mensagem em cima, ao centro. Fica o tempo de a ler. Com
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

/// As pílulas em cima, ao centro: a zona livre do cabeçalho, entre o título e o indicador de
/// atividade. Não recebe foco. Dentro de uma rota (a da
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
      antigo.controlador.removeListener(_acertar);
      widget.controlador.addListener(_acertar);
      _pilulas = _vivas;
      widget.controlador.tapada = !(ModalRoute.of(context)?.isCurrent ?? true);
    }
  }

  /// As pílulas no ecrã, de cima para baixo, com as que ainda estão a sair.
  var _pilulas = <Mensagem>[];

  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_acertar);
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_acertar);
    super.dispose();
  }

  List<Mensagem> get _vivas => [?widget.controlador.comAcao, ?widget.controlador.simples];

  void _acertar() {
    final vivas = _vivas;
    setState(() {
      final saem = semAnimacoes(context)
          ? const <Mensagem>[]
          : [for (final p in _pilulas) if (!vivas.any((m) => m.lugar == p.lugar)) p];
      _pilulas = [...vivas];
      // a que sai fica onde estava
      for (final p in saem) {
        _pilulas.insert(p.acao != null ? 0 : _pilulas.length, p);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vivas = _vivas;
    return Positioned(
      top: Tokens.e12,
      left: Tokens.e16,
      right: Tokens.e16,
      child: SafeArea(
        child: ExcludeFocus(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final m in _pilulas)
                  _Pilula(
                    key: ValueKey(m.lugar),
                    m: m,
                    controlador: widget.controlador,
                    sai: !vivas.any((v) => v.lugar == m.lugar),
                    aoSair: () => setState(() => _pilulas = [for (final p in _pilulas) if (p.lugar != m.lugar) p]),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// O movimento de uma pílula: cai de cima com uma mola, segue o dedo e sai por onde entrou.
class _Pilula extends StatefulWidget {
  const _Pilula({super.key, required this.m, required this.controlador, required this.sai, required this.aoSair});
  final Mensagem m;
  final ControladorMensagens controlador;
  final bool sai;
  final VoidCallback aoSair;

  @override
  State<_Pilula> createState() => _PilulaState();
}

class _PilulaState extends State<_Pilula> with TickerProviderStateMixin {
  static final _mola = SpringDescription.withDampingRatio(mass: 1, stiffness: 340, ratio: .74);
  static const _largarAcimaDe = 24.0;

  /// 0 = fora, 1 = no sítio (a mola passa um pouco de 1).
  late final _entrada = AnimationController.unbounded(vsync: this, value: 0)
    ..addStatusListener((e) {
      if (e == AnimationStatus.completed && widget.sai) widget.aoSair();
    });
  late final _dedo = AnimationController.unbounded(vsync: this, value: 0);
  bool _comecou = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_comecou) return;
    _comecou = true;
    if (semAnimacoes(context)) {
      _entrada.value = 1;
    } else {
      unawaited(_entrada.animateWith(SpringSimulation(_mola, 0, 1, 0, snapToEnd: true)));
    }
  }

  @override
  void didUpdateWidget(_Pilula antigo) {
    super.didUpdateWidget(antigo);
    if (!widget.sai || antigo.sai) return;
    if (_entrada.value == 0) {
      // fechou-se antes de se ver: não há nada para animar
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.aoSair();
      });
      return;
    }
    unawaited(_entrada.animateTo(0, duration: Tokens.duracaoSaida, curve: Curves.easeInCubic));
  }

  @override
  void dispose() {
    _entrada.dispose();
    _dedo.dispose();
    super.dispose();
  }

  /// Para cima vai com o dedo; para baixo resiste.
  void _arrastar(DragUpdateDetails d) => _dedo.value += _dedo.value + d.delta.dy > 0 ? d.delta.dy * .2 : d.delta.dy;

  void _largar(double velocidade) {
    if (_dedo.value == 0) return; // foi um toque
    if (velocidade < -150 || _dedo.value < -_largarAcimaDe) {
      widget.controlador.fechar(widget.m);
    } else if (semAnimacoes(context)) {
      _dedo.value = 0;
    } else {
      unawaited(_dedo.animateWith(SpringSimulation(_mola, _dedo.value, 0, velocidade, snapToEnd: true)));
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: widget.sai,
        child: AnimatedBuilder(
          animation: Listenable.merge([_entrada, _dedo]),
          builder: (_, filho) {
            final v = _entrada.value, dentro = v.clamp(0.0, 1.0);
            return Align(
              alignment: Alignment.topCenter,
              widthFactor: 1,
              // as outras chegam-se para o lugar dela
              heightFactor: dentro,
              child: Transform.translate(
                offset: Offset(0, -28 * (1 - v) + _dedo.value),
                child: Transform.scale(
                  scale: math.max(0, .82 + .18 * v),
                  alignment: Alignment.topCenter,
                  child: Opacity(opacity: math.min(1, dentro * 1.8), child: filho),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: Tokens.e8),
            child: RepaintBoundary(
              child: Semantics(
                liveRegion: true,
                container: true,
                child: _Cartao(widget.m, widget.controlador, aoArrastar: _arrastar, aoLargar: _largar),
              ),
            ),
          ),
        ),
      );
}

class _Cartao extends StatelessWidget {
  const _Cartao(this.m, this.controlador, {required this.aoArrastar, required this.aoLargar});
  final Mensagem m;
  final ControladorMensagens controlador;
  final ValueChanged<DragUpdateDetails> aoArrastar;
  final ValueChanged<double> aoLargar;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context), telemovel = ecraTelemovel(context);
    // no telemóvel a que tem ação atira-se para cima: o × tirava o lugar ao texto
    final fecha = !tv && (m.tipo == MensagemTipo.erro || (m.acao != null && !telemovel));
    Widget passar(Widget w) => m.aoAcao == null ? IgnorePointer(child: w) : w;
    final conteudo = Padding(
      padding: EdgeInsets.fromLTRB(10, Tokens.e8, fecha || (m.acao != null && !tv) ? Tokens.e8 : 18, Tokens.e8),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        passar(_Sinal(m.tipo, key: ValueKey(m.tipo))),
        const SizedBox(width: 10),
        Flexible(
          child: passar(_Aparecer(
            key: ValueKey(m.id),
            child: Text(m.texto,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Tokens.texto, fontSize: 15, height: 1.3, fontWeight: FontWeight.w500)),
          )),
        ),
        if (m.acao != null) ...[
          const SizedBox(width: Tokens.e16),
          _Aparecer(key: ValueKey(('acao', m.id)), child: tv ? _teclaMenu(m.acao!) : _botao(m.acao!)),
        ],
        if (fecha)
          Padding(
            padding: const EdgeInsets.only(left: Tokens.e4),
            child: InkResponse(
              key: const Key('fechar-mensagem'),
              onTap: () => controlador.fechar(m),
              radius: 18,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, size: 18, color: Tokens.texto2, semanticLabel: tr('Fechar')),
              ),
            ),
          ),
      ]),
    );
    final corpo = Container(
      key: const Key('mensagem'),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: const BoxDecoration(
        // uma linha faz uma pílula; várias, um cartão muito redondo
        borderRadius: BorderRadius.all(Radius.circular(24)),
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.superficie3, Tokens.superficie2]),
        border: Border.fromBorderSide(BorderSide(color: Tokens.bordaPilula)),
        boxShadow: Tokens.sombra3,
      ),
      child: semAnimacoes(context)
          ? conteudo
          : AnimatedSize(
              // o sinal fica quieto e a pílula cresce para a direita dele
              alignment: Alignment.centerLeft,
              duration: Tokens.duracaoLenta,
              curve: Tokens.curva,
              child: conteudo),
    );
    return Material(
      type: MaterialType.transparency,
      child: MouseRegion(
        opaque: fecha,
        hitTestBehavior: fecha ? null : HitTestBehavior.translucent,
        onEnter: (_) => controlador.esperar(m),
        onExit: (_) => controlador.continuar(m),
        // a que só informa deixa passar os toques e os cliques para o que está por baixo
        child: IgnorePointer(
          ignoring: m.aoAcao == null && !fecha,
          child: Semantics(
            onDismiss: m.aoAcao == null && !fecha ? null : () => controlador.fechar(m),
            child: GestureDetector(
              behavior: m.aoAcao == null ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
              onTap: m.aoAcao == null ? null : () => controlador.ativarAcao(m),
              onVerticalDragUpdate: telemovel ? aoArrastar : null,
              onVerticalDragEnd: telemovel ? (d) => aoLargar(d.primaryVelocity ?? 0) : null,
              onVerticalDragCancel: telemovel ? () => aoLargar(0) : null,
              child: corpo,
            ),
          ),
        ),
      ),
    );
  }

  /// O clique é da pílula toda: o botão mostra o que ele faz. Claro, como o separador escolhido.
  Widget _botao(String acao) => Semantics(
        button: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32, maxWidth: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration:
              BoxDecoration(color: Tokens.texto, borderRadius: BorderRadius.circular(Tokens.raioBotao + 2)),
          child: Text(acao,
              style: const TextStyle(color: Tokens.fundo, fontSize: 14, height: 1.3, fontWeight: FontWeight.w600)),
        ),
      );

  Widget _teclaMenu(String acao) => Row(mainAxisSize: MainAxisSize.min, children: [
        TeclaDica(tr('Menu')),
        const SizedBox(width: Tokens.e8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(acao,
              style: const TextStyle(color: Tokens.anelFoco, fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ]);
}

/// O texto novo aparece enquanto a pílula muda de tamanho.
class _Aparecer extends StatelessWidget {
  const _Aparecer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: semAnimacoes(context) ? 1 : 0, end: 1),
        duration: duracaoAnimada(context),
        curve: Curves.easeOut,
        builder: (_, v, filho) => Opacity(opacity: v, child: filho),
        child: child,
      );
}

/// O sinal do tipo, num círculo cheio: salta para o sítio, e o visto desenha-se.
class _Sinal extends StatelessWidget {
  const _Sinal(this.tipo, {super.key});
  final MensagemTipo tipo;

  @override
  Widget build(BuildContext context) {
    if (tipo == MensagemTipo.progresso) {
      return const SizedBox.square(
        dimension: 28,
        child: Padding(
          padding: EdgeInsets.all(3),
          child: CircularProgressIndicator(strokeWidth: 2.5, strokeCap: StrokeCap.round, color: Tokens.anelFoco),
        ),
      );
    }
    final cor = switch (tipo) {
      MensagemTipo.sucesso => Tokens.ok,
      MensagemTipo.erro => Tokens.mau,
      _ => Tokens.anelFoco,
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: semAnimacoes(context) ? 1 : 0, end: 1),
      duration: duracaoAnimada(context, const Duration(milliseconds: 420)),
      builder: (_, v, _) => Transform.scale(
        scale: .5 + .5 * Curves.easeOutBack.transform(math.min(1, v / .7)),
        child: CustomPaint(size: const Size.square(28), painter: _PintorSinal(tipo, cor, v)),
      ),
    );
  }
}

class _PintorSinal extends CustomPainter {
  const _PintorSinal(this.tipo, this.cor, this.t);
  final MensagemTipo tipo;
  final Color cor;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    canvas.drawCircle(c, s.width / 2, Paint()..color = cor);
    final traco = Paint()
      ..color = Tokens.fundo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (tipo == MensagemTipo.sucesso) {
      // o visto, da esquerda para a direita, depois de o círculo chegar
      final p = Curves.easeOut.transform(((t - .3) / .7).clamp(0.0, 1.0));
      if (p == 0) return;
      const a = Offset(8.5, 14.5), b = Offset(12.3, 18.2), d = Offset(19.5, 10.2);
      const dobra = .33;
      final caminho = Path()..moveTo(a.dx, a.dy);
      final m = Offset.lerp(a, b, math.min(1, p / dobra))!;
      caminho.lineTo(m.dx, m.dy);
      if (p > dobra) {
        final f = Offset.lerp(b, d, (p - dobra) / (1 - dobra))!;
        caminho.lineTo(f.dx, f.dy);
      }
      canvas.drawPath(caminho, traco);
      return;
    }
    // «!» num erro; de pernas para o ar é o «i» da informação
    final k = tipo == MensagemTipo.erro ? 1.0 : -1.0;
    canvas
      ..drawLine(c.translate(0, -6 * k), c.translate(0, 1.5 * k), traco)
      ..drawCircle(c.translate(0, 6 * k), 1.7, Paint()..color = Tokens.fundo);
  }

  @override
  bool shouldRepaint(_PintorSinal a) => a.t != t || a.tipo != tipo || a.cor != cor;
}
