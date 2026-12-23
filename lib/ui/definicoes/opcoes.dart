import 'package:material_ui/material_ui.dart';

import '../../dados/biblioteca.dart';
import '../../dados/novidades.dart';
import '../../dados/preferencias.dart';
import '../../desporto/catalogo.dart';
import '../../desporto/modelo.dart';
import '../../desporto/preferencias_jogos.dart';
import '../../idioma/idioma.dart';
import '../../verificar/canais_teste.dart';
import '../design/ecra.dart';
import '../design/escala_interface.dart';
import '../jogos/folha_onde_ver.dart' show nomeQualidade;
import '../player/configuracao_mpv.dart';
import 'campos_opcao.dart';
import 'opcao.dart';

/// Aplica uma mudança e grava-a.
typedef Mudar = void Function(VoidCallback f);

/// As categorias das Definições, pela ordem em que aparecem.
enum CategoriaDefinicoes {
  geral('Geral', Icons.tune_rounded),
  som('Imagem e som', Icons.tv_rounded),
  verificacao('Verificação', Icons.fact_check_outlined),
  jogos('Jogos', Icons.sports_soccer_rounded),
  dados('Dados guardados', Icons.inventory_2_outlined),
  ajuda('Ajuda e sobre', Icons.help_outline_rounded),
  avancado('Avançado', Icons.build_outlined);

  const CategoriaDefinicoes(this._titulo, this.icone);
  final String _titulo;
  String get titulo => tr(_titulo);
  final IconData icone;

  /// A frase por baixo do título da página.
  String? get nota => switch (this) {
        verificacao => tr('Como o Gestor testa as listas. Também abre em «Como verificar».'),
        avancado => tr('Só precisas disto se a imagem falhar ou se te pedirem um valor.'),
        _ => null,
      };
}

/// As opções da verificação: as mesmas em Definições › Verificação e em «Como verificar», no Gestor.
List<Opcao> opcoesVerificacao(Preferencias p, Biblioteca b, Mudar mudar, {String? Function()? aviso}) {
  final que = tr('Que listas'), teste = tr('O teste'), velocidade = tr('Velocidade');
  final perfis = perfisCanais.values.toList();
  final escolhidos = {for (final (i, c) in perfis.indexed) if (b.canaisTeste.contains(c.id)) i};
  return [
    OpcaoEscolha.de(Preferencias.metasListas, p.metaListas,
        (n) => Resposta(n == 0 ? tr('Verificar todas') : tr('{0} a funcionar', [n])), (n) => mudar(() => p.metaListas = n),
        chave: 'parar-quando',
        grupo: que,
        titulo: tr('Parar quando houver'),
        explicacao: tr('Só com mais de 200 listas. As outras ficam guardadas por verificar.'),
        aviso: aviso),
    OpcaoInterruptor(
        chave: 'comecar-pelas-boas',
        grupo: que,
        titulo: tr('Começar pelas mais prováveis'),
        explicacao: tr('Primeiro as que funcionaram há pouco e as novas; as que falharam ficam para o fim.'),
        ligado: p.comecarPelasBoas,
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.comecarPelasBoas = v)),
    OpcaoInterruptor(
        chave: 'saltar-falhadas',
        grupo: que,
        titulo: tr('Saltar as que falharam há pouco'),
        explicacao:
            tr('«Atualizar tudo» não repete as que falharam nos últimos 3 dias. As de Ver TV verificam-se sempre.'),
        ligado: p.saltarFalhadas,
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.saltarFalhadas = v)),
    OpcaoInterruptor(
        chave: 'retestar-inconclusivas',
        grupo: que,
        titulo: tr('Voltar a testar as inconclusivas'),
        explicacao: tr('Uma segunda volta no fim, com mais tempo para cada lista.'),
        ligado: p.retestarInconclusivas,
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.retestarInconclusivas = v)),
    OpcaoVarias(
        chave: 'canais-teste',
        grupo: teste,
        titulo: tr('Canais de teste'),
        explicacao: tr('A lista funciona se um deles abrir.'),
        aviso: aviso,
        respostas: [for (final c in perfis) Resposta(c.nome)],
        escolhidas: escolhidos,
        texto: [for (final i in escolhidos) perfis[i].nome].join(', '),
        aoAlternar: (i) {
          final novo = {...escolhidos};
          if (!novo.remove(i)) novo.add(i);
          if (novo.isEmpty) return tr('Escolhe pelo menos um canal.');
          mudar(() => b.definirCanaisTeste([for (final (k, c) in perfis.indexed) if (novo.contains(k)) c.id]));
          return null;
        }),
    OpcaoNumero(
        chave: 'tempo-canal',
        grupo: teste,
        titulo: tr('Tempo por canal'),
        explicacao: tr('Quanto se espera por cada canal de teste.'),
        numero: p.timeoutVerificacao,
        min: Preferencias.minTimeoutVerificacao,
        max: Preferencias.maxTimeoutVerificacao,
        formatar: (v) => '$v s',
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.timeoutVerificacao = v)),
    OpcaoNumero(
        chave: 'tempo-lista',
        grupo: teste,
        titulo: tr('Tempo limite por lista'),
        explicacao: tr('Se uma lista não acabar neste tempo, fica inconclusiva e passa à seguinte.'),
        numero: p.tempoLimiteLista,
        min: Preferencias.minTempoLimiteLista,
        max: Preferencias.maxTempoLimiteLista,
        passo: 10,
        formatar: (v) => '$v s',
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.tempoLimiteLista = v)),
    OpcaoNumero(
        chave: 'listas-ao-mesmo-tempo',
        grupo: velocidade,
        titulo: tr('Listas ao mesmo tempo'),
        explicacao: tr('Mais é mais rápido, mas pesa na rede. No computador, com mais de 200 listas, o 8 passa a 16.'),
        numero: p.listasEmSimultaneo,
        min: Preferencias.minListasEmSimultaneo,
        max: Preferencias.maxListasEmSimultaneo,
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.listasEmSimultaneo = v)),
    OpcaoInterruptor(
        chave: 'pausar-ao-ver',
        grupo: velocidade,
        titulo: tr('Dar prioridade ao canal que vês'),
        explicacao: tr('O servidor dessa lista fica só para o canal. As outras continuam, mais devagar.'),
        ligado: p.pausarAoVer,
        aviso: aviso,
        aoMudar: (v) => mudar(() => p.pausarAoVer = v)),
  ];
}

