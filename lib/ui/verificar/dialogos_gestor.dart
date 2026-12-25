import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../design/design.dart';
import '../../idioma/idioma.dart';
import '../../modelo/conta.dart' show chave;

/// Um cartão de escolha única (como um botão de rádio): o título, a descrição e a marca de escolhido.
class _CartaoEscolha extends StatelessWidget {
  const _CartaoEscolha({
    required this.titulo,
    required this.escolhido,
    required this.aoEscolher,
    this.descricao,
    this.icone,
    this.autofocus = false,
  });
  final String titulo;
  final String? descricao;
  final bool escolhido;
  final VoidCallback aoEscolher;
  final IconData? icone;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final tv = ecraTv(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: escolhido,
      child: CartaoModerno(
        autofocus: autofocus,
        escalaFoco: 1.02,
        raio: Tokens.raioBotao,
        padding: EdgeInsets.symmetric(horizontal: Tokens.e16, vertical: MediaQuery.sizeOf(context).height < 640 ? 8 : Tokens.e12),
        onTap: aoEscolher,
        child: Row(children: [
          Icon(escolhido ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: escolhido ? Tokens.acento2 : Tokens.texto2, size: tv ? 26 : 22),
          if (icone != null) ...[
            const SizedBox(width: Tokens.e12),
            Icon(icone, color: Tokens.acento2, size: tv ? 28 : 24),
          ],
          const SizedBox(width: Tokens.e12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: TextStyle(fontSize: tv ? 17 : 15, fontWeight: FontWeight.w500)),
              if (descricao != null) ...[
                const SizedBox(height: 2),
                Text(descricao!, style: TextStyle(color: Tokens.texto2, fontSize: tv ? 14 : 12.5)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

String _listas(int n) => n == 1 ? tr('1 lista') : tr('{0} listas', [n]);

/// O resultado de um envio, com o que mudou em Ver TV ([ResumoEnvio]):
/// "8 listas enviadas para Ver TV · 5 novas, 3 atualizadas, 2 removidas · 1 ainda a verificar".
/// As contagens a zero não aparecem.
String textoResultadoEnvio(int n, ResumoEnvio r, {int aDecorrer = 0}) {
  String c(int v, String um, String varios) => '$v ${tr(v == 1 ? um : varios)}';
  final partes = [
    if (r.adicionadas > 0) c(r.adicionadas, 'nova', 'novas'),
    if (r.atualizadas > 0) c(r.atualizadas, 'atualizada', 'atualizadas'),
    if (r.removidas > 0) c(r.removidas, 'removida', 'removidas'),
  ];
  final enviadas = n == 1 ? tr('1 lista enviada para Ver TV') : tr('{0} listas enviadas para Ver TV', [n]);
  final mudou = partes.isEmpty ? tr('já lá estavam iguais') : partes.join(', ');
  final falta = aDecorrer > 0 ? tr(' · {0} ainda a verificar', [aDecorrer]) : '';
  return '$enviadas · $mudou$falta';
}

/// «Enviar n listas para Ver TV»: o que acontece às que já lá estão. Cada cartão diz com quantas listas
/// Ver TV fica, e carregar nele envia logo; «Escolher as que saem» deixa decidir uma a uma. Devolve os
/// ids das que saem (vazio: não sai nenhuma); null = cancelado.
Future<Set<String>?> perguntarEnvio(BuildContext context, {required List<Lista> enviar, required List<Lista> emVerTv}) =>
    abrirJanela<Set<String>>(context, (_) => _DialogoEnvio(enviar: enviar, emVerTv: emVerTv));

class _DialogoEnvio extends StatefulWidget {
  const _DialogoEnvio({required this.enviar, required this.emVerTv});
  final List<Lista> enviar, emVerTv;

  @override
  State<_DialogoEnvio> createState() => _DialogoEnvioState();
}

class _DialogoEnvioState extends State<_DialogoEnvio> {
  late final _chaves = {for (final l in widget.enviar) chave(l.conta)};

  /// As de Ver TV que não estão a ser enviadas (só essas podem sair), as que falharam primeiro.
  late final _outras = [
    for (final e in const [EstadoLista.naoFunciona, EstadoLista.inconclusiva, EstadoLista.porVerificar, EstadoLista.funciona])
      for (final l in widget.emVerTv) if (estadoDe(l) == e && !_chaves.contains(chave(l.conta))) l,
  ];
  late final _repetidas = widget.emVerTv.length - _outras.length;
  late final _novas = _chaves.length - _repetidas;

  /// A escolher uma a uma: as que saem.
  Set<String>? _saem;

  Set<String> _ids(bool Function(Lista l) sai) => {for (final l in _outras) if (sai(l)) l.id};

  int _ficaCom(Set<String> saem) => widget.emVerTv.length + _novas - saem.length;

  Widget _cartao(String titulo, String explicacao, Set<String> saem, {required bool primeiro}) {
    final tv = ecraTv(context), telemovel = ecraTelemovel(context);
    final n = _ficaCom(saem);
    final numero = Text('$n',
        style: TextStyle(
            fontFamily: Tokens.letraTitulos,
            fontSize: telemovel ? 40 : tv ? 60 : 56,
            height: 1,
            fontWeight: FontWeight.w600,
            color: Tokens.texto));
    final fraco = TextStyle(color: Tokens.texto2, fontSize: tv ? 16 : 13.5, height: 1.35);
    final nome = Text(titulo, style: TextStyle(fontSize: tv ? 19 : 16, fontWeight: FontWeight.w600, color: Tokens.texto));
    final contas = Wrap(spacing: Tokens.e12, children: [
      if (_novas > 0)
        Text(_novas == 1 ? tr('entra 1') : tr('entram {0}', [_novas]), style: fraco.copyWith(color: Tokens.ok)),
      if (saem.isNotEmpty)
        Text(saem.length == 1 ? tr('sai 1') : tr('saem {0}', [saem.length]), style: fraco.copyWith(color: Tokens.mau)),
      if (_novas == 0 && saem.isEmpty) Text(tr('já lá estão todas'), style: fraco),
    ]);
    return Semantics(
      button: true,
      label: '$titulo. ${tr('Ver TV fica com {0}', [_listas(n)])}',
      child: CartaoModerno(
        autofocus: primeiro,
        escalaFoco: 1.03,
        raio: 18,
        onTap: () => Navigator.pop(context, saem),
        child: telemovel
            ? Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    nome, const SizedBox(height: 2), Text(explicacao, style: fraco), const SizedBox(height: 4), contas]),
                ),
                const SizedBox(width: Tokens.e12),
                Column(children: [numero, Text(n == 1 ? tr('lista') : tr('listas'), style: fraco)]),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                nome,
                const SizedBox(height: Tokens.e16),
                numero,
                const SizedBox(height: 2),
                Text(n == 1 ? tr('lista em Ver TV') : tr('listas em Ver TV'), style: fraco),
                const SizedBox(height: Tokens.e8),
                contas,
                const SizedBox(height: Tokens.e8),
                Text(explicacao, style: fraco),
              ]),
      ),
    );
  }

  List<Widget> _cartoes() {
    final falhadas = _ids((l) => estadoDe(l) == EstadoLista.naoFunciona && !l.favorita);
    final semFavoritas = _ids((l) => !l.favorita);
    return [
      _cartao(tr('Juntar às que tenho'), tr('Não sai nenhuma e as repetidas não se duplicam.'), const {}, primeiro: true),
      // só as escolhas que mudam alguma coisa
      if (falhadas.isNotEmpty && falhadas.length < semFavoritas.length)
        _cartao(tr('Trocar as que falharam'), tr('Saem as que deixaram de funcionar. As favoritas ficam.'), falhadas,
            primeiro: false),
      if (semFavoritas.isNotEmpty)
        _cartao(tr('Ficar só com estas'),
            _outras.any((l) => l.favorita) ? tr('Saem todas as outras, menos as favoritas.') : tr('Saem todas as outras.'),
            semFavoritas, primeiro: false),
    ];
  }

  Widget _umaAUma(Set<String> saem) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, l) in _outras.indexed)
          OpcaoJanela(
            key: ValueKey('fica-${l.id}'),
            autofocus: i == 0,
            titulo: l.nomeVisto,
            explicacao: '${saem.contains(l.id) ? tr('Sai') : tr('Fica')} · ${estadoDe(l).rotulo}',
            icone: l.favorita ? const Icon(Icons.star_rounded, size: 18, color: Tokens.aviso) : null,
            valor: !saem.contains(l.id),
            aoMudar: (v) => setState(() => v ? saem.remove(l.id) : saem.add(l.id)),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final n = widget.enviar.length, saem = _saem;
    final falham = widget.enviar.where((l) => estadoDe(l) == EstadoLista.naoFunciona).length;
    if (saem != null) {
      return Janela(
        key: const ValueKey('uma-a-uma'),
        titulo: tr('O que fica em Ver TV?'),
        explicacao: '${tr('Desmarca as que queres tirar.')} ${tr('Ver TV fica com {0}', [_listas(_ficaCom(saem))])}.',
        acoes: [
          TextButton(onPressed: () => setState(() => _saem = null), child: Text(tr('Voltar atrás'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, saem),
            child: Text(saem.isEmpty ? tr('Enviar {0}', [_listas(n)]) : tr('Enviar {0} e tirar {1}', [n, saem.length])),
          ),
        ],
        child: _umaAUma(saem),
      );
    }
    final cartoes = _cartoes();
    final telemovel = ecraTelemovel(context);
    return Janela(
      key: const ValueKey('cartoes'),
      titulo: tr('Enviar {0} para Ver TV', [_listas(n)]),
      largura: 300.0 * cartoes.length.clamp(2, 3),
      explicacao: falham == 0
          ? null
          : falham == 1
              ? tr('Atenção: 1 das que marcaste não funciona.')
              : tr('Atenção: {0} das que marcaste não funcionam.', [falham]),
      acoes: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        if (_outras.isNotEmpty)
          OutlinedButton(onPressed: () => setState(() => _saem = {}), child: Text(tr('Escolher as que saem'))),
      ],
      child: telemovel
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, c) in cartoes.indexed) ...[if (i > 0) const SizedBox(height: Tokens.e8), c],
            ])
          : IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (i, c) in cartoes.indexed) ...[if (i > 0) const SizedBox(width: Tokens.e12), Expanded(child: c)],
              ]),
            ),
    );
  }
}

