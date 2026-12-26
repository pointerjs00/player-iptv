# Plano: lista aberta com o destaque em cima e animações fluidas em toda a app

> **Para quem executa:** superpowers:executing-plans, tarefa a tarefa, com o teste a falhar primeiro.

**Objetivo:** a lista aberta passa a ter o canal em destaque no topo, a encolher para uma faixa ao descer, de forma muito fluida.

**Como:** a lista nunca muda de tamanho. O destaque é uma camada por cima, e tudo o que se mexe nele sai de um só número `p` (0 inteiro,
1 faixa), lido da posição da lista. Só há deslocamentos, escala e opacidade: nada é medido nem construído durante o movimento.

**Desenho:** `docs/maquetes/2026-12-22-lista-aberta/` (`index.html#tv-descer`, `#win`, `#phone`). Aprovado pelo João em 22/12: destaque em cima,
a encolher, «esta animação tem de ser muito fluida».

## Regras para todas as tarefas

- **Todas as animações da app têm de ser muito fluidas, em todas as plataformas** (João, 22/12).
- **Fluidez (condição de aceitação):** em modo profile, com 5000 canais, 99% das imagens dentro do tempo do ecrã. O ecrã do João é de
  240 Hz: 4,2 ms por imagem no Windows; 16,6 ms nos emuladores. Medido com `ferramentas/fluidez`.
- Durante o movimento: zero `setState` em `_TelaConteudoState`, zero linhas de canais reconstruídas, zero `ShaderMask` novos por cima do vídeo.
- Medidas da maquete: destaque 184 → 78 na TV (`curso` 106), 170 → 68 no Windows (102); linhas de 60 e 52; cabeçalho da lista 40.
- Os títulos no meio dos canais ficam com a altura das linhas (na maquete são mais baixos): `itemExtent` fixo é o que mantém rápidas as
  listas de 100 mil canais. Com esses títulos à vista cabe um pouco menos do que na maquete.
- Com «reduzir movimento» do sistema: salta de um estado para o outro, sem animar.
- Mantém-se tudo o que o ecrã faz hoje: filtro de grupos, Todos, Favoritos, Vistos, grupos escondidos, ordem, atualizar, estado, validade,
  horas da verificação e da cache, pesquisa por nome, número e programa com realce, ir pelo número, «i de n», OK mantido, clique direito,
  toque longo no telemóvel, nota do guia poupado.
- Textos por `tr()` com inglês em `lib/idioma/ingles.dart`; a palavra «Player» não entra em `lib/`.
- Não mexer no player, na barra de navegação nem nos Jogos.

## A rever no fim (o que mais pode correr mal)

1. Tecla presa: o foco nunca pode ficar fora do ecrã nem tapado pela faixa, a descer ou a subir.
2. Lista que mal passa do ecrã: não pode ficar com o destaque a meio nem a abrir e fechar.
3. Mudar de grupo, pesquisar ou voltar do player a meio do movimento: a lista e o destaque ficam sempre de acordo.
4. Letra do sistema a 200%: o destaque não corta o título nem tapa a lista.
5. Lista sem programação, sem logótipos ou vazia: o destaque continua a fazer sentido.

## O que a verificação de 22/12 encontrou

App verdadeira com dados inventados, em profile (`docs/medicoes/2026-12-22-antes-*.txt`; ms na construção: mediana/99%/pior).

| Onde | Medido | Causa | Tarefa |
|---|---|---|---|
| Roda do rato, em todos os ecrãs | 50 imagens sem movimento em 160 | o Flutter salta 100 px por entalhe | A |
| Comando a descer uma página, em todos os ecrãs | nenhuma imagem entre passos | o foco leva a página num salto | A |
| Lista aberta, tecla presa | 0,4/5,0/6,2 no PC; 1,0/5,4/6,5 no emulador de TV | cada passo refaz o ecrã inteiro | 1 |
| Abrir uma lista | 5,7 a 18 no PC; 3 a 7 imagens perdidas em 22 no Android | trabalho pesado a meio da entrada | B |
| Voltar de uma lista e Ver TV a rolar | desenho 5 a 11 ms no PC, o dobro dos outros ecrãs | máscaras e sombras do destaque por imagem | B |
| Lista por cima do canal, a andar | 73 perdidas em 650 | cada passo pára e recomeça a animação | A |
| Secções, menus, folhas, marcar, dedo no telemóvel | dentro do tempo a 60 Hz | (nada a corrigir) | |

O desenho nos emuladores inclui a espera pelo ecrã do PC e não serve para comparar; a construção serve.

## Tarefas

### A. Andar com mola em toda a app (faz a tarefa 3 para todos os ecrãs)

**Ficheiros:** criar `lib/ui/design/andar_suave.dart`; `lib/main.dart` (`scrollBehavior` e política do foco), os sítios com
`defaultTraversalRequestFocusCallback`, `FocusTraversalGroup` e `animateTo`; teste `test/ui/andar_suave_test.dart`.
**Dá:** `void andarSuave(ScrollPosition p, double alvo)`, `double destinoDe(ScrollPosition p)`, `class RolarSuave extends MaterialScrollBehavior`,
`class PoliticaSuave extends ReadingOrderTraversalPolicy`, `pedirFocoSuave(FocusNode, …)`.

- Mola sem ressalto que aproveita a velocidade que já leva; mais rija quanto mais longe está o destino, para o foco nunca se afastar.
- `RolarSuave` apanha a roda em qualquer área que role, uma só vez, sem mexer no touchpad nem no dedo; roda dentro de roda: a de dentro
  primeiro, e a de fora quando a de dentro acabou.

### B. Abrir e voltar de uma lista, e o desenho de Ver TV

- Encontrar com o perfil o que corre a meio da entrada; o que não é preciso para a primeira imagem fica para depois dela.
- O destaque de Ver TV deixa de refazer máscaras enquanto se rola.

### 1. Uma mudança de canal deixa de refazer o ecrã

