import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../gestor/motivos.dart';
import '../../idioma/idioma.dart';
import '../conteudo/opcoes_conteudo.dart' show OkMantido;
import '../design/design.dart';
import '../realce_foco.dart';
import '../tema.dart' show textoValidade;
import 'placar.dart';
import 'textos_gestor.dart';

/// A caixa de marcar das listas e dos servidores ([meio]: só algumas marcadas).
class CaixaMarca extends StatelessWidget {
  const CaixaMarca({super.key, required this.marcada, this.meio = false});
  final bool marcada, meio;

  @override
  Widget build(BuildContext context) {
    final cheia = marcada || meio;
    return AnimatedContainer(
      duration: duracaoAnimada(context, Tokens.duracaoRapida),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: cheia ? Tokens.acento : Tokens.acento.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: cheia ? Tokens.acento : const Color(0xFF6F86AB), width: 2),
      ),
      child: cheia
          ? Icon(marcada ? Icons.check_rounded : Icons.remove_rounded, size: 16, color: Colors.white)
          : null,
    );
  }
}

/// Uma lista do Gestor: a caixa, o número, o estado (com o motivo em poucas palavras) e se já está em
/// Ver TV. A ser verificada mostra o passo e um botão para a cancelar (no comando está em Menu).
///
/// [noGrupo]: dentro do servidor dela, basta o número; fora, o nome do servidor vai em cima e o estado
/// por baixo.
class LinhaGestor extends StatelessWidget {
  const LinhaGestor({super.key, required this.lista, required this.marcada, required this.emVerTv,
      required this.focusNode, required this.aoMarcar, required this.aoFocar,
      required this.aoMenu, required this.aoCancelar, this.noGrupo = false, this.passo});

  final Lista lista;
  final bool marcada, emVerTv, noGrupo;
  final FocusNode focusNode;
  final VoidCallback aoMarcar, aoMenu, aoCancelar;
  final ValueChanged<bool> aoFocar;

  /// O passo do serviço (null = não está a ser verificada).
  final String? passo;

  /// A altura de uma linha (cresce com a letra do sistema).
  static double alturaDe(BuildContext context, {required bool noGrupo}) {
    final base = noGrupo ? (ecraTelemovel(context) ? 52.0 : 46.0) : (ecraTelemovel(context) ? 64.0 : 58.0);
    return base * (ecraTv(context) ? 1.1 : 1) * fatorTexto(context);
  }

