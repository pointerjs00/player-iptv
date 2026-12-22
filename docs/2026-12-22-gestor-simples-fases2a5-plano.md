# Gestor mais simples, fases 2 a 5 — plano e estado

Desenho (manda ele): `2026-12-21-gestor-simples-design.md`. Fase 1 feita: `2026-12-21-gestor-simples-fase1-plano.md`.

Pedido do João (22/12): acabar todos os ajustes falados e tudo o que eu recomendar em navegação, estrutura, design, UX/UI e
funções novas, sem perguntas. Pode-se testar com uma **cópia** das listas dele na app do PC. **Sem push nem publicação.**

O João reforçou (22/12, a meio da tarefa 2): «Não fiques só por aquilo que já concluíste. Analisa toda a app e faz todas as
alterações que recomendares.» O âmbito é a app inteira: Ver TV, canais, player, Jogos, Definições, e não só o Gestor (tarefa 9).

E ainda (22/12): «Animações, design, estrutura, UX/UI, navegação, novas features, etc... Instala também todas as skills que achares
melhor. Pesquisa as normas e metodologias modernas das apps Windows, Android e Android TV. Quero um look and feel moderno e fluido,
fácil e simples de usar, não perdendo features, para todas as plataformas.»

## Regras

TDD; suite inteira e `analyze` antes de cada commit; textos por `tr()` com inglês; a interface diz «Ver TV»; credenciais nunca
à vista; dados antigos abrem sem conversão; edição de partilha sem sites, canais e Jogos.

## Tarefas

- [x] **1. Pesquisa fora do ecrã** — `lib/importar/pesquisa_fontes.dart`: `Fonte.site/telegram`, `PesquisaFontes.ler/procurar`
  (uma que falha não pára as outras; sem repetidas; cancelável).
- [x] **2. Preferências** — fontes escolhidas (sem escolha: os favoritos; sem favoritos: todos os guardados), período como regra,
  inconclusivas, e os três interruptores de «Como verificar» (com efeito no serviço e na pausa).
- [x] **3. Rotina** — `lib/gestor/rotina.dart` (`ChangeNotifier`, criada em `main.dart`): procurar, juntar, verificar só essas, envio
  agrupado (3 s, fim, pausa, parar), continuar, repetir fontes falhadas, tirar as que falharam com Desfazer.
- [ ] **4. Ecrã único** (TV, Windows e telemóvel de uma vez): cartão, juntar, filtros, lista, barra, janelas.
- [ ] **5. Sair o antigo**: resumo, passos, ecrã de progresso; testes passados para o ecrã novo.
- [x] **6. À volta**: pastilha e «Acabadas de verificar» em Ver TV, Jogos, aviso no player.
- [ ] **7. Menores da revisão da fase 1** e recomendações da auditoria (`2026-12-21-auditoria-windows.md`, secções 2, 3 e 5).
- [ ] **9. Resto da app, pelas normas atuais** (Fluent/Windows 11, Material 3 Expressive, Android TV) — passar cada ecrã a pente fino (Ver TV, canais de uma lista, player, Jogos, Definições), escrever aqui o que
  recomendo, e fazê-lo.
- [ ] **8. Ver na app verdadeira** (emulador de TV, tamanho de telemóvel, Windows) e revisão do conjunto.

## Decisões minhas

- O cartão não passa pelo Gestor antigo (o desenho punha-o lá na fase 2): sigo direto para o ecrã único, porque o meio-termo era
  para deitar fora logo a seguir. As fases 3 e 4 fazem-se juntas. Custo se estiver errado: um commit maior.

## Estado

- **Feitas (com commit):** tarefas 1 a 5 (rotina, ecrã único, janelas, painel «Detalhes», ecrãs antigos e testes deles fora).
- **A seguir:** tarefa 6 (à volta): pastilha da rotina e fila «Acabadas de verificar» em Ver TV
  (`lib/ui/inicio/tela_inicio.dart`, `rotina.acabadas`), «Dá em N listas que funcionam» nos Jogos, aviso de pausa no player.
  Depois a 7 (menores da fase 1 e auditoria), a 9 (resto da app pelas normas) e a 8 (app verdadeira e revisão).
- **Decisões do João:** âmbito é a app toda; sem perguntas; sem push nem publicação; as listas dele servem para testar, só sobre uma cópia.
