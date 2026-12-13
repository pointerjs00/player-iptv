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

## Segunda parte: sites e Telegram na edição de partilha, vazios

Pedido (13/12): na partilha deve ser possível ir buscar listas a sites e a canais do Telegram, com
os campos vazios por omissão (cada um junta os seus).

- «Listas de um site» e «Listas do Telegram» passam a existir na partilha. As preferências deles
  (`canaisTelegram`, `favoritosTelegram`) leem-se, gravam-se e vão na cópia de segurança.
- Por omissão não há nenhum site nem canal (`sitesListasOmissao`, `canaisTelegramOmissao`).
- O leitor próprio do stbstalker (`importarEntre`) fica só na completa (`_eStb` é falso na
  partilha). Um blog desses lê-se como outro site qualquer. O `extrairPares` deixa de comparar com o
  nome do blog na partilha, para «stbstalker» não ir no pacote.
- Traduções: só as do stbstalker, do @michelstv4 e as novidades que os referem ficam na completa.
- `empacotar.py`: deixam de ser proibidos `t.me/s/` e «Telegram»; continuam `stbstalker`,
  `alaaeldinee` e `michelstv4`.
- Incidente: às 18:00 seis plugins de Windows (jni, media_kit_libs_windows_video, package_info_plus,
  path_provider_windows, wakelock_plus, windows_file_picker) ficaram com a pasta vazia na cache do
  pub (`%LOCALAPPDATA%/Pub/Cache/hosted/pub.dev`). Repostos (pasta vazia apagada e `flutter pub get`).
  Causa (confirmada às 18:08, quando voltou a acontecer): o teste `test_partilha_vai_para_dist_partilha…`
  corria o `main --partilha` com RAIZ numa pasta temporária, e isso chamava o robocopy a sério. O
  `/MIR` dessa pasta quase vazia sobre `C:/TVIntel-compilar` apagou-a e seguiu as ligações do
  `windows/flutter/ephemeral/.plugin_symlinks` até à cache. Correção: o robocopy leva `/XJ` (não
  segue ligações) e o `preparar_pasta_neutra` recusa espelhar uma pasta sem pubspec.yaml. Os testes
  trocam-no logo ao importar o módulo. Cache reposta, e fica intacta depois do pytest.
- `extrairPares` passou para `lib/importar/pares.dart`. No `stbstalker.dart` o nome da biblioteca ia no
  pacote e o empacotamento recusava-o.

Estado: análise limpa. `test/edicao` (PARTILHA) dá 10 testes a passar e a suite completa 1914.

Fecho (13/12, 18:26): o pacote ainda levava «stbstalker» por três vias, já corrigidas. Eram o nome da
biblioteca (renomeada para `importar/posts_por_data.dart`), o texto em `extrairPares` (agora a lista
constante `_naoPortais`) e o nome do valor de enum `OrigemImportacao.stbstalker` (agora `.site`).
Pacotes gerados com a verificação completa (1914 + 10 testes), e a procura no código compilado não
encontra o GitHub, a conta, o caminho do utilizador, o stbstalker nem o @michelstv4. Têm «Listas do
Telegram» e «Listas de um site». Copiados para `dist/TVIntel-1.0.36/` (`-partilha-`). A cache do
pub fica intacta.

## Terceira parte: atualizações na partilha sem mostrar o GitHub

Pedido (13/12): a partilha volta a procurar atualizações nas releases atuais, sem mostrar nada do
GitHub ao utilizador; o endereço vai codificado.

- `nova_versao.dart`: `enderecoReleases` é um getter. Na partilha descodifica `_codigoPartilha` (XOR
  que muda com a posição); a forma em texto só existe na completa (constantes escolhidas na compilação).
- O aviso diz só «Há uma versão nova da app: X.» (`textoNovaVersao`, em `tela_principal.dart`). O
  `Atualizador.daApp` da partilha não tem `abrirPagina`, por isso nunca há «Abrir a página» nem o
  endereço da release. No Windows, sem escrita na pasta, diz «Instala a versão nova à mão».
