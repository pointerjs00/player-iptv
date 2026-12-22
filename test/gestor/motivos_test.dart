import 'package:flutter_test/flutter_test.dart';
import 'package:player_iptv/gestor/motivos.dart';

void main() {
  test('cada texto do verificador cai no motivo certo, em português e em inglês', () {
    const casos = {
      'o painel recusa todos os canais (456) — MAC em uso noutro aparelho?': Motivo.macEmUso,
      'the panel refuses the connection (456) — MAC in use on another device?': Motivo.macEmUso,
      'limite de ligações atingido (1) — tempo esgotado': Motivo.limite,
      'servidor a limitar pedidos (429)': Motivo.limite,
      'stream recusado apesar de conta ativa (403) — possível limite de ligações': Motivo.limite,
      'DNS: a-b.tv não existe': Motivo.naoExiste,
      'DNS: a-b.tv does not exist': Motivo.naoExiste,
      'não encontrado (404)': Motivo.naoExiste,
      'DNS sem resposta': Motivo.semResposta,
      'tempo esgotado (limite de 60s por lista)': Motivo.semResposta,
      'the server did not reply in time': Motivo.semResposta,
      'o servidor recusou a ligação': Motivo.semLigacao,
      'ligação cortada pelo servidor': Motivo.semLigacao,
      'conta sem canais': Motivo.semCanais,
      'empty or invalid list': Motivo.semCanais,
      'RTP 1 não existe na conta': Motivo.faltaTeste,
      'RTP 1: RTP 1 não existe na lista · DAZN 1: DAZN 1 não existe na lista': Motivo.faltaTeste,
      'RTP 1 does not exist in the account': Motivo.faltaTeste,
      'credenciais ou acesso recusados (401)': Motivo.recusado,
      'access forbidden (403)': Motivo.recusado,
      'autenticação recusada': Motivo.recusado,
      'resposta não é vídeo': Motivo.semVideo,
      'erro do servidor (500)': Motivo.erroServidor,
      'falha inesperada': Motivo.outro,
      '': Motivo.outro,
    };
    for (final MapEntry(:key, :value) in casos.entries) {
      expect(motivoDoTexto(key), value, reason: key);
    }
  });
}