/// "Guardar n listas em ficheiro": o formato. Devolve `'json'` (Accounts.json) ou `'ini'` (zip de
/// .ini); null = cancelado.
Future<String?> perguntarExportacao(BuildContext context, int n) =>
    abrirJanela<String>(context, (_) => _DialogoExportacao(n: n));

class _DialogoExportacao extends StatefulWidget {
  const _DialogoExportacao({required this.n});
  final int n;

  @override
  State<_DialogoExportacao> createState() => _DialogoExportacaoState();
}

class _DialogoExportacaoState extends State<_DialogoExportacao> {
  var _formato = 'json';

  @override
  Widget build(BuildContext context) => Janela(
        titulo: tr('Guardar {0} em ficheiro', [_listas(widget.n)]),
        acoes: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, _formato), child: Text(tr('Escolher onde guardar'))),
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _CartaoEscolha(
            autofocus: true,
            icone: Icons.description_outlined,
            titulo: 'Accounts.json',
            descricao: tr('Para o sfvip player'),
            escolhido: _formato == 'json',
            aoEscolher: () => setState(() => _formato = 'json'),
          ),
          const SizedBox(height: Tokens.e8),
          _CartaoEscolha(
            icone: Icons.folder_zip_outlined,
            titulo: tr('Ficheiros .ini num zip'),
            descricao: tr('Para o Stalker Portal Player'),
            escolhido: _formato == 'ini',
            aoEscolher: () => setState(() => _formato = 'ini'),
          ),
          const SizedBox(height: Tokens.e12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.warning_amber_rounded, color: Tokens.aviso, size: 20),
            const SizedBox(width: Tokens.e8),
            Expanded(
              child: Text(tr('O ficheiro leva os dados de acesso das listas. Guarda-o num sítio seguro.'),
                  style: const TextStyle(color: Tokens.texto2)),
            ),
          ]),
        ]),
      );
}
