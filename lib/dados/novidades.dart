import 'dart:io';

import '../edicao.dart';

/// O que mudou numa versão (as novidades que a app mostra depois de atualizar).
class Novidades {
  const Novidades(this.versao, this.data, this.itens);

  /// "1.0.9" (a `version` do pubspec.yaml, sem o número da compilação).
  final String versao;

  /// O dia do lançamento, "aaaa-mm-dd".
  final String data;

  /// As correções e novidades, em linguagem simples.
  final List<String> itens;
}

/// Todas as versões, a mais recente primeiro. A primeira é a versão da app: ao mudar a versão no
/// pubspec.yaml, junta-se aqui a entrada dela (um teste confirma que batem certo).
const historicoNovidades = <Novidades>[
  Novidades('1.0.50', '2026-12-25', [
    'Na TV, os cartões de «Ver já» já mostram uma imagem do canal, também nas boxes com pouca memória ou ocupadas a verificar.',
    'Gestor: «Mudar fontes» está sempre no cartão, também durante e depois de «Atualizar tudo». A meio, o que marcares vale para a próxima.',
  ]),
  Novidades('1.0.49', '2026-12-25', [
    'Gestor: cada filtro tem uma caixa que marca as listas desse estado. Marca «Funcionam», junta «Inconclusivas» e tira à mão as que não queres.',
    'Gestor: os botões de baixo agem só nas listas marcadas e dizem quantas são. Sem nada marcado, propõem enviar as que funcionam.',
    'Enviar para Ver TV com um toque: juntar às que tens, trocar as que falharam ou ficar só com estas. Vês logo com quantas listas ficas.',
    'Ao enviar, podes escolher uma a uma as listas que saem de Ver TV. Se sair alguma, há «Desfazer».',
    'O fim da verificação vê-se bem: o cartão fica verde, e há um aviso se estiveres mais abaixo no Gestor.',
  ]),
  Novidades('1.0.48', '2026-12-25', [
    'Lista aberta: a imagem do canal já não passa por baixo da lista de canais.',
    'Gestor com o comando: em qualquer sítio, → no fim da linha vai às ações das listas; ← volta onde estavas e ↑ vai às listas.',
    'Gestor com o comando: a tecla Menu, fora das listas, abre «Ir para», que leva a cada zona do ecrã.',
    'Gestor com o comando: Voltar passa das listas aos filtros, e ↓ já não salta «Procurar», «Marcar todas» e «Como verificar».',
    'Na TV, nas janelas com botões, → vai logo ao botão principal: por exemplo, de um site a «Procurar e verificar».',
    'Em inglês: os botões das janelas «Juntar listas» já aparecem traduzidos.',
  ]),
  Novidades('1.0.47', '2026-12-23', [
    if (!edicaoPartilha)
      'Ver TV: as tuas listas aparecem mais acima, logo ao abrir. O destaque ficou mais baixo e os jogos de hoje cabem numa só linha.'
    else
      'Ver TV: as tuas listas aparecem mais acima, logo ao abrir, e o destaque ficou mais baixo.',
    'Ver TV: o tempo visto esta semana é agora um botão ao lado de «Listas». O gráfico dos 7 dias está nas Estatísticas.',
    'Nomes das listas sem o código: só têm número quando há várias do mesmo servidor. Os ficheiros exportados mantêm o nome completo.',
    'Quando uma lista falha, o cartão mostra o motivo no lugar da validade.',
    'Telemóvel deitado: desapareceu a faixa preta do lado da câmara e, ao ver um canal, os botões ficam fora dela.',
    'Visual mais limpo: a qualidade dos canais numa etiqueta, fundo sem riscas e títulos mais consistentes.',
  ]),
  Novidades('1.0.46', '2026-12-23', [
    'Lista aberta: ecrã novo no computador e na TV, em três colunas, com a imagem do canal grande e sempre no mesmo sítio.',
    'Lista aberta: nomes mais limpos, grupos arrumados por país e grupos fixados no topo (botão direito, toque longo ou OK mantido).',
    'Lista aberta: uma só pesquisa para grupos, canais e programas, e «Ordem e filtros» num só menu.',
    'Definições novas: têm pesquisa, mostram o valor de cada opção e explicam cada escolha.',
    '«Aprender a usar», em Definições › Ajuda e sobre: os gestos e as teclas do teu aparelho, por temas.',
    'Introdução para quem começa: da primeira lista até um canal a dar, com dicas curtas ao ver o primeiro canal. Podes revê-la em Definições.',
    'Gestor: «Ver já», a imagem do canal e a paragem nas 100 listas aparecem agora em todas as verificações, não só em «Atualizar tudo».',
    'Ao ver um canal: deslizar devagar para cima já não vai para o canal anterior em vez do seguinte.',
  ]),
  Novidades('1.0.45', '2026-12-23', [
    'Gestor: cartão novo, com as listas que funcionam, as verificadas, as que faltam e o tempo restante.',
    'Gestor: «Ver já» mostra as listas que já funcionam, com uma imagem do canal, para veres enquanto as outras se verificam.',
    'Gestor: as listas aparecem juntas por servidor, com o motivo das que falharam em poucas palavras. Também podes vê-las uma a uma.',
    'Gestor: Detalhes novos. Toca num motivo, servidor ou fonte para veres essas listas.',
    'Gestor: com mais de 200 listas, a verificação pára quando houver 100 a funcionar (podes mudar) e salta as que falharam há menos de 3 dias.',
    'Gestor: a verificação já não pára enquanto vês um canal. Só espera o servidor da lista que estás a ver.',
    'Computador: com mais de 200 listas, verifica 16 ao mesmo tempo em vez de 8.',
  ]),
  Novidades('1.0.44', '2026-12-22', [
    'Gestor: a verificação é mais rápida. Quando um servidor falha quase sempre, as outras listas dele ficam para o fim e testam-se uma só vez.',
    'Gestor: «Pronto» aparece assim que só faltam as listas difíceis. A app continua a tentá-las sozinha e avisa se mais alguma funcionar.',
    'Gestor: o tempo que falta é mais certo.',
    'Telemóvel: ao ver um canal, um toque fora dos comandos esconde-os.',
    'Computador: ao ver um canal, o cursor do rato desaparece pouco depois dos comandos.',
  ]),
  Novidades('1.0.43', '2026-12-22', [
    'Avisos novos: uma pílula em cima, ao centro, com o botão ao lado do texto. «A verificar…» transforma-se no resultado, em vez de aparecer outro aviso.',
    'Um aviso novo já não apaga o «Desfazer» que ainda está à vista, e os avisos compridos e os erros ficam mais tempo.',
    'Ver TV: depois de remover uma lista, há «Desfazer».',
    'Todas as janelas têm o mesmo aspeto e textos mais claros. As que apagam dizem no botão o que fazem e começam em «Cancelar».',
    'Telemóvel: as janelas sobem de baixo, e os avisos com botão atiram-se para cima com o dedo.',
  ]),
  Novidades('1.0.42', '2026-12-22', [
    'Ver TV: o vídeo do destaque volta a tentar quando o servidor falha à primeira. Em alguns canais ficava só o logótipo.',
  ]),
  Novidades('1.0.41', '2026-12-22', [
    'Lista aberta: ecrã novo, com um destaque em cima (o canal, o programa e a hora) que encolhe ao descer e deixa ver mais canais.',
    'Lista aberta: «Atualizar canais» passou para o menu ⋮ (no computador, também F5) e «Programação» está no menu de cada canal. Na TV, a ordem da lista também está no ⋮.',
    'Telemóvel: na lista aberta, os grupos estão numa fila que desliza, e o botão «Grupos» mostra-os todos, com pesquisa.',
    'Animações mais fluidas: abrir e voltar de uma lista, mudar de canal na lista e andar com o comando, as setas ou a roda do rato.',
    'O vídeo do destaque espera enquanto a lista anda e continua quando ela pára.',
    'Android: a app já não abre com um clarão branco.',
  ]),
  Novidades('1.0.40', '2026-12-22', [
    'Ver TV: um destaque grande com o canal a dar sem som (desliga-se em Definições › Imagem e som), «Ver» direto no player, «Abrir a lista» e favorito. Na TV, segue o favorito em foco.',
    'Ver TV: a pesquisa encontra canais em todas as listas.',
    'Ao ver um canal: a lista de canais abre por cima do vídeo (botão ou tecla L). No telemóvel ao alto, os canais ficam por baixo do vídeo, com um botão para rodar.',
    'Gestor: tudo num só ecrã. «Atualizar tudo» procura listas, verifica-as e envia as que funcionam para Ver TV.',
    'Gestor: a verificação começa pelas listas que já funcionavam e faz pausa enquanto se vê um canal.',
    'Gestor: cada lista tem um menu com todas as ações e «Remover» fica à parte, para não se carregar por engano.',
    'Telemóvel: barra de navegação nova, em cápsula, e janelas que se fecham a arrastar para baixo.',
    'Windows: os menus abrem junto do rato, há mais atalhos de teclado (Ctrl+1 a Ctrl+4, Ctrl+F) e a janela abre onde ficou.',
    'Animações mais fluidas, letra mais leve e mensagens mais claras em toda a app.',
    if (!edicaoPartilha)
      'Jogos: resultados maiores, deslizar para mudar de dia e «Esconder resultados», para não saber como ficou.',
  ]),
  Novidades('1.0.39', '2026-12-21', [
    'A app já não se fecha sozinha com um leitor de ecrã, ou outro programa de acessibilidade, ligado no Windows.',
    'Os títulos no meio dos canais (como «##### Portugal #####») já não são canais: aparecem como separadores, não abrem o player e não contam no total.',
    'No Windows, a tecla Esc volta atrás em todos os ecrãs, como o Voltar do comando.',
    '«Continuar a ver» e os vistos só guardam canais que deram imagem.',
    'Ao ver um canal: os botões ficam sempre no mesmo sítio, mesmo num canal que falha, e os avisos passam para o canto de cima.',
    'Na TV: o realce já não fica preso em linhas sem o foco, BAIXO na última linha já não salta para o menu e o ✓ do teclado já não tira o foco do campo.',
    'Gestor: o que se marca em Verificar chega marcado a Exportar, o resumo conta as inconclusivas e, ao juntar uma lista, Enter confirma.',
    'Sem uma app para escolher ficheiros (acontece em muitas TV), a app explica o que fazer.',
    'Os avisos do canto já não tapam os cliques e podem fechar-se, e «verificada há 5 min» avança sem sair do ecrã.',
    if (!edicaoPartilha)
      'Jogos: os resultados aparecem logo atualizados, com a hora de início e o dia certo depois da meia-noite.',
  ]),
  // só a edição de partilha muda: na completa a versão fica sem novidades (sem aviso)
  Novidades('1.0.38', '2026-12-13', [
    if (!edicaoPartilha) ...[
      'Jogos: os jogos de futebol voltam a aparecer. A fonte antiga deixou de responder e passaram a vir de outra. Ficam sem jogos a Liga Portugal 2, a Taça da Liga e as taças da Turquia e da Bélgica, que a fonte nova não tem.',
      'Jogos: os canais passam a vir também da grelha de um operador, com os jogos da DAZN 1–5, do Canal 11, da RTP, da SIC, da TVI e dos canais dos clubes. Os da DAZN aparecem como «Provável», porque essa grelha não marca o direto.',
    ],
  ]),
  Novidades('1.0.37', '2026-12-13', [
    if (edicaoPartilha) ...[
      'Gestor › Importar: novas origens «Listas de um site» e «Listas do Telegram». Junte os seus sites e canais públicos e procure as listas publicadas entre duas datas, sem duplicar. Começam vazias.',
      'A app avisa quando há uma versão nova e atualiza-se sem sair (Definições › Sobre e licenças › «Procurar atualizações»).',
      'Em inglês, os ecrãs de atualizar, dos sites e outros textos que apareciam em português passam a estar traduzidos.',
    ],
  ]),
  Novidades('1.0.36', '2026-11-30', [
    'Na TV: «Ajustar a taxa do ecrã ao canal» passa a vir desligado (e desliga-se uma vez ao atualizar) — ao mudar de modo, a TV ficava preta e sem som uns segundos no 1.º canal. Quem o quiser pode voltar a ligá-lo em Definições.',
  ]),
  Novidades('1.0.35', '2026-11-30', [
    'Na TV, ao entrar no 1.º canal de uma lista: o ExoPlayer já não muda a frequência da TV por conta própria (o ecrã ficava preto e sem som 2–3 s depois de 1 segundo de imagem).',
  ]),
  Novidades('1.0.34', '2026-11-28', [
    'Na TV, ao entrar no 1.º canal: a imagem já não aparece 1 segundo e fica preta enquanto a TV muda de frequência (50 Hz) — fica tapada até a TV estar pronta.',
  ]),
  Novidades('1.0.33', '2026-11-28', [
    'Gestor › Importar › «Listas de um site»: os sites ficam guardados — junte, edite e remova endereços, marque favoritos e leia «Todos os favoritos» de uma vez.',
    'Telemóvel: o calendário das datas cabe no ecrã (o mês inteiro e «Procurar e juntar» à vista) e explica-se ao toque.',
  ]),
  Novidades('1.0.32', '2026-11-28', [
    'Na TV, em Definições › Jogos, o campo «Nome da equipa» só abre o teclado com OK; Voltar fecha-o sem tirar o foco do campo.',
    'A ver um canal: «Outras fontes» tem um design novo (a fonte que está a tocar e as que falharam marcadas) e fica com o foco — as setas já não mudam o canal por baixo dela.',
    'A ver um canal: a barra mostra o programa a dar (com o progresso) e o seguinte, quando a lista tem programação.',
    'Jogos: o filtro «Ao vivo» ligado vê-se bem (vermelho, com um visto).',
  ]),
  Novidades('1.0.31', '2026-11-27', [
    if (!edicaoPartilha)
      'Sem mudanças na app: esta versão serve para confirmar que a atualização dentro da app funciona (no Windows, a partir da 1.0.30).',
  ]),
  Novidades('1.0.30', '2026-11-27', [
    if (!edicaoPartilha)
      'Atualizar no Windows: a troca dos ficheiros volta a correr — na 1.0.28 e na 1.0.29 a app fechava (ou avisava) sem atualizar. Quem tem uma dessas versões no Windows instala esta à mão, uma vez; daí em diante atualiza dentro da app.',
    'Definições › Sobre e licenças: o texto de cada opção já não fica espremido numa coluna estreita ao lado do botão.',
  ]),
  Novidades('1.0.29', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Atualizar no Windows: a janela não congela enquanto prepara; se o antivírus não deixar a troca correr, a app avisa e fica aberta; o registo e os ficheiros temporários são apagados no fim.',
      'Atualizar: Voltar fecha o «A procurar…»; quando não há pacote para o aparelho, «Abrir a página» abre o browser no telemóvel (na TV mostra o endereço); mensagens de erro mais claras (sem espaço no disco, ligação ao servidor).',
    ],
  ]),
  Novidades('1.0.28', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Definições › Sobre: «Procurar atualizações» vê se há uma versão nova e instala-a sem sair da app (no Android pelo instalador do sistema; no Windows a app fecha, troca os ficheiros e volta a abrir).',
      'O aviso de versão nova ao abrir tem «Atualizar» (no comando, a tecla Menu).',
    ],
    'O carregamento dos canais tem uma luz nova no anel.',
  ]),
  Novidades('1.0.27', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Jogos na TV: entrar no ecrã com a seta para a direita vai para o primeiro jogo (e não para o botão «Competições»).',
      'Jogos na TV: a seta para a direita chega ao detalhe do jogo, à direita (os canais e «▶ Ver»); a seta para a esquerda volta ao jogo.',
    ],
  ]),
  Novidades('1.0.26', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Cópia de segurança: leva também as preferências dos Jogos (equipas favoritas, competições seguidas e a ordem delas).',
      'Jogos: a Liga das Nações e a qualificação do Europeu já não mostram jogos femininos por engano.',
    ],
    if (!edicaoPartilha) 'Ao abrir, a app avisa quando há uma versão nova publicada.',
  ]),
  Novidades('1.0.25', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Jogos: em «Filtros», «Ordenar» deixa ver os jogos numa só lista pela hora, em vez de por competição.',
      'Jogos: em «Competições», escolher uma competição mostra todos os jogos dela, de ontem a daqui a 6 dias, por dia e pela hora.',
      'Jogos: o ecrã «Competições» tem um botão para voltar.',
    ],
  ]),
  Novidades('1.0.24', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Jogos: o ecrã «Competições» mostra as competições que segues e deixa mudar a ordem delas (com o comando: OK pega, ↑/↓ move, OK larga). Os blocos dos Jogos seguem essa ordem.',
      'Jogos: ténis (ATP e WTA) e basquetebol (NBA e Liga Betclic), com os canais onde dão.',
      'Jogos: os resultados dos jogos a decorrer atualizam-se sozinhos a cada minuto, com o ecrã aberto (não em dados móveis).',
      'Início: a fila «Hoje há jogo» com os jogos de hoje das tuas equipas favoritas; OK abre logo o jogo.',
      'Durante um jogo, «Outras fontes» no player deixa escolher outra lista sem sair.',
      'Jogos: o detalhe mostra o logótipo de cada canal (das tuas listas).',
      'Jogos na TV: a pesquisa por equipa já não abre o teclado sozinha e as setas saem do campo; os botões de cima não perdem o foco.',
      'Jogos no telemóvel: o dia tem uma fila só para ele e «AO VIVO» já não se corta.',
    ],
  ]),
  Novidades('1.0.23', '2026-11-27', [
    if (!edicaoPartilha) ...[
      'Novo ecrã «Jogos»: os jogos das tuas competições (Liga Portugal, Champions, as grandes ligas e '
          'as seleções) e os canais portugueses onde dão, com a hora, o resultado ao vivo e o filtro por dia.',
      '«Onde ver»: para cada canal, as fontes em todas as tuas listas, pela probabilidade de funcionar. '
          '«▶ Ver» abre a melhor e, se não der imagem, passa sozinho à seguinte.',
      'Definições › Jogos: as competições a seguir, as equipas favoritas (ficam em destaque) e a qualidade '
          'preferida.',
    ],
    'No telemóvel: os filtros das listas numa só fila que desliza, e «Ordenar» num botão ao lado da pesquisa.',
    'No telemóvel: o número do canal já não se corta, e o logótipo e o nome ficam ao meio da linha.',
    'No telemóvel: as Estatísticas arrumadas para o ecrã estreito (os totais e os canais mais vistos).',
  ]),
  Novidades('1.0.22', '2026-11-26', [
    'Ver TV: menos texto cortado. Nos cartões das listas o tipo vai ao lado do servidor e as contagens aparecem inteiras; o «Continuar a ver» é mais largo e os favoritos mostram o nome do canal em até 2 linhas.',
  ]),
  Novidades('1.0.21', '2026-11-26', [
    '«Continuar a ver» mais arrumado: a lista, o número e o grupo do canal em etiquetas, e o programa a dar num bloco à parte com «faltam n min» e o progresso.',
    'Os cartões das listas mostram o tipo, os canais e os grupos em etiquetas, e o servidor numa linha própria.',
    'Ver TV: a programação de um canal só se pede com o foco parado nele 0,7 s (a descer depressa não se pede nada).',
  ]),
  Novidades('1.0.20', '2026-11-26', [
    'Ver TV: «A tua semana» mostra as horas vistas, um gráfico dos últimos 7 dias e os canais mais vistos; '
        'abre as Estatísticas completas (30 dias, por dia da semana e por hora).',
    'O tempo de visualização fica só neste aparelho e conta só a reprodução a sério. Desliga-se ou apaga-se '
        'em Definições › Imagem e som.',
    '«Continuar a ver» mostra o programa a dar e o progresso dele.',
    'Início mais limpo: o estado das listas mais discreto, os filtros com a contagem e os favoritos com o '
        'logótipo do canal.',
  ]),
  Novidades('1.0.19', '2026-11-26', [
    'Letra nova em toda a app: Inter no texto e Space Grotesk nos títulos e nos números grandes.',
    'Gestor: ao mudar de passo, o conteúdo já não salta (a barra de cima tem sempre a mesma altura).',
  ]),
  Novidades('1.0.18', '2026-11-26', [
    'Novo visual: azul profundo, cartões e painéis escuros e azul elétrico, com um fundo de faixas de luz.',
    'O foco do comando tem agora uma mira: quatro cantos que se fecham sobre o que está escolhido.',
    'Animações mais suaves ao mudar de ecrã e de foco (desligadas com «reduzir movimento»).',
    'Barra lateral mais estreita, só com os ícones: sobra mais espaço para as listas e os canais.',
    'Ver TV: o programa a dar num painel próprio, com o ponto do direto a pulsar.',
    'Ver TV na TV: numa lista enorme, o cabeçalho dos canais já não sai do ecrã enquanto se ordena.',
  ]),
  Novidades('1.0.17', '2026-11-25', [
    'Ver TV: «A seguir» já não repete um programa que está dentro do que está a dar.',
    'Os sites com certificados da nova raiz da GoDaddy (de 2025) já não dão «falha na ligação segura» '
        'no Windows nem em aparelhos Android antigos.',
    if (!edicaoPartilha) ...[
      'Gestor › Importar › Listas do Telegram: os canais ficam guardados, com favoritos (primeiro na lista) '
          'e «Todos os favoritos», que procura em todos de uma vez.',
      'Gestor › Importar › Listas de um site: além do stbstalker, qualquer site. Nos blogs Blogger e '
          'WordPress lêem-se os posts entre as datas; noutros, a página do endereço.',
    ],
  ]),
  Novidades('1.0.16', '2026-11-23', [
    'Ver TV: programação (EPG) nas listas Xtream e nos portais MAC. Na TV e no computador, uma coluna '
        'à direita mostra o canal com o foco, o programa a dar (com o progresso e a descrição) e os '
        'seguintes.',
    'Ver TV: a pesquisa também encontra os canais pelo programa a dar ou pelo seguinte.',
    'No telemóvel: «Agora: …» por baixo de cada canal; o toque longo abre os detalhes, com «Ver» e '
        'os favoritos.',
    'No telemóvel: Definições › Ligação › «Poupar dados móveis». Com dados móveis, a app pergunta '
        'antes de descarregar a programação, carregar canais ou verificar listas.',
  ]),
  Novidades('1.0.15', '2026-11-23', [
    'Novidades: cada versão mostra a data em que saiu.',
  ]),
  Novidades('1.0.14', '2026-11-23', [
    if (!edicaoPartilha)
      'Gestor › Importar: novo «Listas do Telegram», que junta as listas publicadas num canal público '
          '(por omissão o @michelstv4) entre as datas escolhidas.',
    'No telemóvel: as barras do volume e o deslize na lateral do ecrã mudam o volume do sistema e '
        'acompanham as teclas do telefone. Saiu a opção «Volume inicial do sistema».',
    'No telemóvel: o motor do player passa a ser o mpv por omissão.',
    'No telemóvel: ao exportar (Accounts.json ou a cópia de segurança) escolhe-se a pasta onde gravar.',
    'Ao desinstalar, a app já não deixa as listas nem o «Continuar a ver» numa cópia de segurança do '
        'Android.',
  ]),
  Novidades('1.0.13', '2026-11-23', [
    'Em inglês: o progresso da verificação («Testing channel 2 of 3») e o das páginas ao carregar '
        'um portal voltam a aparecer, e as últimas frases que ficavam em português foram traduzidas.',
  ]),
  Novidades('1.0.12', '2026-11-22', [
    'Definições › Idioma · Language: a app pode ficar em inglês (English). Muda logo, sem reiniciar.',
    'Ao ver um canal: ao carregar em OK na barra do volume, ela dá um pulo e mostra as setas ‹ › '
        'enquanto se ajusta.',
  ]),
  Novidades('1.0.11', '2026-11-22', [
    'Gestor › Verificar: quando a verificação acaba, as listas selecionadas que deixaram de '
        'aparecer com os filtros ativos saem da seleção (o "Ações (N)" conta só as que se veem).',
  ]),
  Novidades('1.0.10', '2026-11-22', [
    'Ver TV: → num grupo vai sempre ao primeiro canal desse grupo.',
    'Ver TV: sempre que o grupo muda (também ao esconder o grupo aberto), a lista dos canais volta '
        'ao topo.',
    'Gestor › Nova lista: os campos de cada tipo aparecem logo ao passar pelo botão do tipo, sem '
        'ser preciso carregar nele.',
  ]),
  Novidades('1.0.9', '2026-11-22', [
    'Gestor: no passo "Verificar", o botão da atividade abre a Atividade com todos os relatórios, '
        'como nos outros passos.',
    'Atividade: todos os cartões têm "Ver detalhe", também o de uma verificação parada.',
    'Durante a verificação, o "Parar" fica junto do indicador "A verificar".',
    'Ver TV: ao escolher um grupo, os canais aparecem a partir do primeiro.',
    'Novidades: este resumo aparece depois de cada atualização e pode ser visto de novo em '
        'Definições › Sobre e licenças.',
  ]),
  Novidades('1.0.8', '2026-11-22', [
    'Gestor: "Parar" no passo "Verificar", na barra de cima e no menu Ações.',
    'Ao ver um canal: barra de volume com botão de silêncio, em todas as plataformas. No comando, OK e '
        'depois ← → mudam o volume.',
  ]),
  Novidades('1.0.7', '2026-11-22', [
    'Gestor: o "i" da verificação fica no canto da barra de cima.',
    'Atividade: depois de parar ou terminar, a verificação fica com o resumo e o relatório.',
    'As janelas de confirmação ficaram mais estreitas e fáceis de ler.',
  ]),
  Novidades('1.0.6', '2026-11-22', [
    'Parar a verificação pede confirmação e mostra o relatório das listas que chegaram ao fim.',
    'Novo ecrã "Como é feita a verificação" (o botão "i").',
    'O passo 3 do Gestor passa a chamar-se "Exportar".',
    '"Adicionar lista": Portal MAC, Xtream (link ou servidor e conta), lista M3U ou várias coladas.',
    'Definições de verificação na TV: carregar em OK para mudar um valor; ← vai ao menu lateral.',
  ]),
  Novidades('1.0.5', '2026-11-22', [
    'A verificação das listas inconclusivas ficou mais rápida e já não atrasa as outras.',
  ]),
];