String _tipoCompeticao(TipoCompeticao t) => switch (t) {
      TipoCompeticao.liga => tr('Ligas'),
      TipoCompeticao.taca => tr('Taças'),
      TipoCompeticao.europeia => tr('Competições europeias'),
      TipoCompeticao.selecoes => tr('Seleções'),
      TipoCompeticao.circuito => tr('Circuitos de ténis'),
    };

/// Tudo o que as Definições mostram, menos o que só a página sabe fazer (que chega em [acoes]).
class OpcoesDefinicoes {
  const OpcoesDefinicoes(
      {required this.p, required this.b, required this.jogos, required this.android, required this.mudar,
      required this.avisoPlayer, required this.avisoListas, required this.acoes});
  final Preferencias p;
  final Biblioteca b;

  /// null: sem a categoria dos Jogos.
  final PreferenciasJogos? jogos;
  final bool android;
  final Mudar mudar;
  final String? Function() avisoPlayer, avisoListas;
  final AcoesDefinicoes acoes;

  List<CategoriaDefinicoes> get categorias =>
      [for (final c in CategoriaDefinicoes.values) if (c != CategoriaDefinicoes.jogos || jogos != null) c];

  List<Opcao> todas(BuildContext context) => [for (final c in categorias) ...de(context, c)];

  /// O que está escolhido, em poucas palavras (por baixo do nome da categoria).
  String resumo(CategoriaDefinicoes c) => switch (c) {
        CategoriaDefinicoes.geral => [
            p.idioma.rotulo,
            p.videoNoDestaque ? tr('vídeo no destaque') : tr('destaque sem vídeo')
          ].join(', '),
        CategoriaDefinicoes.som => [
            p.formato.rotulo,
            p.recuoDireto == RecuoDireto.desligado ? tr('sem recuar') : tr('recua no direto')
          ].join(', '),
        CategoriaDefinicoes.verificacao => [
            tr('{0} ao mesmo tempo', [p.listasEmSimultaneo]),
            p.metaListas == 0 ? tr('todas') : tr('para às {0}', [p.metaListas])
          ].join(', '),
        CategoriaDefinicoes.jogos => [
            if (jogos case final j?) ...[
              if (j.equipasFavoritas.isNotEmpty) _equipas(j.equipasFavoritas.length),
              nomeQualidade(j.qualidade)
            ]
          ].join(', '),
        CategoriaDefinicoes.dados => tr('Cópia e estatísticas'),
        CategoriaDefinicoes.ajuda => tr('Versão {0}', [versaoApp]),
        CategoriaDefinicoes.avancado => tr('Para quando algo falha'),
      };

