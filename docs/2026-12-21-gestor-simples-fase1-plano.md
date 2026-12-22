# Gestor num só ecrã, fase 1 (base) — plano

> **Para quem executa:** usar superpowers:subagent-driven-development ou superpowers:executing-plans, tarefa a tarefa. Os passos
> têm caixas (`- [x]`) para marcar.

**Objetivo:** a verificação do Gestor pára enquanto se vê um canal, dá primeiro as listas com mais hipóteses, guarda os canais
que leu para os Jogos e regista de onde veio cada lista.

**Arquitetura:** um sinal único diz se há um player aberto (`SinalPlayer`); um controlador (`PausaDuranteOPlayer`) liga-o a
`pausar()`/`retomar()`, novos no `ServicoVerificacao`. Os canais lidos ficam em ficheiros do Gestor e passam para Ver TV no envio.
Os ecrãs atuais do Gestor mantêm-se; só ganham o aviso da pausa e «Continuar já».

**Tecnologia:** Flutter 3.50.0 (`/c/flutter/bin/flutter`), `material_ui`, `flutter_test`. Sem dependências novas.

**Desenho:** `docs/2026-12-21-gestor-simples-design.md` (aprovado a 21/12), secções 5.3, 6, 7, 8 e fase 1 da 10.

## Regras para todas as tarefas

- TDD: ver o teste falhar pelo motivo certo antes do código. Antes de cada commit, `flutter analyze` sem avisos e a suite inteira.
- Textos novos por `tr()`, com o inglês em `lib/idioma/ingles.dart`. Na interface e nos textos de `lib/`, nunca «Player» maiúsculo.
- JSON antigo abre sem conversão: campos novos opcionais e só escritos quando existem.
- Continua a haver um pedido de cada vez por servidor (`RitmoHost`) e um MAC de cada vez.
- Nunca pôr em textos ou nomes guardados um endereço com utilizador ou palavra-passe.
- Editar respeitando o fim de linha do ficheiro (há CRLF e LF). Não juntar a commits `.flutter-plugins-dependencies` nem
  `third_party/media_kit_video/**/.gradle/`. Sem push.
- Os commits acabam com `Co-Authored-By: Claude Code <noreply@anthropic.com>`. No fim de cada tarefa, atualizar o «Estado» deste ficheiro.

## O que mais pode correr mal

1. O processo do player fecha mal ou nunca chega a abrir: a verificação tem de retomar na mesma (tarefas 1 e 4).
2. Sair de um canal e abrir logo outro: não retoma pelo meio (tarefa 4).
3. «Parar» com a verificação em pausa: as interrompidas não podem voltar à fila (tarefa 3).
4. Pedir uma verificação com o player já aberto (Windows): fica em pausa, com aviso e «Continuar já», e não parada sem explicação (tarefas 3 e 4).
5. Disco cheio ou lista removida enquanto se guardam os canais: o resultado conta, nada rebenta, não ficam ficheiros perdidos (tarefa 5).

## Ficheiros

| Ficheiro | Papel |
|---|---|
| `lib/janelas/sinal_player.dart` (novo) | Há um player aberto? |
| `lib/verificar/pausa_player.dart` (novo) | Liga o sinal ao serviço, com a espera de 10 s |
| `lib/modelo/origem.dart` (novo) | De onde veio uma lista |
| `lib/verificar/servico.dart` | Ordem, pausar/retomar, entrega dos canais lidos |
| `lib/dados/area_gestor.dart`, `lib/dados/biblioteca.dart` | Canais guardados, origem |
| `lib/janelas/janela_player.dart`, `lib/ui/player/abrir_canal.dart` | Dão o sinal |
| `lib/ui/gestor/tela_verificacao.dart`, `tela_gestor.dart`, `painel_atividade.dart`, `indicador_atividade.dart` | Mostram a pausa |
| `lib/main.dart` | Liga tudo |

---

### Tarefa 1: saber se há um player aberto

