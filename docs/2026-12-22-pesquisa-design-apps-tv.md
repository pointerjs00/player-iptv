# Design, animação e navegação em apps de TV em direto: o que dizem as fontes (22/12/2026)

Pesquisa pedida pelo João antes da maquete. Completa `2026-12-22-normas-ui.md`.

**Força de cada fonte:** [N] norma oficial de plataforma · [E] estudo com números · [O] opinião ou caso de desenho, sem medições.

## 1. O que as fontes dizem

### Chegar depressa ao que está a dar
- [N] Apple: o direto distingue-se à primeira vista em todos os ecrãs (selo) e mostra quanto falta do programa; no primeiro separador
  começa com **um só toque**; «Ver» é sempre a ação principal e as ações têm sempre a mesma ordem. [live-viewing apps][a1]
- [E] Inquérito Gracenote: em média 12 minutos à procura do que ver nos EUA (14 no mundo); 19 % desistem. Não é específico de
  desporto nem de IPTV, e só se leram resumos. [TV Technology][g1], [MediaPost][g2]
- [O] Netflix (2025): atalhos sempre à vista, mais informação antes de abrir e uma área pessoal com «continuar a ver». Não publicou
  resultados medidos. [Tudum][n1]
- [O] YouTube TV (jan. 2026): o guia do telemóvel aproximou-se do da TV, mostra quanto dura e quanto falta; pressão longa abre a
  descrição. [9to5Google][y1]

### Aspeto
- [E] Google, 46 estudos e mais de 18 000 pessoas: cor, tamanho, forma, movimento e agrupamento fazem encontrar mais depressa o botão
  principal. O «4 vezes mais rápido» é de um só exemplo (o botão Enviar). [Google Design][m1]
- [E] Estudo com 48 pessoas e 10 apps: elemento certo encontrado 33 % mais depressa e tarefas 20 % mais rápidas (só o resumo foi
  lido; é da própria Google). [Google Research][m2]
- [E] Avisos dos mesmos estudos: trocar uma lista por capas espalhadas parecia moderno mas **baixou** a usabilidade; tirar os nomes
  dos botões também.
- [N] Android TV: tema escuro; destaque com imagem 16:9, o assunto em cima à direita e um degradê por baixo do texto; logótipos de
  canais em 1:1; 20 dp entre cartões; cor tirada da imagem em destaque. [lista imersiva][t1], [cartões][t2], [cor][t3]
- [N] Windows 11: hierarquia por camadas e elevação. [camadas][w1]

### Animação
- [N] Material 3, molas (amortecimento / rigidez), lidas no [código oficial][m3]:

| | rápida | normal | lenta |
|---|---|---|---|
| Posição e tamanho, sóbria | 0,9 / 1400 | 0,9 / 700 | 0,9 / 300 |
| Posição e tamanho, expressiva | 0,6 / 800 | 0,8 / 380 | 0,8 / 200 |
| Cor e opacidade (nunca ressaltam) | 1 / 3800 | 1 / 1600 | 1 / 800 |

- [O] NN/g: 100 ms para respostas simples, 200–300 ms para mudanças grandes; 500 ms já arrasta; sair é mais rápido do que
  entrar. [duração][nn1]
- [N] Apple: **evitar animar o que se repete muito**; toda a animação se pode interromper; nunca é o único sinal. [movimento][a2]
- [N] O que muda de sítio ou tamanho fica ligado visualmente entre um estado e o outro. [Windows][w2], [Android][m4]
- [N] Android: o gesto Voltar mostra para onde se vai; o ecrã encolhe até 90 %. [voltar preditivo][t4]

### TV e comando
- [N] O foco vê-se por elevação, luz e tamanho (na lista imersiva, 1,1); nunca muda sozinho. [foco][a3]
- [N] Mudar de canal responde **logo** com o canal novo, enquanto o vídeo carrega. [live-viewing apps][a1]
- [N] CIMA/BAIXO espreitam informação sem parar o vídeo; OK pausa. [controlos][t5]
- [O] TiviMate é a referência mais repetida nas análises: tudo a 2 ou 3 teclas. São blogs, muitos com comissão. [comparação][i1]

### Carregar
- [O] NN/g: menos de 1 s, nada; ecrã inteiro até 10 s, a forma do conteúdo; um só módulo (um vídeo, um cartão), a roda; mais de
  10 s, progresso. [esqueletos][nn2] Há um estudo da Viget de 2017 em sentido contrário, que não se conseguiu ler.