Hoje cada passo do comando faz `setState` no ecrã inteiro (`_indice`, `_destacar`). É o maior custo ao descer e estragaria qualquer animação.

**Ficheiros:** `lib/ui/conteudo/tela_conteudo.dart`; teste novo `test/ui/lista_aberta_fluidez_test.dart`.
**Dá às seguintes:** `final _noFoco = ValueNotifier<int>(0)` (o antigo `_indice`), `final _emDestaque = ValueNotifier<Canal?>(null)`.

- [ ] Teste `mudar o foco não reconstrói as outras linhas`: contar construções de `LogoCanal` com uma lista de 200 canais, carregar 5 vezes em
  BAIXO dentro do que se vê; só mudam a linha que perde o foco e a que o ganha. Ver falhar.
- [ ] Passar os dois campos a `ValueNotifier`; o «i de n» e os detalhes ouvem-nos com `ValueListenableBuilder`. `dispose` dos dois.
- [ ] Suite inteira a passar; commit.

### 2. As contas do movimento, sem ecrã

**Ficheiros:** criar `lib/ui/conteudo/medidas_lista.dart`; teste `test/ui/medidas_lista_test.dart`.
**Dá:**
```dart
class MedidasLista {
  const MedidasLista({required this.curso, required this.linha, required this.margem});
  final double curso, linha, margem;
  double progresso(double andar);                       // 0..1
  double inicioDaLinha(int i);                          // curso + margem + i * linha
  double folgaFinal(double altura, int n);              // espaço extra no fim: a lista cabe inteira ou anda pelo menos `curso`
  double alvo({required int i, required int n, required double altura, required double andar});  // para o foco no canal i
  double pousar(double andar);                          // largada a meio: < 40% do curso volta a 0, senão completa
}
```
- [ ] Testes de `alvo`: com o canal à vista não anda; a descer fica sempre uma linha à vista abaixo do foco; o primeiro passo que ande vai pelo
  menos até `curso` (nunca pára a meio); a subir fica uma linha acima; no 1.º canal volta a 0; o resultado é sempre começo de uma linha ou o
  fim da lista. Para todos os `i` de listas de 0, 1, 6, 7, 8, 9 e 5000 canais, com o foco dentro da área à vista.
- [ ] Testes de `folgaFinal`: 0 se tudo cabe; senão, o total que a lista anda é ≥ `curso`. De `pousar`: 0, 39%, 41% e 100%.
- [ ] Escrever, passar, commit.

### 3. (feita na tarefa A) Andar com mola: comando, roda e largada

**Ficheiros:** criar `lib/ui/design/andar_suave.dart`; teste `test/ui/andar_suave_test.dart`.
**Dá:** `class AndarSuave extends ScrollController { void ir(double alvo); }`

- `ir` usa `SpringSimulation` de amortecimento crítico (`mass 1, stiffness 289, damping 34`, a mesma mola da maquete) a partir da posição e da
  **velocidade atuais**: com a tecla presa, um destino novo não pára e volta a arrancar.
- A roda do rato (`pointerScroll`) soma ao destino e usa a mesma mola, em vez do salto que o Flutter dá. O touchpad e o dedo ficam como estão.
- [ ] Testes: dois `ir` seguidos nunca baixam a velocidade para 0 entre eles; não passa do destino mais de 0,5; três rodas seguidas somam; com
  «reduzir movimento» chega logo; chegar ao fim da lista não ressalta.
- [ ] Escrever, passar, commit.

### 4. O destaque que encolhe

**Ficheiros:** criar `lib/ui/conteudo/destaque_lista.dart`; teste `test/ui/destaque_lista_test.dart`.
**Usa:** `VideoDestaque`, `LogoCanal`, `PainelCanal.atraso` (o pedido da programação), `ServicoGuia`.
**Dá:** `DestaqueLista({required Animation<double> p, required ValueListenable<Canal?> canal, required Widget imagem, required ServicoGuia? guia, required String Function(Canal) grupo})`

- `Flow` ou `AnimatedBuilder` com o conteúdo em `child`: por imagem só mudam `Transform` e `Opacity`. Cada peça no seu `RepaintBoundary`.
- Logótipo, título e hora fazem o caminho todo: o título desvia-se 60 para a direita até p = 0,38 e só depois acaba de subir (escala 0,72); o
  nome do canal, a descrição e o «a seguir» desaparecem até p = 0,33.
- Imagem com tamanho fixo (a textura do vídeo nunca é redimensionada): sobe `curso` e, por dentro, desce 60% disso. Esbate-se com gradientes
  da cor do fundo pintados por cima, não com `ShaderMask` (no vídeo obrigaria a uma camada extra por imagem).
- Trocar de canal: texto logo; a imagem em 220 ms; o vídeo ao fim de 1,5 s, como em Ver TV. Com o destaque em faixa o vídeo continua.
- Sem programação: nome do canal no título e «Esta lista não tem programação.»
- [ ] Testes: em p 0, 0,37, 0,66 e 1 o título não toca no logótipo nem na pesquisa; `VideoDestaque` constrói uma só vez de p 0 a 1; o tamanho da
  imagem é igual em p 0 e 1; sem guia; título muito comprido; letra a 200%.
- [ ] Escrever, passar, commit.

### 5. O ecrã novo em TV e Windows

**Ficheiros:** `tela_conteudo.dart` (`_barraTopo`, `_corpo`, `_colunaGrupos`, `_cabecalhoCanais`, `_listaCanais`, `_focarNoCanal`,
`_saltarSeparadores`, `_alturaCanal`), `opcoes_conteudo.dart`; testes de `test/ui/conteudo_*`, `navegacao_conteudo`, `foco_*`, `telas`, `separadores`.

- `Stack`: lista com `padding` de cima `curso + margem`, `DestaqueLista` por cima, cabeçalho da lista a acompanhar `p`. A coluna dos detalhes
  sai (o que lá estava está no destaque); entre 720 e 900 de largura, o mesmo ecrã com a coluna dos grupos a 200.