- As traduções inglesas do fluxo de atualizar (e de muitas outras coisas) estavam por engano no
  bloco só da completa. Agora só lá ficam as que nomeiam o stbstalker, o @michelstv4 ou as fontes
  dos Jogos.
- Pacotes (18:52) com a verificação completa: sem api.github, pointerjs, player-iptv/releases,
  stbstalker, michelstv4 nem o caminho do utilizador. As releases `partilha-v1.0.34..36` no GitHub
  têm os pacotes `-partilha-` que a app procura. Copiados para `dist/TVIntel-1.0.36/`.
- Os pacotes de partilha distribuídos antes de hoje à tarde não procuram atualizações (os da 1.0.36
  de hoje também não). Quem os tem instala a próxima versão à mão, uma vez.

## 1.0.37 (13/12, 19:12)

- `pubspec.yaml` 1.0.37+38. Há novidades só na partilha (sites e Telegram, atualizações dentro da
  app, traduções). Na completa a versão fica sem novidades: sem aviso e fora da lista de Novidades.
- `empacotar.py --tudo` gerou `dist/TVIntel-1.0.37/` com as duas edições. A procura no código
  compilado da partilha não encontrou nada sensível.
- A compilação Windows falhou uma vez: a experiência com o `subst T:` tinha deixado a cache do CMake
  de `build/windows/x64` a apontar para `T:`. A pasta foi apagada e a compilação seguinte passou.
- Publicadas (19:37) as releases `v1.0.37` (Latest, seis pacotes) e `partilha-v1.0.37` (três
  `-partilha-`), no commit c79a8d5. Os pacotes publicados têm o mesmo tamanho e SHA-256 que os locais.
  Com o JSON real da API, o código da app encontra a 1.0.37 em cada edição e escolhe o pacote certo.
- O `main` foi avançado (fast-forward) para o `feature/redesenho`. Quem tem pacotes de partilha
  antigos instala a 1.0.37 à mão, uma vez.

## Jogos: o futebol passa para a ESPN (13/12, à noite)

- Sintoma: o ecrã dos Jogos não mostrava jogos de futebol. Causa: a API do FotMob
  (`www.fotmob.com/api/data/matches` e o guia de TV) responde HTTP 401 a todos os pedidos. Não se
  tenta contornar a autenticação do FotMob.
- Correção: o futebol vem da API pública da ESPN (`soccer/<liga>/scoreboard?dates=AAAAMMDD`). Faz-se
  um pedido por liga seguida, para o dia e para o dia anterior, filtrado pelo dia de Lisboa, como no
  ténis e na NBA. `lerFutebolEspn` está em `fontes/espn.dart`, e as ligas estão no catálogo
  (`espn`, mais `espnOutros` na qualificação do Mundial). Um pedido que falha já não tira os outros:
  a ESPN só conta como falhada se falharem todos.
- `servico_jogos.dart` deixou de chamar `jogosFotmob` e `guiaTvFotmob`. `FonteJogos` ficou sem
  `fotmob` nem `guiaFotmob`. O código do FotMob, o `fotmob_test` e os logótipos das competições
  (`images.fotmob.com`, que ainda respondem 200) ficam.
- Sem liga na ESPN (HTTP 400): Liga Portugal 2, Taça da Liga, Taça da Turquia e Taça da Bélgica.
  Ficam no catálogo, mas sem jogos.
- A Liga das Nações A e a B/C/D partilham `uefa.nations`. Os jogos vão para a primeira das duas que
  estiver seguida.
- Verificado com a ESPN real (teste temporário, já apagado): todas as ligas respondem 200. Em 13/12
  vieram 39 jogos, com os ao vivo, e em 16/12 vieram 19 (taças). 1921 testes passam.
- Próximo passo: gerar a 1.0.38 se o utilizador quiser.

## Jogos: fontes de grelha para a DAZN (13/12, estudo, sem código)

