/// As ações de um cartão do Player (pressão longa, clique direito ou OK mantido):
/// Atualizar canais, Verificar agora, Editar lista, Copiar link (só Windows), Enviar para o Gestor e
/// Remover lista. Abrir é o toque no cartão.
library;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../modelo/conta.dart';
import '../campo_tv.dart';
import '../design/design.dart';
import '../realce_foco.dart';
import '../../idioma/idioma.dart';

enum AcaoLista {
  atualizar('Atualizar canais', Icons.refresh_rounded, 'Pede a lista de canais outra vez ao servidor'),
  verificar('Verificar agora', Icons.fact_check_outlined, 'Testa 3 canais · cerca de 20 s'),
  editar('Editar lista', Icons.edit_outlined, 'Nome, endereço, MAC ou utilizador'),
  favorita('Pôr nas favoritas', Icons.star_border_rounded, 'Fica à mão no filtro «Favoritas»'),
  copiarLink('Copiar link', Icons.link_rounded, 'Só no Windows · leva os dados de acesso'),
  enviarGestor('Enviar para o Gestor', Icons.send_outlined, 'Para verificar ou exportar com as outras'),
  eliminar('Remover lista', Icons.delete_outline_rounded, 'Pede confirmação · os favoritos desta lista saem');

  const AcaoLista(this._rotulo, this.icone, this._explicacao);
  final String _rotulo;
  String get rotulo => tr(_rotulo);
  final IconData icone;

  /// A linha pequena por baixo do rótulo (ecrã 3).
  final String _explicacao;
  String get explicacao => tr(_explicacao);

  /// O rótulo para esta lista: «Pôr nas favoritas» ou «Tirar das favoritas».
  String rotuloPara(Lista l) => this == favorita && l.favorita ? tr('Tirar das favoritas') : rotulo;

  /// A explicação para esta lista: «Fica à mão…» ao pôr, «Deixa de aparecer…» ao tirar.
  String explicacaoPara(Lista l) =>
      this == favorita && l.favorita ? tr('Deixa de aparecer no filtro «Favoritas»') : explicacao;

  IconData iconePara(Lista l) => this == favorita && l.favorita ? Icons.star_rounded : icone;
}

final _reMac = RegExp(r'^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$');

/// A conta com os campos editados, ou os erros por campo ('endereco', 'mac', 'utilizador',
/// 'password'). O tipo vem dos campos: com MAC é Stalker; com utilizador e password é Xtream; só
/// o endereço é M3U (um get.php com credenciais no endereço também é Xtream). Os outros campos do
/// Accounts.json de origem ficam.
({Conta? conta, Map<String, String> erros}) contaEditada(Conta antiga,
    {required String endereco, required String mac, required String utilizador, required String password}) {
  final end = endereco.trim(), m = mac.trim().toUpperCase(), u = utilizador.trim(), p = password.trim();
  final erros = <String, String>{};
  final uri = Uri.tryParse(end);
  if (end.isEmpty) {
    erros['endereco'] = tr('Indica o endereço');
  } else if (uri == null || !const {'http', 'https'}.contains(uri.scheme.toLowerCase()) || uri.host.isEmpty) {
    erros['endereco'] = tr('O endereço tem de começar por http:// ou https://');
  }
  if (m.isNotEmpty && !_reMac.hasMatch(m)) erros['mac'] = tr('MAC inválido (ex.: 00:1A:79:00:00:01)');
  if (m.isEmpty && (u.isEmpty != p.isEmpty)) {
    erros[u.isEmpty ? 'utilizador' : 'password'] =
        u.isEmpty ? tr('Indica o utilizador (ou apaga a password)') : tr('Indica a password (ou apaga o utilizador)');
  }
  if (erros.isNotEmpty) return (conta: null, erros: erros);
  final dict = <String, dynamic>{
    ...?antiga.original,
    'Name': antiga.original?['Name'] ?? antiga.nome,
    'Address': end, 'Mac': m, 'Username': u, 'Password': p,
  };
  final c = contaDeDict(dict)!;
  // o nome da conta (do Accounts.json) fica o mesmo
  return (
    conta: Conta(antiga.nome, c.tipo, c.endereco,
        mac: c.mac, utilizador: c.utilizador, password: c.password, original: c.original),
    erros: const {},
  );
}

/// O que "Copiar link" põe na área de transferência: o que se cola em "Adicionar listas"
/// (Stalker: "portal MAC"; Xtream: o get.php; M3U: a lista).
String linkParaCopiar(Conta c) => c.tipo == Tipo.stalker ? '${c.endereco} ${c.mac}' : linkConta(c);

/// O menu de ações de uma lista (ver [escolherAcao]): devolve a escolhida (null = Voltar). Sem
/// `comGestor` não há "Enviar para o Gestor"; sem `comVerificar` não há "Verificar agora"; "Copiar
/// link" só no Windows.
Future<AcaoLista?> mostrarMenuLista(BuildContext context, Lista lista,
        {bool comGestor = true, bool comVerificar = true}) =>
    escolherAcao<AcaoLista>(context, titulo: lista.nomeMostrado, acoes: [
      for (final a in AcaoLista.values)
        if ((comGestor || a != AcaoLista.enviarGestor) &&
            (comVerificar || a != AcaoLista.verificar) &&
            (defaultTargetPlatform == TargetPlatform.windows || a != AcaoLista.copiarLink))
          AcaoMenu(a, a.iconePara(lista), a.rotuloPara(lista),
              explicacao: a.explicacaoPara(lista), perigo: a == AcaoLista.eliminar),
    ]);

