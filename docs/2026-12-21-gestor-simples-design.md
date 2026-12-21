# Gestor mais simples: um só ecrã — desenho

Estado: **aprovado pelo João a 21/12**, com as decisões da secção 11. Plano da fase 1: `docs/2026-12-21-gestor-simples-fase1-plano.md`.
Maquete (privada): https://claude.ai/artifact/A7B2nVJpoSeyFGJoZL2XX4

## 1. Porquê

Hoje, pôr listas novas em Ver TV obriga a passar por três passos (Importar, Verificar, Exportar), a escolher cada fonte à
mão e a esperar pelo fim para enviar. O João faz isto quase sempre da mesma maneira.

O que o João disse:

- «Quero que todo este fluxo seja mais intuito e fácil de utilizar.»
- «Normalmente importo listas via link web ou Telegram e importo as que já tenho no Ver TV. Verifico todas essas listas e
  passo as que funcionaram e as inconclusivas para o Ver TV, para ter um leque maior de listas.»
- «Quando estou com pressa para começar a ver um jogo [...], mal umas 10 funcionam eu vou ao Ver TV e abro uma dessas listas.»
- «Isto é um dos meus fluxos mais utilizados pessoalmente. Quero que todas as opções sejam acessíveis e intuitivas também.»

## 2. Objetivos

1. A rotina habitual faz-se com **um OK**, sem escolher nada.
2. Vê-se um jogo **assim que haja listas boas**, sem esperar pelo fim e sem enviar à mão.
3. Todas as outras opções estão **à vista no mesmo ecrã**, com o nome do que fazem.
4. Nenhuma função atual se perde (quadro na secção 9).
5. Funciona igualmente bem com comando (Android TV), rato e teclado (Windows) e toque (telemóvel).

**Não-objetivos:** mudar a forma como se decide se uma lista funciona; redesenhar Ver TV ou os Jogos (só ganham o que está
na secção 6); rotinas a horas marcadas ou com a app fechada.

**Seria um falhanço se:** alguma opção ficasse escondida num «Mais opções»; a app tirasse listas de Ver TV sem perguntar;
a verificação prejudicasse a imagem do que se está a ver; o foco do comando se perdesse quando o ecrã muda sozinho.

## 3. Abordagens

| | Como seria | A favor | Contra |
|---|---|---|---|
| **A. Um só ecrã** (escolhida) | A rotina em cima; por baixo juntar, listas e ações | Um OK para a rotina e tudo o resto à vista | É a maior mudança: substitui o resumo, os passos e o progresso |
| B. Três passos que avançam sozinhos | Os ecrãs de hoje, com «seguinte» automático | Menos código novo | Continua a haver três sítios; com pressa, enviar é no último |
| C. Só o botão automático | «Atualizar tudo» e o resto num menu | O mais simples de ver | Esconde opções |

A maquete começou perto da C. O João pediu todas as opções acessíveis, e passou a ser a A. Ele viu essa maquete e pediu o
documento; a aprovação deste documento confirma a escolha.

## 4. O ecrã

### TV e Windows

```
┌───────────────────────────────────────────────────────────────────────────────┐
│ Arranjar listas para hoje                                                     │
│ Procura em 2 sites, 3 canais de Telegram e nas 18 de Ver TV,                  │
│ verifica tudo e envia as boas.              [Mudar fontes]  [Atualizar tudo]  │
├───────────────────────────────────────────────────────────────────────────────┤
│ Juntar listas   [Ficheiro] [Escrever ou colar] [Site] [Telegram] [De Ver TV]  │
├───────────────────────────────────────────────────────────────────────────────┤
│ As minhas listas               [Marcar todas] [Procurar] [Como verificar]     │
│ (Todas 46) (Funcionam 21) (Inconclusivas 8) (Não funcionam 13) (Por verif. 4) │
│ ☐ 012 · exemplo.net   Telegram, hoje    ● Funciona · há 5 min   Em Ver TV     │
│ ☑ 013 · exemplo.org   Site, hoje        ● Inconclusiva · demorou demais       │
│ ☐ 014 · exemplo.com   Já em Ver TV      ● Não funciona · conta expirada       │
├───────────────────────────────────────────────────────────────────────────────┤
│ 1 lista marcada    [Verificar] [Enviar para Ver TV] [Guardar em ficheiro] [Remover] │
└───────────────────────────────────────────────────────────────────────────────┘
```

O cartão da rotina e o resto deslizam; a barra de ações fica sempre presa em baixo.

### Telemóvel