- Topo: ‹ voltar, nome da lista com o estado e a validade, pesquisa e um só menu ⋮ (ordem, grupos escondidos, atualizar, horas da
  verificação e da cache). «Ordem» também no cabeçalho da lista. Grupos sem caixa, com `DestaqueDeslizante`.
- Todas as mudanças de foco passam por `AndarSuave.ir(medidas.alvo(…))`, também o salto dos títulos; desligar o `ensureVisible` do
  Flutter nas linhas. Ir a um canal longe (número, voltar do player) salta e mostra logo o estado certo do destaque.
- No Windows, o destaque segue o rato ao fim de 220 ms parado numa linha.
- [ ] Testes novos em `lista_aberta_fluidez_test.dart`: 40 vezes BAIXO e 40 CIMA com 16 ms entre imagens, e em todas elas o foco à vista, a
  altura da lista igual e as linhas não reconstruídas; mudar de grupo a meio do movimento acaba em p = 0; lista de 8 canais.
- [ ] Contar os canais à vista a 1280 × 720 e 1240 × 740, sem títulos no meio: TV ≥ 6 no topo e ≥ 8 em faixa; Windows ≥ 7 e ≥ 9.
- [ ] Acertar os testes antigos que falam da coluna dos detalhes e dos botões do topo, sem perder o que verificavam; suite; commit.

### 6. Telemóvel

- Grupos numa fila que desliza, com «Grupos» preso à esquerda a abrir a folha que já existe; topo mais baixo; mesma lista e mesmos gestos.
- Sem destaque a encolher: no telemóvel o destaque é o canal aberto, com a lista por baixo (já existe).
- [ ] Testes de `conteudo_telemovel_test.dart`, também a 320 de largura e letra a 200%; commit.

### 7. Medir a fluidez a sério

- [ ] `integration_test/fluidez_lista_test.dart` com servidor de teste e 5000 canais: guardar os `FrameTiming` da tecla presa e da roda; dizer
  mediana, 99% e pior, na construção e no desenho. Correr em profile no Windows e no emulador de Android TV.
- [ ] Se falhar a regra: encontrar a causa pelo perfil antes de mexer. Num aparelho fraco (já detetado em Kotlin) o vídeo não dá, e fica a imagem.
- [ ] Ver também à mão, em câmara lenta (`timeDilation`), nos três formatos. O emulador não prova uma box: **a box do João é a prova final**.
- [ ] `analyze`, suite inteira, revisão do ramo, estado neste ficheiro, commit. Sem push nem versão nova sem o João pedir.

## Estado

- 22/12: maquete refeita com o movimento descrito aqui. Medida em tempo real no Edge: 60 imagens por segundo constantes (pior 16,8 ms), maior
  passo 19 px, altura da lista constante, foco à vista no fim da descida. Mede a maquete, não a app.
- O João aprovou o plano e alargou-o: verificar todas as animações da app e corrigir as que não são fluidas, em todas as plataformas.
- Medidor feito (`ferramentas/fluidez/`: `servidor.py` e `main.dart`, corre a app verdadeira sozinha). Ordem: A, 1, 2, 4, 5, 6, B, 7.
- **A feita** (`e52fd28`): roda e foco com mola em toda a app. BAIXO preso, na construção (99%): 5,0 → 1,6 ms; imagens fora do tempo 55 a 62 → 1 a 3.
- **1 feita** (`b5efcf5`): mudar de canal já não refaz o ecrã. Falta tirar o `setState` de `_focarLinha`/`_saltarSeparadores` (tarefa 5).
- **B feita.** Ver TV a rolar (240 Hz): o peso eram os cartões, não o destaque. Um gradiente no ícone de cada um custava 1,4 ms por imagem, e a sombra
  preta parada mais 0,3. Imagens fora do tempo a descer: 191 em 202 → 58 em 247. O que sobra é a soma dos textos; a 60 e 120 Hz está dentro do tempo.
  Abrir uma lista: 34 a 43 fora → 5; voltar: 32 a 40 → 2. Os canais só se constroem depois de o ecrã entrar, e quem sai anima-se como fotografia
  (`_Fotografia`, em `movimento.dart`). Defeito encontrado e corrigido: Ver TV nunca se esbatia ao abrir uma lista (rotas de espécies diferentes não
  se ligam) e ficavam os dois ecrãs sobrepostos; `rotaSuave` é agora uma `MaterialPageRoute`.
- **2 e 4 feitas** (`6c5fb90`, `aff536e`): contas do destaque e a camada que encolhe só com deslocamentos.
- **5 e 6 feitas** (`a7cde28`, `483d77b`): o ecrã novo em TV, Windows e telemóvel, visto em imagens tiradas pela própria app nos três; suite toda a passar
  (2103). Corrigido pelo caminho: linha dura no fundo da imagem em faixa, barra do tempo a transbordar abaixo de 900 de largura, fila de grupos sem
  realce do foco, e um clarão branco ao abrir a app no Android (o ecrã de arranque passou a ter o fundo da app).
- Decisões tomadas na execução: o destaque mantém o esbatido por máscara (medido: não pesa); o título desvia-se até p≈0,28 e não 0,38, para nunca tocar
  no logótipo; num ecrã baixo está sempre em faixa; a letra do destaque cresce até 1,4; na TV a ordem está só no ⋮ e no Menu; a coluna dos detalhes deu
  lugar a «Programação» no menu do canal; CIMA no 1.º canal continua a ir à pesquisa; atualizar está no ⋮ e em F5.
- **7 feita.** Medições em `docs/medicoes/2026-12-22-depois-*.txt`. A andar na lista: TV (emulador, 60 Hz) 0 imagens fora do tempo em todos os
  movimentos; computador (240 Hz) no máximo 1,7 %; telemóvel (emulador) 1 imagem perdida em 147 a 158 por movimento.