**Ficheiros:** criar `lib/janelas/sinal_player.dart`, `test/janelas/sinal_player_test.dart`; alterar `lib/janelas/janela_player.dart`,
`lib/ui/player/abrir_canal.dart` (`_mostrarPagina`); testes também em `test/janelas/janela_player_test.dart`.

**Produz:**

```dart
class SinalPlayer extends ChangeNotifier {
  static final instancia = SinalPlayer();
  bool get aberto;             // há pelo menos um dono
  void abrir(Object dono);     // repetido pelo mesmo dono: não conta duas vezes
  void fechar(Object dono);    // dono desconhecido: não faz nada
}
// JanelaPlayer.paraTestes ganha {SinalPlayer? sinal}; por omissão SinalPlayer.instancia
```

Só avisa os ouvintes quando `aberto` muda.

- [x] **Teste do sinal:** com dois donos, `aberto` só passa a falso quando saem os dois; abrir duas vezes com o mesmo dono e fechar
  uma dá falso; contam-se exatamente 2 avisos em abrir A, abrir B, fechar A, fechar B.
- [x] **Testes da janela** (`janela_player_test.dart`, cada um com o seu `SinalPlayer`):
  - `'o sinal liga ao mandar abrir e desliga quando o player fecha'`: `aberto` é verdadeiro logo depois de `mostrar`; continua depois de
    `LigacaoPrincipal.ligar`; ao destruir o socket do lado do player (processo que morre) passa a falso em menos de 5 s.
  - `'o sinal desliga se o player não chegar a abrir'`: com `prazo: 50 ms` e sem ninguém ligar, passa a falso; e também quando
    `lancar` lança uma exceção.
- [x] Correr `flutter test test/janelas`. Esperado: falham por não existir `SinalPlayer`.
- [x] **Implementar.** Em `JanelaPlayer`, o dono é `this`: `abrir` no início de `_mostrar`; `fechar` em `_desistir`, em `fim()` quando
  o socket era o da ligação, e em `fechar()`. Em `_mostrarPagina`, `abrir(dono)` antes do `push` e `fechar(dono)` num `finally` depois
  de ele acabar. **Não** em `initState`/`dispose` da página: os ouvintes fazem `setState` e estariam a meio de uma construção.
- [x] Correr `flutter test test/janelas test/ui/player`. Esperado: passam.
- [x] Suite, `analyze`, commit `feat: sinal de player aberto`.

---

### Tarefa 2: ordem nova da verificação

**Ficheiros:** alterar `lib/verificar/servico.dart` (`verificar`, `verificarVarias`, `_servir`, `_Tarefa`, comentário da classe),
`lib/ui/gestor/tela_como_verifica.dart`, `lib/idioma/ingles.dart`; testes em `test/verificar/ritmo_servico_test.dart`.

**Produz** (usado na tarefa 3): `int _Tarefa.prioridade` e `void _porNaFila(_Tarefa t)`, que insere antes da primeira tarefa com
prioridade maior, mantendo a ordem de chegada entre iguais.

| Último resultado | Prioridade |
|---|---|
| funciona | 0 |
| nunca verificada | 1 |
| inconclusiva (continua a começar com o dobro do tempo) | 2 |
| não funciona | 3 |

- [x] **Trocar o teste** `'as que já eram inconclusivas vão à frente…'` por `'a ordem: as que funcionavam, as novas, as inconclusivas
  (com o dobro do tempo) e as que não funcionavam'`. Listas juntas pela ordem morta, inconclusiva, nova, boa; `workers: 1`:

```dart
expect(inicios.map((e) => Uri.parse(e.$2).host), ['boa.com', 'nova.com', 'inc.com', 'morta.com']);
expect(inicios.map((e) => e.$3), [1, 1, 2, 1]);
```

- [x] **Teste novo** `'a 2.ª volta só começa quando não há primeiras para começar'`: `workers: 1`, três listas novas em servidores
  diferentes, a 1.ª inconclusiva na 1.ª volta. Os inícios são `[(a,1), (b,1), (c,1), (a,2)]`.