```
┌──────────────────────────────┐
│ Arranjar listas para hoje    │
│ 2 sites, 3 canais e as 18    │
│ de Ver TV                    │
│ [      Atualizar tudo      ] │
│ [       Mudar fontes       ] │
│                              │
│ Juntar listas                │
│ [ Ficheiro ] [Escrever/colar]│
│ [   Site   ] [  Telegram    ]│
│ [        De Ver TV         ] │
│                              │
│ As minhas listas             │
│ [Marcar todas]  [Procurar]   │
│ [Como verificar]             │
│ (Todas 46)(Funcionam 21)(In →│
│ ☐ 012 · exemplo.net          │
│   ● Funciona · há 5 min      │
│   Telegram, hoje · Em Ver TV │
│ ☑ 013 · exemplo.org          │
│   ● Inconclusiva · demorou   │
├──────────────────────────────┤
│ 1 lista marcada              │
│ Verificar Enviar Guardar Rem.│
└──────────────────────────────┘
```

- «Juntar» é uma grelha de dois botões por linha: não há opções fora do ecrã. Só os filtros deslizam para o lado, com o
  último cortado a meio para se perceber.
- Cada lista ocupa duas ou três linhas; tocar marca. A barra tem quatro botões com ícone e texto por baixo.
- Alvos de toque de 48. As janelas abrem de baixo, com os botões presos ao fundo. Deitado, usa o desenho largo se couber.

### O cartão da rotina, conforme o momento

| Momento | Texto | Botões |
|---|---|---|
| Parado | «Arranjar listas para hoje» · as fontes por extenso | Mudar fontes · **Atualizar tudo** |
| Sem fontes | «Escolhe onde procurar» · «Junta um site ou um canal de Telegram» | **Escolher fontes** |
| A procurar | «A procurar listas» · «Telegram, 2 de 3 · 28 encontradas» | Detalhes · Parar |
| A verificar | «10 já funcionam e estão em Ver TV» · «24 de 46 verificadas, faltam cerca de 4 min. Podes sair deste ecrã, continua sozinha» · barra de cores | Detalhes · Parar · **Ver TV já** |
| Em pausa | «Em pausa enquanto vês» · «22 por verificar» | Continuar já · Parar · Ver TV |
| Parada pela pessoa | «Parada: 24 de 46 verificadas» · «10 funcionam e estão em Ver TV» | Atualizar tudo · **Continuar (22)** · Ver TV |
| No fim | «Pronto: 29 listas boas em Ver TV» · «15 são novas. 4 das que já tinhas deixaram de funcionar» | Atualizar tudo · **Tirar as 4 que falharam** · **Ver TV** |
| Sem nada bom | «Nenhuma lista nova funcionou» · quantas falharam e porquê | Mudar fontes · Atualizar tudo |

- O foco inicial é o botão a negrito (no fim, «Ver TV»). Se o botão com foco sair, o foco passa ao principal do novo estado.
- Uma fonte que falha não pára as outras. O cartão diz «1 fonte falhou» e **Detalhes** mostra qual, porquê e «Tentar outra
  vez». Detalhes também mostra o que está a correr em cada lista (é o painel Atividade de hoje).
- Antes da primeira lista boa, «Ver TV já» não aparece; o texto diz «Ainda nenhuma a funcionar».
- O estado da rotina não sobrevive ao fecho da app. As listas e os resultados sim.

## 5. Comportamento

### 5.1 «Atualizar tudo»

1. Procura em todas as fontes escolhidas em «Mudar fontes».
2. Junta ao Gestor o que encontrou e as listas de Ver TV, sem repetir.
3. Verifica essas. As outras que já estavam no Gestor não são tocadas.
4. Envia para Ver TV, **sempre a adicionar**: as que funcionam logo que o resultado sai; as inconclusivas só depois da 2.ª
   tentativa, para não aparecerem listas a mudar de estado.
5. Nas que já estavam em Ver TV, atualiza o resultado, seja qual for.

Se já houver uma verificação à mão a correr, as listas da rotina juntam-se à fila; só as da rotina são enviadas sozinhas.
«Parar» no cartão pára tudo. Só há uma rotina de cada vez.

Se for preciso perguntar por causa dos dados móveis, pergunta uma vez, antes de procurar.

### 5.2 Fontes

Janela com três grupos de caixas: os sites guardados, os canais de Telegram guardados e «As de Ver TV». Por baixo, «Enviar
também as inconclusivas» (ligada), e o período, com botão **Mudar datas**. Na primeira vez vêm marcados os sites e canais
favoritos. As escolhas ficam guardadas. O período guarda-se como regra e não como datas: Hoje (inicial, como agora), Ontem e hoje,
Últimos 7 dias; ou um intervalo no calendário, que só vale para a próxima vez.

### 5.3 Ordem e pausa