/// "Remover lista": pede confirmação (a lista sai com os favoritos e a cache de canais).
Future<bool> confirmarEliminar(BuildContext context, Lista l) => confirmar(context,
    icone: Icons.delete_outline_rounded,
    titulo: tr('Remover lista?'),
    texto: tr('A lista {0} sai de Ver TV, com os favoritos e os canais guardados.', [l.nomeMostrado]),
    acao: tr('Remover'));

/// "Editar": nome próprio (vazio = NNNHOST DDMMAA), endereço, MAC, utilizador e password.
/// Devolve a mensagem para mostrar (null = cancelado).
Future<String?> mostrarEditarLista(BuildContext context, Biblioteca biblioteca, Lista l) =>
    abrirJanela<String>(context, (_) => _DialogoEditar(biblioteca: biblioteca, lista: l));

class _DialogoEditar extends StatefulWidget {
  const _DialogoEditar({required this.biblioteca, required this.lista});
  final Biblioteca biblioteca;
  final Lista lista;

  @override
  State<_DialogoEditar> createState() => _DialogoEditarState();
}

class _DialogoEditarState extends State<_DialogoEditar> {
  late final _nome = TextEditingController(text: widget.lista.nomeProprio);
  late final _endereco = TextEditingController(text: widget.lista.conta.endereco);
  late final _mac = TextEditingController(text: widget.lista.conta.mac);
  late final _utilizador = TextEditingController(text: widget.lista.conta.utilizador);
  late final _password = TextEditingController(text: widget.lista.conta.password);
  Map<String, String> _erros = const {};
  bool _aGuardar = false;

  @override
  void dispose() {
    for (final c in [_nome, _endereco, _mac, _utilizador, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_aGuardar) return;
    final r = contaEditada(widget.lista.conta,
        endereco: _endereco.text, mac: _mac.text, utilizador: _utilizador.text, password: _password.text);
    if (r.conta == null) {
      setState(() => _erros = r.erros);
      return;
    }
    setState(() {
      _erros = const {};
      _aGuardar = true;
    });
    try {
      final mantida = await widget.biblioteca.editar(widget.lista.id, r.conta!, nomeProprio: _nome.text);
      if (mounted) {
        Navigator.pop(context, mantida ? tr('Lista guardada.') : tr('Lista guardada. Os canais vão ser pedidos de novo ao abrir.'));
      }
    } on ErroEdicao catch (e) {
      if (mounted) setState(() => _erros = {'endereco': tr('Não foi guardada: {0}.', [e.mensagem])});
    } catch (_) {
      if (mounted) setState(() => _erros = {'endereco': tr('Não foi possível guardar a lista.')});
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Widget _campo(String chave, TextEditingController c, String rotulo,
          {String? dica, bool segredo = false, bool primeiro = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: Tokens.e12),
        child: CampoTv(
          key: Key('editar-$chave'),
          controller: c,
          autofocus: primeiro,
          obscureText: segredo,
          decoration: InputDecoration(labelText: rotulo, hintText: dica, errorText: _erros[chave]),
        ),
      );

  @override
  Widget build(BuildContext context) => Janela(
        icone: Icons.edit_outlined,
        titulo: tr('Editar lista'),
        acoes: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: _aGuardar ? null : _guardar, child: Text(tr('Guardar'))),
        ],
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _campo('nome', _nome, tr('Nome (opcional)'),
                  dica: nomeLista(widget.lista.ordem, widget.lista.conta, widget.lista.ultima?.validade ?? ''),
                  primeiro: true),
              _campo('endereco', _endereco, tr('Endereço')),
              _campo('mac', _mac, 'MAC (Stalker)'),
              _campo('utilizador', _utilizador, tr('Utilizador (Xtream)')),
              _campo('password', _password, tr('Password (Xtream)'), segredo: true),
              Text(tr('Com MAC é Stalker; com utilizador e password é Xtream; só o endereço é M3U.'),
                  style: TextStyle(color: Tokens.texto2, fontSize: 13)),
            ]),
      );
}

/// «Ordenar»: a escolha da ordem das listas (centrada, para o comando), com a atual marcada e o
/// foco nela; devolve a escolhida (null = Voltar).
Future<OrdemListas?> mostrarOrdemListas(BuildContext context, OrdemListas atual) => abrirJanela<OrdemListas>(
      context,
      (ctx) => Janela(
        titulo: tr('Ordenar as listas'),
        explicacao: tr('As favoritas ficam sempre à frente.'),
        largura: 440,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final o in OrdemListas.values)
            RealceFoco(
              construir: (_, aoMudarFoco) => ListTile(
                autofocus: o == atual,
                onFocusChange: aoMudarFoco,
                selected: o == atual,
                leading: Icon(o == atual ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: o == atual ? Colors.white : Tokens.texto2),
                title: Text(o.rotulo, style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text(o.explicacao,
                    style: TextStyle(color: o == atual ? Colors.white : Tokens.texto2, fontSize: 13)),
                onTap: () => Navigator.pop(ctx, o),
              ),
            ),
        ]),
      ),
    );