  static String _equipas(int n) => n == 1 ? tr('1 equipa') : tr('{0} equipas', [n]);

  List<Opcao> de(BuildContext context, CategoriaDefinicoes c) => switch (c) {
        CategoriaDefinicoes.geral => _geral(context),
        CategoriaDefinicoes.som => _som(context),
        CategoriaDefinicoes.verificacao => opcoesVerificacao(p, b, mudar, aviso: avisoListas),
        CategoriaDefinicoes.jogos => jogos == null ? const [] : _jogos(jogos!),
        CategoriaDefinicoes.dados => _dados(),
        CategoriaDefinicoes.ajuda => _ajuda(),
        CategoriaDefinicoes.avancado => _avancado(),
      };

  List<Opcao> _geral(BuildContext context) => [
        OpcaoEscolha.de(Idioma.values, p.idioma, (i) => Resposta(i.rotulo), (i) => mudar(() => p.idioma = i),
            chave: 'idioma',
            grupo: tr('A app'),
            // em português diz também "Language", para quem procura o inglês
            titulo: tr('Idioma · Language'),
            explicacao: tr('Os textos de todos os ecrãs mudam logo.')),
        // no telemóvel a escala é sempre 100 %: a opção não faria nada
        if (escalaPara(context, TamanhoInterface.compacto) != 1)
          OpcaoEscolha.de(
              TamanhoInterface.values,
              p.tamanhoInterface,
              (t) => Resposta(t.rotulo,
                  explicacao: t == TamanhoInterface.compacto
                      ? tr('Mostra mais em cada ecrã')
                      : tr('Letras e botões maiores')),
              (t) => mudar(() => p.tamanhoInterface = t),
              chave: 'tamanho-interface',
              grupo: tr('A app'),
              titulo: tr('Tamanho da interface'),
              explicacao: tr('O tamanho das letras e dos botões.')),
        OpcaoInterruptor(
            chave: 'video-destaque',
            grupo: tr('Ver TV'),
            titulo: tr('Vídeo no destaque'),
            explicacao: tr('O canal em destaque começa a dar sem som. Com dados móveis ou uma verificação a correr, fica só a imagem.'),
            ligado: p.videoNoDestaque,
            aoMudar: (v) => mudar(() => p.videoNoDestaque = v)),
        // só no telemóvel Android (a TV e o computador estão quase sempre numa rede fixa)
        if (android && !EcraTv.nativo)
          OpcaoInterruptor(
              chave: 'poupar-dados',
              grupo: tr('Internet'),
              titulo: tr('Poupar dados móveis'),
              explicacao: tr('Fora do Wi-Fi, pergunta antes de descarregar a programação, carregar os canais de uma lista ou verificar listas.'),
              ligado: p.pouparDados,
              aoMudar: (v) => mudar(() => p.pouparDados = v)),
      ];