- [x] Correr `flutter test test/verificar/ritmo_servico_test.dart`. Esperado: falham os dois pela ordem.
- [x] **Implementar.** `verificarVarias` ordena por prioridade antes de chamar `verificar`, porque a primeira arranca logo. Em `_servir`,
  tentar `_proxima()` e só se for null `_proximaReteste()`. Assim uma vaga livre com a fila presa por MAC ainda serve uma 2.ª volta:
  o teste existente `'a 2.ª volta começa logo que o servidor da lista está livre…'` tem de continuar a passar.
- [x] **Textos de «Como é feita a verificação»** (e o inglês; tirar as chaves antigas):
  - «A ordem»: `As que funcionaram da última vez vão à frente, depois as que nunca foram verificadas, as inconclusivas (que começam logo com o dobro do tempo) e, no fim, as que não funcionavam.`
  - 6.ª secção: `A segunda volta fica para quando já não há listas à espera da primeira e o servidor dessa lista está livre.`
- [x] Suite, `analyze`, commit `feat: a verificação começa pelas que funcionavam`.

---

### Tarefa 3: pausar e retomar o serviço

**Ficheiros:** alterar `lib/verificar/servico.dart`; testes em `test/verificar/servico_test.dart`.

**Produz:**

```dart
bool get emPausa;
void pausar();    // repetido: não faz nada
void retomar();   // sem pausa: não faz nada
```

Regras:

- Em pausa, `_servir` não começa nada. `verificar` aceita listas, que ficam `'na fila'`. `ocupado`, `feitas` e `total` não mudam.
- As que estão a correr são canceladas e voltam ao início da fila, pela ordem que tinham, à frente de qualquer prioridade. Se era a
  2.ª volta, voltam ao início de `_reteste` e guardam o `r1`. Conservam o `progresso`. O passo volta logo a `'na fila'` ou
  `'inconclusiva: à espera da 2.ª volta'`, e os avisos atrasados dessa volta ignoram-se.
- Só voltam à fila **depois** de o pedido antigo acabar (no `then`/`whenComplete` atual). Um retomar rápido nunca põe a mesma lista a
  correr duas vezes.
- As que estão a gravar o resultado (`aGravar`) acabam normalmente.
- `parar()` e `cancelar(id)` ganham à pausa: uma interrompida que ainda está a sair não volta à fila.
- `parar()` não tira a pausa: o player continua aberto.
- `estimativaRestante` é null em pausa. Ao retomar, o tempo parado desconta-se (também se a ronda começou já em pausa).

- [x] **Testes** (com o `_Falso` e o `juntar` do ficheiro):

```dart
test('pausar interrompe as que correm e não começa mais nenhuma; retomar acaba todas', () async {
  final ls = await juntar(4);
  final f = _Falso();
  final s = servico(f, workers: 2);
  final todas = s.verificarVarias(ls);
  await _ate(() => f.comecadas.length == 2);
  s.pausar();
  await _dar(60);
  expect(f.comecadas, hasLength(2));
  expect((s.emPausa, s.ocupado, s.feitas, s.total), (true, true, 0, 4));
  expect(s.passos.values.toSet(), {'na fila'});
  expect(s.estimativaRestante, isNull);
  for (final l in ls) {
    f.soltar(l.conta.endereco);
  }
  s.retomar();
  await todas.timeout(const Duration(seconds: 5));
  // as interrompidas primeiro, pela ordem que tinham
  expect(f.comecadas.skip(2).take(2), [ls[0].conta.endereco, ls[1].conta.endereco]);
  expect(ls.every((l) => daBib(l)!.ultima?.estado == 'funciona'), isTrue);
});
```

  Os outros, com estes nomes e provas:
  - `'pausar e retomar logo a seguir não corre a mesma lista duas vezes ao mesmo tempo'`: um verificador que conta as que correm por
    endereço e demora 50 ms a sair depois de cancelado; o pico é 1.
  - `'a interrompida continua com o que já tinha conseguido'`: o verificador guarda `Zone.current[progressoZona]` de cada chamada; as duas são `identical`.
  - `'pausar a meio da 2.ª volta: volta à espera da 2.ª e fica com o resultado dela'`: no fim, `motivo == 'abriu na 2.ª volta'` e só houve uma 1.ª volta.
  - `'parar em pausa: as interrompidas não voltam'`: `pausar(); parar();`, sem esperar entre os dois. Os futuros acabam, `passos` fica vazio,
    nenhum resultado é gravado, `emPausa` continua verdadeiro, e depois de `retomar()` não começa nada.
  - `'cancelar uma em pausa: sai de total e as outras acabam'`.
  - `'verificar em pausa espera pelo retomar'`: não começa; `retomar()` leva-a ao fim.
  - `'uma que está a gravar quando se pausa acaba'`: usar a coleção que prende a gravação, já existente no ficheiro; `feitas` passa a 1 em pausa.
  - `'o tempo em pausa não conta na estimativa'`: relógio falso, `workers: 1`, 4 listas, 2 feitas aos 10 s, pausa dos 10 aos 70 s; ao
    retomar, `estimativaRestante` é 10 s.