- Regressão encontrada ao medir e corrigida: o vídeo do destaque a tocar com a lista a andar deixava até 53 imagens fora do tempo em 378 (com BAIXO ou
  CIMA presos, na TV). Agora o vídeo pára na imagem em que ia e continua 300 ms depois de a lista parar (`emMovimento`, em `video_destaque.dart`);
  em Ver TV, também com a página a rolar. As máscaras do destaque não pesam (medido sem elas).
- Por melhorar: abrir uma lista tem uma imagem lenta (cerca de 25 ms) quando os canais aparecem, já com o ecrã parado; Ver TV a descer no
  computador a 240 Hz (62 em 245, desenho de 4 ms). No emulador da TV, o Gestor a descer é igual à 1.0.40 (sem imagens perdidas).
- Os emuladores servem para comparar versões no mesmo dia, não para garantir a box: falta o João experimentar lá.
- 22/12: 1.0.41 publicada a pedido do João (`v1.0.41`, latest, e `partilha-v1.0.41`, SHA-256 iguais aos dos pacotes locais em
  `dist/TVIntel-1.0.41/`), a partir de `a9cc4c7`; `feature/redesenho` com push feito. O `main` continua em `ac8bcdb` (1.0.38): não foi pedido.
  Para empacotar: `flutter` no PATH (`/c/flutter/bin`) e `python ferramentas/empacotar.py --tudo`.
- 22/12, depois da 1.0.41: o João viu o destaque sem vídeo no PC. Causa (medida com uma cópia das listas dele): o portal responde 404 aos
  primeiros um ou dois pedidos daquele canal e dá-o ao seguinte; o destaque só pedia uma vez. Conta o número de pedidos, não o tempo. Corrigido
  em `video_destaque.dart` (`novasTentativas`: 0,5, 1, 3 e 8 s; e um erro não fatal do mpv já não tira o vídeo). Suite 2120 de 2120. Já existia
  na 1.0.40. 1.0.42 publicada a pedido do João
  (`v1.0.42`, latest, e `partilha-v1.0.42`, SHA-256 confirmados), a partir de `b4a9085`, com push. Com a app aberta em `build/.../Release`,
  empacota-se numa cópia do projeto (`preparar_pasta_neutra`), porque o `.exe` está em uso.
- 22/12, a pedido do João («melhora os popups, toasts e mensagens»), publicado na 1.0.43: avisos refeitos em `lib/ui/design/mensagens.dart` (dois
  lugares: um «Guardado» já não leva o «Desfazer»; tempo conforme o texto; rato em cima pára o tempo; animados; no telemóvel atiram-se para
  cima) e todas as janelas passadas para a `Janela` (`confirmar` e `abrirPergunta` em `janela.dart`). Remover uma lista de Ver TV tem agora
  «Desfazer». Medido em profile no computador (240 Hz), nos três formatos: pior imagem 4,2 ms. Suite 2129 de 2129, `analyze` limpo. Não
  experimentado em aparelhos reais nem nos emuladores.
- Decisões minhas: a confirmação ao remover mantém-se, além do «Desfazer»; «estás na versão mais recente» passou de janela a aviso;
  «Exportação cancelada» deixou de aparecer.
- 22/12: o João achou os avisos pouco modernos. Refeitos como pílula em cima, ao centro (antes: cartão no canto direito), numa linha, com o
  botão ao lado; entram com mola, o visto desenha-se, seguem o dedo no telemóvel, e «A verificar…» passa ao resultado na mesma pílula
  (`Mensagem.lugar`). Sem contagem decrescente desenhada: obrigava a redesenhar o ecrã durante 8 s. Medido em profile no computador: pior
  imagem 5,5 ms, nenhuma acima de 8,3. Suite 2131 de 2131. Visto só sobre Ver TV; por ver sobre a lista aberta e o player.
- 22/12: 1.0.43 publicada a pedido do João (`v1.0.43`, latest, e `partilha-v1.0.43`, SHA-256 confirmados), a partir de `4461b69`, com push.
  O João preferiu publicar sem a verificação nos emuladores: os avisos e as janelas novos não foram vistos em Android.
- 22/12, por publicar: no player, um toque fora do cartão dos comandos esconde-os (as camadas escuras à volta ficavam com os toques) e o
  cursor do rato some 2 s depois dos comandos (`controlos_player.dart`). Suite 2134 de 2134. Não visto num telemóvel.
- **Verificações lentas (diagnóstico a pedido do João).** Medido na ronda real dele de 22/12 às 21:46 (cerca
  de 110 listas, só pelas horas gravadas): 48 das que funcionam em 2 min 36 s (43 no primeiro minuto) e as 2 últimas aos 4 min 11 s. Aos 9 min
  faltavam 17, todas do mesmo servidor, a cerca de 110 s cada (acabou aos 15 min). Causas em `servico.dart`/`verificador.dart`: um pedido de
  cada vez por servidor; as que já eram inconclusivas começam com o dobro do tempo (60 s) e ainda fazem 2.ª volta; cada conta insiste até
  6 leituras (3 variantes × 2); e nada se aprende de uma conta para as outras do mesmo servidor.
  Proposta: (1) memória por servidor na ronda: 3 contas seguidas com a mesma falha de servidor e nenhuma a funcionar → as outras fazem uma
  só tentativa curta; (2) 2.ª volta só para falhas de rede ou de tempo, e sem começar com o dobro; (3) «Pronto» quando acabar a 1.ª volta,
  com as difíceis a continuar em segundo plano; (4) opcional: descanso de uns dias para as inconclusivas várias vezes seguidas.
- 22/12: **o João aprovou (1), (2) e (3), mais uma estimativa melhor; (4) fica para depois. Feito, por publicar.** `servico.dart`: memória por
  servidor na ronda (`_Servidor`, `soDificeis`; difícil = inconclusivas ≥ 3 × (boas + 1)); as difíceis vão para o fim, com uma leitura por
  variante (`semInsistirZona`) e sem 2.ª volta (menos uma sonda); no máximo 2 do mesmo servidor ao mesmo tempo; ninguém começa com o dobro
  do tempo; recusas definitivas (4xx, 456) não repetem. `rotina.dart`: «Pronto» quando só sobram as difíceis (`aInsistir`), que continuam em
  segundo plano; parar aí larga-as. Estimativa por servidor (`estimativaSemDificeis` até ao «Pronto», `estimativaRestante` depois).