  List<Opcao> _som(BuildContext context) => [
        OpcaoEscolha.de(
            FormatoImagem.values,
            p.formato,
            (f) => Resposta(f.rotulo,
                formato: f,
                explicacao: switch (f) {
                  FormatoImagem.ajustar => tr('Mostra a imagem inteira'),
                  FormatoImagem.preencher => tr('Enche o ecrã e corta as margens'),
                  FormatoImagem.esticar => tr('Enche o ecrã e deforma'),
                  FormatoImagem.r16x9 => tr('Obriga ao formato largo'),
                  FormatoImagem.r4x3 => tr('Para canais antigos'),
                  FormatoImagem.zoom => tr('Aproxima o centro'),
                }),
            (f) => mudar(() => p.formato = f),
            chave: 'formato',
            grupo: tr('Imagem'),
            titulo: tr('Formato da imagem'),
            explicacao: tr('Vale para todos os canais.'),
            aviso: avisoPlayer),
        // só na TV: no telemóvel não há taxa do ecrã a ajustar
        if (android && ecraTv(context))
          OpcaoInterruptor(
              chave: 'taxa-ecra',
              grupo: tr('Imagem'),
              titulo: tr('Ajustar o ecrã ao canal'),
              explicacao: tr('Evita soluços. A TV pode ficar preta uns segundos ao mudar.'),
              ligado: p.ajustarTaxaEcra,
              aviso: avisoPlayer,
              aoMudar: (v) => mudar(() => p.ajustarTaxaEcra = v)),
        // no telemóvel Android o volume é sempre o do sistema (a barra do canal e os deslizes
        // mudam-no): o do player não se escolhe
        if (!android || EcraTv.nativo)
          OpcaoNumero(
              chave: 'volume',
              grupo: tr('Som'),
              titulo: tr('Volume ao abrir'),
              explicacao: tr('O volume com que cada canal começa.'),
              numero: p.volume.round(),
              min: 0,
              max: 100,
              passo: 5,
              formatar: (v) => '$v %',
              aviso: avisoPlayer,
              aoMudar: (v) => mudar(() => p.volume = v.toDouble())),
        OpcaoEscolha.de(RecuoDireto.values, p.recuoDireto, (r) => Resposta(r.rotulo, explicacao: r.descricao),
            (r) => mudar(() => p.recuoDireto = r),
            chave: 'recuar',
            grupo: tr('Direto'),
            titulo: tr('Recuar no direto'),
            explicacao: tr('Para voltares atrás num canal que está a dar.'),
            aviso: avisoPlayer),
        // só o Armazenamento grava
        if (p.recuoDireto == RecuoDireto.armazenamento)
          OpcaoNumero(
              chave: 'espaco-recuar',
              grupo: tr('Direto'),
              titulo: tr('Espaço para recuar'),
              explicacao: tr('Quanto do armazenamento interno se usa, no máximo.'),
              numero: p.reservaDiretoGb,
              min: Preferencias.minReservaDiretoGb,
              max: Preferencias.maxReservaDiretoGb,
              formatar: (g) => '$g GB',
              aviso: avisoPlayer,
              aoMudar: (g) => mudar(() => p.reservaDiretoGb = g)),
      ];

  List<Opcao> _jogos(PreferenciasJogos j) {
    final aparece = tr('O que aparece'), onde = tr('Onde ver');
    final comps = [
      for (final t in TipoCompeticao.values) ...catalogoCompeticoes.where((c) => c.tipo == t),
    ];
    final seguidas = {for (final (i, c) in comps.indexed) if (j.competicoes.contains(c.id)) i};
    final equipas = j.equipasFavoritas;
    return [
      OpcaoPainel(
          chave: 'equipas',
          grupo: aparece,
          titulo: tr('Equipas favoritas'),
          explicacao: tr('Ficam em destaque nos jogos.'),
          texto: equipas.isEmpty
              ? tr('Nenhuma')
              : equipas.length > 2
                  ? _equipas(equipas.length)
                  : equipas.join(', '),
          construir: (_) => CampoEquipas(j)),
      OpcaoVarias(
          chave: 'competicoes',
          grupo: aparece,
          titulo: tr('Competições'),
          explicacao: tr('As competições que aparecem nos Jogos.'),
          respostas: [for (final c in comps) Resposta(c.nome, seccao: _tipoCompeticao(c.tipo))],
          escolhidas: seguidas,
          texto: tr('{0} de {1}', [seguidas.length, comps.length]),
          aoAlternar: (i) {
            j.alternarCompeticao(comps[i].id);
            return null;
          }),
      OpcaoInterruptor(
          chave: 'jogos-sem-canal',
          grupo: aparece,
          titulo: tr('Mostrar jogos sem canal'),
          explicacao: tr('Também os jogos que ainda não têm canal anunciado.'),
          ligado: j.mostrarSemCanal,
          aoMudar: (v) => j.mostrarSemCanal = v),
      OpcaoInterruptor(
          chave: 'esconder-resultados',
          grupo: aparece,
          titulo: tr('Esconder resultados'),
          explicacao: tr('Para veres o jogo mais tarde sem saberes como acabou. No detalhe do jogo podes mostrá-lo.'),
          ligado: j.esconderResultados,
          aoMudar: (v) => j.esconderResultados = v),
      OpcaoEscolha.de(
          Qualidade.values.reversed.toList(),
          j.qualidade,
          (q) => Resposta(nomeQualidade(q),
              explicacao: switch (q) {
                Qualidade.uhd => tr('Pede uma boa ligação'),
                Qualidade.sd => tr('A mais leve'),
                _ => null,
              }),
          (q) => j.qualidade = q,
          chave: 'qualidade',
          grupo: onde,
          titulo: tr('Qualidade preferida'),
          explicacao: tr('Entre fontes igualmente fiáveis, experimenta primeiro esta.')),
      OpcaoAcao(
          chave: 'associacoes',
          grupo: onde,
          titulo: tr('Canais que corrigiste à mão'),
          explicacao: tr('Os que marcaste no «Onde ver» com «Este não é o canal».'),
          rotulo: j.temAssociacoes ? tr('Limpar') : tr('Nenhum'),
          aoCarregar: j.temAssociacoes ? acoes.limparAssociacoes : null),
    ];
  }