- [x] Correr `flutter test test/verificar/servico_test.dart`. Esperado: não compila, faltam `pausar` e `retomar`.
- [x] **Implementar** com um `bool interrompida` em `_Tarefa`: `pausar` marca-a e cancela o cancelamento da volta; `parar` e `cancelar`
  desmarcam-na; `_ocupar` limpa-a. Uma interrompida entra na fila com prioridade −1 (`_porNaFila`).
- [x] Correr `flutter test test/verificar`, depois suite, `analyze`, commit `feat: a verificação pode pausar e retomar`.

---

### Tarefa 4: pausar enquanto se vê um canal, e dizê-lo

**Ficheiros:** criar `lib/verificar/pausa_player.dart`, `test/verificar/pausa_player_test.dart`; alterar `lib/main.dart`
(`_AppPlayerIptvState`), os quatro ecrãs do Gestor da tabela, `lib/idioma/ingles.dart`; testes em `test/ui/verificacao_test.dart`,
`test/ui/atividade_test.dart` e `test/idioma/idioma_test.dart` (o único que monta `AppPlayerIptv`).

**Consome:** `SinalPlayer` (tarefa 1), `emPausa`/`pausar`/`retomar` (tarefa 3).

**Produz:**

```dart
class PausaDuranteOPlayer {
  PausaDuranteOPlayer(ServicoVerificacao servico, SinalPlayer sinal, {Duration espera = const Duration(seconds: 10)});
  void dispose();   // larga o sinal e o temporizador; não mexe no serviço
}
```

- [x] **Testes do controlador** (`testWidgets`, para avançar o relógio com `pump`):
  - abrir pausa logo, mesmo sem nada a correr; se o sinal já estava aberto ao criar, começa em pausa;
  - fechar só retoma aos 10 s (aos 9 s ainda está em pausa);
  - fechar e abrir dentro dos 10 s: aos 30 s continua em pausa;
  - depois de `servico.retomar()` à mão com o player aberto, trocar de canal (`abrir` do mesmo dono) não volta a pausar; fechar,
    esperar e abrir de novo já pausa;
  - depois de `dispose`, o sinal não faz nada e não ficam temporizadores.
- [x] **Testes dos ecrãs**, com o serviço ocupado e em pausa:
  - `TelaVerificacao`: mostra `Em pausa enquanto vês um canal` no lugar da estimativa, e o botão `Continuar já`; carregar nele retoma,
    o botão sai e o foco fica em «Verificar mais (fila)»; sem pausa não há nem um nem outro; em pausa sem nada na fila também não;
  - a barra do resumo, o painel Atividade e o indicador dizem `Em pausa · 2/5` em vez de `A verificar 2/5`;
  - na TV (`ecraTvTeste`), chega-se a `Continuar já` só com as setas.
