import 'package:material_ui/material_ui.dart';

import '../../idioma/idioma.dart';
import '../design/design.dart';

/// O placar de uma verificação: quantas funcionam (em grande), quantas já se viram e quantas faltam e,
/// por baixo, uma linha com o tempo. [linha] é um texto com «{0}» no sítio do valor em destaque.
class Placar extends StatelessWidget {
  const Placar({super.key, required this.funcionam, required this.feitas, required this.porVerificar, required this.linha});

  final int funcionam, feitas, porVerificar;
  final (String, String) linha;

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context), tv = ecraTv(context);
    final (grande, medio, letra) = telemovel ? (66.0, 36.0, 14.0) : tv ? (92.0, 58.0, 18.0) : (88.0, 54.0, 15.0);
    Widget numero(int n, String rotulo, Color cor, double tamanho, {bool vivo = false}) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Numero(n, cor: cor, tamanho: tamanho, vivo: vivo),
            const SizedBox(height: 4),
            Text(rotulo, style: TextStyle(fontSize: letra, fontWeight: FontWeight.w500, color: Tokens.texto2)),
          ],
        );
    final numeros = [
      numero(funcionam, funcionam == 1 ? tr('lista a funcionar') : tr('listas a funcionar'), Tokens.ok, grande, vivo: true),
      numero(feitas, feitas == 1 ? tr('verificada') : tr('verificadas'), Tokens.texto, medio),
      numero(porVerificar, tr('por verificar'), Tokens.anelFoco, medio),
    ];
    final (modelo, valor) = linha;
    final base = telemovel ? 16.0 : tv ? 20.0 : 18.0;
    final i = modelo.indexOf('{0}');
    final tempo = Text.rich(
      TextSpan(children: [
        TextSpan(text: modelo.substring(0, i)),
        TextSpan(
            text: valor,
            style: TextStyle(
                fontFamily: Tokens.letraTitulos,
                fontSize: telemovel ? 22 : tv ? 29 : 26,
                fontWeight: FontWeight.w600,
                color: Tokens.texto)),
        TextSpan(text: modelo.substring(i + 3)),
      ]),
      key: const Key('linha-tempo'),
      style: TextStyle(fontSize: base, height: 1.3, color: Tokens.texto2, fontFeatures: _iguais),
    );
    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // com a letra grande ou o ecrã estreito encolhem juntos, em vez de partirem
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomLeft,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final (i, n) in numeros.indexed) ...[
              if (i > 0) SizedBox(width: telemovel ? 20 : 40),
              n,
            ],
          ]),
        ),
        SizedBox(height: tv ? Tokens.e8 : Tokens.e12),
        tempo,
      ]),
    );
  }
}

const _iguais = [FontFeature.tabularFigures()];

/// Um número que dá um pequeno salto quando sobe.
class _Numero extends StatefulWidget {
  const _Numero(this.n, {required this.cor, required this.tamanho, required this.vivo});
  final int n;
  final Color cor;
  final double tamanho;
  final bool vivo;

  @override
  State<_Numero> createState() => _NumeroState();
}

class _NumeroState extends State<_Numero> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoLenta, value: 1);
  late final _escala = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.1).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0).chain(CurveTween(curve: Tokens.curva)), weight: 70),
  ]).animate(_c);

  @override
  void didUpdateWidget(_Numero antigo) {
    super.didUpdateWidget(antigo);
    if (widget.vivo && widget.n > antigo.n && !semAnimacoes(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        // de um para dois algarismos os outros números não se mexem
        constraints: BoxConstraints(minWidth: widget.tamanho * 1.15),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: ScaleTransition(
            scale: _escala,
            alignment: Alignment.bottomLeft,
            child: Text('${widget.n}',
                style: TextStyle(
                    fontFamily: Tokens.letraTitulos,
                    fontSize: widget.tamanho,
                    height: 1,
                    letterSpacing: -.03 * widget.tamanho,
                    fontWeight: FontWeight.w600,
                    fontFeatures: _iguais,
                    color: widget.cor)),
          ),
        ),
      );
}

/// O que se sabe de uma lista, num ponto.
enum Ponto { funciona, inconclusiva, falhou, aTestar, falta }

/// Um ponto por lista; com muitas, cada ponto vale [porPonto] e ficam juntos por resultado.
class PontosListas extends StatefulWidget {
  const PontosListas(this.listas, {super.key});
  final List<Ponto> listas;

  /// Mais pontos do que isto não se distinguem.
  static const maximo = 168;

  static int porPonto(int n) => [1, 2, 3, 5, 10, 20, 50, 100].firstWhere((k) => n <= k * maximo, orElse: () => n ~/ maximo + 1);

  /// Os pontos a desenhar.
  static List<Ponto> agrupar(List<Ponto> listas) {
    final k = porPonto(listas.length);
    if (k == 1) return listas;
    final n = {for (final p in Ponto.values) p: 0};
    for (final p in listas) {
      n[p] = n[p]! + 1;
    }
    // o que não chega a um ponto inteiro conta na mesma, à custa das que faltam
    final feitos = [for (final p in Ponto.values) if (p != Ponto.falta) for (var i = 0; i < (n[p]! / k).ceil(); i++) p];
    final total = (listas.length / k).ceil();
    return [...feitos.take(total), for (var i = feitos.length; i < total; i++) Ponto.falta];
  }

