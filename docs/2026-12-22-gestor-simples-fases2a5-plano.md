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
- [x] **4. Ecrã único** (TV, Windows e telemóvel de uma vez): cartão, juntar, filtros, lista, barra, janelas.
- [x] **5. Sair o antigo**: resumo, passos, ecrã de progresso; testes passados para o ecrã novo.
- [x] **6. À volta**: pastilha e «Acabadas de verificar» em Ver TV, Jogos, aviso no player.
- [x] **7. Menores da revisão da fase 1** e recomendações da auditoria (`2026-12-21-auditoria-windows.md`, secções 2, 3 e 5).
- [x] **9. Resto da app, pelas normas atuais** (Fluent/Windows 11, Material 3 Expressive, Android TV) — passar cada ecrã a pente fino (Ver TV, canais de uma lista, player, Jogos, Definições), escrever aqui o que
  recomendo, e fazê-lo.
- [x] **8. Ver na app verdadeira** (emulador de TV, tamanho de telemóvel, Windows) e revisão do conjunto.

## Decisões minhas

- O cartão não passa pelo Gestor antigo (o desenho punha-o lá na fase 2): sigo direto para o ecrã único, porque o meio-termo era
  para deitar fora logo a seguir. As fases 3 e 4 fazem-se juntas. Custo se estiver errado: um commit maior.

## Estado

> O João aceitou a maquete a 22/12. O trabalho continua em `docs/2026-12-22-modernizar-plano.md` (ver o «Estado» de lá).

- **Feito (com commit): tarefas 1 a 9.** Suite 1961 de 1961, `analyze` limpo, edição de partilha a passar. Nada enviado (sem push) e
  versão ainda 1.0.39.
- **Tarefa 9, o que mudou fora do Gestor:** pesquisa de canais em todas as listas no Início; menu do botão direito, Ctrl+F, F2, Del, F5 e
  Ctrl+1 a Ctrl+4 no computador; janela do Windows guarda sítio e tamanho e abre sem clarão branco; barra só com ícones nas janelas
  médias; telemóvel até às margens; sair sem confirmação (salvo com trabalho a correr); «Dados guardados» nas Definições; erro do canal
  sempre à mão no telemóvel deitado; dicas do rato com as cores da app.
- **Tarefa 8:** revisão feita pelo próprio autor (sem revisor independente). Corrigido: repetir uma fonte falhada não se via nem se
  podia parar, e depois de Parar perdia as listas que faltavam; «são novas» contava as inconclusivas.
- **Visto na app:** «Atualizar tudo» de ponta a ponta no emulador de telemóvel (servidor falso), com pausa durante o player e retoma;
  Windows com uma cópia das listas do João; Android TV no emulador antes das últimas mudanças.
- **Por ver:** aparelhos reais (box de TV e telemóvel); «Atualizar tudo» com fontes reais; posição guardada da janela do player.
- **Menores, por fazer:** no telemóvel deitado há uma faixa preta do lado da câmara.
- **Barra de navegação do telemóvel (pedido do João, antes da 1.0.40):** feita em `lib/ui/principal/barra_telemovel.dart`: cápsula
  flutuante, destaque branco que desliza, conteúdo por trás. O que rola nas secções soma `margemFundo(context)` em baixo. Suite 1972 de
  1972; vista no emulador (gestos e três botões). O exe do Windows não foi recompilado (a barra é só do telemóvel).
- **Modernizar o aspeto e as animações (pedido do João, 22/12):** pesquisa feita em `docs/2026-12-22-pesquisa-design-apps-tv.md`.
- **Relatório dos 6 vídeos (pedido do João, 22/12):** feito em `docs/2026-12-22-relatorio-videos-design.md` (o que aplicar e onde, o que não).
- **Decisão do João:** o vídeo no destaque de Ver TV fica ligado de origem (regras na secção 5 do relatório).
- **Maquete (22/12):** feita em `docs/maquetes/2026-12-22-ver-tv-player-jogos/` (abrir `index.html`; `#phone-jogos`, `#tv-ver-player` abrem logo aí) e em
  https://claude.ai/artifact/WbGhS2hLRCbG8fRBwfzXaQ (privada). Testada no Edge: comando, zapping, folhas, rodar, «reduzir movimento». Nada mudou na app.
- **Por decidir pelo João:** destaque grande ou compacto; na TV o destaque muda com o favorito em foco; player ao alto no telemóvel (hoje
  `abrir_canal.dart` obriga a deitar); lista de canais dentro do player (nova); «Esconder resultados» desligado de origem.
- **Próximo passo:** com as escolhas dele, escrever o plano de implementação (tokens e letra, resposta ao premir, destaque, player, Jogos) e só depois mexer
  na app. A 1.0.40 (novidades, versão, push, publicar) espera pela decisão dele.
- **Decisões do João:** âmbito é a app toda; sem perguntas; sem push nem publicação; as listas dele servem para testar, só sobre uma cópia.