### Jogos
- [O] O resultado é o maior elemento, numa coluna fixa; dias antes de competições; o vermelho só para o direto. [caso de desenho][j1]
- [O] Os resultados estragam jogos gravados ou vistos com atraso: opção de os esconder em todo o lado. [spoilers][j2]

## 2. O que isto muda na app

| Regra | Na app hoje | Proposta para a maquete |
|---|---|---|
| Direto a um toque | «Continuar a ver» existe, mas ao nível das outras filas | destaque grande no topo com o último canal, programa, tempo que falta e «Ver» |
| Direto reconhecível | jogos têm «AO VIVO»; canais com pouco destaque | o mesmo selo vermelho em toda a app, só para o direto |
| Botão principal evidente | botões azuis semelhantes em vários sítios | um só botão cheio por ecrã |
| Foco por elevação e luz | anel azul e escala de 1,04–1,05 | a mesma escala, mais elevação e luz; molas |
| Molas | só curvas de duração fixa | sóbria na TV e no Windows, expressiva no telemóvel |
| Ligação entre estados | os ecrãs esbatem-se | o cartão cresce até ao player no telemóvel e na TV (o player do Windows é outra janela) |
| Não animar o repetido | já é discreto | zapping e andar nas listas ficam praticamente imediatos |
| Voltar preditivo | não está ligado no Android | ligar |
| Carregamento | roda nos Jogos e noutros sítios | forma dos cartões só em ecrãs inteiros que passem de 1 s |
| Resultado em grande | mesmo tamanho do nome das equipas | maior, em coluna fixa |
| Esconder resultados | não existe | opção nas Definições |

## 3. O que não se segue, e porquê

- **Menu no topo da TV (Netflix):** é um caso isolado e sem resultados medidos; as normas da Android TV têm a calha lateral, que já usamos.
- **Vídeo a tocar sozinho no destaque:** muitas listas só deixam uma ligação de cada vez; a pré-visualização gastava-a. Fica imagem.
- **Só imagens, sem nomes:** os estudos da Google mostram que piora.
- **Esqueletos em todo o lado:** só ajudam em ecrãs inteiros e as provas são mistas.

## 4. Limites da pesquisa

- Nenhuma fonte estuda apps de IPTV com utilizadores; as normas da Apple são para a Apple TV e servem aqui de referência.
- Os estudos do Material são da própria Google. Não há documentação de desenho da DAZN nem da Apple Sports.
- As ideias da secção 2 são interpretação minha destas fontes; a maquete serve para as pôr à prova.

[a1]: https://developer.apple.com/design/human-interface-guidelines/live-viewing-apps
[a2]: https://developer.apple.com/design/human-interface-guidelines/motion
[a3]: https://developer.apple.com/design/human-interface-guidelines/focus-and-selection
[g1]: https://www.tvtechnology.com/news/new-data-streaming-service-users-are-wasting-more-time-looking-for-something-to-watch
[g2]: https://www.mediapost.com/publications/article/419482/streamings-hottest-show-is-now-12-minutes-of-look.html
[n1]: https://www.netflix.com/tudum/articles/netflix-new-tv-layout
[y1]: https://9to5google.com/2026/01/11/youtube-tv-live-guide-redesign-2/
[m1]: https://design.google/library/expressive-material-design-google-research
[m2]: https://research.google/pubs/usability-hasnt-peaked-exploring-how-expressive-design-overcomes-the-usability-plateau/
[m3]: https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/ExpressiveMotionTokens.kt
[m4]: https://developer.android.com/develop/ui/compose/animation/shared-elements
[t1]: https://developer.android.com/design/ui/tv/guides/components/immersive-list
[t2]: https://developer.android.com/design/ui/tv/guides/components/cards
[t3]: https://developer.android.com/design/ui/tv/guides/styles/color-system
[t4]: https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back
[t5]: https://developer.android.com/training/tv/playback/controls
[w1]: https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/layering
[w2]: https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/motion
[nn1]: https://www.nngroup.com/articles/animation-duration/
[nn2]: https://www.nngroup.com/articles/skeleton-screens/
[i1]: https://www.firesticktricks.com/iptv-players.html
[j1]: https://brainy.ink/paper/live-scores-app-design
[j2]: https://www.lesswrong.com/posts/bjKJPC4Ex49tdmRcG/youtubetv-and-spoilers