  List<Opcao> _dados() => [
        OpcaoAcao(
            chave: 'exportar',
            grupo: tr('Cópia de segurança'),
            titulo: tr('Exportar cópia'),
            explicacao: tr('Listas, favoritos, resultados, o Gestor e as definições num ficheiro. Inclui as credenciais das listas: guarda-o em local seguro.'),
            rotulo: tr('Exportar'),
            aoCarregar: acoes.exportar),
        OpcaoAcao(
            chave: 'importar',
            grupo: tr('Cópia de segurança'),
            titulo: tr('Importar cópia'),
            explicacao: tr('Junta ao que tens ou substitui tudo.'),
            rotulo: tr('Importar'),
            aoCarregar: acoes.importar),
        // as estatísticas do Início («A tua semana»): só neste aparelho
        OpcaoInterruptor(
            chave: 'contar-tempo',
            grupo: tr('O que vês'),
            titulo: tr('Contar o tempo de visualização'),
            explicacao: tr('Para as estatísticas do Início (horas vistas, canais mais vistos). Ficam só neste aparelho.'),
            ligado: p.contarTempo,
            aoMudar: (v) => mudar(() => p.contarTempo = v)),
        OpcaoAcao(
            chave: 'apagar-estatisticas',
            grupo: tr('O que vês'),
            titulo: tr('Apagar as estatísticas'),
            explicacao: tr('Esquece todo o tempo de visualização guardado.'),
            rotulo: tr('Apagar'),
            perigo: true,
            aoCarregar: acoes.apagarEstatisticas),
      ];

  List<Opcao> _ajuda() {
    final sobre = tr('Sobre a app'), aprender = tr('Aprender');
    return [
      OpcaoAcao(
          chave: 'aprender',
          grupo: aprender,
          titulo: tr('Aprender a usar'),
          explicacao: tr('Os gestos e os botões, tema a tema.'),
          aoCarregar: acoes.aprender),
      if (acoes.introducao != null)
        OpcaoAcao(
            chave: 'introducao',
            grupo: aprender,
            titulo: tr('Ver a introdução outra vez'),
            explicacao: tr('As tuas listas ficam como estão.'),
            rotulo: tr('Ver'),
            aoCarregar: acoes.introducao),
      OpcaoInterruptor(
          chave: 'dicas',
          grupo: aprender,
          titulo: tr('Dicas na primeira vez'),
          explicacao: tr('Uma ajuda curta quando abres algo novo.'),
          ligado: p.dicas,
          aoMudar: (v) => mudar(() => p.dicas = v)),
      OpcaoAcao(
          chave: 'novidades',
          grupo: sobre,
          titulo: tr('Novidades'),
          explicacao: tr('O que mudou em cada versão. Esta é a {0}.', [versaoApp]),
          rotulo: tr('Ver'),
          aoCarregar: acoes.novidades),
      OpcaoAcao(
          chave: 'atualizacoes',
          grupo: sobre,
          titulo: tr('Atualizações'),
          explicacao: tr('Ver se há uma versão nova da app e instalá-la.'),
          rotulo: tr('Procurar'),
          aoCarregar: acoes.atualizacoes),
      OpcaoAcao(
          chave: 'licencas',
          grupo: sobre,
          titulo: tr('Licenças'),
          explicacao: tr('O player usa o mpv e o ffmpeg (GPLv3).'),
          rotulo: tr('Ver'),
          aoCarregar: acoes.licencas),
    ];
  }

