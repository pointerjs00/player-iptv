# Edição de partilha sem GitHub, conta nem caminhos pessoais

Pedido (13/12): na edição de partilha, nenhuma referência ao GitHub, ao repositório nem à conta;
tudo mais genérico, sem links de recolha de listas por omissão.

## O que já não ia na 1.0.36 de partilha

- stbstalker, Telegram e sites por omissão: já tirados pelo `edicaoPartilha` (confirmado no
  `app.so` e no `libapp.so` da 1.0.36).
- Os LEIA-ME da pasta `dist/partilha` já eram genéricos.

## O que ainda ia (e foi tirado)

1. `https://api.github.com/repos/pointerjs00/player-iptv/releases` (o aviso de nova versão).
   Decisão: a edição de partilha não procura versões novas. Sem aviso ao abrir, sem
   «Procurar atualizações» nas Definições, e as novidades que falam disso ficam escondidas.
   `enderecoReleases` é `''` na partilha, por isso o endereço nem chega ao pacote.
   Ficheiros: `lib/dados/nova_versao.dart`, `lib/main.dart`, `lib/ui/definicoes/tela_definicoes.dart`,
   `lib/dados/novidades.dart`; testes em `test/edicao/partilha_test.dart`.
2. `file:///C:/Users/<utilizador>/Desktop/player-iptv-redesenho/.dart_tool/.../dart_plugin_registrant.dart`:
   o Flutter grava o caminho da pasta do projeto no código compilado. O `empacotar.py --partilha` passa a
   espelhar o projeto em `C:/TVIntel-compilar` (robocopy /MIR, sem build/dist/.dart_tool/contas) e
   a compilar a partir de lá. Tentou-se uma unidade `subst`, mas a cache do CMake falha.
3. O `verificar_sem_importacao_auto` passa a recusar também `api.github.com`, `vnd.github`,
   `pointerjs00`, `player-iptv/releases`, o nome da pasta do utilizador e o caminho do projeto.

Fica no pacote `player-iptv-copia` (o formato da cópia de segurança). Mudá-lo impediria restaurar
cópias antigas. Não é um link, mas é o nome do repositório.

## Estado

- Feito: código, testes (`flutter analyze` limpo; `test/edicao` com PARTILHA=true e os testes de
  nova versão, novidades, definições e atualizar na completa passam; `pytest ferramentas` passa).
- Repositório: a pasta `C:/Users/jbsou/Desktop/player-iptv` tinha desaparecido. Voltou a ser clonada
  do GitHub e esta pasta foi religada como worktree do branch `feature/redesenho` (b49ada0, igual ao
  `main`). A `player-iptv-dist` continua desligada.
- Feito (13/12, 17:50): `empacotar.py --partilha` com a verificação completa (1914 testes passam);
  pacotes novos em `dist/partilha/` e copiados para `dist/TVIntel-1.0.36/` (`-partilha-`), e o
  LEIA-ME dessa pasta atualizado. Procura no `app.so` e nos `libapp.so`: sem GitHub, sem conta, sem
  caminho do utilizador; restam só `file:///C:/TVIntel-compilar/...` e `player-iptv-copia`.
- Commit feito no `feature/redesenho` (sem push). Próximo passo: nenhum. Publicar uma release de partilha
  deixou de servir para avisar quem a tem: as cópias de partilha novas já não procuram versões.
