# Auditoria da 1.0.38 no Windows (21/12/2026)

App `build/windows/x64/runner/Release/TVIntel.exe` conduzida com rato e teclado simulados em todos os ecrãs.
Nenhum código foi alterado. [V] = visto na app; [C] = confirmado no código.

## 1. Correções urgentes

1. **Fecho abrupto com acessibilidade ligada** [V]. 11 fechos a 14/12 (20:17–20:30) e reproduzido a 21/12, sempre em
   `flutter_windows.dll+0x3cf16` = `flutter::AccessibilityBridge::CreateRemoveReparentedNodesUpdate` (ponteiro nulo,
   símbolos do Flutter 3.50.0).
   - Receita: cliente UI Automation a ler a janela; Jogos → abrir «Onde ver», «Filtros» ou «Competições» → fechar. Cai.
     Sem o cliente UIA, os mesmos passos não caem. Secções, scroll do Início, abrir lista e «Ordenar» não caíram.
   - Por saber: o widget de Jogos que faz a semântica mudar de pai, e que programa ligou a acessibilidade a 14/12.
   - Próximo passo: cortar `tela_jogos.dart`/`linha_jogo.dart` por partes (primeiro suspeito, sem prova: o `Tooltip` +
     `GestureDetector` da `EtiquetaCanal`), ver se há correção num Flutter mais novo, e automatizar a receita.
2. **Esc não volta atrás** [V]: Estatísticas, Competições, jogos de uma competição, Gestor (os passos), Como é feita a
   verificação, Novidades, Licenças. Funciona na lista, no player, nos diálogos e no calendário.
3. **Jogos com dados velhos ao entrar** [V][C]: às 21:00 mostrava o Famalicão–Porto (20:45) por começar. `espnHoje` vale
   30 min e o `Timer.periodic` só pede ao fim de 60 s. Além disso, `atualizarAoVivo` sai se não houver nenhum jogo já ao
   vivo (o 1.º jogo do dia nunca «começa» sozinho) e `_hoje` é `late final` (depois da meia-noite fica no dia anterior).
4. **«Continuar a ver» fica com canais que falharam** [V][C]: `_registarVisto` corre antes de o canal tocar
   (`tela_conteudo.dart`, `_abrirCanal`). Um separador «#### Portugal ####» tomou o lugar do último canal.
5. **Anéis de foco presos** [V, 2 vezes]: em «Favoritos» de uma lista, tirar o último favorito deixa 2–3 anéis acesos.
6. **Botões do player deslocam-se** [V]: a fila é centrada e muda de largura com «Voltar ao direto» e «Trocar»; o clique
   acerta noutro botão.
7. **Título da janela do player** [V][C]: não muda com o zapping (só é escrito em `aberturas`, `main.dart`).
8. **Aviso da troca de fonte tapa os controlos** [V], e diz «não respondeu na lista X; a tentar a lista X» quando a fonte
   seguinte é da mesma lista.

## 2. Rato e teclado no Windows

- O painel da direita (programa do canal, detalhe do jogo) só segue o foco do teclado, não o rato.
- As dicas dizem «OK», «OK mantido», «Voltar», «Menu» (`mostrarDicasComando` é sempre true no Windows).
- Clique direito: no Início abre um menu; na lista de canais alterna logo o favorito.
- Com um aviso à vista, «Menu» desfaz a ação em vez de abrir as opções que a barra anuncia.
- A janela abre sempre em (10,10) com 1280×720 (`windows/runner/main.cpp`).
- Pesquisa do Início sem ✕ para limpar.

## 3. Design e textos

- Chips e título dos diálogos saem em Segoe UI, não em Inter (`tema.dart`: `labelStyle` e `titleTextStyle` sem `fontFamily`).
- «Ordenar» (Início) e «Todas» (Exportar) cortados a 1280 px; pesquisa 8 px fora do alinhamento.
- Cartão «Continuar a ver» mais estreito do que os outros em janelas largas.
- Mistura de «tu» e «você». Em inglês, o «Motivo» fica em português («abriu…»).
- Resumo do Gestor: 55 + 2 de 75; faltam as 18 inconclusivas.
- Jogos: o painel abre no 1.º jogo, mesmo terminado, em vez do que está ao vivo.
- Definições: as estatísticas estão em «Imagem e som»; as competições sem fonte continuam a poder escolher-se.
- Novidades: salta da 1.0.38 para a 1.0.36 (a 1.0.37 só tinha novidades na partilha).

## 4. Desempenho (bom)

Janela em 0,8 s, conteúdo completo no máximo aos 2 s; 0,2–1,1 % de um núcleo em repouso; 161–193 MB na janela principal e
308 MB no player; zapping com imagem em menos de 1 s, 0 imagens perdidas.

## 5. Ideias

Pesquisa de canais em todas as listas; programa atual em cada linha de canal; agrupar SD/HD/FHD/HEVC do mesmo canal; esconder
separadores («####»); ★ numa equipa a partir do jogo; fontes alternadas entre listas no «Onde ver»; miniplayer sempre visível.

## Não testado

Enviar/exportar listas, importar de sites e Telegram, verificar listas, apagar, cópia de segurança, Android/TV.

## Estado

Pedido do João (21/12): avançar com a falha grave e as sete correções da secção 1; os separadores
(«##### Portugal #####») não são canais nem abrem o player; testar também em Android TV; testar o fluxo do Gestor.
O resto (design, UX, novas funções) fica para depois. Sem publicar nem fazer push.

Feito (branch `feature/redesenho`, um commit por ponto, suite completa a passar):

- **Falha grave**: era a camada do balão do valor dos `Slider` (material_ui deixa-a sempre aberta). Com o Slider escondido
  (Definições no IndexedStack) ou em `ExcludeSemantics` (volume do player), o nó seguia sem pai para a árvore de
  acessibilidade e o motor do Windows acabava por fechar a app. Corrigido com `CamadaPropria`. Todo o `Slider` novo tem de ir
  dentro de uma. Teste: `test/ui/acessibilidade_arvore_test.dart`; confirmado na app real com um cliente UIA.
- Esc = Voltar (`EscVolta`); Jogos em dia; realce preso (`RealceFoco`); «Continuar a ver» só com imagem; botões do player
  fixos; título da janela; avisos do player no canto de cima.
- Separadores: `Canal.separador`/`tituloSeparador`. Nas 23 listas em cache apanha 3418 em 179 mil, sem canais a mais.
  `★ X ★` (uma só estrela) fica como canal de propósito.

Falta: confirmar na app do Windows, Android TV (AVD `Android_TV_1080p`), fluxo do Gestor, apagar `lib/main_diag.dart` (temporário,
sem commit).