- Decisão minha: as difíceis mantêm o tempo limite normal (30 s), porque uma das 17 contas do servidor problemático acabou por funcionar.
- Medido só em **simulação** (112 listas com a distribuição da ronda real, tempos aproximados, relógio virtual): antigo 1329 s; novo «Pronto»
  aos 198 s e fim aos 456 s, com as mesmas 49 boas. Estimativa até ao «Pronto»: erro até 15 s; depois dele, exagera até cerca de 90 s.
  Suite 2144 de 2144, `analyze` limpo. Falta uma ronda real e ver em aparelhos.
- 22/12: o João pediu a maquete da espera (ver já + contador + frases) e «publica já a 1.0.44». **1.0.44 publicada**
  (`v1.0.44`, latest, e `partilha-v1.0.44`, SHA-256 confirmados), a partir de `d22a53e`, com push. Não aberta nem vista em aparelhos.
- Maquete em `docs/maquetes/2026-12-22-gestor-espera/` (artefacto `F7EiGb3LvsZzjs2VtvVDxn`). O João quer mais destaque na contagem das que
  funcionam e no tempo que resta: feito na maquete. Depois pediu menos destaque ao
  tempo e mais às verificadas e por verificar: três números (que funcionam em grande) e o tempo numa linha, com o valor a 26 px (pediu «só um pouco mais»). Preocupa-o verificar 500 a 1000+ listas (7 dias de Telegram).
- Simulação do serviço novo em grande (44 % boas, otimista): 560 listas, «Pronto» aos 9 a 14 min e fim aos 20 a 30; 1008 listas, 15 a 24 min e
  35 a 55 min (antigo: 59 min no melhor caso). 50 boas aos 53 s e 100 aos 2 min. 16 em simultâneo reduz para metade só se houver muitos servidores.
- Proposta (por aprovar, nada na app): (1) meta «Parar quando houver 50/100/200», o resto fica por verificar; (2) mais recentes primeiro e uma
  de cada servidor antes de repetir; (3) não repetir as que falharam há pouco; (4) mais em simultâneo no PC com muitas; (5) no ecrã, pontos
  por grupos e «Ver já» com 20.
- 22/12: o João pediu também os Detalhes e a lista das listas do Gestor mais bonitos. Na mesma maquete (nada na app): listas agrupadas por
  servidor (as que têm boas primeiro, motivo dito uma vez, marcar o servidor inteiro, abre em 3/2/1 colunas) ou «Uma a uma»; no telemóvel a
  barra de ações só aparece com listas marcadas; Detalhes com Agora, Porque não deram (escolher um motivo filtra as listas), Servidores,
  Fontes e o que acabou antes. A hora de cada verificação passa para o menu da lista.
- Falta apagar à mão `C:/TVIntel-completa` (remoção bloqueada pelo sistema).
- Próximo passo: resposta do João à maquete e à proposta. Falta ele experimentar no telemóvel e na box. Sugestões
  por aprovar: listas mais acima em Ver TV, Gestor do telemóvel mais compacto, limpeza geral, guia em grelha.

## Gestor: a espera, a lista e os Detalhes (22/12, aprovado: «sim, passa tudo isto para a app»)

Maquete: `docs/maquetes/2026-12-22-gestor-espera/`. Tarefas:

- [x] T1 motor: meta (`metaListas`, 100 de origem, só com mais de 200 listas; `Rotina.meta/naMeta/verificarResto`, `servico.largar`), ordem
  (`ordemDaRotina`: por fonte e por servidor), saltar as que falharam há menos de 3 dias (`saltarFalhadas`, `Rotina.saltadas`), 16 em
  simultâneo no PC, gravações juntas no Gestor com mais de 200 listas, opções em «Como verificar».
- [x] T2 verificar enquanto se vê um canal: `SinalPlayer.conta` + `servico.verCanalDe` (o servidor e o MAC da lista aberta esperam; das outras,
  4 ao mesmo tempo). Sem se saber a conta, pausa como antes.
- [x] T3 cartão novo (`cartao_rotina.dart`, `placar.dart`) e fila «Ver já» (`ver_ja.dart`). Os pontos «a testar» mudam de cor mas não
  pulsam, para não redesenhar o ecrã durante minutos.
- [x] T3b (pedido do João, 22/12): no cartão de «Ver já», uma imagem do canal aberto na verificação em vez da sigla. `lerStream` deixa os bytes
  que já leu em `AmostraVideo` (zona), `servico.aoDarImagem` → `Rotina.imagemDe` (até 20, uma de cada vez, em memória) → `tirar_imagem.dart`
  (mpv sobre um ficheiro temporário apagado a seguir). Medido no PC em profile: cerca de 0,1 s por imagem, sem prender o ecrã; H.264, HEVC e
  MPEG-2, com vídeos feitos por mim. Aparelhos fracos ficam com o logótipo. Por provar com canais verdadeiros e em Android.
- [x] T4 (`b006b61`) lista por servidor (`linha_gestor.dart`, `_itens`/`_abrirOuFechar` em `tela_gestor.dart`), «Por servidor» ou «Uma a uma»
  (`gestorPorServidor`), motivos curtos (`lib/gestor/motivos.dart`), filtro por motivo. Decisões: a ordem dos servidores não muda durante a
  verificação e no fim os bons sobem; o «há X min» passou para o menu da lista; no telemóvel a barra de ações só aparece com listas marcadas.
- [x] T5 (`b006b61`) Detalhes (`painel_atividade.dart`): motivos, servidores e fontes também se escolhem e levam à lista. A imagem do canal passou
  a ser feita no processador e desiste à terceira demora seguida (numa corrida da prova no Windows todas esgotaram o tempo; causa por provar).