  (String, Color) _texto() {
    final p = passo;
    if (p != null) return (textoPasso(p), passoEmEspera(p) ? Tokens.texto2 : Tokens.anelFoco);
    final e = estadoDe(lista);
    if (e == EstadoLista.funciona) {
      final ate = textoValidade(lista.ultima!.validade);
      return (ate.isEmpty ? e.rotulo : '${e.rotulo}, $ate', e.cor);
    }
    final m = motivoDe(lista);
    if (m == null) return (e.rotulo, Tokens.texto2);
    return (m == Motivo.outro && lista.ultima!.motivo.isNotEmpty ? tr(lista.ultima!.motivo) : m.texto, e.cor);
  }

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context), tv = ecraTv(context);
    final p = passo;
    final (texto, cor) = _texto();
    final e = estadoDe(lista);
    final nome = Text(noGrupo && lista.nomeProprio.trim().isEmpty ? numeroNoGestor(lista) : nomeNoGestor(lista),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: tv ? 17 : 14.5,
            color: Tokens.texto,
            fontFeatures: const [FontFeature.tabularFigures()]));
    final estado = Row(children: [
      if (p != null && !passoEmEspera(p))
        const SizedBox.square(dimension: 13, child: CircularProgressIndicator(strokeWidth: 2))
      else
        Icon(p != null ? Icons.schedule_rounded : e.icone, size: tv ? 17 : 15, color: cor),
      const SizedBox(width: 6),
      Expanded(
        // a cor não diz sozinha se é inconclusiva ou se não funciona
        child: Text(texto,
            semanticsLabel: p == null && e != EstadoLista.funciona ? '${e.rotulo}: $texto' : null,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: tv ? 16 : 13.5, color: cor)),
      ),
    ]);
    final Widget corpo = noGrupo
        ? Row(children: [
            ConstrainedBox(constraints: BoxConstraints(maxWidth: tv ? 200 : 150), child: nome),
            const SizedBox(width: Tokens.e12),
            Expanded(child: estado),
          ])
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [nome, const SizedBox(height: 3), estado]);
    Widget botao(IconData i, String dica, VoidCallback f, {Key? key}) => ExcludeFocus(
          child: IconButton(
            key: key,
            tooltip: dica,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: telemovel ? 48 : 36, height: telemovel ? 48 : 36),
            iconSize: 20,
            color: Tokens.texto2,
            icon: Icon(i),
            onPressed: f,
          ),
        );
    return GestureDetector(
      onSecondaryTap: aoMenu,
      child: RealceFoco(
        raio: Tokens.raioCampo,
        construir: (context, aoMudarFoco) => Semantics(
          checked: marcada,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              focusNode: focusNode,
              borderRadius: BorderRadius.circular(Tokens.raioCampo),
              onFocusChange: (f) {
                aoMudarFoco(f);
                aoFocar(f);
              },
              onTap: aoMarcar,
              onLongPress: aoMenu,
              child: AnimatedContainer(
                duration: duracaoAnimada(context, Tokens.duracaoRapida),
                height: alturaDe(context, noGrupo: noGrupo),
                padding: const EdgeInsets.only(left: Tokens.e12, right: 2),
                decoration: BoxDecoration(
                  color: marcada ? Tokens.acento.withValues(alpha: .2) : Tokens.vidroFraco,
                  borderRadius: BorderRadius.circular(Tokens.raioCampo),
                ),
                child: Row(children: [
                  CaixaMarca(marcada: marcada),
                  const SizedBox(width: Tokens.e12),
                  Expanded(child: corpo),
                  if (emVerTv)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Tooltip(
                        message: tr('Em Ver TV'),
                        child: Icon(Icons.live_tv_rounded, size: tv ? 18 : 16, color: Tokens.anelFoco),
                      ),
                    ),
                  if (p != null)
                    botao(Icons.close_rounded, tr('Cancelar esta verificação'), aoCancelar,
                        key: ValueKey('cancelar-${lista.id}'))
                  // com o comando, as mesmas ações estão na tecla Menu
                  else if (!tv)
                    botao(Icons.more_vert_rounded, tr('Mais ações'), aoMenu),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// As listas de um servidor e como estão.
class GrupoGestor {
  GrupoGestor(this.servidor, this.listas, Map<String, String> passos) {
    for (final l in listas) {
      switch (estadoDe(l)) {
        case EstadoLista.funciona:
          funcionam++;
          final v = l.ultima!.validade;
          if (v == 'sem limite' || (validade != 'sem limite' && v.compareTo(validade) > 0)) validade = v;
        case EstadoLista.inconclusiva:
          inconclusivas++;
        case EstadoLista.naoFunciona:
          falharam++;
        case EstadoLista.porVerificar:
          break;
      }
      if (passos[l.id] case final p?) passoEmEspera(p) ? emFila++ : aVer++;
    }
    motivo = contarMotivos(listas).firstOrNull;
  }

  final String servidor;
  final List<Lista> listas;
  int funcionam = 0, inconclusivas = 0, falharam = 0, aVer = 0, emFila = 0;

  /// A data mais longe a que chega uma das que funcionam.
  String validade = '';
  late final (Motivo, int)? motivo;

  int get verificadas => funcionam + inconclusivas + falharam;

  (String, Color) get resumo {
    if (funcionam > 0) return (funcionam == 1 ? tr('1 funciona') : tr('{0} funcionam', [funcionam]), Tokens.ok);
    if (verificadas > 0) {
      return aVer + emFila > 0
          ? (tr('Ainda nenhuma'), Tokens.texto2)
          : (tr('Nenhuma funciona'), Tokens.texto2);
    }
    if (aVer > 0) return (tr('A verificar'), Tokens.anelFoco);
    return (emFila > 0 ? tr('Na fila') : tr('Por verificar'), Tokens.texto2);
  }

  String get detalhe => motivo != null ? motivo!.$1.quantas(motivo!.$2) : textoValidade(validade);
}

/// O servidor: a caixa que marca todas as listas dele e o resto, que as mostra ou esconde.
class CabecalhoGrupo extends StatelessWidget {
  const CabecalhoGrupo({super.key, required this.grupo, required this.aberto, required this.marcadas,
      required this.focoCaixa, required this.focoCorpo, required this.aoMarcar, required this.aoAbrir,
      required this.aoMenu, required this.aoFocar});

  final GrupoGestor grupo;
  final bool aberto;
  final int marcadas;
  final FocusNode focoCaixa, focoCorpo;
  final VoidCallback aoMarcar, aoAbrir, aoMenu;
  final ValueChanged<bool> aoFocar;

  Widget _tocavel(FocusNode no, VoidCallback f, Widget filho) => RealceFoco(
        raio: 16,
        construir: (context, aoMudarFoco) => OkMantido(
          aoCarregar: f,
          aoManter: aoMenu,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              focusNode: no,
              borderRadius: BorderRadius.circular(16),
              onFocusChange: (x) {
                aoMudarFoco(x);
                aoFocar(x);
              },
              onTap: f,
              onLongPress: aoMenu,
              child: filho,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final telemovel = ecraTelemovel(context), tv = ecraTv(context);
    final g = grupo, n = g.listas.length;
    final (resumo, corResumo) = g.resumo;
    final forte = TextStyle(fontSize: tv ? 18 : 15, fontWeight: FontWeight.w600, height: 1.3, color: Tokens.texto);
    final fraco = TextStyle(fontSize: tv ? 16 : telemovel ? 13 : 13.5, height: 1.3, color: Tokens.texto2);
    Widget duas(String a, String b, {Color? cor, bool direita = false}) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: direita ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(a, maxLines: 1, overflow: TextOverflow.ellipsis, style: forte.copyWith(color: cor)),
            if (b.isNotEmpty) Text(b, maxLines: 1, overflow: TextOverflow.ellipsis, style: fraco),
          ],
        );
    final nome = duas(g.servidor, nListas(n));
    final estado = duas(resumo, g.detalhe, cor: corResumo, direita: telemovel);
    final barra = BarraEstados(
        funcionam: g.funcionam,
        inconclusivas: g.inconclusivas,
        falharam: g.falharam,
        aVer: g.verificadas == n ? 0 : g.aVer.clamp(0, n - g.verificadas),
        total: n,
        altura: telemovel ? 6 : 8);
    final seta = AnimatedRotation(
      turns: aberto ? .25 : 0,
      duration: duracaoAnimada(context),
      curve: Tokens.curva,
      child: const Icon(Icons.chevron_right_rounded, size: 24, color: Tokens.texto2),
    );
    return GestureDetector(
      onSecondaryTap: aoMenu,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            checked: marcadas == n,
            mixed: marcadas > 0 && marcadas < n,
            label: n == 1
                ? tr('Marcar a lista de {0}', [g.servidor])
                : tr('Marcar as {0} listas de {1}', [n, g.servidor]),
            child: _tocavel(
              focoCaixa,
              aoMarcar,
              SizedBox(
                width: 50,
                child: Center(child: CaixaMarca(marcada: marcadas == n, meio: marcadas > 0 && marcadas < n)),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              expanded: aberto,
              child: _tocavel(
                focoCorpo,
                aoAbrir,
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: tv ? 72 : 64),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Tokens.e4, 10, Tokens.e12, 10),
                    child: telemovel
                        ? Row(children: [
                            Expanded(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Row(children: [
                                  Expanded(child: nome),
                                  const SizedBox(width: 10),
                                  Expanded(child: Align(alignment: Alignment.topRight, child: estado)),
                                ]),
                                const SizedBox(height: Tokens.e8),
                                barra,
                              ]),
                            ),
                            const SizedBox(width: 6),
                            seta,
                          ])
                        : Row(children: [
                            Expanded(flex: 5, child: nome),
                            const SizedBox(width: 22),
                            Expanded(flex: 4, child: barra),
                            const SizedBox(width: 22),
                            Expanded(flex: 6, child: estado),
                            seta,
                          ]),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
