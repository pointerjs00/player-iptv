import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:player_iptv/guia/programa.dart';
import 'package:player_iptv/guia/servico_guia.dart';
import 'package:player_iptv/modelo/canal.dart';
import 'package:player_iptv/modelo/conta.dart';
import 'package:player_iptv/ui/conteudo/destaque_lista.dart';
import 'package:player_iptv/ui/design/ecra.dart';

import '../guia/servico_guia_test.dart' show FonteFalsa;
import 'ajuda_dpad.dart';

class _Guia extends ServicoGuia {
  _Guia(this.ps) : super(chave: 'x', conta: contaDeLinha('http://x.com/l.m3u')!, fonte: FonteFalsa());
  final List<Programa> ps;
  @override
  EstadoGuia get estado => EstadoGuia.values[1];
  @override
  List<Programa> programas(Canal c) => ps;
  @override
  Future<void> pedirCanal(Canal c) async {}
}

void main() {
  final agora = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  const canal = Canal(id: '1', nome: 'RTP 1', grupo: 'Portugal', numero: 1);
  final programas = [
    Programa(agora - 900, agora + 900, 'Telejornal', 'As notícias do dia, com o tempo.'),
    Programa(agora + 900, agora + 4500, 'Novela da noite'),
    Programa(agora + 4500, agora + 9000, 'O filme'),
    Programa(agora + 9000, agora + 9900, 'Fecho'),
  ];

  Future<void> montar(WidgetTester t,
      {bool tv = true, bool guia = true, List<Programa>? ps, double letra = 1, double largura = 480, double altura = 340}) async {
    EcraTv.nativo = tv;
    addTearDown(() => EcraTv.nativo = false);
    await t.pumpWidget(appTeste(MediaQuery(
      data: MediaQueryData(size: const Size(1280, 720), textScaler: TextScaler.linear(letra)),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: largura,
            height: altura,
            child: DestaqueLista(canal: canal, nome: 'RTP 1', numero: '1', favorito: false,
                guia: guia ? _Guia(ps ?? programas) : null),
          ),
        ),
      ),
    )));
  }

  Rect onde(WidgetTester t, String chave) {
    final c = t.renderObject<RenderBox>(find.byKey(Key(chave)));
    return MatrixUtils.transformRect(c.getTransformTo(null), Offset.zero & c.size);
  }

  const partes = ['logo-detalhe', 'detalhe-agora', 'detalhe-progresso', 'detalhe-descricao', 'detalhe-seguinte'];

  testWidgets('o canal, o programa, o tempo, a descrição e o que vem a seguir, por esta ordem', (t) async {
    await montar(t);
    var fundo = 0.0;
    for (final k in partes) {
      final r = onde(t, k);
      expect(r.top, greaterThanOrEqualTo(fundo - .5), reason: k);
      expect(r.right, lessThanOrEqualTo(480), reason: k);
      fundo = r.bottom;
    }
    expect(find.text('Canal 1'), findsOneWidget);
    expect(find.text('Novela da noite'), findsOneWidget);
    expect(find.text('O filme'), findsOneWidget, reason: 'os dois programas seguintes');
  });

  for (final (nome, guia) in [('sem guia', false), ('com um guia sem este canal', true)]) {
    testWidgets('$nome: diz que está em direto e porque é que não há mais', (t) async {
      await montar(t, guia: guia, ps: const []);
      expect(find.text('Em direto'), findsOneWidget);
      expect(find.text('Esta lista não tem a programação deste canal.'), findsOneWidget);
      expect(find.byKey(const Key('detalhe-progresso')), findsNothing);
    });
  }

  for (final tv in [true, false]) {
    for (final (nome, letra, largura, altura) in [
      ('letra a 200%', 2.0, 480.0, 340.0),
      ('coluna estreita', 1.0, 200.0, 300.0),
      ('quase sem altura', 1.0, 480.0, 90.0),
    ]) {
      testWidgets('${tv ? 'TV' : 'Windows'}, $nome: nada transborda nem se pinta fora', (t) async {
        await montar(t, tv: tv, letra: letra, largura: largura, altura: altura, ps: [
          Programa(agora - 900, agora + 900, 'Os Mistérios do Fundo do Mar ' * 4, 'As notícias do dia. ' * 20),
          ...programas.skip(1),
        ]);
        expect(t.takeException(), isNull);
        for (final k in partes) {
          expect(onde(t, k).right, lessThanOrEqualTo(largura + .5), reason: k);
        }
      });
    }
  }

  testWidgets('o que não cabe em altura não se pinta a meio', (t) async {
    final cores = <int>[];
    Widget faixa(int i) => SizedBox(height: 40, child: CustomPaint(painter: _Avisa(() => cores.add(i))));
    await t.pumpWidget(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: 100, height: 100, child: SoOQueCabe(children: [for (var i = 0; i < 4; i++) faixa(i)])),
    ));
    expect(cores, [0, 1]);
  });

  testWidgets('as três colunas cabem e a imagem é 16:9, em todos os tamanhos', (t) async {
    for (final (tv, w, h) in [
      (false, 720.0, 480.0), (false, 800.0, 600.0), (false, 1240.0, 700.0), (false, 1920.0, 1040.0), //
      (false, 1280.0, 420.0), (true, 960.0, 540.0), (true, 1280.0, 680.0),
    ]) {
      EcraTv.nativo = tv;
      addTearDown(() => EcraTv.nativo = false);
      late MedidasColunas m;
      await t.pumpWidget(appTeste(Builder(builder: (context) {
        m = MedidasColunas.de(context, Size(w, h));
        return const SizedBox();
      })));
      expect(m.imagem.aspectRatio, closeTo(16 / 9, .001), reason: '$w×$h');
      expect(w - m.grupos - m.detalhe, greaterThanOrEqualTo(270), reason: 'os canais em $w×$h');
      expect(h - m.imagem.height, greaterThanOrEqualTo(h * .4), reason: 'o programa em $w×$h');
      expect(m.imagem.width, lessThanOrEqualTo(m.detalhe - 12), reason: 'fora da lista de canais em $w×$h');
      if (w >= 1200 && h >= 650) expect(m.imagem.width, greaterThan(w * .4), reason: 'grande em $w×$h');
    }
  });

  test('o Seguidor só muda depois de parar, e o primeiro valor passa logo', () async {
    final o = ValueNotifier<String?>(null);
    final s = Seguidor<String>(o, const Duration(milliseconds: 30));
    final vistos = <String?>[];
    s.addListener(() => vistos.add(s.value));
    o.value = 'a';
    expect(vistos, ['a']);
    o.value = 'b';
    o.value = 'c';
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(vistos, ['a', 'c']);
    o.value = null;
    expect(vistos, ['a', 'c', null]);
    s.dispose();
    o.dispose();
  });
}

class _Avisa extends CustomPainter {
  _Avisa(this.f);
  final VoidCallback f;
  @override
  void paint(Canvas canvas, Size size) => f();
  @override
  bool shouldRepaint(_Avisa antigo) => false;
}