- [x] T6 imagens vistas nos três formatos; suite 2184 de 2184. Fluidez no PC em profile, 1000 listas a verificar: cartão, rolar e Detalhes sem
  frames acima de 16,7 ms. Abrir um servidor construía ~60 linhas num frame (35 ms); com `aos_poucos.dart` (uma fila por frame) o pior é 15 ms
  de build e 14 de raster (somados, 6 frames passam de 16,7 ms na janela do PC a verificar; nenhum nos formatos TV e telemóvel).
  Simulação de 1008 listas (tempos modelados, não é real), 8 com a ordem antiga → 16 com a ordem nova: 100 a funcionar 132 → 59 s; «pronto»
  929 → 506 s; fim 2118 → 990 s. Com as listas concentradas em poucos servidores: 123 → 61 s; 1446 → 1411 s; 3276 → 3059 s.

**Estado (23/12):** 1.0.45 publicada a partir de `40e15f3` (`v1.0.45` e `partilha-v1.0.45`; SHA-256 iguais aos de `dist/TVIntel-1.0.45`).
`main` continua em `ac8bcdb`. Por provar: uma ronda verdadeira, a imagem com canais verdadeiros, e fluidez e imagem num telemóvel e numa TV
Android.

- [x] T7 (23/12, pedido do João: «quero que tudo isto seja apresentado em todos os casos de verificação»): a 1.0.45 só mostrava «Ver já», a imagem
  e a meta em «Atualizar tudo». Agora a `Rotina` conduz também as que se juntam ou marcam (`Rotina.verificarPedidas`, `_pedidas`, `aPedido`):
  mesmo cartão, «Ver já», imagem, meta, ordem por servidor, parar e continuar. Diferença: não vão sozinhas para Ver TV (`porEnviar`, botão
  «Enviar N listas»). «Ver já» abre o canal com a lista só no Gestor (`verCanalJa`, `Biblioteca.canaisDoFicheiro`). As que falharam há menos de
  3 dias só se saltam ao juntar, nunca as marcadas à mão nem quando são todas. No Gestor, o aviso do fim não aparece (o cartão já o diz).
  Consequência: pedir outra verificação depois do fim começa uma ronda nova (esvazia «Ver já»).

**Próximo passo:** ver a secção «Introdução e Definições» (a 1.0.46 só se publica depois dela).

## Introdução e Definições (pedido de 23/12/2026)

Pedido do João: antes de publicar a 1.0.46, a app tem de ter uma introdução para aprender a usá-la, e o design das Definições tem de ser modernizado.

- [x] Maquete em `docs/maquetes/2026-12-23-introducao-definicoes/` (telemóvel, Windows e TV), 142 provas aos percursos sem falhas.
- [x] Aprovação do João (23/12).
- [x] Plano e passagem para a app (testes, inglês, fluidez medida, edição de partilha sem Jogos e sem fontes de origem).
- [x] 1.0.46, publicada a pedido do João a 23/12 (inclui `c9f5c77`).

O que a maquete propõe: na primeira abertura sem listas, uma pergunta (já tenho uma lista / procurar por mim / trazer de outro aparelho), teste com barras de mira que acendem e abrem para o canal; três lições no player que saem quando se faz o gesto; uma dica em Ver TV e outra no Gestor; «Aprender a usar» por temas. Definições: pesquisa, valor atual à vista, folha/menu/painel com cada escolha explicada, miniaturas no formato da imagem, categorias Geral, Imagem e som, Verificação, Jogos, Dados guardados, Ajuda e sobre, Avançado. Nenhuma opção de hoje se perde.

**Próximo passo:** esperar a aprovação da maquete; depois escrever o plano e começar pelas Definições (`lib/ui/definicoes/tela_definicoes.dart`) e pela primeira abertura (`TelaInicio._vazio`, `lib/ui/inicio/tela_inicio.dart`).

## Lista aberta com a imagem grande (pedido de 23/12/2026)

O João acha a imagem do destaque pequena (e só cresce no topo da lista); quer o ecrã ajustado, com a imagem onde está.

- [x] Maquete em `docs/maquetes/2026-12-23-lista-preview/` (Windows em janela e maximizado, TV): três colunas; imagem 16:9 fixa no canto de cima à direita (42 % da largura, 46 % maximizado), programa e «A seguir» por baixo; a lista usa a altura toda ao lado; a pesquisa e o ⋮ passam para cima da lista. O telemóvel não tem esta imagem e fica como está.
- [x] 2.ª versão da maquete, a pedido do João (grupos, canais, filtros e pesquisa): grupos com «Todos / Favoritos / Vistos», fixados e agrupados por país; nomes sem o prefixo repetido e em letra normal; iniciais em cor quando a lista dá o mesmo logótipo a todos; barra do programa por baixo do nome; uma só pesquisa (grupos, canais, programas); «Ordem e filtros» num menu, com os ativos à vista. Novidades: fixar grupos (alfinete ou botão direito; na TV, OK mantido no grupo) e filtros «Com programação», «Favoritos», «HD e 4K».
- [x] Aprovada pelo João (23/12); a mudar: `_corpoLargo` em `lib/ui/conteudo/tela_conteudo.dart` e `destaque_lista.dart` (sai o encolher: `_encolhido`, `_parou`, `_Encolher`, `MedidasLista.pousar`).

**Próximo passo:** esperar a aprovação das duas maquetes (esta e a da introdução e Definições) e passá-las para a app antes da 1.0.46.

## Execução das duas maquetes (aprovadas a 23/12/2026)

Ordem: L1 nomes limpos, países, iniciais (lógica pura) · L2 grupos (fixar, juntar) · L3 linha do canal · L4 três colunas com a imagem fixa · L5 pesquisa única e «Ordem e filtros» · D1 Definições novas · D2 «Aprender a usar» · I1 introdução · I2 lições no player e dicas · F suite, inglês, fluidez, imagens nos três formatos. Um commit por tarefa. Sem push nem publicação até o João pedir.

**Estado:** L1 feita (`672909f`). L2 a L5 feitas num só commit («a lista aberta em três colunas»): suite 2209/2209, `analyze` limpo, tudo com inglês.

