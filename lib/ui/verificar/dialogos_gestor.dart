import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../design/design.dart';
import '../../idioma/idioma.dart';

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

/// "Enviar n listas para Ver TV": como — adicionar, ou substituir (e o que manter das que já lá
/// estão, com filtros que se ligam e desligam). `falham`: quantas delas não funcionam (a janela
/// avisa). Devolve o modo e o que manter (vazio ao adicionar, ou ao substituir sem manter nada);
/// null = cancelado.
Future<(ModoEnvio, Set<ManterAoSubstituir>)?> perguntarEnvio(BuildContext context, {required int n, int falham = 0}) =>
    abrirJanela<(ModoEnvio, Set<ManterAoSubstituir>)>(context, (_) => _DialogoEnvio(n: n, falham: falham));

class _DialogoEnvio extends StatefulWidget {
  const _DialogoEnvio({required this.n, required this.falham});
  final int n, falham;

  @override
  State<_DialogoEnvio> createState() => _DialogoEnvioState();
}

class _DialogoEnvioState extends State<_DialogoEnvio> {
  var _substituir = false;
  // «Nenhuma» é o conjunto vazio: ligá-lo desliga os outros; desligar o último volta a ligá-lo
  final _manter = {ManterAoSubstituir.favoritas};

  void _alternar(ManterAoSubstituir m) => setState(() {
        if (!_manter.remove(m)) _manter.add(m);
      });

  String get _descricaoSubstituir {
    final partes = [
      if (_manter.contains(ManterAoSubstituir.favoritas)) tr('as favoritas'),
      if (_manter.contains(ManterAoSubstituir.funcionam)) tr('as que funcionam'),
      if (_manter.contains(ManterAoSubstituir.inconclusivas)) tr('as inconclusivas'),
    ];
    if (partes.isEmpty) return tr('Ver TV fica só com estas.');
    final juntas = partes.length == 1
        ? partes.single
        : tr('{0} e {1}', [partes.take(partes.length - 1).join(', '), partes.last]);
    return tr('Ver TV fica com estas e com {0}.', [juntas]);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.n;
    return Janela(
      titulo: tr('Enviar {0} para Ver TV', [_listas(n)]),
      explicacao: widget.falham == 0
          ? null
          : widget.falham == 1
              ? tr('Uma destas não funciona. Escolhe o filtro «Funcionam» para enviar só as boas.')
              : tr('{0} destas não funcionam. Escolhe o filtro «Funcionam» para enviar só as boas.', [widget.falham]),
      acoes: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: () => Navigator.pop(context,
              _substituir ? (ModoEnvio.substituir, {..._manter}) : (ModoEnvio.adicionar, <ManterAoSubstituir>{})),
          child: Text(tr('Enviar {0}', [_listas(n)])),
        ),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _CartaoEscolha(
          autofocus: true,
          icone: Icons.playlist_add_rounded,
          titulo: tr('Adicionar às listas de Ver TV'),
          descricao: tr('As que já lá estão ficam. Repetidas não se duplicam.'),
          escolhido: !_substituir,
          aoEscolher: () => setState(() => _substituir = false),
        ),
        const SizedBox(height: Tokens.e8),
        _CartaoEscolha(
          icone: Icons.delete_sweep_outlined,
          titulo: tr('Substituir as listas de Ver TV'),
          descricao: _descricaoSubstituir,
          escolhido: _substituir,
          aoEscolher: () => setState(() => _substituir = true),
        ),
        if (_substituir) ...[
          const SizedBox(height: Tokens.e12),
          Text(tr('Das listas que já estão em Ver TV, manter:'), style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: Tokens.e8),
          Wrap(spacing: Tokens.e8, runSpacing: Tokens.e8, children: [
            FilterChip(
              label: Text(tr('Nenhuma')),
              selected: _manter.isEmpty,
              onSelected: (_) => setState(_manter.clear),
            ),
            for (final (m, rotulo) in [
              (ManterAoSubstituir.favoritas, tr('Favoritas')),
              (ManterAoSubstituir.funcionam, tr('As que funcionam')),
              (ManterAoSubstituir.inconclusivas, tr('As inconclusivas')),
            ])
              FilterChip(label: Text(rotulo), selected: _manter.contains(m), onSelected: (_) => _alternar(m)),
          ]),
        ],
      ]),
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

/// Uma confirmação simples (o foco começa em "Cancelar"). true = confirmado.
Future<bool> confirmar(BuildContext context,
    {required IconData icone, required String titulo, required String texto, required String acao}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(icone, color: Tokens.mau, size: 32),
      title: Text(titulo),
      // sem limite, o texto corria numa só linha da largura do ecrã
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(texto)),
      actions: [
        TextButton(autofocus: true, onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(acao)),
      ],
    ),
  );
  return ok == true;
}
