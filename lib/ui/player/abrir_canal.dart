import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../dados/preferencias.dart';
import '../../desporto/onde_ver.dart';
import '../../direto/sessao_direto.dart';
import '../../guia/programa.dart';
import '../../janelas/janela_player.dart';
import '../../janelas/ligacao_destaque.dart';
import '../../janelas/sinal_player.dart';
import '../../modelo/canal.dart';
import '../../modelo/conta.dart';
import '../../protocolos/protocolo.dart';
import 'player_canais.dart';
import 'rota_player.dart';
import 'tempo_visto.dart';
import '../design/ecra.dart';
import '../design/mensagens.dart';
import 'lista_canais.dart';

/// Abre o canal: no Windows numa janela separada; no Android em ecrã inteiro. No Android
/// devolve, ao sair do player, o índice do canal que estava a tocar (pode ter mudado).
/// Com `imagem` (um [RepaintBoundary] à vista), o player cresce a partir dela e volta lá ao sair.
/// `aoVer` é chamado com cada canal que dá imagem (o primeiro e os do zapping); com
/// `programasDe` (o guia da lista), a barra do player mostra o programa a dar e o seguinte.
Future<int?> abrirCanal(BuildContext context, Lista lista, List<Canal> canais, int i,
    {ValueChanged<Canal>? aoVer, ProgramasDoCanal? programasDe, ProgramaGuardado? programaGuardado,
    GlobalKey? imagem}) async {
  if (canais[i].separador) return null; // um título no meio dos canais não se abre
  // a fotografia tira-se antes de o vídeo do destaque sair
  final origem = imagem == null || Platform.isWindows ? null : await OrigemPlayer.de(context, imagem);
  await LigacaoDestaque.instancia.largar();
  if (!context.mounted) return null;
  if (Platform.isWindows) {
    final dizer = mensageiroDe(context);
    void avisar(String m) => dizer(m, tipo: MensagemTipo.erro);
    try {
      await JanelaPlayer.instancia.mostrar(lista, canais, i, aoFalhar: avisar, aoVer: aoVer, programasDe: programasDe);
    } on ErroLista catch (e) {
      avisar(e.mensagem);
    }
    return null;
  }
  final atual = ValueNotifier(i);
  origem?.vale = () => atual.value == i;
  // o tempo visto (as estatísticas), por esta lista
  final tempoVisto = contadorDeTempo(lista.id, lista.nomeMostrado);
  final conta = lista.conta;
  final licoes = Preferencias.atual.faltaDica(Dica.player);
  await _mostrarPagina(
    context,
    (aoSair, aoRodar) => PlayerCanais(
      aoRodar: aoRodar,
      programaGuardado: programaGuardado,
      canais: canais,
      indice: i,
      nomeLista: lista.nomeMostrado,
      aviso: SinalPlayer.instancia.aviso,
      resolver: (c, {continuar = false}) => Protocolo.para(conta).fonte(conta, c),
      licoes: licoes,
      aoFuncionar: (i) {
        if (licoes) darDicaComoVista(Dica.player);
        aoVer?.call(canais[i]);
      },
      aoSair: aoSair,
      aoMudarCanal: (i) => atual.value = i,
      // o direto gravado (2 GB na cache da app); a preferência vem depois
      criarSessao: criarSessaoDireto,
      aoTempoVisto: tempoVisto,
      programasDe: programasDe,
      imagemInicial: origem?.imagem,
    ),
    origem: origem,
    conta: conta,
  );
  return atual.value;
}

/// Modo «Jogo»: abre as fontes de um canal (de várias listas), pela ordem dada. Com
/// `trocaAutomatica`, uma fonte que falha passa à seguinte. `aoFuncionar` recebe a fonte que deu
/// imagem (para «funcionou da última vez»); `aoVer`, a fonte de cada canal que o player abre.
Future<void> abrirFontes(BuildContext context, List<FonteCanal> fontes,
    {bool trocaAutomatica = true, ValueChanged<FonteCanal>? aoFuncionar, ValueChanged<FonteCanal>? aoVer}) async {
  if (fontes.isEmpty) return;
  await LigacaoDestaque.instancia.largar();
  if (!context.mounted) return;
  if (Platform.isWindows) {
    final dizer = mensageiroDe(context);
    void avisar(String m) => dizer(m, tipo: MensagemTipo.erro);
    try {
      await JanelaPlayer.instancia.mostrarFontes(fontes,
          trocaAutomatica: trocaAutomatica, aoFalhar: avisar, aoFuncionar: aoFuncionar, aoVer: aoVer);
    } on ErroLista catch (e) {
      avisar(e.mensagem);
    }
    return;
  }
  final canais = [for (final f in fontes) f.canal];
  final resolver = resolverDasFontes(fontes);
  final dono = Object();
  await _mostrarPagina(
    context,
    (aoSair, aoRodar) => PlayerCanais(
      aoRodar: aoRodar,
      canais: canais,
      indice: 0,
      nomeLista: fontes.first.lista.nomeMostrado,
      aviso: SinalPlayer.instancia.aviso,
      listaDe: (c) => fontes[_indiceDe(fontes, c)].lista.nomeMostrado,
      trocaAutomatica: trocaAutomatica,
      aoFuncionar: aoFuncionar == null ? null : (i) => aoFuncionar(fontes[i]),
      resolver: (c, {continuar = false}) {
        final i = _indiceDe(fontes, c);
        if (i >= 0) SinalPlayer.instancia.abrir(dono, conta: fontes[i].lista.conta);
        if (!continuar) aoVer?.call(fontes[i]);
        return resolver(c);
      },
      aoSair: aoSair,
      criarSessao: criarSessaoDireto,
      aoTempoVisto: tempoVistoDasFontes(fontes),
    ),
    dono: dono,
    conta: fontes.first.lista.conta,
  );
}