- [x] **Teste da ligação** em `idioma_test.dart`: montar `AppPlayerIptv`, `SinalPlayer.instancia.abrir(dono)`, e o `servico` do
  `TelaGestor` fica `emPausa`; o `servico` do `TelaInicio` (verificar uma lista a partir de Ver TV) não. Fechar o sinal no fim do teste.
- [x] Correr estes ficheiros. Esperado: falham por faltar `PausaDuranteOPlayer` e os textos.
- [x] **Implementar.** Em `main.dart`, criar no `initState` com `_servico` e largar no `dispose` antes de `_servico.parar()`.
  Inglês: `Paused while you watch a channel`, `Continue now`, `Paused · {0}/{1}`.
- [x] Suite, `analyze`, commit `feat: a verificação faz pausa enquanto se vê um canal`.

---

### Tarefa 5: guardar os canais lidos na verificação

Hoje os Jogos só contam as listas que já foram abertas, porque só aí se guardam os canais.

**Ficheiros:** alterar `lib/verificar/servico.dart` (`_gravar`), `lib/dados/area_gestor.dart`, `lib/dados/biblioteca.dart` (`receber`),
`lib/ui/gestor/tela_gestor.dart` (`_enviar`), `lib/main.dart`; testes em `test/verificar/servico_test.dart`, `test/dados/area_gestor_test.dart`,
`test/ui/gestor_ver_tv_test.dart`.

**Produz:**

```dart
// ServicoVerificacao(..., Future<void> Function(Lista lista, ConteudoLista conteudo)? aoLerCanais)
// AreaGestor
Future<void> guardarCanais(Lista lista, ConteudoLista c);  // <dados>/canais_gestor/<id>.json
Future<File?> canaisGuardados(String id);
// Biblioteca
Future<ResumoEnvio> receber(Iterable<Lista> doGestor, ModoEnvio modo,
    {Set<ManterAoSubstituir> manter, Future<File?> Function(String idGestor)? canaisDe});
// biblioteca.dart, partilhada pelas duas: o JSON dos canais, num isolate a partir de 2000
Future<String> textoCanais(ConteudoLista c);
```

Regras:

- O serviço entrega os canais uma vez por lista, dentro de `_gravar` e depois do resultado, só se este **não** for «não funciona» e se
  `conteudo.completa` com canais. Uma falha aqui não mexe no resultado. Espera-se pelo fim, para não acumular listas grandes em memória.
- O ficheiro do Gestor sai quando a lista é removida, quando o Gestor é limpo ou restaurado sem ela, e quando ela passa a «não funciona».
  Ao abrir, apagam-se os que não têm lista e os com mais de 7 dias (nada disto se `_porLer`).
- `guardarCanais` de uma lista que já não está no Gestor não escreve, e se ela sair durante a escrita o ficheiro é apagado.
- `receber` **muda** o ficheiro (rename) para o id de Ver TV, cruzando por `chave(conta)`, depois de gravar a biblioteca. O rename
  mantém a data, que é a que `dataCache` e o índice dos Jogos usam. Se Ver TV já tiver canais mais recentes, ficam esses. Uma falha a
  mudar não estraga o envio.

- [x] **Testes do serviço:** entrega numa que funciona e numa inconclusiva, com o id certo; não entrega em «não funciona», com
  `completa: false` nem sem canais; inconclusiva que depois funciona entrega uma só vez; `aoLerCanais` que lança: o resultado
  fica gravado e a ronda acaba.
- [x] **Testes dos dados:**
  - `'enviar leva os canais: Ver TV já os tem sem abrir a lista'`: depois de `receber`, `b.canaisEmCache(idVerTv)` tem os mesmos ids e
    `area.canaisGuardados(idGestor)` é null. Lista nova e lista que já estava em Ver TV;
  - canais mais recentes em Ver TV não são trocados;
  - sem ficheiro, com `canaisDe` null, ou com `canaisDe` a lançar, o envio faz-se como antes;
  - remover, limpar e passar a «não funciona» apagam; ao reabrir, saem os órfãos e os de 8 dias e fica o de 1 dia;
  - remover a lista com a escrita a meio não deixa ficheiro.
