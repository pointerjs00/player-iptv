# Os 6 vídeos de design aplicados à app (22/12/2026)

Vi os 6 vídeos da pasta Transferências (70 dicas) e comparei cada dica com o código atual da app. Nada foi alterado na app.

**Resultado:** 32 dicas fazem sentido, 22 a app já cumpre e 16 não aplicava.

O que mais muda o aspeto, por esta ordem: **menos negrito**, **botões e cartões que respondem ao toque**, **resultados grandes nos Jogos** e **destaques que deslizam**.

## 1. O que aplicar, e onde

### Primeiro: nota-se em todos os ecrãs

| O quê | Onde na app | Hoje | Como fica | Dica |
|---|---|---|---|---|
| Menos negrito e uma escala de letra | Toda a app (`tema.dart`, `tokens.dart`) | Dos 148 pesos de letra definidos nos ecrãs, 133 são 600 ou mais, e há tamanhos soltos entre 11 e 26 | Cerca de 6 tamanhos com nome. Negrito só no título do ecrã, no nome do canal e no resultado; o resto em peso normal ou médio | 2.3, 2.6 |
| Resposta ao premir | Botões (`tema.dart`), cartões (`componentes.dart`), cápsula do telemóvel | Só muda um pouco a cor | Encolhe para 97% enquanto se carrega. Na TV, o mesmo com o OK | 3.10, 6.2 |
| Destaque que desliza | Barra lateral (`barra_seccoes.dart`), filtros do Gestor e do Início, dias dos Jogos | Só desliza na barra do telemóvel | O mesmo efeito nos outros sítios, 200 a 250 ms | 1.4, 5.9 |
| Filas que se esbatem na borda | 8 filas horizontais em Ver TV, Jogos, Gestor e na lista aberta | O cartão ou filtro é cortado a direito | Esbate só do lado onde há mais para ver. Na TV, nunca por cima do item com foco | 3.9 |
| Acabar com as maiúsculas | «AGORA», «A SEGUIR», «CONTINUAR A VER», «A TUA SEMANA», «AO VIVO», estatísticas | Tudo em maiúsculas | «Agora», «A seguir»… O «Ao vivo» mantém o vermelho e o ponto | 2.8 |

### Segundo: ecrã a ecrã

| Ecrã | O que fazer | Porquê | Dica |
|---|---|---|---|
| **Jogos** | Resultado maior do que o nome das equipas, com algarismos da mesma largura e alinhado com os nomes (`linha_jogo.dart`) | O golo tem hoje o tamanho do nome. Com algarismos iguais, o minuto não «treme» ao mudar | 3.1, 2.10, 2.17 |
| **Jogos** | Ao mudar de dia, a lista entra do lado certo | Percebe-se se se andou para a frente ou para trás | 6.4 |
| **Jogos e lista aberta** | Se a carga passar de 1 s, mostrar a forma das linhas e trocá-la pelo conteúdo no mesmo sítio | Evita o salto quando chega. Abaixo de 1 s só piscava | 1.5 |
| **Ver TV** | Mais espaço por cima de cada título do que por baixo | O título fica ligado à fila dele | 2.15 |
| **Ver TV** | No destaque, o texto assenta logo a seguir à imagem. Só aí | Dá vida ao sítio onde vai tocar o vídeo, sem cansar no resto | 5.7 |
| **Canais** | ★ enche com uma animação curta ao marcar | Confirma sem precisar de aviso | 1.10 |
| **Gestor** | Afastar «Remover» das outras três ações, com um traço e mais espaço (`tela_gestor.dart`, `_barra`) | No telemóvel está colado a «Guardar» | 2.5, 4.7 |
| **Gestor** | Quando as ações estão desligadas, dizer porquê: «Escolhe listas para usar estas ações» | Hoje só ficam cinzentas | 4.9 |
| **Gestor** | «Atualizar tudo» transforma-se na barra de progresso | Liga o que se carregou ao que está a acontecer. «Parar» continua a ser um botão à parte | 1.6 |
| **Gestor (Windows)** | O menu de cada fonte e de cada lista abre junto do botão, e não ao centro | O rato já lá está. No telemóvel continua a subir de baixo e na TV fica ao centro | 1.7, 3.7 |
| **Remover uma lista de Ver TV** | O botão «Remover» da confirmação passa a vermelho (`acoes_lista.dart`) | Hoje é azul, como um «Guardar» | 4.7 |

### Terceiro: acabamento

| O quê | Onde | Dica |
|---|---|---|
| Fechar 30% mais depressa do que abrir | Janelas e folhas (`janela.dart`): hoje abrem e fecham no mesmo tempo | 5.3 |
| Fechar a folha a arrastar, com a velocidade do dedo | Telemóvel (`janela.dart`): hoje só fecha no ✕, fora ou com Voltar | 6.9 |
| O campo com erro abana uma vez, além da mensagem | Juntar site ou canal, editar lista | 6.3 |
| A primeira dica do rato espera; as seguintes aparecem logo | Windows (`tema.dart`): hoje todas esperam 400 ms | 6.8 |
| Azul mais suave no texto | Botões de texto e de contorno, com o `#8EC5FF` que a app já tem. Os botões cheios ficam como estão | 2.16 |
| Cantos interiores acompanham os exteriores | Imagens e etiquetas dentro de cartões; os raios soltos passam a tokens | 3.3 |
| «Nome da equipa» por cima do campo | Definições, Jogos | 2.11, 4.2 |
| Mais espaço dos lados nos avisos | `mensagens.dart`: 16×12 passa a 20×12 | 2.13 |
| ▶ centrado a olho | Botão redondo de «Continuar a ver». Primeiro vejo ampliado se está mesmo descentrado | 3.2 |