**Decisões minhas:** a pesquisa é na lista inteira, com qualquer grupo escolhido (como na maquete); em «Todos os canais» o «PT: » fica, porque distingue países; o filtro «Favoritos» só aparece se houver favoritos; no telemóvel os fixados vão à frente na fila e na folha; as folhas de baixo passaram ao azul da app.

**D1 feita:** Definições novas (`opcao.dart`, `opcoes.dart`, `linha_opcao.dart`, `painel_opcao.dart`, `campos_opcao.dart`, `miniatura_formato.dart`), suite 2183/2183, imagens vistas nos três formatos, traduções sem uso apagadas.

**D2 feita:** «Aprender a usar» (`lib/ui/definicoes/aprender.dart`, `test/ui/aprender_test.dart`), suite 2191/2191. O tema chama-se «No player» (a palavra «Player» sozinha é proibida em `lib/`); saiu «Puxar para baixo», que a app não faz.

**I1 feita:** a introdução (`lib/ui/introducao/`, `test/ui/introducao_test.dart`), suite 2208/2208, imagens vistas nos três formatos. Abre sozinha só sem listas e uma vez (`introducaoVista`); «Começar» em Ver TV vazio e «Ver a introdução outra vez» nas Definições usam `abrirIntroducao`.

**I2 feita:** lições no player (`licoes.dart`, `test/ui/player/licoes_test.dart`), dicas em Ver TV e no Gestor (`dica_ecra.dart`), «Dicas na primeira vez» e «Experimentar num canal». Suite 2220 (a única falha era a lista de opções do teste das Definições, corrigida). De caminho: um deslize vertical devagar no player ia sempre para o canal anterior; agora conta o caminho feito.

**Decisões minhas:** a lição só conta como vista quando um canal dá imagem; com o comando não há «Saltar» (as setas são do vídeo), sai sozinha ao fim de 45 s; no modo «Jogo» não há lições; em inglês diz-se «list», como no resto da app.

**F feita:** suite 2220/2220 e edição de partilha verdes. Fluidez medida em profile no Windows, nos três formatos: rolar a lista, setas, Definições, introdução (com a mira a abrir) e lições sem nenhum frame acima de 8,3 ms (setas no computador: um). Abrir uma lista custa um frame de 7 a 18 ms (a primeira depois de arrancar custa mais, perto de 200 ms). Falta ver em Android e numa box a sério.

**Estado (23/12):** 1.0.46 publicada a pedido do João, a partir de `92fa711` (`v1.0.46`, latest, e `partilha-v1.0.46`; SHA-256 iguais aos de `dist/TVIntel-1.0.46`), com push do `feature/redesenho`. `main` continua em `ac8bcdb`. Suite 2220/2220. Revistos todos os planos: nada aprovado por implementar (as caixas por marcar nos planos antigos são de trabalho fechado no ledger de cada um).

**Próximo passo:** esperar que o João experimente no telemóvel e na box. Menor por fazer: faixa preta do lado da câmara no telemóvel deitado. Sugestões por aprovar: listas mais acima em Ver TV, limpeza geral, guia em grelha, notificação ao acabar.

## Listas mais acima, câmara e limpeza visual (pedido de 23/12/2026)

- [x] Telemóvel deitado: sem faixa preta do lado da câmara (`shortEdges` nos `styles.xml`); o menu lateral vai até às bordas; no player, os comandos e os painéis ficam fora da câmara (`longeDaCamara`, em `lib/ui/design/ecra.dart`).
- [x] Ver TV: destaque mais baixo, favoritos, jogos de hoje numa linha e logo as listas, com «7 h 28 esta semana ›» ao lado do título.
- [x] Limpeza: nomes das listas sem o código («MIRA-TV», com número só se houver várias do mesmo servidor), qualidade dos canais numa etiqueta, cartões sem marca de água, fundo sem riscas, títulos iguais nos Jogos, «1» da letra dos títulos redesenhado (`ferramentas/letra_um.py`; já aplicado, não correr outra vez).

**Decisões minhas:** o gráfico dos 7 dias passou para as Estatísticas; os ficheiros exportados e a pesquisa continuam a usar o nome completo da lista. O João recusou o guia em grelha.

**Estado (23/12):** no commit «listas mais acima em Ver TV…». Suite 2226/2226, edição de partilha verde, `analyze` limpo. Emulador Pixel 8 deitado para os dois lados: bem. Fluidez no Windows (profile): descer e subir em Ver TV, pior frame 6,4 ms. Por provar: telemóvel e box a sério.

**Publicada (23/12):** 1.0.47, a pedido do João, a partir de `0c89fdc` (`v1.0.47`, latest, e `partilha-v1.0.47`; SHA-256 iguais aos de `dist/TVIntel-1.0.47`), com push do `feature/redesenho`. `main` continua em `ac8bcdb`.

**Próximo passo:** esperar que o João experimente no telemóvel e na box. Sugestão por aprovar: notificação ao acabar uma verificação.

## Gestor com o comando e a imagem da lista aberta (pedido de 25/12/2026)

- [x] Lista aberta: a imagem fica dentro da coluna dela, 12 px afastada dos canais (`MedidasColunas.de`, em `lib/ui/conteudo/destaque_lista.dart`).
- [x] Gestor (`tela_gestor.dart`): DIREITA no fim de qualquer linha vai às ações; daí ESQUERDA ou Voltar regressam ao sítio e CIMA vai às listas. Menu fora das listas abre «Ir para». Voltar passa das listas aos filtros e só depois ao cartão. BAIXO já não salta «Procurar», «Marcar todas» e «Como verificar», e entra nas listas pelo nome do servidor. A barra das teclas muda com o sítio.
- [x] Janelas na TV (`_AtalhoAcoes`, em `lib/ui/design/janela.dart`): DIREITA no fim de uma linha vai ao botão principal e ESQUERDA volta. Vale para todas as janelas com botões.