- **Ordem:** primeiro as que funcionavam da última vez, depois as nunca verificadas, depois as inconclusivas e por fim as que
  não funcionavam. As 2.as tentativas esperam que acabem as primeiras. Hoje é ao contrário (as inconclusivas vão à frente),
  o que atrasa as primeiras boas.
- **Pausa:** ao abrir um canal, não começa mais nenhuma lista e as que estão a meio interrompem-se e voltam ao início da
  fila, sem perder o que já fizeram. Retoma 10 segundos depois de fechar o player; trocar de canal não a faz retomar.
  No Windows, conta como aberta a janela separada do player, também se o processo dele terminar mal.
- Vale para qualquer verificação do Gestor. A verificação de uma lista pedida em Ver TV não pára.
- O tempo em pausa não conta para a estimativa.

### 5.4 «Tirar as que falharam»

São as que estavam em Ver TV quando a rotina começou e deram **não funciona** (nunca as inconclusivas). O botão abre uma
janela com os nomes e caixas marcadas; as **favoritas aparecem desmarcadas**, com estrela. Ao confirmar, saem de Ver TV e há
«Desfazer», que as repõe com favoritos, nome, grupos e canais guardados. Sem este gesto, ficam onde estão.

### 5.5 Usar à mão

- **Juntar** abre uma janela por origem. Site e Telegram têm os guardados, juntar, remover, favorito, «Todos os favoritos» e
  «Mudar datas». «Escrever ou colar» tem Portal e MAC, Xtream por link, Xtream por servidor, utilizador e palavra-passe, M3U
  e várias de uma vez. Cada janela tem **Juntar** e **Juntar e verificar** («Procurar» e «Procurar e verificar» em Site e Telegram).
- **As ações aplicam-se às marcadas; sem marcadas, às do filtro.** A barra diz sempre a quais: «3 listas marcadas» ou «21
  listas: funcionam». Com zero, os botões ficam apagados. Mudar de filtro não desmarca; se houver marcadas fora do filtro,
  a barra diz «3 marcadas, 1 fora deste filtro».
- **Verificar** à mão não envia sozinho. No fim, o aviso oferece «Enviar as 12 que funcionam».
- **Enviar** abre a janela com Adicionar (inicial) ou Substituir, e o que manter ao substituir, como hoje.
- **Guardar em ficheiro:** Accounts.json ou zip de .ini, como hoje.
- **Remover** diz sempre quantas e pede confirmação; a caixa «Tirar também de Ver TV» vem desligada. Com o filtro «Todas» e
  nada marcado, é o «limpar o Gestor» de hoje.
- **Como verificar:** pausar enquanto vejo um canal, começar pelas que funcionaram da última vez, testar outra vez as
  inconclusivas (as três ligadas); atalho para Definições › Verificação e para «Como é feita a verificação».
- Uma lista a ser verificada mostra o passo na sua linha e um botão para a cancelar.

### 5.6 Comando da TV

- CIMA/BAIXO percorrem as zonas e as linhas; ESQUERDA/DIREITA andam dentro da zona. BAIXO em «Juntar» entra nos filtros e
  depois na primeira linha.
- Numa linha, **OK marca**, e **DIREITA salta para a barra de ações** (não é preciso descer 40 listas). ESQUERDA no primeiro
  botão ou CIMA voltam à mesma linha.
- **Menu** ou OK mantido numa linha abre as ações dessa lista. É um atalho: tudo o que lá está também está na barra.
- **Voltar:** fecha a janela; da barra vai à linha; da lista vai ao cartão; do cartão sai para o menu da app.
- Resultados que chegam não reordenam as linhas enquanto o foco está na lista.

## 6. Fora do Gestor

- **Pastilha** «A verificar 24 de 46 · 10 funcionam» em Ver TV; OK volta ao Gestor.
- **Ver TV:** fila «Acabadas de verificar» com as boas da rotina, enquanto corre e até fechar a app.
- **Jogos de hoje:** «Dá em N listas que funcionam». Hoje só conta listas já abertas alguma vez; passa a contar logo as
  acabadas de verificar, porque os canais lidos na verificação ficam guardados ao enviar (sem nova descarga).
- **Player:** uma linha discreta, «Verificação em pausa enquanto vês · 22 por verificar», que some como os outros avisos.
- **Fica de fora:** o botão «Trocar de lista (3)» que a maquete mostra no player. É uma função nova do player e merece
  desenho próprio. A troca automática que já existe nos Jogos mantém-se.

## 7. Restrições

- Edição de partilha: não traz sites nem canais e não tem Jogos. A rotina começa no estado «Sem fontes».
- Continuam a valer um pedido de cada vez por servidor e um MAC de cada vez.
- As credenciais nunca aparecem em Detalhes nem nos avisos.
- Textos por `tr()` com inglês; a interface diz «Ver TV», nunca «Player».
- Dados e cópias de segurança antigos têm de abrir sem conversão. Os campos novos são opcionais.

