# Modernizar Ver TV, player e Jogos: plano de implementação

> **Execução:** superpowers:executing-plans, tarefa a tarefa, nesta sessão (sem subagentes). TDD: o teste falha primeiro.

**Objetivo:** passar a maquete aprovada para a app, em telemóvel, Windows e TV, sem perder funções.

**Arquitetura:** primeiro as peças comuns (letra, premir, destaque que desliza, filas esbatidas), depois os ecrãs que as usam. O
vídeo do destaque é um motor mpv próprio, mudo, que se larga antes de abrir o player. O player ao alto usa a mesma árvore do deitado
(só mudam os retângulos), para rodar sem reabrir o canal.

**Fontes:** maquete `docs/maquetes/2026-12-22-ver-tv-player-jogos/`, relatório `docs/2026-12-22-relatorio-videos-design.md`, pesquisa
`docs/2026-12-22-pesquisa-design-apps-tv.md`.

## Decisões do João (22/12)

Aceitou as cinco recomendações com «avança com o plano e passa isto para a app»: destaque grande; na TV o destaque muda com o favorito
em foco; player ao alto no telemóvel, com botão para rodar; lista de canais dentro do player; «Esconder resultados» desligado de
origem. O vídeo no destaque fica ligado de origem.

## Regras para todas as tarefas

- Textos por `tr()` com o inglês em `lib/idioma/ingles.dart`. Cores, raios e tempos de `Tokens`.
- «Reduzir movimento» desliga tudo o que é novo. Zapping e andar com o comando nunca esperam por uma animação.
- Nunca duas ligações à mesma lista: o destaque larga o canal antes de o player abrir.
- Nada de credenciais em registos, nomes de ficheiros ou mensagens.
- Não se muda a versão, não há push nem publicação.
- No fim de cada tarefa: testes da zona e suite completa, `analyze` limpo, commit, «Estado» atualizado.

## Atenção (o que mais pode correr mal)

1. Servidor que só aceita uma ligação: o player abre logo a seguir ao destaque → o destaque pára primeiro, com limite de espera.
2. Sair de Ver TV, minimizar a app ou começar uma verificação com o destaque a tocar → a ligação fecha.
3. Rodar o telemóvel a meio do canal → o canal não reabre e o som não corta.
4. ExoPlayer ao alto: o vídeo está por baixo da interface → tem de encolher para a caixa de cima.
5. Letra do sistema grande e nomes compridos no destaque e nos Jogos → sem transbordar.

## Tarefas

### 1. Peças comuns
- `lib/ui/design/letra.dart`: `Letra` com `ecra` (30/36), `titulo` (20/25), `forte` (17/19), `corpo` (15/17), `apoio` (13/15), por `tv`;
  pesos 700 só em `ecra`, resultados e nome do canal; `titulo` 500; `forte` 500; `corpo` e `apoio` 400.
- `lib/ui/design/premir.dart`: `Premir({child, ativo})` encolhe a 0,97 em 150 ms com o ponteiro em baixo (não rouba o toque); usado em
  `CartaoModerno` (também com o OK em baixo) e nos botões por `backgroundBuilder`/`foregroundBuilder` do tema.
