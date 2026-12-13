/// A edição da app, escolhida na compilação.
///
/// A edição de partilha (`--dart-define=PARTILHA=true`) não traz nada pessoal: nem o leitor próprio
/// do blog do stbstalker, nem sites ou canais do Telegram por omissão (as listas de um site e do
/// Telegram existem, mas cada um junta os seus), nem os Jogos. Procura atualizações nas releases de
/// partilha sem mostrar de onde vêm (o endereço vai codificado). Como [edicaoPartilha] é constante,
/// o compilador deita fora o código que ela desliga: os endereços nem chegam ao pacote.
const edicaoPartilha = bool.fromEnvironment('PARTILHA');