- [x] **Teste de ecrã:** «Enviar para Ver TV» no Gestor deixa a lista com `dataCache != null`.
- [x] Correr. Esperado: falham por faltarem os parâmetros e métodos.
- [x] **Implementar.** Em `main.dart`, `aoLerCanais: widget.area.guardarCanais` só no `_servico`. Em `_enviar`, `canaisDe: widget.area.canaisGuardados`.
- [x] Suite, `analyze`, commit `feat: os canais lidos na verificação seguem para Ver TV`.

---

### Tarefa 6: de onde veio cada lista

Nesta fase só se guarda; a coluna aparece na fase 3.

**Ficheiros:** criar `lib/modelo/origem.dart`, `test/modelo/origem_test.dart`; alterar `lib/importar/importar.dart` (`Importada`),
`lib/dados/biblioteca.dart` (`Lista`, `_copiaLista`, `planearRestauro`, `adicionar`, `editar`, `receber`), `lib/dados/area_gestor.dart`,
`lib/ui/adicionar.dart`, `lib/ui/gestor/tela_importar.dart`; testes em `test/dados/`, `test/ui/importar_test.dart`, `site_ui_test.dart`, `telegram_ui_test.dart`.

**Produz:**

```dart
enum TipoOrigem { ficheiro, texto, site, telegram, verTv }

class Origem {
  const Origem(this.tipo, this.data, {this.nome = ''});
  final TipoOrigem tipo;
  final DateTime data;
  final String nome;
  Map<String, dynamic> paraJson();      // {'tipo': 'site', 'data': ISO UTC, 'nome': …}; sem 'nome' se vazio
  static Origem? deJson(Object? j);     // tipo ou data desconhecidos: null
}
// Importada(this.conta, [this.ultima, this.origem]);   Lista.origem (Origem?, JSON 'origem')
```

| Caminho | tipo | nome |
|---|---|---|
| Ficheiro | `ficheiro` | só o nome do ficheiro, sem pasta |
| Escrever ou colar (todas as formas) | `texto` | vazio |
| Site (e stbstalker) | `site` | só o host |
| Telegram | `telegram` | `@canal` |
| De Ver TV, e «Enviar para o Gestor» no menu da lista | a origem que ela já tinha; senão `verTv` | — |

- Repetida: fica a primeira origem; se não tinha, ganha a nova. `receber` leva a origem para Ver TV com a mesma regra. Restaurar uma
  cópia também. Editar para **outra** conta apaga-a.

- [x] **Testes:** ida e volta do JSON; tipo desconhecido dá null e a lista abre na mesma; um `biblioteca.json` sem `origem` abre e, regravado,
  continua sem o campo; cada linha da tabela, pelo caminho real de importação; as regras da repetida, do envio, do restauro e da
  edição; um site com `utilizador:senha@` no endereço guarda só o host.
- [x] Correr. Esperado: falham por faltar `Origem`.
- [x] **Implementar.** Suite, `analyze`, commit `feat: cada lista guarda de onde veio`.

---

### Tarefa 7: ver na app verdadeira

- [x] `flutter test test/edicao --dart-define=PARTILHA=true` passa.
- [x] Com o servidor de teste local (nunca com as listas do João) e dados isolados, em **Windows** e na **Android TV** (emulador, só com
  o comando), verificar umas 20 listas lentas, algumas mortas e algumas inconclusivas, e confirmar no registo do servidor:
  - a ordem dos pedidos;
  - ao abrir um canal a meio, não chega mais nenhum pedido de verificação; ao fechar, voltam entre 10 e 15 s depois;
  - no Windows, terminar o processo do player **de teste** também faz retomar;
  - «Continuar já» aparece e funciona com o comando;
  - enviar e, sem abrir a lista, «Onde ver» nos Jogos já a conta.
- [x] Medir o espaço de `canais_gestor` com listas de 10 mil canais e escrever o valor no «Estado». Acima de 200 MB para 100 listas, parar e falar com o João.
- [x] Atualizar o «Estado» deste ficheiro e o de `docs/2026-12-21-auditoria-windows.md`; commit `docs: fase 1 do Gestor feita`.