- `lib/ui/design/destaque_deslizante.dart`: `DestaqueDeslizante({eixo, indice, filhos, decoracao})`; barra lateral e fila de filtros.
- `lib/ui/design/fila_esbatida.dart`: `FilaEsbatida({child})` esbate 44 px só do lado onde há mais, ouvindo o scroll.
- `SeloDireto` (fundo `Tokens.direto` #D92D35, texto branco) em `ponto_direto.dart`.
### 2. Letra, maiúsculas e barra lateral em toda a app
### 3. Jogos: resultado grande, dias com direção, esqueleto depois de 700 ms, «Esconder resultados» (`Preferencias.esconderResultados`), folha «Onde dá»
### 4. Ver TV: destaque grande (`lib/ui/inicio/destaque.dart`), «Ver» direto no player, «Favorito», na TV segue o favorito em foco
### 5. Vídeo do destaque (`lib/ui/inicio/video_destaque.dart`), última imagem guardada por canal, `Preferencias.videoNoDestaque`
### 6. Player: a imagem cresce do destaque, ao alto com canais por baixo, rodar, painel «Canais» (`lib/ui/player/lista_canais.dart`)
### 7. Gestor: «Remover» afastado e a vermelho, porque está desligado, menus junto do botão no Windows, «Atualizar tudo» → progresso
### 8. Acabamento: folha que se arrasta com mola, saídas 30% mais curtas, campo com erro abana, ★, dicas do rato, raios, avisos
### 9. Ver tudo a funcionar em Windows, telemóvel e TV; compilar; revisão do ramo

## Estado

- Tarefas 1 e 2 feitas: `Premir`, `DestaqueDeslizante`/`FiltrosDeslizantes`, `FilaEsbatida`, `SeloDireto`, pesos de letra um degrau
  abaixo (700 só nos números grandes, nos golos e no nome do canal), maiúsculas fora.
- Tarefa 3 feita: resultado grande (em linha a partir de 680 px), dias com sentido, deslizar para mudar de dia, esqueleto, «Esconder
  resultados».
- Tarefa 4 feita: `inicio/destaque.dart` (substitui `cartao_continuar.dart`); `_verCanal` abre o player por cima de Ver TV com
  `canaisDoGrupoDe`; na TV segue o favorito em foco; CIMA nos favoritos vai a «Ver».
- `test_fotos/fotos_test.dart` (fora do git) escreve imagens dos ecrãs com as letras a sério.
- Pedido do João (22/12): no destaque também se abre a lista do canal, não só o canal. Feito: «Abrir a lista» (`destaque-lista`,
  `TelaConteudo.mostrar`) abre-a no grupo, com o canal em foco e sem o pôr a dar.
- Tarefa 5 feita: `inicio/video_destaque.dart`, `inicio/imagens_destaque.dart` (cache, nomes em sha1), `janelas/ligacao_destaque.dart`
  (`abrirCanal`/`abrirFontes` esperam ≤1,5 s que o destaque largue a ligação), `ConfiguracaoMpv.destaque` (sem áudio, 12 MB),
  `Preferencias.videoNoDestaque`, `fraco` no Kotlin (<1,6 GB). Decidido por mim: pára ao fim de 3 min parado no mesmo canal; com dados
  móveis nunca dá, mesmo com «Poupar dados móveis» desligado. Falta vê-lo com o mpv a sério (tarefa 9).
  Visto no Windows com o mpv a sério (22/12): dá, larga a ligação no mesmo segundo em que «Ver» abre e volta ao fechar o player.
- Tarefa 6 feita: `player/lista_canais.dart` (`ListaCanais`, `PainelCanais`, `PorBaixoDoVideo`), `VistaPlayer.canais` (tecla L ou
  «guia»), `ControlosPlayer.aoAlto/aoRodar`, `_LugarVideo` + método nativo `caixa` no ExoPlayer, `player/rota_player.dart`
  (`OrigemPlayer`, `RotaPlayer`). No modo «Jogo» a lista por cima do vídeo continua a ser «Outras fontes». Falta ver no emulador.
- Tarefa 6, transição: `player/rota_player.dart` (o player cresce a partir da imagem do destaque).
- Tarefa 7 feita: «Remover» afastado com um traço (`_barra`), a barra diz porque está desligada, `botaoPerigo` (`tema.dart`) nas
  confirmações, `escolherAcao` abre junto do rato ou da linha no computador (`design/ancora_menu.dart`), botão «Mais ações» em cada
  linha, `design/nasce_de.dart` (o botão «Atualizar tudo» estica até à barra). O menu das listas de Ver TV passou a ser o mesmo.
  Corrigido de caminho: a barra e o cabeçalho do Gestor transbordavam em janelas estreitas (600 a 770 px).
- Tarefa 8 feita: folha que se arrasta (`_FolhaArrastavel`), saídas 30% mais curtas, `Abanar`, `Estrela`, dicas do rato, raios por
  tokens, avisos 20×12, «Nome da equipa» por cima do campo. O ▶ redondo do «Continuar a ver» já não existe (é um botão com texto).
- Tarefa 9 feita: visto a funcionar no Windows (cópia isolada), no emulador de telemóvel (Pixel 8) e no de Android TV, com um servidor
  de teste. Corrigido pelo caminho: roda dentada numa segunda linha com o player deitado (velocidade, canais e definições passaram para
  cima), risca às cores no fundo do destaque, dias cortados em «A tua semana», texto dos botões em azul claro. Revisão do ramo: própria.
- Emulador de TV: o vídeo do ExoPlayer pára ao fotograma 13 também na 1.0.39 publicada (é do descodificador do emulador), e a tecla do
  guia vai para o sistema. Falta ver numa box a sério: o vídeo do destaque, a tecla do guia e a fluidez.
- 22/12: 1.0.40 publicada a pedido do João (`v1.0.40`, latest, e `partilha-v1.0.40`, SHA-256 iguais aos dos pacotes locais em
  `dist/TVIntel-1.0.40/`), a partir de `8319181`; `feature/redesenho` com push feito. O `main` ficou em `ac8bcdb` (1.0.38): não foi pedido.
- Próximo: o João experimenta a atualização no Windows, no telemóvel e numa box a sério (vídeo do destaque, tecla do guia, fluidez) e
  diz se o `main` avança também (fast-forward).
- 22/12, depois da 1.0.40: o João pediu mais alterações de design e aprovou começar pela maquete da lista aberta. Feita em
  `docs/maquetes/2026-12-22-lista-aberta/` (abrir `index.html`; `#tv-cima`, `#phone-player`, `#win-lado-menu`… abrem logo nesse sítio).
  Proposto por mim: destaque ao lado (7 canais à vista na TV; em cima só 4), sem botões no destaque (com o rato, ir até eles trocava o
  canal), no telemóvel o destaque é o próprio player, grupos sem caixa, cor fixa por canal tirada do nome, opções num só menu ⋮.
- Decisão do João (22/12): destaque **em cima**, a mostrar mais canais. Maquete refeita: o destaque começa no topo, ao lado do nome da
  lista, linhas de 60 (TV) e 52 (Windows), e encolhe para uma faixa ao descer (volta a crescer no topo; nunca em listas curtas, para não
  abrir e fechar). TV: 6 canais no topo e 8 a descer (eram 4); Windows: 7 e 9 a 10. Pára sempre no começo de uma linha.
- 22/12: o João confirmou o destaque a encolher, com a condição de a animação ser muito fluida. Plano e estado passam para
  `docs/2026-12-22-lista-aberta-plano.md`. A seguir, também por aprovar: listas mais acima em Ver TV, Gestor do telemóvel mais compacto, limpeza geral
  (curvas do fundo, «1» dos títulos, nomes das listas); a grelha do guia fica para depois, com desenho próprio.