## 2. O que não aplicava, e porquê

| Dica | Porquê |
|---|---|
| 1.2 Manter premido para apagar | Já há confirmação, e na TV manter o OK abre o menu. Seria o mesmo gesto para duas coisas |
| 1.3 Botão que segue o rato | Não existe no telemóvel nem na TV. No Windows torna o alvo menos certo |
| 1.8 Lupa que abre em campo | Esconde a pesquisa atrás de mais um toque. Com muitos canais deve estar sempre à vista |
| 1.9 Etiqueta que inclina | Enfeite. No volume e no progresso atrapalha a leitura |
| 1.1, 5.5 Interruptor que estica | Quase não se nota e obrigava a trocar o interruptor do sistema |
| 5.6 Recuar antes de avançar | Atrasa a resposta. Com o comando parece lentidão |
| 5.8 Mover em arco | Numa grelha de TV, o foco deve ir a direito para onde se carregou |
| 6.10 Elástico no fim das filas | O Android já o faz à maneira dele. No Windows e na TV seria estranho |
| 2.9 Texto tingido sobre cor | Os botões azuis usam branco de propósito, para se ler bem à distância |
| 2.18 Intervalo igual à altura do texto | A app já usa uma escala fixa (4, 8, 12, 16, 24, 32), mais fácil de manter certa |
| 2.20 Botão gigante | É para páginas de venda |
| 3.6 Títulos equilibrados em duas linhas | O Flutter não tem isto de origem e quase todos os títulos cabem numa linha |
| 4.5 Mostrar os passos | O Gestor deixou de ter passos. O cartão já diz o que está a fazer e quanto falta |
| 6.6, 6.7 Mover com `transform`; troca de tema | A primeira é de páginas web; a app só tem tema escuro |

## 3. O que a app já faz

| Dica | Onde |
|---|---|
| 2.1, 4.10 Texto à esquerda e linhas curtas | Janelas até 560 de largura |
| 2.2 Espaço dentro dos botões | 20×14 e 16×12 |
| 2.4, 2.12 Cinzentos azulados e cores coerentes | `tokens.dart` |
| 2.7, 3.5 Sombras em camadas | `tokens.dart` |
| 3.4 Bordas transparentes | `tokens.dart` |
| 2.14 Botões que dizem o que fazem | «Remover 3 listas», «Tirar as 2 que falharam» |
| 2.19, 4.8 Ecrãs vazios com ação | Ver TV, Jogos, Gestor |
| 4.1 Botão principal no mesmo sítio | Todas as janelas |
| 4.3 Erros junto do campo | Juntar fontes, editar lista |
| 4.4 Voltar ao mesmo sítio da lista | Ao trocar de secção |
| 4.6 Escolhido com visto, e não só com cor | Listas do Gestor, opções dos canais |
| 5.1 Entrada em cascata | Ver TV, só ao abrir. Não a levava para as listas de canais |
| 5.2, 3.8 Tempos curtos e travagem suave | 180 a 320 ms |
| 5.4, 6.1 Janelas que abrem quase do tamanho final | 96% |
| 5.10 Sem ressalto | Toda a app |
| 6.5 Altura que muda suavemente | Cartão do Gestor |

## 4. Onde os vídeos se contradizem

- **Velocidade.** Um usa 400 ms e outro 150 a 250 ms. Fico em 150 a 250 ms, que é o que a pesquisa anterior também recomenda.
- **Ressalto.** Um diz para não o usar no dia a dia; outros usam molas. Só o punha na ★ e nas folhas arrastadas no telemóvel.
- **Curva.** Para o que aparece, travar no fim. Para o que já está no ecrã e muda de sítio, como o destaque, acelerar e travar.

Três regras acima de tudo isto: mudar de canal e andar com o comando nunca esperam por uma animação; «reduzir movimento» desliga-as; nada disto pode pesar nas boxes fracas.

## 5. Vídeo no destaque de Ver TV

Decisão do João: **ligado de origem**.

- Toca sem som, depois de 1 a 2 s parado no destaque, em todas as listas.
- Fecha ao sair do ecrã ou ao abrir outro canal.
- Se o servidor recusar, fica a imagem, sem erro.
- Só imagem durante uma verificação, com dados móveis e nas boxes fracas.
- Há um interruptor nas Definições.

## 6. Limites

- Vi os vídeos a uma imagem por segundo e não ouvi o som. Os textos leem-se todos; tempos exatos só quando estão escritos.
- São opiniões de designers, sem medições, e quase todas pensadas para sites. Nenhum fala de TV nem de comando.
- «Hoje» foi confirmado no código. O resultado visual só se confirma na maquete.

## Anexo: os vídeos

O primeiro número de cada dica é o vídeo e o segundo a posição nele.

| Vídeo | Ficheiro (`WhatsApp Video 2026-12-22 at…`) | Título |
|---|---|---|
| 1 | 08.59.04 | 10 High Craft Transitions |
| 2 | 08.59.07 (1) | 20 Practical Design Tips |
| 3 | 08.59.07 (2) | 10 Niche Design Hacks |
| 4 | 08.59.07 | 10 Design Tips, Part 2 |
| 5 | 08.59.08 (1) | 10 Design Tips (movimento) |
| 6 | 08.59.08 | 10 Niche Animation Hacks |