Esta fase não muda a versão nem as novidades, e não se publica.

## Decisões minhas

- Os três interruptores de «Como verificar» entram com a janela deles, na fase 3. Até lá, a pausa está sempre ligada e contorna-se
  com «Continuar já». Por isso não convém publicar uma versão só com esta fase.
- Os canais guardam-se em ficheiros do Gestor e não em memória, como sugeria a secção 8 do desenho: o envio à mão pode ser horas depois.
- A 2.ª volta pode usar uma vaga livre se as primeiras que faltam estiverem à espera do mesmo MAC.
- A verificação pedida em Ver TV também segue a ordem nova, porque é o mesmo serviço, mas não faz pausa.

## Estado

O João deixou a escolha comigo (21/12: «Avança com o que tu achares que terá melhores resultados»): execução nesta sessão, com
um revisor independente no fim. Branch `feature/redesenho`, worktree `player-iptv-redesenho`, a partir de `ba80518`. Sem push.

Tarefas 1 a 7 feitas, um commit por tarefa, suite completa a passar (2027) e `analyze` sem avisos.

Desvios do plano (decisões minhas):

- «De Ver TV» não passa a origem das listas **em** Ver TV ao enviar: só diz alguma coisa no Gestor. Se estiver errado, perde-se
  só um rótulo.
- O sinal do player no Android (`_mostrarPagina`) não tem teste automático: os testes correm no Windows, onde esse ramo não se
  executa. Visto a funcionar no emulador (tarefa 7).

O que se viu na app verdadeira (22/12, servidor local e dados de teste):

- **Windows:** ordem dos pedidos certa; ao abrir um canal nenhum pedido até 10 s depois de o fechar, também com o processo do
  player terminado à força. A app foi conduzida por dentro: a janela estava branca (a 1.0.39 também), provavelmente por o ecrã
  do PC estar apagado. Por isso os ecrãs do Windows só têm testes de widgets.
- **Android TV (emulador, só com o comando):** aberto às 00:39:44, fechado às 00:40:15, primeiro pedido às 00:40:25. «Em pausa»
  e «Continuar já» aparecem; o OK em «Continuar já» só está visto em testes. A lista enviada abre da cache, sem rede.
- **Falha encontrada e corrigida (`4a0052b`):** as listas enviadas ficavam com «0 fontes» nos Jogos até reabrir a app, porque o
  ecrã Jogos vive na casca e só lia o índice ao abrir. Agora o envio atualiza o índice (visto: 0 → 8 fontes).
- **Espaço:** ~1,58 MB por lista de 10 mil canais, ~158 MB por 100 listas (abaixo dos 200 MB).
- A rede do emulador corta os últimos bytes de respostas que fecham logo a ligação («ligação cortada pelo servidor»); acontece
  sem a app (`nc`). O servidor de teste tem de esperar 1 s antes de fechar.

Revisão independente feita. Corrigido, com teste: a 2.ª volta já não segura as listas inteiras em memória; parar e abrir logo um
canal não traz as paradas de volta; os canais guardados no Gestor têm um limite de 200 MB (saem primeiro as inconclusivas e
depois as mais antigas; uma lista de 100 mil canais tem ~17 MB); uma escrita falhada não deixa o `.tmp`. Suite: 2032.
Menores por fazer: a arrumação ao abrir corre mesmo com o `gestor.json` por ler (perde só a poupança); o índice dos Jogos só
avisa no fim de todas as listas.

Fase 1 fechada. O João pediu (22/12): «continua até terminares de implementar estes ajustes todos que falámos e altera todos os
aspetos da navegação, estrutura, design, UX/UI, novas features, etc que recomendares», sem perguntas, e autorizou testar com as
listas que já tem na app do PC. Não autorizou push nem publicação. Continua em `docs/2026-12-22-gestor-simples-fases2a5-plano.md`.