  List<Opcao> _avancado() {
    final imagem = tr('Imagem'), ligacao = tr('Ligação');
    // no Android com o ExoPlayer, o que só o mpv tem fica à vista mas desativado
    final soMpv = android && p.motorAndroid == MotorAndroid.exoplayer ? tr('Só com o motor mpv') : null;
    return [
      if (android) ...[
        OpcaoEscolha.de(
            MotorAndroid.values,
            p.motorAndroid,
            (m) => Resposta(m.rotulo,
                explicacao: m == MotorAndroid.exoplayer
                    ? tr('O mais fluido')
                    : tr('Abre formatos que o outro não abre')),
            (m) => mudar(() => p.motorAndroid = m),
            chave: 'motor',
            grupo: imagem,
            titulo: tr('Motor do player'),
            explicacao: tr('O ExoPlayer é o mais fluido. Se um canal não abrir nele, abre sozinho no mpv.'),
            aviso: avisoPlayer),
        OpcaoInterruptor(
            chave: 'tunel',
            grupo: imagem,
            titulo: tr('Modo túnel'),
            explicacao: tr('Só em aparelhos que o suportam. Pode ajudar a fluidez; se a imagem falhar, desliga.'),
            ligado: p.modoTunel,
            aviso: avisoPlayer,
            aoMudar: (v) => mudar(() => p.modoTunel = v)),
        OpcaoEscolha.de(
            ModoDescodificacao.values,
            p.modoAndroid,
            (m) => Resposta(m.rotulo,
                explicacao: m == ModoDescodificacao.direto
                    ? tr('A mais leve')
                    : tr('Se vires o ecrã preto ou cores erradas')),
            (m) => mudar(() => p.modoAndroid = m),
            chave: 'descodificacao',
            grupo: imagem,
            titulo: tr('Descodificação no Android'),
            explicacao: tr('Direta é a mais leve. Compatível serve se o direto mostrar ecrã preto ou cores erradas.'),
            nota: soMpv,
            aviso: avisoPlayer),
      ],
      OpcaoEscolha.de(
          ModoDesentrelacamento.values,
          p.modoDesentrelacamento,
          (m) => Resposta(m.rotulo,
              explicacao: switch (m) {
                ModoDesentrelacamento.automatico => tr('Só o liga quando é preciso'),
                ModoDesentrelacamento.ligado => tr('Sempre, mesmo sem ser preciso'),
                ModoDesentrelacamento.desligado => tr('Nunca'),
              }),
          (m) => mudar(() => p.modoDesentrelacamento = m),
          chave: 'desentrelacamento',
          grupo: imagem,
          titulo: tr('Desentrelaçamento'),
          explicacao: tr('Tira as riscas de alguns canais.{0}',
              [android ? tr(' Na descodificação Direta, um direto entrelaçado reabre em Compatível.') : '']),
          nota: soMpv,
          aviso: avisoPlayer),
      OpcaoInterruptor(
          chave: 'hardware',
          grupo: imagem,
          titulo: tr('Descodificação por hardware'),
          explicacao: tr('Mais leve. Desliga se a imagem falhar.'),
          nota: soMpv,
          ligado: p.hardware,
          aviso: avisoPlayer,
          aoMudar: (v) => mudar(() => p.hardware = v)),
      OpcaoPainel(
          chave: 'user-agent',
          grupo: ligacao,
          titulo: tr('User-agent'),
          explicacao: tr('Opcional: nos pedidos das listas M3U e Xtream (o Stalker mantém o da box MAG).'),
          texto: p.userAgent.isEmpty ? tr('O do VLC') : p.userAgent,
          construir: (_) => CampoUserAgent(valor: p.userAgent, guardar: (v) => mudar(() => p.userAgent = v))),
      OpcaoAcao(
          chave: 'repor-avancado',
          grupo: ligacao,
          titulo: tr('Repor o Avançado'),
          explicacao: tr('Volta aos valores de origem, só nesta página.'),
          rotulo: tr('Repor'),
          aoCarregar: acoes.reporAvancado),
    ];
  }
}

/// O que as ações fazem (null: agora não se pode).
class AcoesDefinicoes {
  const AcoesDefinicoes(
      {this.aprender, this.introducao, this.exportar, this.importar, this.apagarEstatisticas, this.limparAssociacoes, this.novidades,
      this.atualizacoes, this.licencas, this.reporAvancado});
  final VoidCallback? aprender, introducao, exportar, importar, apagarEstatisticas, limparAssociacoes, novidades, atualizacoes, licencas,
      reporAvancado;
}