  @override
  State<PontosListas> createState() => _PontosListasState();
}

class _PontosListasState extends State<PontosListas> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Tokens.duracaoLenta, value: 1);
  late List<Ponto> _pontos = PontosListas.agrupar(widget.listas);
  List<Ponto> _antes = const [];

  @override
  void didUpdateWidget(PontosListas antigo) {
    super.didUpdateWidget(antigo);
    final novos = PontosListas.agrupar(widget.listas);
    var mudou = novos.length != _pontos.length;
    for (var i = 0; !mudou && i < novos.length; i++) {
      mudou = novos[i] != _pontos[i];
    }
    if (!mudou) return;
    _antes = _pontos;
    _pontos = novos;
    semAnimacoes(context) ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context);
    final colunas = telemovel ? 16 : 28;
    final altura = telemovel || ecraTv(context) ? 10.0 : 12.0;
    final espaco = telemovel ? 6.0 : 7.0;
    final linhas = (_pontos.length / colunas).ceil();
    return RepaintBoundary(
      child: SizedBox(
        width: double.infinity,
        height: linhas == 0 ? 0 : linhas * altura + (linhas - 1) * espaco,
        child: CustomPaint(painter: _Pintor(_antes, _pontos, _c, colunas, altura, espaco)),
      ),
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.antes, this.agora, this.tempo, this.colunas, this.altura, this.espaco) : super(repaint: tempo);
  final List<Ponto> antes, agora;
  final Animation<double> tempo;
  final int colunas;
  final double altura, espaco;

  static const _nada = Color(0x00000000);

  /// O fundo e o contorno de cada estado: as que funcionam são as únicas cheias de cor.
  static (Color, Color) _cores(Ponto p) => switch (p) {
        Ponto.funciona => (Tokens.ok, _nada),
        Ponto.inconclusiva => (_nada, Tokens.aviso),
        Ponto.falhou => (_nada, const Color(0x73FF9A9A)),
        Ponto.aTestar => (const Color(0x998EC5FF), _nada),
        Ponto.falta => (const Color(0x1FFFFFFF), _nada),
      };

  @override
  void paint(Canvas canvas, Size size) {
    final largura = (size.width - espaco * (colunas - 1)) / colunas;
    final t = Curves.easeOut.transform(tempo.value);
    // o ponto que muda salta um pouco: cresce e assenta
    final salto = Tokens.curva.transform(tempo.value);
    final cheio = Paint(), traco = Paint()..style = PaintingStyle.stroke..strokeWidth = 2;
    for (var i = 0; i < agora.length; i++) {
      final velho = i < antes.length ? antes[i] : agora[i];
      var (fundo, borda) = _cores(agora[i]);
      var r = Rect.fromLTWH(i % colunas * (largura + espaco), i ~/ colunas * (altura + espaco), largura, altura);
      if (velho != agora[i] && t < 1) {
        final (f0, b0) = _cores(velho);
        fundo = Color.lerp(f0, fundo, t)!;
        borda = Color.lerp(b0, borda, t)!;
        if (agora[i] == Ponto.funciona) r = Rect.fromCenter(center: r.center, width: r.width * (.5 + .5 * salto), height: altura);
      }
      final raio = Radius.circular(altura / 2);
      if (fundo.a > 0) canvas.drawRRect(RRect.fromRectAndRadius(r, raio), cheio..color = fundo);
      if (borda.a > 0) canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(1), raio), traco..color = borda);
    }
  }

  @override
  bool shouldRepaint(_Pintor a) => a.agora != agora || a.antes != antes || a.colunas != colunas || a.altura != altura;
}

/// O que quer dizer cada cor, com as contas.
class LegendaPontos extends StatelessWidget {
  const LegendaPontos({super.key, required this.funcionam, required this.inconclusivas, required this.falharam, required this.total});
  final int funcionam, inconclusivas, falharam, total;

  @override
  Widget build(BuildContext context) {
    final k = PontosListas.porPonto(total);
    Widget item(String texto, [Color? fundo, Color? borda]) => Row(mainAxisSize: MainAxisSize.min, children: [
          if (fundo != null || borda != null) ...[
            Container(
              width: 14,
              height: 9,
              decoration: BoxDecoration(
                  color: fundo,
                  border: borda == null ? null : Border.all(color: borda, width: 2),
                  borderRadius: BorderRadius.circular(9)),
            ),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: Text(texto,
                style: TextStyle(fontSize: ecraTv(context) ? 16 : 14, color: Tokens.texto2, fontFeatures: _iguais)),
          ),
        ]);
    return Wrap(spacing: 18, runSpacing: 4, children: [
      item(funcionam == 1 ? tr('1 funciona') : tr('{0} funcionam', [funcionam]), Tokens.ok),
      item(inconclusivas == 1 ? tr('1 inconclusiva') : tr('{0} inconclusivas', [inconclusivas]), null, Tokens.aviso),
      item(falharam == 1 ? tr('1 não funciona') : tr('{0} não funcionam', [falharam]), null, Tokens.mau),
      if (k > 1) item(tr('Cada ponto são {0} listas', [k])),
    ]);
  }
}