**Decisão minha:** BAIXO deixou de saltar o cabeçalho (mais um toque até aos filtros, compensado pelos atalhos).

**Estado (25/12):** no commit «na TV, tudo mais perto do comando». Suite: 2229 de 2230 com a máquina carregada; a que falhou (`test/dados/estatisticas_test.dart`, espera fixa de 300 ms pelo disco) passa sozinha, 3 em 3. Visto em imagens no formato da TV, a correr no Windows. Por provar: numa box a sério.

**Publicada (25/12):** 1.0.48, a pedido do João, a partir de `a18b693` (`v1.0.48`, latest, e `partilha-v1.0.48`; SHA-256 iguais aos de `dist/TVIntel-1.0.48`), com push do `feature/redesenho`. Suite 2231/2231 e edição de partilha 12/12. Inclui também o inglês dos botões das janelas «Juntar listas», que faltava. `main` não foi mexido.

**Próximo passo:** esperar que o João experimente o comando numa box. A Release local do Windows (`build/windows/x64/runner/Release`) ainda é anterior: reconstruir quando o TVIntel.exe estiver fechado.

## Fim da verificação e escolha das listas para Ver TV (pedido de 25/12/2026)

**O que está mal hoje:** o cartão do fim é quase igual ao de «a verificar» (`cartao_rotina.dart`: só a linha passa a «Pronto»); com o Gestor à vista não há aviso nenhum (`_noGestor`, em `tela_principal.dart`), nem para quem desceu até às listas; «Enviar para Ver TV» sem nada marcado leva todas, também as que não funcionam; a janela (`_DialogoEnvio`, em `dialogos_gestor.dart`) pergunta «Adicionar/Substituir» sem dizer quais entram, ficam e saem.

**O que o João decidiu:** da maquete (`docs/maquete-fim-verificacao.html`) ficou o cartão do fim; em vez do ecrã com duas colunas quis «um toque e já está» (três cartões) e que, no Gestor, fosse mais intuitivo marcar as listas, por estado ou uma a uma.

- [x] A caixa marca, o nome mostra: cada filtro (`_FiltroMarca`, em `tela_gestor.dart`) tem uma caixa que marca as listas desse estado; os estados somam-se. Saiu o botão «Marcar todas» (é a caixa de «Todas»).
- [x] A barra age só no que está marcado e diz quantas são; sem nada marcado propõe um passo (`_sugestao`: enviar as que funcionam ou verificar as que faltam). «Remover» já não aparece sem marcar.
- [x] Janela de envio (`_DialogoEnvio`): três cartões com o total com que Ver TV fica; «Escolher as que saem» é uma a uma. `Biblioteca.receber` aceita `tirar` e devolve `desfazer`.
- [x] Fim da verificação: cartão verde «Verificação terminada» (`_fim`, em `cartao_rotina.dart`) e aviso com «Ver resultado» para quem está mais abaixo (`_aoMudarMomento`).

**Decisão minha:** o botão do cartão passou a abrir a mesma janela quando Ver TV já tem listas.

**Estado (25/12):** em commit (`371f10d`) e publicado. Suite 2235/2235, edição de partilha 12/12, `analyze` limpo. Visto em imagens nos três formatos, a correr no Windows. Por provar: box e telemóvel a sério.

**Publicada (25/12):** 1.0.49, a pedido do João, a partir de `493b113` (`v1.0.49`, latest, e `partilha-v1.0.49`; SHA-256 iguais aos de `dist/TVIntel-1.0.49`), com push do `feature/redesenho`. `main` não foi mexido.

**Próximo passo:** esperar pela opinião do João e pela experiência numa box e num telemóvel a sério. A Release local do Windows (`build/windows/x64/runner/Release`) ainda é anterior: reconstruir quando o TVIntel.exe estiver fechado.

## Imagens na TV e «Mudar fontes» (pedidos de 25/12/2026, depois da 1.0.49)

- [x] **Na TV os cartões de «Ver já» ficavam sem a imagem do canal.** Duas causas em `tirar_imagem.dart`: num aparelho que o Android diz ser fraco (menos de 1,6 GB) nem se tentava; e o limite de 5 s esgotava-se com o processador ocupado (medido no emulador de Android TV sob carga: Full HD 5,3 s), e à terceira demora desistia-se até reiniciar a app. Agora tenta-se em todos, com 30 s no Android, um só fio e sem o filtro dos blocos (3,4 s na mesma carga); três demoras seguidas só fazem descansar um minuto; um mpv preso já não pára as seguintes.
- [x] **Depois de «Atualizar tudo» não se podia mudar as fontes:** o botão só aparecia no fim das verificações pedidas à mão. Agora está em todos os momentos (`_acoesDe`, em `cartao_rotina.dart`); a meio, a janela diz que vale para a próxima (as fontes são copiadas ao começar).
- [x] `rotina_test.dart`: um teste não esperava pela 2.ª volta das inconclusivas e falhava às vezes com a máquina carregada.

**Provado:** emulador de Android TV com 2 GB e com 1 GB (`fraco=true`), H.264 SD/HD/Full HD e HEVC feitos por mim, com e sem carga: 20 imagens em 20 com o código novo. Suite: 2236 de 2237 (a que falhou é a do último ponto, corrigida e a passar), edição de partilha 12/12, `analyze` limpo. Imagens vistas nos três formatos no Windows. **Por provar:** a TV do João com canais verdadeiros.

**Publicada (26/12):** 1.0.50, a pedido do João, a partir de `348325f` (`v1.0.50`, latest, e `partilha-v1.0.50`; SHA-256 iguais aos de `dist/TVIntel-1.0.50`), com push do `feature/redesenho`. Suite 2237/2237 e edição de partilha 12/12. `main` não foi mexido.

**Próximo passo:** esperar que o João confirme as imagens na TV dele com canais verdadeiros; se faltarem, perguntar o modelo da TV/box e que canais. A Release local do Windows (`build/windows/x64/runner/Release`) ainda é anterior: reconstruir quando o TVIntel.exe estiver fechado.