## 8. Notas para quem constrói

- **Rotina:** um objeto próprio (`ChangeNotifier`), criado em `lib/main.dart` ao lado de `_servico`, para sobreviver à mudança
  de ecrã. O ecrã só o mostra.
- **Pesquisa:** `_lerSite`, `_procurarVariosSites`, `_procurarVariosTelegram` e afins vivem em `tela_importar.dart`; passam para
  fora do widget, usados pela rotina e pelas janelas.
- **`ServicoVerificacao`:** ganha pausar/retomar, a ordem nova e um aviso por lista concluída (hoje só há `concluidas`). Os
  canais lidos estão em `ProgressoVerificacao.conteudo`; largar a referência depois de guardar, por causa da memória na TV.
- **Envio contínuo:** `Biblioteca.receber` grava a biblioteca inteira de cada vez. Agrupar os resultados (cerca de 3 s, e ainda
  no fim, na pausa e ao parar). Depois guardar os canais com o id **de Ver TV**, que não é o do Gestor (cruzar por
  `chave(conta)`), e atualizar o índice dos Jogos.
- **Ao adicionar,** `receber` junta também as que falharam se lhas derem: filtrar as novas antes.
- **Origem:** campo opcional em `Lista` (tipo, nome, data), também na cópia de segurança. Sem ele, a coluna fica vazia.
- **Nome:** no Gestor mostra-se «012 · servidor» em vez de «012servidor». O nome guardado e o exportado não mudam.
- **Player aberto:** um só sinal para os dois casos: `JanelaPlayer` (Windows, ligação aberta ou a abrir) e o ecrã do player.
- **Fica ao construtor:** nomes de classes, divisão dos ficheiros, animações, medidas exatas dentro dos `Tokens` atuais.

## 9. Para onde vai o que existe

| Hoje | Passa a ser |
|---|---|
| Resumo do Gestor | Cartão da rotina e filtros com totais |
| Passo Importar | «Juntar listas» |
| Passo Verificar e ecrã de progresso | A lista, o cartão e «Detalhes» |
| Passo Exportar | «Enviar para Ver TV» e «Guardar em ficheiro» |
| Painel Atividade | «Detalhes» no cartão; aparece também em importações à mão |
| Parar tudo, cancelar uma, tempo estimado, motivo | Cartão e linhas |
| Selecionar visíveis | «Marcar todas» (as do filtro e da pesquisa) |
| Limpar o Gestor | «Remover» com «Todas» |
| «Como é feita a verificação» | Dentro de «Como verificar» |
| Sites e canais guardados, favoritos, Desfazer, calendário | Janelas Site, Telegram e Fontes |

## 10. Entrega por fases

Cada fase fica utilizável e com a suite a passar. Os ecrãs antigos só saem na fase 4.

1. **Base, sem ecrã novo:** pausa durante o player, ordem nova, canais guardados, origem das listas.
2. **Rotina:** pesquisa fora do ecrã, objeto da rotina, envio contínuo; o cartão entra no topo do Gestor atual.
3. **Ecrã único** na TV e no Windows: juntar, filtros, lista, barra e janelas.
4. **Telemóvel**, e saída dos ecrãs antigos com a passagem dos testes deles.
5. **À volta:** pastilha, «Acabadas de verificar», Jogos e aviso no player.

**Está pronto quando,** com um servidor de teste: na TV, só com o comando, um OK em «Atualizar tudo» leva listas boas a Ver TV
sem mais nada; ao abrir um canal a meio não sai mais nenhum pedido de verificação e, ao fechar, ela retoma; cada linha do quadro
da secção 9 faz-se no ecrã novo; e o mesmo percurso passa no Windows e num telemóvel.

## 11. Decisões minhas, para o João confirmar

O João decidiu que tudo fica à vista e que as inconclusivas também vão para Ver TV. O resto é proposta minha. As que mais mudam o uso:

1. As listas de Ver TV que deixam de funcionar **ficam** até carregar em «Tirar as que falharam»; favoritas desmarcadas.
2. O envio automático só acontece em «Atualizar tudo». Verificar à mão não envia sozinho.
3. A verificação pára por completo enquanto se vê um canal, mesmo que o jogo dure duas horas. Desliga-se em «Como verificar».
4. A rotina procura só listas de **hoje**, como agora, até se mudar o período.
5. As inconclusivas só entram em Ver TV no fim, depois da 2.ª tentativa.
6. Sem listas marcadas, as ações valem para todas as do filtro.
7. «Trocar de lista» no player fica para depois.