/// A versão da app ("1.0.9").
/// A data do lançamento para mostrar: "22/11/2026".
String dataNovidades(Novidades n) {
  final d = DateTime.parse(n.data);
  String dois(int x) => x.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}/${d.year}';
}

String get versaoApp => historicoNovidades.first.versao;

/// As versões com alguma novidade nesta edição (na de partilha, uma versão só com novidades dos
/// Jogos fica vazia).
List<Novidades> versoesComNovidades([List<Novidades> h = historicoNovidades]) => [
      for (final n in h)
        if (n.itens.isNotEmpty) n,
    ];

/// O aviso depois de atualizar: as novidades da versão da app, ou null se nesta edição não tem nenhuma.
Novidades? novidadesDoAviso([List<Novidades> h = historicoNovidades]) => h.first.itens.isEmpty ? null : h.first;

/// O ficheiro com a última versão cujas novidades se mostraram.
const ficheiroNovidadesVistas = 'novidades_vistas.txt';

/// As novidades da versão atual estão por ver? Só uma vez por versão: marca-as logo como vistas.
/// Numa instalação nova (`instalacaoNova`: sem listas e sem registo) não há nada a mostrar.
Future<bool> novidadesPorVer(Directory pasta, {required bool instalacaoNova}) async {
  final f = File('${pasta.path}${Platform.pathSeparator}$ficheiroNovidadesVistas');
  String? vista;
  try {
    if (await f.exists()) vista = (await f.readAsString()).trim();
  } on FileSystemException {
    vista = null;
  }
  if (vista == versaoApp) return false;
  try {
    await f.writeAsString(versaoApp, flush: true);
  } on FileSystemException {
    // sem gravar, mostra-se na mesma (na próxima abertura volta a aparecer)
  }
  return vista != null || !instalacaoNova;
}
