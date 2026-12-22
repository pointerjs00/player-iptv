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
  List<Programa> programas(Canal c) => ps;
  @override
  Future<void> pedirCanal(Canal c) async {}
}

class _Conta extends StatefulWidget {
  const _Conta();
  static int construcoes = 0;
  @override
  State<_Conta> createState() => _ContaState();
}

class _ContaState extends State<_Conta> {
  @override
  Widget build(BuildContext context) {
    _Conta.construcoes++;
    return const ColoredBox(color: Color(0xFF335577));
  }
}

void main() {
  final p = ValueNotifier<double>(0);
  final agora = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  const canal = Canal(id: '1', nome: 'RTP 1', grupo: 'Portugal', numero: 1);
  final programas = [
    Programa(agora - 900, agora + 900, 'Telejornal', 'As notícias do dia, com o tempo.'),
    Programa(agora + 900, agora + 4500, 'Novela da noite'),
  ];

  Future<MedidasDestaque> montar(WidgetTester t,
      {bool tv = true, bool guia = true, List<Programa>? ps, double letra = 1, Canal c = canal, double altura = 680}) async {
    EcraTv.nativo = tv;
    addTearDown(() => EcraTv.nativo = false);
    p.value = 0;
    late MedidasDestaque m;
    await t.pumpWidget(appTeste(MediaQuery(
      data: MediaQueryData(size: const Size(800, 600), textScaler: TextScaler.linear(letra)),
      child: Scaffold(
        body: Builder(builder: (context) {
          m = MedidasDestaque.de(context, altura);
          return Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 520,
              height: m.inteiro,
              child: DestaqueLista(p: p, medidas: m, canal: c, numero: '1', grupo: 'Portugal', favorito: false,
                  guia: guia ? _Guia(ps ?? programas) : null),
            ),
          );
        }),
      ),
    )));
    return m;
  }

  Rect onde(WidgetTester t, String chave) {
    final c = t.renderObject<RenderBox>(find.byKey(Key(chave)));
    return MatrixUtils.transformRect(c.getTransformTo(null), Offset.zero & c.size);
  }

  for (final tv in [true, false]) {
    for (final (nome, guia, letra, titulo) in [
      ('com guia', true, 1.0, 'Telejornal'),
      ('sem guia', false, 1.0, 'RTP 1'),
      ('letra a 200%', true, 2.0, 'Telejornal'),
      ('título muito comprido', true, 1.0, 'Os Mistérios do Fundo do Mar e as Suas Criaturas Mais Estranhas ' * 3),
    ]) {
      testWidgets('${tv ? 'TV' : 'Windows'}, $nome: nada se toca nem sai do sítio, em todo o caminho', (t) async {
        final m = await montar(t, tv: tv, guia: guia, letra: letra, ps: [
          Programa(agora - 900, agora + 900, titulo, 'As notícias do dia.'),
          programas.last,
        ]);
        final chave = guia ? 'detalhe-agora' : 'detalhe-nome';
        var antes = onde(t, chave).topLeft;
        for (var i = 0; i <= 100; i++) {
          p.value = i / 100;
          await t.pump();
          expect(t.takeException(), isNull);
          final logo = onde(t, 'logo-detalhe'), tit = onde(t, chave);
          expect(tit.overlaps(logo), isFalse, reason: 'p=$i: título $tit, logótipo $logo');
          expect(tit.right, lessThanOrEqualTo(520 + 60), reason: 'p=$i');
          // o que se vê nunca passa do destaque (que vai de inteiro a faixa)
          final fim = m.inteiro - m.curso * p.value;
          for (final k in [chave, if (guia) 'detalhe-progresso', 'logo-detalhe']) {
            expect(onde(t, k).bottom, lessThanOrEqualTo(fim + .5), reason: '$k em p=$i');
            expect(onde(t, k).top, greaterThanOrEqualTo(0), reason: '$k em p=$i');
          }
          expect((tit.topLeft - antes).distance, lessThan(6), reason: 'sem saltos: p=$i');
          antes = tit.topLeft;
        }
      });
    }
  }

  testWidgets('em faixa, o título inteiro cabe na largura', (t) async {
    await montar(t, ps: [Programa(agora - 900, agora + 900, 'Um título comprido ' * 9), programas.last]);
    p.value = 1;
    await t.pump();
    expect(onde(t, 'detalhe-agora').right, lessThanOrEqualTo(520));
  });

  testWidgets('num ecrã baixo fica sempre em faixa', (t) async {
    final m = await montar(t, altura: 330);
    expect(m.curso, 0);
    expect(onde(t, 'detalhe-agora').left, greaterThan(40), reason: 'ao lado do logótipo');
    expect(onde(t, 'detalhe-agora').bottom, lessThan(m.faixa));
  });

  testWidgets('a imagem não se constrói nem muda de tamanho enquanto encolhe', (t) async {
    p.value = 0;
    _Conta.construcoes = 0;
    await t.pumpWidget(appTeste(Align(
      alignment: Alignment.topRight,
      child: SizedBox(width: 400, height: 268, child: ImagemDestaqueLista(p: p, curso: 106, child: const _Conta())),
    )));
    final tamanho = t.getSize(find.byType(_Conta));
    final cima = t.getTopLeft(find.byType(_Conta)).dy;
    for (var i = 0; i <= 50; i++) {
      p.value = i / 50;
      await t.pump();
    }
    expect(_Conta.construcoes, 1);
    expect(t.getSize(find.byType(_Conta)), tamanho);
    expect(t.getTopLeft(find.byType(_Conta)).dy, closeTo(cima - 106 * .4, .01));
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