- Com grelha por canal, sem chave: **CDN da Vodafone**, `https://cdn.pt.vtv.vodafone.com/epg/<id>/AAAA/MM/DD/<bloco>`.
  - Blocos: 00-06, 06-12, 12-18 e 18-00 (hora de Lisboa). Os programas vêm em `result[]`, com
    `name`, `startDate` e `endDate` (Unix). Dá 7 dias à frente; ao 8.º dia responde 400.
  - Ids (do iptv-org/epg): DAZN 1–5 8829–8833, Sport TV 1–7 2729 2730 2731 2811 2719 7251 8835,
    Sport TV+ 2930, BTV 3405, Sporting TV 3004, Porto Canal 2768, Canal 11 5585, A Bola TV 5583,
    Eurosport 1/2 2675/5043, RTP1 3028, RTP2 2825, SIC 2670, TVI 2671, V+ TVI 8399.
  - Não há marca de direto. As repetições da DAZN reconhecem-se pela hora; a Sport TV escreve
    «(Live)» e a BTV e o Canal 11 escrevem «(Direto)».
- Programação da app da DAZN (`epg.discovery.indazn.com/eu/v5/Epg?country=pt&languageCode=pt&date=`):
  diz que jogos estão na DAZN, mas não em que canal.
- Não servem: MEO (405), SAPO EPG (vazio até para a RTP1), NOS (pede chave), tvprofil (403),
  epg.pw (sem a DAZN).
- Feito (aprovado pelo utilizador): ver a secção seguinte.

## Jogos: grelha da Vodafone (13/12, à noite)

- Ficheiros:
  - `lib/desporto/fontes/vodafone.dart`: `lerGrelhaVodafone`, `grelhaVodafone` (um canal, os
    quatro blocos) e `grelhasVodafone` (todos os canais, seis de cada vez). Um bloco ou um canal
    que falha não tira os outros.
  - `CanalTv.vodafone` com o id de cada canal; `Validade.vodafone` de 3 h.
  - `FonteJogos.vodafone` («Vodafone»), no `servico_jogos.dart`.
- Confiança (casador): da Vodafone, com «(Live)» ou «(Direto)», fica Confirmado; sem marca, como
  na DAZN, fica Provável.
- `lerTitulo` passou a aceitar «Casa x Fora: Competição» e «(Live)». Passou a excluir rescaldo,
  aquecimento, «summary», «Jogo Grande» (programa de estúdio da Sport TV+), «Ao Minuto» e «Pré/Pós
  Match» (Porto Canal) e «Relato» (Sporting TV).
- Em `PROIBIDOS_PARTILHA` entra `vtv.vodafone`.
- Verificado com a rede real (teste temporário, já apagado). Em 13/12 há 21 de 39 jogos de futebol
  com canal, 11 deles na DAZN 1–4. Em 16/12 aparecem também o Canal 11 e a RTP1 (Taça de
  Portugal). 1932 testes passam.

## 1.0.38 (13/12, à noite)

- `pubspec.yaml` 1.0.38+39. Há novidades só na completa: o futebol de outra fonte, as quatro
  competições sem jogos e os canais da grelha do operador, com a DAZN. Na partilha a versão fica
  sem novidades.
- Nos testes da partilha, a 1.0.37 passou a ser referida pelo número.
- `d07e5f6` enviado. O `main` foi avançado (fast-forward) no GitHub e no worktree
  `C:/Users/jbsou/Desktop/player-iptv`.
- Gerada (20:59): `empacotar.py --tudo` passou na análise e nos testes, incluindo os da partilha.
  Os seis pacotes estão em `dist/TVIntel-1.0.38/`.
- Procura no código compilado dos três pacotes de partilha: sem vtv.vodafone, fotmob, meo.pt,
  sporttv.pt, fpb.pt, espn, api.github.com, pointerjs00, stbstalker, michelstv4, alaaeldinee nem o
  nome do utilizador. A cache de pacotes do pub ficou intacta.
- Publicadas (21:31) no commit d07e5f6:
  - `v1.0.38` (Latest, seis pacotes);
  - `partilha-v1.0.38` (três pacotes `-partilha-`), com a nota «Sem mudanças visíveis nesta versão».
- Os pacotes publicados têm o mesmo tamanho e SHA-256 que os locais. As notas estão no
  scratchpad (`notas-v1.0.38.md`, `notas-partilha-v1.0.38.md`).
- Nada por fazer neste plano.
