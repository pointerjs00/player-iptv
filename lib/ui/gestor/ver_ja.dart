import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../gestor/rotina.dart';
import '../../idioma/idioma.dart';
import '../../modelo/canal.dart';
import '../conteudo/canais_do_grupo.dart';
import '../conteudo/painel_canal.dart' show LogoCanal;
import '../conteudo/tela_conteudo.dart';
import '../design/design.dart';
import '../player/abrir_canal.dart';

/// Abre uma lista de Ver TV num canal (null = não se sabe qual).
typedef VerCanalJa = Future<void> Function(BuildContext context, Biblioteca b, Lista l, Canal? canal);

/// Abre logo o canal que deu imagem, com os do grupo dele para se poder mudar. Sem os canais
/// guardados, abre a lista, que os vai buscar.
Future<void> verCanalJa(BuildContext context, Biblioteca b, Lista l, Canal? canal) async {
  final c = canal == null ? null : await b.canaisEmCache(l.id);
  if (!context.mounted) return;
  final achado = c == null ? null : canaisDoGrupoDe(c, l, canal!.id);
  if (achado == null) {
    await Navigator.of(context)
        .push(rotaSuave<void>(TelaConteudo(biblioteca: b, lista: l, continuar: canal?.id)));
    return;
  }
  await abrirCanal(context, l, achado.$1, achado.$2,
      aoVer: (x) => unawaited(b.registarVisto(l.id, x).catchError((Object _) {})));
}

/// «Ver já»: as listas que esta rotina viu dar imagem, para abrir uma enquanto o resto se verifica. As
/// novas entram à direita: nada muda de sítio debaixo do dedo ou do comando.
class VerJa extends StatelessWidget {
  const VerJa({super.key, required this.rotina, required this.margem, required this.aoVer, required this.aoVerTodas});

  final Rotina rotina;

  /// A margem do ecrã: a fila desliza até à borda.
  final double margem;
  final void Function(Lista l, Canal? canal) aoVer;
  final VoidCallback aoVerTodas;

  /// As que se mostram: as outras estão em Ver TV.
  static const maximo = 20;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: rotina,
        builder: (context, _) {
          final todas = rotina.acabadas;
          final aEspera = todas.isEmpty && rotina.fase == FaseRotina.aVerificar;
          final tv = ecraTv(context), telemovel = ecraTelemovel(context);
          return AnimatedSize(
            duration: duracaoAnimada(context),
            curve: Tokens.curva,
            alignment: Alignment.topCenter,
            child: todas.isEmpty && !aEspera
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: Tokens.e16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: margem),
                        child: Text(tr('Ver já'),
                            style: TextStyle(
                                fontFamily: Tokens.letraTitulos,
                                fontSize: tv ? 22 : 18,
                                fontWeight: FontWeight.w600,
                                color: Tokens.texto)),
                      ),
                      SizedBox(
                        height: (telemovel ? 62 : 74) + 24 + 10 + (tv ? 52 : 44) * fatorTexto(context) + 16,
                        child: aEspera ? _vazio() : _fila(context, todas, tv: tv, telemovel: telemovel),
                      ),
                    ]),
                  ),
          );
        },
      );

  Widget _vazio() => Container(
        margin: EdgeInsets.symmetric(horizontal: margem, vertical: Tokens.e8),
        padding: const EdgeInsets.symmetric(horizontal: Tokens.e16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18), border: Border.all(color: Tokens.bordaVidro), color: Tokens.vidroFraco),
        child: Text(tr('A primeira lista a dar imagem aparece aqui.'),
            textAlign: TextAlign.center, style: const TextStyle(color: Tokens.texto2)),
      );

  Widget _fila(BuildContext context, List<Lista> todas, {required bool tv, required bool telemovel}) {
    // da primeira para a última a aparecer
    final listas = todas.reversed.take(maximo).toList();
    final mais = todas.length > maximo;
    return FilaEsbatida(
      child: ListView.separated(
        key: const Key('ver-ja'),
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: margem, vertical: Tokens.e8),
        itemCount: listas.length + (mais ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: Tokens.e12),
        itemBuilder: (_, i) {
          final largura = telemovel ? 168.0 : tv ? 226.0 : 196.0;
          if (i == listas.length) {
            return SizedBox(
              key: const Key('ver-todas'),
              width: largura,
              child: letraPresa(CartaoModerno(
                raio: 18,
                onTap: aoVerTodas,
                child: Center(
                  child: Text(tr('Ver todas em Ver TV'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Tokens.anelFoco)),
                ),
              )),
            );
          }
          final l = listas[i];
          return _Entra(
            key: ValueKey('ver-${l.id}'),
            child: SizedBox(width: largura, child: _cartao(l, tv: tv, telemovel: telemovel)),
          );
        },
      ),
    );
  }

  Widget _cartao(Lista l, {required bool tv, required bool telemovel}) {
    final visto = rotina.canalDe(l);
    final canal = visto?.$1;
    // sem os canais, o nome vem do resultado («abriu RTP 1»)
    final nome = canal?.nome ?? l.nomeMostrado;
    final alto = telemovel ? 62.0 : 74.0;
    return letraPresa(CartaoModerno(
      raio: 18,
      padding: const EdgeInsets.all(Tokens.e12),
      onTap: () => aoVer(l, canal),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: alto,
          decoration: BoxDecoration(color: _cor(l.nomeMostrado), borderRadius: BorderRadius.circular(11)),
          child: Stack(alignment: Alignment.center, children: [
            LogoCanal(canal?.logo ?? '', nome, tamanho: alto - 16),
            const Positioned(
              right: 8,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0x73000000), borderRadius: BorderRadius.all(Radius.circular(9))),
                child: Padding(
                    padding: EdgeInsets.all(4), child: Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Text(nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: tv ? 17 : 15, fontWeight: FontWeight.w600, height: 1.25, color: Tokens.texto)),
        Text(
            [
              if (canal != null) l.nomeMostrado.replaceFirst(_validade, ''),
              if (visto != null) visto.$2 == 1 ? tr('1 canal') : tr('{0} canais', [visto.$2]),
            ].join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: tv ? 15 : 13, height: 1.3, color: Tokens.texto2)),
      ]),
    ));
  }

  /// A validade no fim do nome («002LINCE-TV 150327») tirava o lugar ao número de canais.
  static final _validade = RegExp(r'\s+\d{6}$');

  static const _cores = [
    Color(0xFF14386F), Color(0xFF4A2030), Color(0xFF0E4650), Color(0xFF34235F),
    Color(0xFF174532), Color(0xFF55331B), Color(0xFF283067), Color(0xFF173F55),
  ];

  /// Uma cor por lista, sempre a mesma.
  static Color _cor(String nome) => _cores[nome.codeUnits.fold(0, (a, c) => (a * 31 + c) & 0xFFFF) % _cores.length];
}

/// A entrada de um cartão novo: sobe e cresce um pouco, uma vez.
class _Entra extends StatefulWidget {
  const _Entra({super.key, required this.child});
  final Widget child;

  @override
  State<_Entra> createState() => _EntraState();
}

class _EntraState extends State<_Entra> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _a = CurvedAnimation(parent: _c, curve: Tokens.curva);

  // (a voltar a este ponto da fila não entra outra vez)
  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed) semAnimacoes(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(_a),
        child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(_a), child: widget.child),
      ),
    );
  }
}