/// A fonte de um canal: pela identidade (o mesmo id pode existir em duas listas).
int _indiceDe(List<FonteCanal> fontes, Canal c) => fontes.indexWhere((f) => identical(f.canal, c));

/// O link de cada fonte, pedido com a conta da lista dessa fonte.
Future<FonteVideo> Function(Canal canal) resolverDasFontes(List<FonteCanal> fontes,
    {Future<FonteVideo> Function(Conta conta, Canal canal)? obter}) {
  final pedir = obter ?? (conta, canal) => Protocolo.para(conta).fonte(conta, canal);
  return (c) {
    final i = _indiceDe(fontes, c);
    if (i < 0) return Future.error(ErroLista('canal desconhecido'));
    return pedir(fontes[i].lista.conta, c);
  };
}

/// O tempo visto de cada canal vai para a lista da fonte que o tocou (um contador por lista).
void Function(Canal canal, Duration tempo) tempoVistoDasFontes(List<FonteCanal> fontes,
    {void Function(Canal, Duration) Function(String listaId, String listaNome) criar = contadorDeTempo}) {
  final porLista = <String, void Function(Canal, Duration)>{};
  return (c, d) {
    final i = _indiceDe(fontes, c);
    if (i < 0) return;
    final l = fontes[i].lista;
    (porLista[l.id] ??= criar(l.id, l.nomeMostrado))(c, d);
  };
}

/// `aoRodar` é null na TV (sempre deitada).
typedef _FazerPlayer = Widget Function(VoidCallback aoSair, ValueChanged<bool>? aoRodar);

Future<void> _mostrarPagina(BuildContext context, _FazerPlayer player, {OrigemPlayer? origem, Object? dono, Conta? conta}) async {
  // o sinal dá-se aqui e não no initState/dispose da página: quem o ouve faz setState, e aí
  // estaria a meio de uma construção
  dono ??= Object();
  SinalPlayer.instancia.abrir(dono, conta: conta);
  try {
    await Navigator.of(context).push(RotaPlayer(pagina: _PaginaPlayer(player: player), origem: origem));
  } finally {
    SinalPlayer.instancia.fechar(dono);
  }
}

class _PaginaPlayer extends StatefulWidget {
  const _PaginaPlayer({required this.player});
  final _FazerPlayer player;

  @override
  State<_PaginaPlayer> createState() => _PaginaPlayerState();
}

class _PaginaPlayerState extends State<_PaginaPlayer> {
  @override
  void initState() {
    super.initState();
    if (EcraTv.nativo) SystemChrome.setPreferredOrientations(_deitado);
  }

  static const _deitado = [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight];

  // num aparelho de toque o player segue a posição do aparelho (se o sistema deixar rodar); o botão
  // força-a
  void _rodar(bool deitar) =>
      SystemChrome.setPreferredOrientations(deitar ? _deitado : const [DeviceOrientation.portraitUp]);

  bool? _aoAlto;

  /// Deitado, só o vídeo; ao alto, as barras do sistema à vista.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final e = MediaQuery.sizeOf(context);
    final alto = !EcraTv.nativo && e.width < e.height;
    if (alto == _aoAlto) return;
    _aoAlto = alto;
    SystemChrome.setEnabledSystemUIMode(alto ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    unawaited(guardarTempoVisto());
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // o fundo preto é o do PlayerCanais (transparente com o ExoPlayer, que está por baixo da interface)
    return Scaffold(
      backgroundColor: Colors.transparent,
      // as setas, a barra e os painéis contam com o ecrã todo: o teclado não aparece aqui
      resizeToAvoidBottomInset: false,
      body: widget.player(() => Navigator.of(context).maybePop(), EcraTv.nativo ? null : _rodar),
    );
  }
}
