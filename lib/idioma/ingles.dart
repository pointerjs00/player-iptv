import '../edicao.dart';

/// As traduções inglesas: chave = o texto português (como está no código, com {0}, {1}…).
const textosIngles = <String, String>{
  'Adição':
      'Added',
  'Pela ordem em que foram adicionadas':
      'In the order they were added',
  'Nome A–Z':
      'Name A–Z',
  'Pelo nome da lista':
      'By list name',
  'Estado':
      'Status',
  'As que funcionam primeiro':
      'Working ones first',
  'Verificação':
      'Check',
  'A verificada há menos tempo primeiro':
      'Most recently checked first',
  'Validade':
      'Expiry',
  'A que acaba mais tarde primeiro':
      'Latest expiry first',
  'a lista já não existe':
      'the list no longer exists',
  'já existe outra lista com esta conta':
      'another list with this account already exists',
  'O ficheiro não é uma cópia de segurança: não tem JSON válido.':
      'The file is not a backup: it has no valid JSON.',
  'Este ficheiro não é uma cópia de segurança do {0}.':
      'This file is not a {0} backup.',
  'A cópia de segurança não indica a versão e não se pode importar.':
      'The backup does not state its version and cannot be imported.',
  'Esta cópia foi criada por uma versão mais recente da app. Atualiza a app para a importar.':
      'This backup was created by a newer version of the app. Update the app to import it.',
  'A cópia de segurança está estragada: as listas {0} não se conseguem ler.':
      'The backup is damaged: the {0} lists cannot be read.',
  'A cópia de segurança está estragada: a lista {0} {1} não se consegue ler.':
      'The backup is damaged: list {0} {1} cannot be read.',
  'A cópia de segurança está vazia: não tem listas nem de Ver TV nem do Gestor.':
      'The backup is empty: it has no lists in Watch TV or in the Manager.',
  'A importação falhou ({0}) e não foi possível repor tudo: confira as listas e as definições.':
      'The import failed ({0}) and not everything could be restored: check the lists and the settings.',
  'Não foi possível importar ({0}).':
      'Could not import ({0}).',
  'Sem permissão para guardar nas Transferências. Permite o acesso ao armazenamento e tenta de novo.':
      'No permission to save to Downloads. Allow storage access and try again.',
  'Não foi possível guardar o ficheiro{0}.':
      'Could not save the file{0}.',
  'Não foi possível guardar o ficheiro: {0}':
      'Could not save the file: {0}',
  'O Android não devolveu o destino do ficheiro.':
      'Android did not return the file destination.',
  'Transferências/{0}':
      'Downloads/{0}',
  'Guardar {0}':
      'Save {0}',
  'Gestor › Verificar: quando a verificação acaba, as listas selecionadas que deixaram de aparecer com os filtros ativos saem da seleção (o "Ações (N)" conta só as que se veem).':
      'Manager › Check: when the check finishes, selected lists that no longer appear with the active filters leave the selection ("Actions (N)" only counts the visible ones).',
  'Ver TV: → num grupo vai sempre ao primeiro canal desse grupo.':
      'Watch TV: → on a group always goes to the first channel of that group.',
  'Ver TV: sempre que o grupo muda (também ao esconder o grupo aberto), a lista dos canais volta ao topo.':
      'Watch TV: whenever the group changes (also when hiding the open group), the channel list goes back to the top.',
  'Gestor › Nova lista: os campos de cada tipo aparecem logo ao passar pelo botão do tipo, sem ser preciso carregar nele.':
      'Manager › New list: the fields of each type appear as soon as you move over the type button, without having to press it.',
  'Gestor: no passo "Verificar", o botão da atividade abre a Atividade com todos os relatórios, como nos outros passos.':
      'Manager: in the "Check" step, the activity button opens Activity with all the reports, as in the other steps.',
  'Atividade: todos os cartões têm "Ver detalhe", também o de uma verificação parada.':
      'Activity: every card has "See details", including the one for a stopped check.',
  'Durante a verificação, o "Parar" fica junto do indicador "A verificar".':
      'During a check, "Stop" sits next to the "Checking" indicator.',
  'Ver TV: ao escolher um grupo, os canais aparecem a partir do primeiro.':
      'Watch TV: when choosing a group, the channels start from the first one.',
  'Novidades: este resumo aparece depois de cada atualização e pode ser visto de novo em Definições › Sobre e licenças.':
      'What\'s new: this summary appears after each update and can be seen again in Settings › About and licences.',
  'Gestor: "Parar" no passo "Verificar", na barra de cima e no menu Ações.':
      'Manager: "Stop" in the "Check" step, in the top bar and in the Actions menu.',
  'Ao ver um canal: barra de volume com botão de silêncio, em todas as plataformas. No comando, OK e depois ← → mudam o volume.':
      'While watching a channel: volume bar with a mute button, on every platform. On the remote, OK and then ← → change the volume.',
  'Gestor: o "i" da verificação fica no canto da barra de cima.':
      'Manager: the check\'s "i" sits in the corner of the top bar.',
  'Atividade: depois de parar ou terminar, a verificação fica com o resumo e o relatório.':
      'Activity: after stopping or finishing, the check keeps its summary and report.',
  'As janelas de confirmação ficaram mais estreitas e fáceis de ler.':
      'Confirmation dialogs are narrower and easier to read.',
  'Parar a verificação pede confirmação e mostra o relatório das listas que chegaram ao fim.':
      'Stopping a check asks for confirmation and shows the report of the lists that finished.',
  'Novo ecrã "Como é feita a verificação" (o botão "i").':
      'New "How the check works" screen (the "i" button).',
  'O passo 3 do Gestor passa a chamar-se "Exportar".':
      'Manager step 3 is now called "Export".',
  '"Adicionar lista": Portal MAC, Xtream (link ou servidor e conta), lista M3U ou várias coladas.':
      '"Add list": MAC portal, Xtream (link or server and account), M3U list or several pasted.',
  'Definições de verificação na TV: carregar em OK para mudar um valor; ← vai ao menu lateral.':
      'Check settings on TV: press OK to change a value; ← goes to the side menu.',
  'A verificação das listas inconclusivas ficou mais rápida e já não atrasa as outras.':
      'Checking inconclusive lists is faster and no longer delays the others.',
  'Ajustar':
      'Fit',
  'Preencher':
      'Fill',
  'Esticar':
      'Stretch',
  'Automático':
      'Automatic',
  'Ligado':
      'On',
  'Desligado':
      'Off',
  'Compacto':
      'Compact',
  'Armazenamento':
      'Storage',
  'Grava o canal no armazenamento interno para poderes recuar e pausar. Apagado ao mudar de canal.':
      'Records the channel to internal storage so you can rewind and pause. Deleted when the channel changes.',
  'Memória':
      'Memory',
  'Guarda os últimos minutos em memória (menos tempo, sem usar o armazenamento).':
      'Keeps the last minutes in memory (less time, without using storage).',
  'Sem recuo no direto.':
      'No rewind in live TV.',
  'não há espaço no armazenamento para continuar a gravar':
      'there is no storage space left to keep recording',
  'não foi possível gravar no armazenamento':
      'could not record to storage',
  'o servidor fechou a ligação':
      'the server closed the connection',
  'Pouco espaço: o recuo fica em memória (cerca de 2 min em HD)':
      'Low space: rewind stays in memory (about 2 min in HD)',
  'Pouco espaço: o recuo fica com {0} MB':
      'Low space: rewind is limited to {0} MB',
  'o ficheiro não é JSON válido':
      'the file is not valid JSON',
  'o histórico não é JSON válido':
      'the history is not valid JSON',
  'o ficheiro não é um histórico do verificador':
      'the file is not a checker history',
  '{0}: falta o Address ou o Mac':
      '{0}: Address or Mac is missing',
  '{0}: não foi encontrada nenhuma lista':
      '{0}: no list was found',
  'Nenhum post publicado {0}.':
      'No post published {0}.',
  'Não foi possível abrir o player ({0}).':
      'Could not open the player ({0}).',
  'A janela do player não abriu a tempo. Tenta de novo.':
      'The player window did not open in time. Try again.',
  'A app já está aberta noutra janela. Fecha esta e usa a outra.':
      'The app is already open in another window. Close this one and use the other.',
  'Não foi possível ler as listas guardadas ({0}). Fecha outros programas que as possam ter abertas e abre a app de novo.':
      'Could not read the saved lists ({0}). Close other programs that may have them open and open the app again.',
  'Fechar':
      'Close',
  'servidor recusou o acesso à lista ({0})':
      'the server refused access to the list ({0})',
  'o endereço não devolveu uma lista M3U':
      'the address did not return an M3U list',
  'a ler os canais':
      'reading the channels',
  'sem limite':
      'no limit',
  'a ligar ao portal ({0})':
      'connecting to the portal ({0})',
  'o portal respondeu sem token':
      'the portal replied without a token',
  'portal não encontrado':
      'portal not found',
  'não foi possível entrar no portal: {0}':
      'could not log in to the portal: {0}',
  'a pedir as categorias':
      'requesting the categories',
  'a pedir a lista de canais':
      'requesting the channel list',
  'não foi possível listar os canais ({0})':
      'could not list the channels ({0})',
  'o portal não devolveu canais':
      'the portal returned no channels',
  'conta expirada em {0}':
      'account expired on {0}',
  'a pedir os canais · página {0}{1}':
      'requesting the channels · page {0}{1}',
  'o portal não devolveu o link do canal':
      'the portal did not return the channel link',
  'a entrar na conta':
      'logging in to the account',
  'o servidor não respondeu como um painel Xtream':
      'the server did not reply like an Xtream panel',
  'resposta do servidor sem estado de autenticação':
      'server reply without authentication status',
  'autenticação recusada':
      'authentication refused',
  'a pedir os canais':
      'requesting the channels',
  'o servidor não devolveu a lista de canais':
      'the server did not return the channel list',
  'acesso recusado ({0})':
      'access refused ({0})',
  'não encontrado (404)':
      'not found (404)',
  'o painel recusa a ligação (456) — MAC em uso noutro aparelho?':
      'the panel refuses the connection (456) — MAC in use on another device?',
  'erro do servidor ({0})':
      'server error ({0})',
  'o servidor não respondeu a tempo':
      'the server did not reply in time',
  'a resposta do servidor é grande demais':
      'the server reply is too large',
  'falha na ligação segura (certificado ou TLS)':
      'secure connection failed (certificate or TLS)',
  'não foi possível ligar ao servidor':
      'could not connect to the server',
  'a ligação foi cortada pelo servidor':
      'the connection was cut by the server',
  'endereço ou resposta inválidos':
      'invalid address or reply',
  'não foi possível ler o ficheiro':
      'could not read the file',
  'falha inesperada':
      'unexpected failure',
  'Parada antes de acabar.':
      'Stopped before finishing.',
  'Não foi encontrada nenhuma lista.':
      'No list was found.',
  '1 lista nova':
      '1 new list',
  '{0} listas novas':
      '{0} new lists',
  '1 já existia':
      '1 already existed',
  '{0} já existiam':
      '{0} already existed',
  ' Com problemas: {0}':
      ' With problems: {0}',
  'Escolher listas':
      'Choose lists',
  'Portal MAC':
      'MAC portal',
  'Xtream (link)':
      'Xtream (link)',
  'Xtream (servidor e conta)':
      'Xtream (server and account)',
  'Lista M3U':
      'M3U list',
  'Várias (colar)':
      'Several (paste)',
  'Escreve o endereço do portal (por exemplo http://portal.com:8080/c/).':
      'Enter the portal address (for example http://portal.com:8080/c/).',
  'O MAC tem de ter 6 pares, como 00:1A:79:12:34:56.':
      'The MAC must have 6 pairs, like 00:1A:79:12:34:56.',
  'O link tem de ter o utilizador e a palavra-passe (…/get.php?username=…&password=…).':
      'The link must include the username and password (…/get.php?username=…&password=…).',
  'Escreve o endereço do servidor (por exemplo http://servidor.com:8080).':
      'Enter the server address (for example http://server.com:8080).',
  'Escreve o utilizador e a palavra-passe.':
      'Enter the username and password.',
  'Escreve o endereço da lista M3U.':
      'Enter the M3U list address.',
  'Mostrar o grupo':
      'Show the group',
  'Esconder o grupo':
      'Hide the group',
  'Ordem da lista':
      'List order',
  'Ordenar A–Z':
      'Sort A–Z',
  'Ocultar grupos escondidos':
      'Hide hidden groups',
  'Mostrar grupos escondidos ({0})':
      'Show hidden groups ({0})',
  'Vistos há pouco':
      'Recently watched',
  'O último canal visto já não está nesta lista.':
      'The last channel watched is no longer in this list.',
  'Não foi possível guardar ({0}).':
      'Could not save ({0}).',
  'Grupo "{0}" escondido':
      'Group "{0}" hidden',
  'Desfazer':
      'Undo',
  'Não foi possível atualizar: {0}':
      'Could not update: {0}',
  'carregamento cancelado':
      'loading cancelled',
  'A carregar os canais':
      'Loading the channels',
  'A atualizar os canais':
      'Updating the channels',
  'Opções dos canais':
      'Channel options',
  'Mais opções':
      'More options',
  'Ordem: da lista':
      'Order: as in list',
  'Ordem: A–Z':
      'Order: A–Z',
  'Atualizar canais':
      'Update channels',
  'Voltar ao Início':
      'Back to Home',
  'Ainda não foi verificada':
      'Not checked yet',
  'Verificada {0}{1}':
      'Checked {0}{1}',
  'canais de {0}':
      'channels from {0}',
  'Não foi possível abrir a lista: {0}':
      'Could not open the list: {0}',
  'Tentar de novo':
      'Try again',
  'Todos':
      'All',
  'Todos os canais':
      'All channels',
  'Pesquisar grupos':
      'Search groups',
  'Nenhum grupo':
      'No group',
  'Nenhum canal.':
      'No channels.',
  'Tirar dos favoritos':
      'Remove from favourites',
  'Pôr nos favoritos':
      'Add to favourites',
  '{0} está nos favoritos':
      '{0} is in favourites',
  '{0} saiu dos favoritos':
      '{0} left favourites',
  'Escolher a cópia de segurança':
      'Choose the backup',
  'O ficheiro é demasiado grande para ser uma cópia de segurança.':
      'The file is too large to be a backup.',
  'Imagem e som':
      'Picture and sound',
  'Ligação':
      'Connection',
  'Cópia de segurança':
      'Backup',
  'Sobre e licenças':
      'About and licences',
  'Guardado':
      'Saved',
  'Guardado · vale para as próximas listas':
      'Saved · applies to the next lists',
  'Guardado · vale a partir do próximo canal':
      'Saved · applies from the next channel',
  'só no motor mpv':
      'mpv engine only',
  'Cópia guardada em {0}':
      'Backup saved to {0}',
  'Não foi possível exportar: {0}':
      'Could not export: {0}',
  'Cópia importada: {0} em Ver TV, {1} no Gestor{2}{3}.':
      'Backup imported: {0} in Watch TV, {1} in the Manager{2}{3}.',
  '{0} Nada foi alterado.':
      '{0} Nothing was changed.',
  'Não foi possível importar ({0}). Nada foi alterado.':
      'Could not import ({0}). Nothing was changed.',
  'Importar cópia de segurança':
      'Import backup',
  'Cancelar':
      'Cancel',
  'Substituir tudo':
      'Replace everything',
  'Juntar':
      'Add',
  'Tamanho da interface':
      'Interface size',
  'Motor do player':
      'Playback engine',
  'O ExoPlayer é o mais fluido. Se um canal não abrir nele, abre sozinho no mpv.':
      'ExoPlayer is the smoothest. If a channel does not open in it, it opens in mpv on its own.',
  'Modo túnel':
      'Tunnel mode',
  'Só em aparelhos que o suportam. Pode ajudar a fluidez; se a imagem falhar, desliga.':
      'Only on devices that support it. May help smoothness; if the picture fails, turn it off.',
  'Desentrelaçamento':
      'Deinterlacing',
  'Descodificação por hardware':
      'Hardware decoding',
  'Mais leve. Desliga se a imagem falhar.':
      'Lighter. Turn it off if the picture fails.',
  'Ajustar a taxa do ecrã ao canal':
      'Match the screen refresh rate to the channel',
  'Descodificação no Android':
      'Decoding on Android',
  'Direta é a mais leve. Compatível serve se o direto mostrar ecrã preto ou cores erradas.':
      'Direct is the lightest. Compatible helps if live TV shows a black screen or wrong colours.',
  'Formato da imagem':
      'Picture format',
  'Vale para todos os canais':
      'Applies to all channels',
  'Volume ao abrir':
      'Volume on opening',
  'O volume com que cada canal começa.':
      'The volume each channel starts with.',
  'Recuar no direto':
      'Rewind in live TV',
  'Quanto do armazenamento interno se usa, no máximo.':
      'The most internal storage that is used.',
  'Listas ao mesmo tempo':
      'Lists at the same time',
  'Saltar as que falharam há pouco': 'Skip the ones that failed recently',
  '«Atualizar tudo» não repete as que falharam nos últimos 3 dias. As de Ver TV verificam-se sempre.':
      '“Update everything” does not repeat lists that failed in the last 3 days. The ones in Watch TV are always checked.',
  'Parar quando houver': 'Stop when there are',
  'Só com mais de 200 listas. As outras ficam guardadas por verificar.':
      'Only with more than 200 lists. The others are kept, not checked.',
  'Verificar todas': 'Check all',
  '{0} a funcionar': '{0} working',
  'Tempo limite por lista':
      'Time limit per list',
  'Se uma lista não acabar neste tempo, fica inconclusiva e passa à seguinte.':
      'If a list does not finish in this time, it becomes inconclusive and the next one starts.',
  'Tempo por canal':
      'Time per channel',
  'Quanto se espera por cada canal de teste.':
      'How long to wait for each test channel.',
  'Canais de teste':
      'Test channels',
  'A lista funciona se um deles abrir.':
      'The list works if one of them opens.',
  'User-agent':
      'User agent',
  'Opcional: nos pedidos das listas M3U e Xtream (o Stalker mantém o da box MAG).':
      'Optional: used in M3U and Xtream list requests (Stalker keeps the MAG box one).',
  'User-agent personalizado':
      'Custom user agent',
  'Em branco: o do VLC':
      'Blank: VLC\'s',
  'Exportar cópia':
      'Export backup',
  'Importar cópia':
      'Import backup',
  'Novidades':
      'What\'s new',
  'O que mudou em cada versão. Esta é a {0}.':
      'What changed in each version. This is {0}.',
  'Licenças':
      'Licences',
  'O player usa o mpv e o ffmpeg (GPLv3).':
      'The player uses mpv and ffmpeg (GPLv3).',
  'Definições':
      'Settings',
  'Voltar':
      'Back',
  'Funciona':
      'Works',
  'Inconclusiva':
      'Inconclusive',
  'Não funciona':
      'Does not work',
  'Por verificar':
      'Not checked',
  'Mês anterior':
      'Previous month',
  'Mês seguinte':
      'Next month',
  'Escolhe o início e o fim':
      'Choose the start and the end',
  'De':
      'From',
  'Até':
      'To',
  '1.º OK marca o início, 2.º OK marca o fim. Os dias depois de hoje não se escolhem.':
      '1st OK marks the start, 2nd OK marks the end. Days after today cannot be chosen.',
  'Recomeçar':
      'Start over',
  'sair sem mudar':
      'leave without changing',
  'A app já não se fecha sozinha com um leitor de ecrã, ou outro programa de acessibilidade, ligado no Windows.':
      'The app no longer closes by itself when a screen reader, or another accessibility program, is running on Windows.',
  'Os títulos no meio dos canais (como «##### Portugal #####») já não são canais: aparecem como separadores, não abrem o player e não contam no total.':
      'Headings among the channels (such as "##### Portugal #####") are no longer channels: they show as dividers, do not open the player and are not counted in the total.',
  'No Windows, a tecla Esc volta atrás em todos os ecrãs, como o Voltar do comando.':
      'On Windows, the Esc key goes back on every screen, like Back on the remote.',
  '«Continuar a ver» e os vistos só guardam canais que deram imagem.':
      '"Continue watching" and the watched list only keep channels that actually showed a picture.',
  'Ao ver um canal: os botões ficam sempre no mesmo sítio, mesmo num canal que falha, e os avisos passam para o canto de cima.':
      'While watching: the buttons always stay in the same place, even on a channel that fails, and notices move to the top corner.',
  'Na TV: o realce já não fica preso em linhas sem o foco, BAIXO na última linha já não salta para o menu e o ✓ do teclado já não tira o foco do campo.':
      'On TV: the highlight no longer sticks to rows without focus, DOWN on the last row no longer jumps to the menu, and the keyboard ✓ no longer takes focus away from the field.',
  'Gestor: o que se marca em Verificar chega marcado a Exportar, o resumo conta as inconclusivas e, ao juntar uma lista, Enter confirma.':
      'Manager: what you select in Check arrives already selected in Export, the summary counts the inconclusive ones and, when adding a list, Enter confirms.',
  'Sem uma app para escolher ficheiros (acontece em muitas TV), a app explica o que fazer.':
      'Without an app for choosing files (common on many TVs), the app explains what to do.',
  'Os avisos do canto já não tapam os cliques e podem fechar-se, e «verificada há 5 min» avança sem sair do ecrã.':
      'Corner notices no longer block clicks and can be closed, and "checked 5 min ago" moves on without leaving the screen.',
  'Jogos: os resultados aparecem logo atualizados, com a hora de início e o dia certo depois da meia-noite.':
      'Matches: scores show up to date straight away, with the start time and the right day after midnight.',
  '{0} funcionam, {1} não':
      '{0} work, {1} don\'t',
  '1 funciona, {0} não':
      '1 works, {0} don\'t',
  '1 inconclusiva':
      '1 inconclusive',
  '{0} inconclusivas':
      '{0} inconclusive',
  'Verificação terminada':
      'Check finished',
  'Verificação parada':
      'Check stopped',
  'Este aparelho não tem uma app para escolher ficheiros. Instala um gestor de ficheiros e tenta outra vez.':
      'This device has no app for choosing files. Install a file manager and try again.',
  'Nada a decorrer.':
      'Nothing running.',
  'Verificação das listas':
      'List check',
  'Ver detalhe':
      'See details',
  'Parar':
      'Stop',
  '{0} às {1}':
      '{0} at {1}',
  'Nenhuma lista chegou ao fim.':
      'No list finished.',
  'Terminada':
      'Finished',
  'Falhou':
      'Failed',
  'Cancelada':
      'Cancelled',
  'Durou {0}':
      'Took {0}',
  'Funcionam':
      'Working',
  'Inconclusivas':
      'Inconclusive',
  'Não funcionam':
      'Not working',
  'Todas':
      'All',
  'Nenhuma':
      'None',
  'Enviar {0}':
      'Send {0}',
  'Enviar para Ver TV':
      'Send to Watch TV',
  'há {0} min':
      '{0} min ago',
  'há {0} h':
      '{0} h ago',
  'há {0} dias':
      '{0} days ago',
  'O que a verificação quer saber':
      'What the check wants to know',
  'Se cada lista dá mesmo imagem. Não basta o servidor responder: a verificação abre canais de teste e confirma que chega vídeo a sério.':
      'Whether each list really gives a picture. The server answering is not enough: the check opens test channels and confirms that real video arrives.',
  'No fim, cada lista fica num de três estados:':
      'In the end, each list is in one of three statuses:',
  '• Funciona: pelo menos um canal de teste deu imagem.':
      '• Works: at least one test channel gave a picture.',
  '• Não funciona: há uma prova de que a lista não serve (por exemplo, a conta foi recusada, expirou, o endereço já não existe ou os canais de teste não existem nela).':
      '• Does not work: there is proof that the list is no good (for example, the account was refused, expired, the address no longer exists or the test channels do not exist in it).',
  '• Inconclusiva: não deu imagem, mas também não há prova de que esteja morta (o servidor estava lento, cortou a ligação, recusou por excesso de ligações…). Nunca se marca uma lista como "não funciona" só porque demorou.':
      '• Inconclusive: no picture, but no proof that it is dead either (the server was slow, cut the connection, refused because of too many connections…). A list is never marked as "does not work" just because it was slow.',
  '1. O endereço existe?':
      '1. Does the address exist?',
  'Primeiro confirma-se que o nome do servidor existe na internet. Se não existir, a lista não funciona.':
      'First it is confirmed that the server name exists on the internet. If it does not, the list does not work.',
  'Antes de concluir isso, confirma-se que o próprio aparelho tem internet (perguntando por nomes conhecidos) e tenta-se outra vez. Assim, uma falha da tua rede não faz as listas parecerem mortas.':
      'Before concluding that, it is confirmed that the device itself has internet (by asking for well-known names) and it is tried again. That way, a failure of your network does not make the lists look dead.',
  '2. Entrar na lista':
      '2. Logging in to the list',
  'Depois entra-se na lista como um player faria:':
      'Then the check logs in to the list as a player would:',
  '• Portal MAC: liga-se ao portal com o endereço MAC e pede-se a lista de canais.':
      '• MAC portal: it connects to the portal with the MAC address and asks for the channel list.',
  '• Xtream: entra-se com o utilizador e a palavra-passe, vê-se o estado da conta e a validade, e pede-se a lista de canais.':
      '• Xtream: it logs in with the username and password, reads the account status and expiry, and asks for the channel list.',
  'Uma conta recusada, expirada ou bloqueada é prova de que não funciona. Um erro passageiro do servidor deixa a lista inconclusiva.':
      'A refused, expired or blocked account is proof that it does not work. A temporary server error leaves the list inconclusive.',
  'Uma conta sem nenhum canal fica inconclusiva e não se volta a testar logo: daqui a um minuto continuaria sem canais.':
      'An account without any channel is inconclusive and is not tested again right away: a minute later it would still have no channels.',
  '3. Procurar os canais de teste':
      '3. Looking for the test channels',
  'Na lista de canais procuram-se os canais de teste escolhidos nas Definições (RTP 1, SportTV 1, DAZN 1).':
      'The channel list is searched for the test channels chosen in Settings (RTP 1, SportTV 1, DAZN 1).',
  'Os nomes variam muito de lista para lista ("RTP 1", "PT: RTP1 HD", "RTP-1"…), por isso reconhecem-se as várias formas de escrever cada canal, sem confundir com outros parecidos (a RTP 1 não é a RTP Açores nem a RTP Internacional).':
      'Names vary a lot from list to list ("RTP 1", "PT: RTP1 HD", "RTP-1"…), so the different ways of writing each channel are recognised, without mixing them up with similar ones (RTP 1 is not RTP Açores nor RTP Internacional).',
  'Preferem-se as versões portuguesas e, de cada canal, testam-se no máximo três variantes.':
      'Portuguese versions are preferred and, for each channel, at most three variants are tested.',
  'Se um canal de teste não existe na lista, isso conta como prova contra ela.':
      'If a test channel does not exist in the list, that counts as proof against it.',
  '4. Ver se chega imagem':
      '4. Checking that a picture arrives',
  'Para cada variante pede-se o endereço do vídeo e lê-se o início do que o servidor envia.':
      'For each variant the video address is requested and the start of what the server sends is read.',
  'Só conta como imagem se o que chega for mesmo vídeo: uma página de erro, uma mensagem ou uma resposta vazia não contam.':
      'It only counts as a picture if what arrives is really video: an error page, a message or an empty reply do not count.',
  'Se a primeira leitura falhar, espera-se uns segundos e tenta-se uma segunda vez (há servidores que só respondem à segunda).':
      'If the first read fails, it waits a few seconds and tries a second time (some servers only answer the second time).',
  'Assim que um canal de teste dá imagem, a lista funciona. Se algum ainda estava por testar quando o tempo acabou, a lista funciona na mesma.':
      'As soon as a test channel gives a picture, the list works. If one was still to be tested when the time ran out, the list still works.',
  '5. Tempo limite':
      '5. Time limit',
  'Cada leitura de um canal tem um tempo máximo e cada lista tem um tempo máximo no total (os dois ajustam-se nas Definições).':
      'Each channel read has a maximum time and each list has a maximum total time (both are set in Settings).',
  'Se o tempo acabar sem resposta, a lista fica inconclusiva: demorar não prova que esteja morta.':
      'If the time runs out without an answer, the list is inconclusive: being slow does not prove it is dead.',
  '6. Segunda volta para as inconclusivas':
      '6. Second round for the inconclusive ones',
  'Uma lista inconclusiva é testada outra vez, com o dobro do tempo.':
      'An inconclusive list is tested again, with twice the time.',
  'Só se repete quando a resposta pode mudar. A segunda volta aproveita o que a primeira já conseguiu: não volta a pedir a lista de canais e só repete os canais de teste que ficaram em dúvida.':
      'It is only repeated when the answer can change. The second round reuses what the first one got: it does not ask for the channel list again and only repeats the test channels that were in doubt.',
  'Se o servidor recusou por excesso de ligações, espera-se um pouco antes de tentar outra vez.':
      'If the server refused because of too many connections, it waits a little before trying again.',
  'A segunda volta fica para quando já não há listas à espera da primeira e o servidor dessa lista está livre.':
      'The second round waits until no lists are left for the first one and that list\'s server is free.',
  'Se na segunda volta o tempo voltar a acabar, fica o resultado da primeira.':
      'If the time runs out again in the second round, the result of the first one stays.',
  'Respeito pelos servidores':
      'Respect for the servers',
  'Verificam-se várias listas ao mesmo tempo (quantas, escolhe-se nas Definições), mas com cuidado para não sobrecarregar ninguém:':
      'Several lists are checked at the same time (how many is chosen in Settings), but carefully, so as not to overload anyone:',
  '• cada servidor recebe um pedido de cada vez, com um pequeno intervalo entre pedidos;':
      '• each server gets one request at a time, with a short pause between requests;',
  '• o mesmo endereço MAC nunca é usado por duas verificações ao mesmo tempo;':
      '• the same MAC address is never used by two checks at the same time;',
  '• dá-se preferência a listas de servidores que não estejam já a ser testados;':
      '• lists from servers that are not already being tested are preferred;',
  '• se um servidor pedir para abrandar, a verificação espera.':
      '• if a server asks to slow down, the check waits.',
  'As que funcionaram da última vez vão à frente, depois as que nunca foram verificadas, as inconclusivas e, no fim, as que não funcionavam.':
      'Lists that worked last time go first, then the ones never checked, the inconclusive ones and, last, the ones that did not work.',
  'Em «Atualizar tudo», as publicadas há menos tempo vão primeiro, e verifica-se uma de cada servidor antes de repetir.':
      'In “Update everything”, the most recently published go first, and one from each server is checked before repeating.',
  'Com muitas listas': 'With many lists',
  'As que falharam nos últimos 3 dias não se repetem (as de Ver TV verificam-se sempre).':
      'Lists that failed in the last 3 days are not repeated (the ones in Watch TV are always checked).',
  'Com mais de 200 listas, a verificação pára quando já houver 100 a funcionar. As outras ficam guardadas e podes verificá-las quando quiseres.':
      'With more than 200 lists, checking stops once 100 are working. The others are kept and you can check them whenever you like.',
  'As duas coisas mudam-se em «Como verificar».': 'Both can be changed in “How to check”.',
  'Parar e o relatório':
      'Stopping and the report',
  'Podes sair do ecrã: a verificação continua sozinha.':
      'You can leave the screen: the check carries on by itself.',
  'Ao parar, as listas que já chegaram ao fim ficam com o resultado guardado e aparecem no relatório. As que estavam na fila ou a meio ficam como estavam.':
      'When stopping, the lists that already finished keep their saved result and appear in the report. The ones that were queued or halfway stay as they were.',
  'Como é feita a verificação':
      'How the check works',
  'Verificar':
      'Check',
  'Enviar':
      'Send',
  'Já não há listas para enviar.':
      'There are no more lists to send.',
  'Enviar {0} para Ver TV':
      'Send {0} to Watch TV',
  'Não foi possível enviar ({0}). As listas de Ver TV não mudaram.':
      'Could not send ({0}). The Watch TV lists did not change.',
  'Ir para Ver TV':
      'Go to Watch TV',
  'Remover':
      'Remove',
  'ações':
      'actions',
  'por verificar':
      'not checked',
  'Em Ver TV':
      'In Watch TV',
  'Não foi possível abrir os ficheiros: {0}':
      'Could not open the files: {0}',
  'Ainda não há listas em Ver TV.':
      'There are no lists in Watch TV yet.',
  'Limpar':
      'Clear',
  'De Ver TV':
      'From Watch TV',
  'Ainda não há listas em Ver TV':
      'There are no lists in Watch TV yet',
  'Endereço do portal':
      'Portal address',
  'Endereço MAC':
      'MAC address',
  'Link Xtream':
      'Xtream link',
  'Servidor':
      'Server',
  'Utilizador':
      'Username',
  'Palavra-passe':
      'Password',
  'Endereço da lista':
      'List address',
  'faltam cerca de {0} s':
      'about {0} s left',
  'faltam cerca de {0} min':
      'about {0} min left',
  'A testar canal {0} de {1}':
      'Testing channel {0} of {1}',
  'não funcionam':
      'do not work',
  'Pede a lista de canais outra vez ao servidor':
      'Asks the server for the channel list again',
  'Verificar agora':
      'Check now',
  'Testa 3 canais · cerca de 20 s':
      'Tests 3 channels · about 20 s',
  'Editar lista':
      'Edit list',
  'Nome, endereço, MAC ou utilizador':
      'Name, address, MAC or username',
  'Pôr nas favoritas':
      'Add to favourites',
  'Fica à mão no filtro «Favoritas»':
      'Kept at hand in the «Favourites» filter',
  'Copiar link':
      'Copy link',
  'Só no Windows · leva os dados de acesso':
      'Windows only · carries the access details',
  'Enviar para o Gestor':
      'Send to the Manager',
  'Para verificar ou exportar com as outras':
      'To check or export with the others',
  'Remover lista':
      'Remove list',
  'Pede confirmação · os favoritos desta lista saem':
      'Asks for confirmation · this list\'s favourites are removed',
  'Tirar das favoritas':
      'Remove from favourites',
  'Deixa de aparecer no filtro «Favoritas»':
      'No longer appears in the «Favourites» filter',
  'Indica o endereço':
      'Enter the address',
  'O endereço tem de começar por http:// ou https://':
      'The address must start with http:// or https://',
  'MAC inválido (ex.: 00:1A:79:00:00:01)':
      'Invalid MAC (e.g. 00:1A:79:00:00:01)',
  'Indica o utilizador (ou apaga a password)':
      'Enter the username (or delete the password)',
  'Indica a password (ou apaga o utilizador)':
      'Enter the password (or delete the username)',
  'Remover lista?':
      'Remove list?',
  'Lista guardada.':
      'List saved.',
  'Lista guardada. Os canais vão ser pedidos de novo ao abrir.':
      'List saved. The channels will be requested again when it opens.',
  'Não foi guardada: {0}.':
      'Not saved: {0}.',
  'Não foi possível guardar a lista.':
      'Could not save the list.',
  'Nome (opcional)':
      'Name (optional)',
  'Endereço':
      'Address',
  'Utilizador (Xtream)':
      'Username (Xtream)',
  'Password (Xtream)':
      'Password (Xtream)',
  'Com MAC é Stalker; com utilizador e password é Xtream; só o endereço é M3U.':
      'With a MAC it is Stalker; with username and password it is Xtream; just the address is M3U.',
  'Guardar':
      'Save',
  'Ordenar as listas':
      'Sort the lists',
  'As favoritas ficam sempre à frente.':
      'Favourites always stay in front.',
  'Canal {0}':
      'Channel {0}',
  'Continuar a ver {0}, {1}':
      'Continue watching {0}, {1}',
  'Ver':
      'Watch',
  'Continuar a ver':
      'Continue watching',
  'Favorita':
      'Favourite',
  'Opções da lista':
      'List options',
  'verificada agora':
      'checked just now',
  'verificada há {0} min':
      'checked {0} min ago',
  'verificada há {0} h':
      'checked {0} h ago',
  'verificada há {0} {1}':
      'checked {0} {1} ago',
  'verificada em {0}/{1}/{2}':
      'checked on {0}/{1}/{2}',
  'Favoritas':
      'Favourites',
  'Link copiado':
      'Link copied',
  'Enviada para o Gestor':
      'Sent to the Manager',
  'Já estava no Gestor':
      'Already in the Manager',
  'A atualizar os canais de {0}…':
      'Updating the channels of {0}…',
  'Canais de {0} atualizados · {1}':
      'Channels of {0} updated · {1}',
  'Não foi possível atualizar {0}: {1}':
      'Could not update {0}: {1}',
  'Novidades da versão {0}':
      'What\'s new in version {0}',
  'Ver todas':
      'See all',
  'Versão {0}':
      'Version {0}',
  'Posição':
      'Position',
  'Esquerda e direita: {0} s para trás ou para a frente':
      'Left and right: {0} s back or forward',
  'Abrir em modo compatível':
      'Open in compatible mode',
  'Canal visto antes':
      'Previously watched channel',
  'Voltar à lista':
      'Back to the list',
  'Direta (recomendada)':
      'Direct (recommended)',
  'Compatível':
      'Compatible',
  'O aparelho perde imagens com o desentrelaçamento por campo: volta a descodificação Direta':
      'The device drops frames with per-field deinterlacing: back to Direct decoding',
  'Modo compatível ativado para desentrelaçar este canal':
      'Compatible mode turned on to deinterlace this channel',
  'Ligar o som':
      'Unmute',
  'Silêncio':
      'Mute',
  '{0} · em direto':
      '{0} · live',
  '{0} › {1} · em direto':
      '{0} › {1} · live',
  'Velocidade':
      'Speed',
  'Voltar ao direto':
      'Back to live',
  'Canal anterior':
      'Previous channel',
  'Recuar 10 s':
      'Back 10 s',
  'Pausa':
      'Pause',
  'Reproduzir':
      'Play',
  'Avançar 10 s':
      'Forward 10 s',
  'Canal seguinte':
      'Next channel',
  'Ecrã inteiro (F11)':
      'Full screen (F11)',
  'Em direto':
      'Live',
  'Limpa as linhas dos canais entrelaçados (1080i/576i/480i). Por campo, quando o aparelho o permite: até 50 imagens/s (60 nos 480i); senão às imagens/s do canal.':
      'Cleans the lines of interlaced channels (1080i/576i/480i). Per field, when the device allows it: up to 50 frames/s (60 for 480i); otherwise at the channel\'s frames/s.',
  'ligado (bwdif, por campo)':
      'on (bwdif, per field)',
  'ligado (d3d11vpp, por campo)':
      'on (d3d11vpp, per field)',
  'ligado (shader do player)':
      'on (player shader)',
  'à espera da imagem':
      'waiting for the picture',
  'desligado (imagem progressiva)':
      'off (progressive picture)',
  'indisponível neste aparelho':
      'not available on this device',
  'descodificação (imagens perdidas no descodificador)':
      'decoding (frames dropped in the decoder)',
  'ecrã (imagens perdidas na saída / 50 fps num ecrã a 60 Hz)':
      'screen (frames dropped at the output / 50 fps on a 60 Hz screen)',
  'Descodificação':
      'Decoding',
  'Resolução':
      'Resolution',
  'Imagens/s (canal · medido)':
      'Frames/s (channel · measured)',
  'Ecrã (Hz)':
      'Screen (Hz)',
  'Perdidas (saída · descodificador)':
      'Dropped (output · decoder)',
  'Estado do buffer':
      'Buffer status',
  'Débito do vídeo':
      'Video bitrate',
  'À espera da rede':
      'Waiting for the network',
  'não':
      'no',
  ' (em túnel as perdidas não são contadas)':
      ' (in tunnel mode dropped frames are not counted)',
  'Descodificador':
      'Decoder',
  'Imagens/s':
      'Frames/s',
  'Imagens (perdidas · mostradas)':
      'Frames (dropped · shown)',
  'pedido, mas não ficou ativo':
      'requested, but did not become active',
  ' (só a interface por cima do vídeo)':
      ' (only the interface over the video)',
  'Imagens desenhadas/s (interface)':
      'Frames drawn/s (interface)',
  'Tempo de desenho':
      'Draw time',
  'Estatísticas':
      'Statistics',
  'Veredicto: {0}':
      'Verdict: {0}',
  'Português':
      'Portuguese',
  'Inglês':
      'English',
  'Espanhol':
      'Spanish',
  'Francês':
      'French',
  'Alemão':
      'German',
  'Italiano':
      'Italian',
  'Faixa {0}':
      'Track {0}',
  'Automática':
      'Automatic',
  'Desligadas':
      'Off',
  'o ExoPlayer não está disponível neste aparelho':
      'ExoPlayer is not available on this device',
  'o ExoPlayer recusou o pedido':
      'ExoPlayer refused the request',
  'o player foi aberto noutro ecrã':
      'the player was opened on another screen',
  'o ExoPlayer não conseguiu tocar o canal':
      'ExoPlayer could not play the channel',
  'Ajustes rápidos':
      'Quick settings',
  'Áudio e legendas: só este canal · o resto vale para todos':
      'Audio and subtitles: this channel only · the rest applies to all',
  'o canal não abriu':
      'the channel did not open',
  'o canal não abriu ({0})':
      'the channel did not open ({0})',
  'Este canal abriu com o motor mpv':
      'This channel opened with the mpv engine',
  'Não há mais para recuar':
      'Nothing more to rewind',
  'Já está em direto':
      'Already live',
  'Já está no fim do buffer':
      'Already at the end of the buffer',
  'nada pedido (já certo ou nenhum modo serve)':
      'nothing requested (already right or no mode fits)',
  'sem salto':
      'no jump',
  'Modo compatível ativado para este canal':
      'Compatible mode turned on for this channel',
  'Não há o canal {0} nesta lista':
      'There is no channel {0} in this list',
  'desligado (imagem reduzida no ecrã)':
      'off (picture reduced on screen)',
  'Este aparelho não permite o desentrelaçamento do player':
      'This device does not allow the player\'s deinterlacing',
  'Em todas as imagens, também nas que parecem progressivas':
      'On every frame, including those that look progressive',
  'Só nas imagens entrelaçadas (1080i/576i/480i)':
      'Only on interlaced frames (1080i/576i/480i)',
  'Por campo (50 imagens/s; 60 nos 480i); na descodificação Direta um direto entrelaçado reabre em Compatível':
      'Per field (50 frames/s; 60 for 480i); with Direct decoding an interlaced live channel reopens in Compatible',
  'Por campo (50 imagens/s; 60 nos 480i), {0}':
      'Per field (50 frames/s; 60 for 480i), {0}',
  'Em todas as imagens; limpa as linhas sem dobrar as imagens/s':
      'On every frame; cleans the lines without doubling the frames/s',
  'Só nas imagens entrelaçadas (1080i/576i/480i); limpa as linhas sem dobrar as imagens/s':
      'Only on interlaced frames (1080i/576i/480i); cleans the lines without doubling the frames/s',
  'Formato de imagem':
      'Picture format',
  'Qualidade / faixa de vídeo':
      'Quality / video track',
  'Este canal só tem uma':
      'This channel only has one',
  'Faixa de áudio':
      'Audio track',
  'Legendas':
      'Subtitles',
  'Este canal não tem legendas':
      'This channel has no subtitles',
  'Atraso do áudio':
      'Audio delay',
  'Positivo: o som chega mais tarde':
      'Positive: the sound arrives later',
  'Software (sem hardware)':
      'Software (no hardware)',
  'Este canal está em {0} (sem imagem na direta, ou entrelaçado)':
      'This channel is in {0} (no picture in Direct, or interlaced)',
  'Compatível: para imagem preta ou cores erradas':
      'Compatible: for a black picture or wrong colours',
  'Desligue se a imagem aparecer com defeitos':
      'Turn off if the picture shows defects',
  '50 Hz nos canais a 50 imagens/s (sem saltos)':
      '50 Hz on channels at 50 frames/s (no stutter)',
  'Informação do stream':
      'Stream information',
  'Esconder':
      'Hide',
  'Mostrar':
      'Show',
  'Resolução, codec, débito e buffer':
      'Resolution, codec, bitrate and buffer',
  'Modo de descodificação':
      'Decoding mode',
  'Saída · hwdec pedido':
      'Output · hwdec requested',
  'Motor':
      'Engine',
  'Linhas no ecrã · do vídeo':
      'Lines on screen · of the video',
  'Taxa do ecrã pedida':
      'Requested screen rate',
  'o canal não começou a tempo (sem imagem em {0} s)':
      'the channel did not start in time (no picture in {0} s)',
  'Ver TV':
      'Watch TV',
  'Gestor':
      'Manager',
  'Verificação parada. Nenhuma lista chegou ao fim.':
      'Check stopped. No list finished.',
  'hoje às {0}':
      'today at {0}',
  'ontem às {0}':
      'yesterday at {0}',
  'até {0}/{1}/{2}':
      'until {0}/{1}/{2}',
  'as favoritas':
      'favourites',
  'as que funcionam':
      'working ones',
  'as inconclusivas':
      'inconclusive ones',
  'Ver TV fica só com estas.':
      'Watch TV keeps only these.',
  'Ver TV fica com estas e com {0}.':
      'Watch TV keeps these and {0}.',
  'As que funcionam':
      'Working ones',
  'As inconclusivas':
      'Inconclusive ones',
  'Adicionar às listas de Ver TV':
      'Add to the Watch TV lists',
  'As que já lá estão ficam. Repetidas não se duplicam.':
      'The ones already there stay. Repeated ones are not duplicated.',
  'Substituir as listas de Ver TV':
      'Replace the Watch TV lists',
  'Das listas que já estão em Ver TV, manter:':
      'Of the lists already in Watch TV, keep:',
  'Para o sfvip player':
      'For sfvip player',
  'Ficheiros .ini num zip':
      '.ini files in a zip',
  'Para o Stalker Portal Player':
      'For Stalker Portal Player',
  'O ficheiro leva os dados de acesso das listas. Guarda-o num sítio seguro.':
      'The file carries the lists\' access details. Keep it somewhere safe.',
  'Escolher onde guardar':
      'Choose where to save',
  'credenciais ou acesso recusados (401)':
      'credentials or access refused (401)',
  'acesso proibido (403)':
      'access forbidden (403)',
  'servidor a limitar pedidos (429)':
      'server limiting requests (429)',
  'o painel recusa todos os canais (456) — MAC em uso noutro aparelho?':
      'the panel refuses all channels (456) — MAC in use on another device?',
  'servidor recusou temporariamente (458)':
      'server refused temporarily (458)',
  'limite de ligações simultâneas atingido (459)':
      'simultaneous connection limit reached (459)',
  'servidor recusou temporariamente (461)':
      'server refused temporarily (461)',
  'tempo esgotado':
      'timed out',
  'resposta grande demais (mais de {0} MB)':
      'reply too large (more than {0} MB)',
  'o servidor recusou a ligação': 'the server refused the connection',
  'ligação cortada pelo servidor':
      'connection cut by the server',
  'na fila':
      'queued',
  'inconclusiva: à espera da 2.ª volta':
      'inconclusive: waiting for the 2nd round',
  'a começar':
      'starting',
  'inconclusiva: a testar outra vez':
      'inconclusive: testing again',
  'sem rede (o DNS não confirmou o endereço)':
      'no network (DNS did not confirm the address)',
  'DNS sem resposta':
      'DNS no reply',
  'DNS: {0} não existe':
      'DNS: {0} does not exist',
  'tempo esgotado (limite de {0}s por {1})':
      'timed out (limit of {0}s per {1})',
  'a usar os canais lidos na 1.ª volta':
      'using the channels read in the 1st round',
  'não foi possível listar os canais (a API respondeu {0})':
      'could not list the channels (the API replied {0})',
  'lista vazia ou inválida':
      'empty or invalid list',
  'conta sem canais':
      'account without channels',
  '{0} não encontrada (lista de canais incompleta)':
      '{0} not found (incomplete channel list)',
  '{0} não existe na {1}':
      '{0} does not exist in the {1}',
  'limite de ligações atingido ({0}) — {1}':
      'connection limit reached ({0}) — {1}',
  'o link do canal falhou: {0}':
      'the channel link failed: {0}',
  'playlist sem entradas':
      'playlist without entries',
  'playlist HLS com demasiados níveis':
      'HLS playlist with too many levels',
  'stream recusado apesar de conta ativa ({0}) — possível limite de ligações':
      'stream refused despite an active account ({0}) — possible connection limit',
  'resposta vazia ou curta demais':
      'empty or too short reply',
  'resposta não é vídeo':
      'reply is not video',
  'vídeo recebido':
      'video received',
  'Favoritos · {0}':
      'Favourites · {0}',
  'Ordenar: {0}':
      'Sort: {0}',
  'Listas · {0}':
      'Lists · {0}',
  'Nenhuma lista com este filtro.':
      'No list with this filter.',
  'Ainda não há listas para ver':
      'No lists to watch yet',
  'As que funcionam aparecem aqui':
      'The working ones appear here',
  'Ir para o Gestor':
      'Go to the Manager',
  'opções da lista':
      'list options',
  'de Ver TV':
      'Watch TV',
  'do Gestor':
      'Manager',
  'em {0}':
      'on {0}',
  'entre {0} e {1}':
      'between {0} and {1}',
  'a descarregar a lista':
      'downloading the list',
  'sem resposta':
      'no reply',
  'conta {0}':
      'account {0}',
  'Não foi encontrada nenhuma lista no texto.':
      'No list was found in the text.',
  '1 canal':
      '1 channel',
  '{0} canais':
      '{0} channels',
  'da lista':
      'as in list',
  'em ':
      'on ',
  '{0} de {1}':
      '{0} of {1}',
  ', mais as definições':
      ', plus the settings',
  ' Na descodificação Direta, um direto entrelaçado reabre em Compatível.':
      ' With Direct decoding, an interlaced live channel reopens in Compatible.',
  'Continuar já':
      'Continue now',
  '1 lista':
      '1 list',
  '{0} listas':
      '{0} lists',
  ' {0} sem MAC (Xtream/M3U) ficaram de fora.':
      ' {0} without MAC (Xtream/M3U) were left out.',
  'ontem':
      'yesterday',
  '{0} de {1} verificadas':
      '{0} of {1} checked',
  'dia':
      'day',
  'dias':
      'days',
  'A verificar {0}…':
      'Checking {0}…',
  'ligado (bwdif, a medir)':
      'on (bwdif, measuring)',
  'ligado (d3d11vpp, a medir)':
      'on (d3d11vpp, measuring)',
  'desligado':
      'off',
  'sim':
      'yes',
  'ativo':
      'active',
  'a medir…':
      'measuring…',
  'em todas as imagens':
      'on every frame',
  'só nas imagens entrelaçadas':
      'only on interlaced frames',
  'lista':
      'list',
  'listas':
      'lists',
  'nova':
      'new',
  'novas':
      'new',
  'atualizada':
      'updated',
  'atualizadas':
      'updated',
  'removida':
      'removed',
  'removidas':
      'removed',
  '1 lista enviada para Ver TV':
      '1 list sent to Watch TV',
  '{0} listas enviadas para Ver TV':
      '{0} lists sent to Watch TV',
  'já lá estavam iguais':
      'they were already there, unchanged',
  ' · {0} ainda a verificar':
      ' · {0} still being checked',
  '★ Favoritos':
      '★ Favourites',
  'Favoritos':
      'Favourites',
  'Canais':
      'Channels',
  'OK mantido':
      'OK held',
  'pesquisa':
      'search',
  'abrir':
      'open',
  'limpar':
      'clear',
  'ver':
      'watch',
  'favorito':
      'favourite',
  'grupos':
      'groups',
  'ir para o canal':
      'go to channel',
  'opções dos canais':
      'channel options',
  'marcar':
      'mark',
  'Idioma · Language':
      'Language',
  'Os textos de todos os ecrãs mudam logo.':
      'The text on every screen changes right away.',
  '{0} (sistema)':
      '{0} (system)',
  'Menos':
      'Less',
  'Mais':
      'More',
  'Parada':
      'Stopped',
  'Sem grupo':
      'No group',
  'Definições › Idioma · Language: a app pode ficar em inglês (English). Muda logo, sem reiniciar.':
      'Settings › Language: the app can be in English. It changes right away, without restarting.',
  'Ao ver um canal: ao carregar em OK na barra do volume, ela dá um pulo e mostra as setas ‹ › enquanto se ajusta.':
      'While watching a channel: pressing OK on the volume bar makes it pulse and shows the ‹ › arrows while you adjust it.',
  '{0} encontradas':
      '{0} found',
  'a procurar':
      'searching',
  '{0} a decorrer · {1} terminadas':
      '{0} running · {1} finished',
  'abriu {0}':
      'opened {0}',
  'a API respondeu {0}':
      'the API replied {0}',
  'A ligar…':
      'Connecting…',
  'Em inglês: o progresso da verificação («Testing channel 2 of 3») e o das páginas ao carregar um portal voltam a aparecer, e as últimas frases que ficavam em português foram traduzidas.':
      'In English: the check progress ("Testing channel 2 of 3") and the page progress when loading a portal show again, and the last sentences still in Portuguese were translated.',
  'No telemóvel: as barras do volume e o deslize na lateral do ecrã mudam o volume do sistema e acompanham as teclas do telefone. Saiu a opção «Volume inicial do sistema».':
      'On phones: the volume bars and the swipe on the side of the screen change the system volume and follow the phone\'s keys. The "Initial system volume" option was removed.',
  'Novidades: cada versão mostra a data em que saiu.':
      'What\'s new: each version shows the date it was released.',
  'No telemóvel: o motor do player passa a ser o mpv por omissão.':
      'On phones: the player engine is now mpv by default.',
  'No telemóvel: ao exportar (Accounts.json ou a cópia de segurança) escolhe-se a pasta onde gravar.':
      'On phones: when exporting (Accounts.json or the backup) you choose the folder to save to.',
  'Ao desinstalar, a app já não deixa as listas nem o «Continuar a ver» numa cópia de segurança do Android.':
      'When uninstalled, the app no longer leaves the lists or "Continue watching" in an Android backup.',
  // o guia (EPG) em Ver TV
  'falta 1 min':
      '1 min left',
  'faltam {0} min':
      '{0} min left',
  'falta {0} h {1}':
      '{0} h {1} left',
  'Canal {0} · {1}':
      'Channel {0} · {1}',
  'Nos favoritos':
      'In favourites',
  'Esta lista não tem programação.':
      'This list has no TV guide.',
  'A carregar a programação…':
      'Loading the TV guide…',
  'Sem programação disponível.':
      'No TV guide available.',
  'Agora':
      'Now',
  'A seguir':
      'Next',
  'A carregar a programação: a pesquisa pelo programa ainda não está completa.':
      'Loading the TV guide: searching by programme is not complete yet.',
  'Esta lista não tem a programação de todos os canais: a pesquisa é só pelo nome.':
      'This list has no TV guide for all channels: search is by name only.',
  'A dar: {0}':
      'On now: {0}',
  'A seguir: {0}':
      'Next: {0}',
  'Agora: {0}':
      'Now: {0}',
  'A programação de todos os canais ficou por descarregar (dados móveis): a pesquisa é só pelo nome.':
      'The TV guide for all channels was not downloaded (mobile data): search is by name only.',
  'Ver TV: programação (EPG) nas listas Xtream e nos portais MAC. Na TV e no computador, uma coluna à direita mostra o canal com o foco, o programa a dar (com o progresso e a descrição) e os seguintes.':
      'Watch TV: TV guide (EPG) for Xtream lists and MAC portals. On TV and computer, a column on the right shows the focused channel, the programme on now (with progress and description) and the next ones.',
  'Ver TV: a pesquisa também encontra os canais pelo programa a dar ou pelo seguinte.':
      'Watch TV: search also finds channels by the programme on now or the next one.',
  'No telemóvel: «Agora: …» por baixo de cada canal; o toque longo abre os detalhes, com «Ver» e os favoritos.':
      'On phones: "Now: …" under each channel; a long press opens the details, with "Watch" and favourites.',
  'No telemóvel: Definições › Ligação › «Poupar dados móveis». Com dados móveis, a app pergunta antes de descarregar a programação, carregar canais ou verificar listas.':
      'On phones: Settings › Connection › "Save mobile data". On mobile data, the app asks before downloading the TV guide, loading channels or checking lists.',
  // poupar dados móveis
  'Poupar dados móveis':
      'Save mobile data',
  'Estás a usar dados móveis':
      'You are on mobile data',
  'Estás numa rede limitada':
      'You are on a metered network',
  'Descarregar a programação de todos os canais desta lista? Pode gastar dezenas de MB. Sem ela, a programação de um canal só é pedida quando o escolhes (poucos dados), e a pesquisa é só pelo nome.':
      'Download the TV guide for all channels in this list? It can use tens of MB. Without it, a channel\'s guide is only fetched when you pick it (little data), and search is by name only.',
  'Descarregar':
      'Download',
  'Carregar os canais desta lista do servidor? Uma lista grande pode gastar vários MB.':
      'Load this list\'s channels from the server? A large list can use several MB.',
  'Carregar':
      'Load',
  'Verificar a lista? Descarrega os canais dela e testa alguns: pode gastar vários MB.':
      'Check the list? It downloads its channels and tests some: it can use several MB.',
  'Verificar {0} listas? Cada uma descarrega os canais e testa alguns: pode gastar muitos MB.':
      'Check {0} lists? Each one downloads its channels and tests some: it can use many MB.',
  'Agora não':
      'Not now',
  'carregamento adiado para poupar dados móveis':
      'loading postponed to save mobile data',
  // o stbstalker não existe na edição de partilha (nem as traduções dele)
  'Ver TV: «A seguir» já não repete um programa que está dentro do que está a dar.':
      'Watch TV: "Next" no longer repeats a programme that sits inside the one on now.',
  'Os sites com certificados da nova raiz da GoDaddy (de 2025) já não dão «falha na ligação segura» no Windows nem em aparelhos Android antigos.':
      'Sites with certificates from the new GoDaddy root (2025) no longer give "secure connection failed" on Windows or older Android devices.',
  'Novo visual: azul profundo, cartões e painéis escuros e azul elétrico, com um fundo de faixas de luz.':
      'New look: deep blue, dark cards and panels and electric blue, with a background of light bands.',
  'O foco do comando tem agora uma mira: quatro cantos que se fecham sobre o que está escolhido.':
      'Remote focus now has a viewfinder: four corners that close in on what is selected.',
  'Animações mais suaves ao mudar de ecrã e de foco (desligadas com «reduzir movimento»).':
      'Smoother animations when changing screen and focus (off with "reduce motion").',
  'Barra lateral mais estreita, só com os ícones: sobra mais espaço para as listas e os canais.':
      'Narrower sidebar with icons only: more room for lists and channels.',
  'Ver TV: o programa a dar num painel próprio, com o ponto do direto a pulsar.':
      'Watch TV: the programme on now in its own panel, with a pulsing live dot.',
  'Ver TV na TV: numa lista enorme, o cabeçalho dos canais já não sai do ecrã enquanto se ordena.':
      'Watch TV on TV: in a huge list, the channels header no longer overflows while sorting.',
  'Letra nova em toda a app: Inter no texto e Space Grotesk nos títulos e nos números grandes.':
      'New typeface across the app: Inter for text and Space Grotesk for titles and big numbers.',
  'Gestor: ao mudar de passo, o conteúdo já não salta (a barra de cima tem sempre a mesma altura).':
      'Manager: content no longer jumps when changing step (the top bar always has the same height).',
  'Apagar as estatísticas?':
      'Delete the statistics?',
  'O tempo de visualização guardado neste aparelho é apagado. Não se pode desfazer.':
      'The watch time saved on this device is deleted. This cannot be undone.',
  'Estatísticas apagadas':
      'Statistics deleted',
  'Contar o tempo de visualização':
      'Count watch time',
  'Para as estatísticas do Início (horas vistas, canais mais vistos). Ficam só neste aparelho.':
      'For the Home statistics (hours watched, most watched channels). They stay on this device only.',
  'Apagar as estatísticas':
      'Delete the statistics',
  'Esquece todo o tempo de visualização guardado.':
      'Forgets all saved watch time.',
  'Seg':
      'Mon',
  'Ter':
      'Tue',
  'Qua':
      'Wed',
  'Qui':
      'Thu',
  'Sex':
      'Fri',
  'Sáb':
      'Sat',
  'Dom':
      'Sun',
  'Primeira semana com dados':
      'First week with data',
  'Igual à semana anterior':
      'Same as the previous week',
  '{0} que na semana anterior':
      '{0} vs. the previous week',
  'A tua semana':
      'Your week',
  'A tua semana: {0}. Abrir as estatísticas':
      'Your week: {0}. Open the statistics',
  'Ainda não há tempo de visualização. As estatísticas aparecem aqui depois de veres canais.':
      'No watch time yet. Statistics appear here after you watch channels.',
  'Esta semana':
      'This week',
  'Últimos 30 dias':
      'Last 30 days',
  '{0} canais diferentes':
      '{0} different channels',
  'Dias seguidos':
      'Days in a row',
  'com pelo menos {0} vistos':
      'with at least {0} watched',
  'Canais mais vistos · 30 dias':
      'Most watched channels · 30 days',
  'Listas mais usadas · 30 dias':
      'Most used lists · 30 days',
  'Por dia da semana · 30 dias':
      'By day of the week · 30 days',
  'Por hora do dia · 30 dias':
      'By hour of the day · 30 days',
  'Apagar':
      'Delete',
  'Ver TV: «A tua semana» mostra as horas vistas, um gráfico dos últimos 7 dias e os canais mais vistos; abre as Estatísticas completas (30 dias, por dia da semana e por hora).':
      'Watch TV: "Your week" shows hours watched, a chart of the last 7 days and the most watched channels; it opens the full Statistics (30 days, by day of the week and by hour).',
  'O tempo de visualização fica só neste aparelho e conta só a reprodução a sério. Desliga-se ou apaga-se em Definições › Imagem e som.':
      'Watch time stays on this device only and counts only real playback. Turn it off or delete it in Settings › Picture and sound.',
  '«Continuar a ver» mostra o programa a dar e o progresso dele.':
      '"Continue watching" shows the programme on now and its progress.',
  'Início mais limpo: o estado das listas mais discreto, os filtros com a contagem e os favoritos com o logótipo do canal.':
      'Cleaner Home: subtler list status, filters with counts and favourites with the channel logo.',
  'canais':
      'channels',
  '«Continuar a ver» mais arrumado: a lista, o número e o grupo do canal em etiquetas, e o programa a dar num bloco à parte com «faltam n min» e o progresso.':
      '«Continue watching» is tidier: the list, channel number and group as tags, and the programme on now in its own block with the time left and progress.',
  'Os cartões das listas mostram o tipo, os canais e os grupos em etiquetas, e o servidor numa linha própria.':
      'List cards show the type, channels and groups as tags, with the server on its own line.',
  'Ver TV: a programação de um canal só se pede com o foco parado nele 0,7 s (a descer depressa não se pede nada).':
      'Watch TV: a channel’s programme is only requested after the focus rests on it for 0.7 s (scrolling fast requests nothing).',
  'Ver TV: menos texto cortado. Nos cartões das listas o tipo vai ao lado do servidor e as contagens aparecem inteiras; o «Continuar a ver» é mais largo e os favoritos mostram o nome do canal em até 2 linhas.':
      'Watch TV: less cut-off text. On list cards the type sits next to the server and the counts show in full; «Continue watching» is wider and favourites show the channel name on up to 2 lines.',
  '‹ Importar':
      '‹ Import',
  // listas de um site e do Telegram (nas duas edições; os sites e canais por omissão só na completa)
  'A página não tem listas (Xtream, M3U ou portal MAC) no texto.':
      'The page has no lists (Xtream, M3U or MAC portal) in its text.',
  'Os posts do período não têm listas (Xtream, M3U ou portal MAC) no texto.':
      'The posts in that period have no lists (Xtream, M3U or MAC portal) in their text.',
  'Endereço do site':
      'Site address',
  'Remover o canal':
      'Remove the channel',
  'Juntar um canal':
      'Add a channel',
  'Nenhuma mensagem publicada {0}.':
      'No message published {0}.',
  'Gestor › Importar › Listas do Telegram: os canais ficam guardados, com favoritos (primeiro na lista) e «Todos os favoritos», que procura em todos de uma vez.':
      'Manager › Import › Telegram lists: channels are saved, with favourites (first in the list) and "All favourites", which searches them all at once.',
  'Nenhuma das {0} fontes funcionou':
      'None of the {0} sources worked',
  '{0} não respondeu; a tentar {1}, também na lista {2}…':
      '{0} did not respond; trying {1}, also on list {2}…',
  '{0} não respondeu na lista {1}; a tentar a lista {2}…':
      '{0} did not respond on list {1}; trying list {2}…',
  'Onde ver: {0}':
      'Where to watch: {0}',
  'Nenhuma das tuas listas tem este canal':
      'None of your lists has this channel',
  '{0} listas ainda sem canais guardados':
      '{0} lists still without saved channels',
  'Funcionou da última vez':
      'Worked last time',
  'Este não é o canal':
      'This is not the channel',
  'Confirmado':
      'Confirmed',
  'Provável':
      'Likely',
  'Possível':
      'Possible',
  'Jornada {0}':
      'Matchday {0}',
  'Intervalo':
      'Half-time',
  'Terminado':
      'Finished',
  'Adiado':
      'Postponed',
  'Cancelado':
      'Cancelled',
  'Ainda sem canal anunciado':
      'No channel announced yet',
  'Onde dá':
      'Where it is on',
  '1 fonte':
      '1 source',
  'Cópia de segurança: leva também as preferências dos Jogos (equipas favoritas, competições seguidas e a ordem delas).':
      "Backup: it now also keeps the Matches preferences (favourite teams, followed competitions and their order).",
  'Jogos: a Liga das Nações e a qualificação do Europeu já não mostram jogos femininos por engano.':
      "Matches: the Nations League and the Euro qualifiers no longer show women's matches by mistake.",
  'Ao abrir, a app avisa quando há uma versão nova publicada.':
      "When it opens, the app tells you when a new version is out.",
  'Definições › Sobre: «Procurar atualizações» vê se há uma versão nova e instala-a sem sair da app (no Android pelo instalador do sistema; no Windows a app fecha, troca os ficheiros e volta a abrir).':
      "Settings › About: «Check for updates» looks for a new version and installs it without leaving the app (on Android through the system installer; on Windows the app closes, replaces its files and opens again).",
  'O aviso de versão nova ao abrir tem «Atualizar» (no comando, a tecla Menu).':
      "The new-version notice at startup has «Update» (on the remote, the Menu key).",
  'O carregamento dos canais tem uma luz nova no anel.': 'The channel loading screen has a new glow on its ring.',
  'Jogos na TV: entrar no ecrã com a seta para a direita vai para o primeiro jogo (e não para o botão «Competições»).':
      "Matches on TV: entering the screen with the right arrow goes to the first match (not to the «Competitions» button).",
  'Jogos na TV: a seta para a direita chega ao detalhe do jogo, à direita (os canais e «▶ Ver»); a seta para a esquerda volta ao jogo.':
      "Matches on TV: the right arrow reaches the match details on the right (the channels and «▶ Watch»); the left arrow goes back to the match.",
  'Há uma versão nova da app: {0}. Descarrega em {1}':
      'A new version of the app is out: {0}. Download it from {1}',
  'Atualizações': 'Updates',
  'Estás na versão mais recente ({0}).': "You're on the latest version ({0}).",
  'Não foi possível ver se há versão nova. Tenta mais tarde.':
      "Couldn't check for a new version. Try again later.",
  'Não há pacote desta versão para este aparelho.': "This version has no package for this device.",
  'Não é possível atualizar nesta pasta (a app não pode escrever lá). Descarrega a versão nova na página da release.':
      "The app can't update itself in this folder (it can't write there). Download the new version from the release page.",
  'O download falhou: {0}': 'The download failed: {0}',
  'Não foi possível abrir o instalador: {0}': "Couldn't open the installer: {0}",
  'A versão {0} está pronta. A app fecha, troca os ficheiros e volta a abrir.':
      'Version {0} is ready. The app will close, replace its files and open again.',
  'Mais tarde': 'Later',
  'Fechar e atualizar agora': 'Close and update now',
  'Falta uma autorização': 'Permission needed',
  'Para se atualizar, a TVIntel precisa de autorização para instalar apps desconhecidas. Dá-a no ecrã que vai abrir e depois volta a carregar em «Atualizar».':
      'To update itself, TVIntel needs permission to install unknown apps. Allow it on the screen that opens, then press «Update» again.',
  'Dar autorização': 'Allow',
  'Abre as definições do Android › Apps › TVIntel › Instalar apps desconhecidas e autoriza. Depois volta a carregar em «Atualizar».':
      'Open Android settings › Apps › TVIntel › Install unknown apps and allow it. Then press «Update» again.',
  'Abrir a página': 'Open the page',
  'OK': 'OK',
  'sem ligação à internet': 'no internet connection',
  'o servidor demorou demasiado a responder': 'the server took too long to reply',
  'o servidor respondeu {0}': 'the server replied {0}',
  'A procurar uma versão nova…': 'Checking for a new version…',
  'A descarregar a versão {0}': 'Downloading version {0}',
  '{0} de {1} MB': '{0} of {1} MB',
  'Ver se há uma versão nova da app e instalá-la.': 'Check for a new version of the app and install it.',
  'Procurar atualizações': 'Check for updates',
  'o Windows não deixou correr a atualização (antivírus?). A app continua como estava.':
      "Windows didn't let the update run (antivirus?). The app stays as it was.",
  'A preparar a atualização…': 'Preparing the update…',
  'Na TV: «Ajustar a taxa do ecrã ao canal» passa a vir desligado (e desliga-se uma vez ao atualizar) — ao mudar de modo, a TV ficava preta e sem som uns segundos no 1.º canal. Quem o quiser pode voltar a ligá-lo em Definições.':
      "On TV: «Match the screen refresh rate to the channel» is now off by default (and is turned off once when updating) — switching modes left the TV black and silent for a few seconds on the first channel. You can turn it back on in Settings.",
  'Na TV, ao entrar no 1.º canal de uma lista: o ExoPlayer já não muda a frequência da TV por conta própria (o ecrã ficava preto e sem som 2–3 s depois de 1 segundo de imagem).':
      "On TV, when opening the first channel of a list: ExoPlayer no longer changes the TV refresh rate on its own (the screen went black and silent for 2–3 s after a second of picture).",
  'Na TV, ao entrar no 1.º canal: a imagem já não aparece 1 segundo e fica preta enquanto a TV muda de frequência (50 Hz) — fica tapada até a TV estar pronta.':
      "On TV, when opening the first channel: the picture no longer shows for a second and then goes black while the TV switches refresh rate (50 Hz) — it stays covered until the TV is ready.",
  'Gestor › Importar › «Listas de um site»: os sites ficam guardados — junte, edite e remova endereços, marque favoritos e leia «Todos os favoritos» de uma vez.':
      "Manager › Import › «Lists from a site»: sites are saved — add, edit and remove addresses, mark favourites and read «All favourites» in one go.",
  'Telemóvel: o calendário das datas cabe no ecrã (o mês inteiro e «Procurar e juntar» à vista) e explica-se ao toque.':
      "Phone: the date calendar fits the screen (the whole month and «Search and add» in view) and is explained for touch.",
  'Escolhe as datas': 'Choose the dates',
  'Toca no dia do início e depois no do fim. Os dias depois de hoje não se escolhem.':
      "Tap the start day and then the end day. Days after today can't be chosen.",
  '{0} ({1} de {2}) · {3} encontradas': "{0} ({1} of {2}) · {3} found",
  '{0} saiu dos sites': "{0} was removed from the sites",
  'Editar o endereço': "Edit the address",
  'Remover o site': "Remove the site",
  'Juntar um site': "Add a site",
  'Esse site já está guardado.': "That site is already saved.",
  'Editar o site': "Edit the site",
  'Na TV, em Definições › Jogos, o campo «Nome da equipa» só abre o teclado com OK; Voltar fecha-o sem tirar o foco do campo.':
      "On TV, in Settings › Games, the «Team name» field only opens the keyboard with OK; Back closes it without moving the focus away.",
  'A ver um canal: «Outras fontes» tem um design novo (a fonte que está a tocar e as que falharam marcadas) e fica com o foco — as setas já não mudam o canal por baixo dela.':
      "While watching: «Other sources» has a new design (the source playing and the ones that failed are marked) and keeps the focus — the arrows no longer change the channel underneath it.",
  'A ver um canal: a barra mostra o programa a dar (com o progresso) e o seguinte, quando a lista tem programação.':
      "While watching: the bar shows the programme on now (with its progress) and the next one, when the list has a guide.",
  'Jogos: o filtro «Ao vivo» ligado vê-se bem (vermelho, com um visto).':
      "Games: the «Live» filter stands out when it's on (red, with a tick).",
  'A ver': 'Watching',
  'Sem mudanças na app: esta versão serve para confirmar que a atualização dentro da app funciona (no Windows, a partir da 1.0.30).':
      'No changes to the app: this version is for confirming that updating inside the app works (on Windows, from 1.0.30).',
  'Definições › Sobre e licenças: o texto de cada opção já não fica espremido numa coluna estreita ao lado do botão.':
      "Settings › About and licences: each option's text is no longer squeezed into a narrow column next to the button.",
  'Atualizar no Windows: a troca dos ficheiros volta a correr — na 1.0.28 e na 1.0.29 a app fechava (ou avisava) sem atualizar. Quem tem uma dessas versões no Windows instala esta à mão, uma vez; daí em diante atualiza dentro da app.':
      "Updating on Windows: the file swap runs again — in 1.0.28 and 1.0.29 the app closed (or warned) without updating. If you have one of those versions on Windows, install this one by hand, once; from then on it updates inside the app.",
  'Atualizar no Windows: a janela não congela enquanto prepara; se o antivírus não deixar a troca correr, a app avisa e fica aberta; o registo e os ficheiros temporários são apagados no fim.':
      "Updating on Windows: the window no longer freezes while preparing; if the antivirus blocks the swap, the app says so and stays open; the log and temporary files are removed at the end.",
  'Atualizar: Voltar fecha o «A procurar…»; quando não há pacote para o aparelho, «Abrir a página» abre o browser no telemóvel (na TV mostra o endereço); mensagens de erro mais claras (sem espaço no disco, ligação ao servidor).':
      "Updating: Back closes «Checking…»; when there's no package for the device, «Open the page» opens the browser on the phone (on TV it shows the address); clearer error messages (disk full, server connection).",
  'Abre esta página num browser: {0}': 'Open this page in a browser: {0}',
  'a ligação ao servidor falhou': 'the connection to the server failed',
  'não foi possível gravar o pacote no disco (sem espaço?)': "couldn't save the package to disk (out of space?)",
  'o pacote do Windows não tem o TVIntel.exe':"the Windows package doesn't contain TVIntel.exe",
  'o pacote recebido é maior do que o publicado':'the downloaded package is larger than the published one',
  'o pacote ficou incompleto ({0} de {1} bytes)': 'the package is incomplete ({0} of {1} bytes)',
  'o pacote recebido não é o publicado (SHA-256 diferente)':
      "the downloaded package isn't the published one (different SHA-256)",
  'Jogos: em «Filtros», «Ordenar» deixa ver os jogos numa só lista pela hora, em vez de por competição.':
      "Matches: in «Filters», «Sort» shows the matches in a single list by time instead of by competition.",
  'Jogos: em «Competições», escolher uma competição mostra todos os jogos dela, de ontem a daqui a 6 dias, por dia e pela hora.':
      "Matches: in «Competitions», choosing a competition shows all its matches, from yesterday to 6 days ahead, by day and time.",
  'Jogos: o ecrã «Competições» tem um botão para voltar.':
      "Matches: the «Competitions» screen has a back button.",
  'Ordenar':
      'Sort',
  'Por competição':
      'By competition',
  'Por hora':
      'By time',
  'Nenhum jogo desta competição nestes dias':
      'No matches of this competition on these days',
  'Todos os jogos, por dia e pela hora':
      'All matches, by day and time',
  'Jogos: o ecrã «Competições» mostra as competições que segues e deixa mudar a ordem delas (com o comando: OK pega, ↑/↓ move, OK larga). Os blocos dos Jogos seguem essa ordem.':
      "Matches: the «Competitions» screen shows the competitions you follow and lets you change their order (with the remote: OK picks up, ↑/↓ moves, OK drops). The Matches blocks follow that order.",
  'Jogos: ténis (ATP e WTA) e basquetebol (NBA e Liga Betclic), com os canais onde dão.':
      "Matches: tennis (ATP and WTA) and basketball (NBA and Liga Betclic), with the channels showing them.",
  'Jogos: os resultados dos jogos a decorrer atualizam-se sozinhos a cada minuto, com o ecrã aberto (não em dados móveis).':
      "Matches: the scores of live matches update by themselves every minute while the screen is open (not on mobile data).",
  'Início: a fila «Hoje há jogo» com os jogos de hoje das tuas equipas favoritas; OK abre logo o jogo.':
      "Home: the «Matches today» row with today's matches of your favourite teams; OK opens the match straight away.",
  'Durante um jogo, «Outras fontes» no player deixa escolher outra lista sem sair.':
      "During a match, «Other sources» in the player lets you pick another list without leaving.",
  'Jogos: o detalhe mostra o logótipo de cada canal (das tuas listas).':
      "Matches: the details show each channel's logo (from your lists).",
  'Jogos na TV: a pesquisa por equipa já não abre o teclado sozinha e as setas saem do campo; os botões de cima não perdem o foco.':
      "Matches on TV: the team search no longer opens the keyboard by itself and the arrows leave the field; the buttons at the top no longer lose focus.",
  'Jogos no telemóvel: o dia tem uma fila só para ele e «AO VIVO» já não se corta.':
      "Matches on phones: the day has a row of its own and «LIVE» is no longer cut off.",
  'Outras fontes':
      'Other sources',
  'Hoje há jogo · {0}':
      'Matches today · {0}',
  'A mover: {0}':
      'Moving: {0}',
  'Não segues nenhuma competição. Escolhe-as em Definições › Jogos.':
      "You don't follow any competition. Pick them in Settings › Matches.",
  'OK pega e larga, ↑/↓ movem; ou arrasta pela pega':
      'OK picks up and drops, ↑/↓ move; or drag by the handle',
  'A ordem dos blocos nos Jogos':
      'The order of the blocks in Matches',
  'Concluído':
      'Done',
  'Reordenar':
      'Reorder',
  '{0} fontes':
      '{0} sources',
  'Nenhuma das tuas listas tem os canais deste jogo':
      "None of your lists has this match's channels",
  'Ontem':
      'Yesterday',
  'Hoje':
      'Today',
  'Amanhã':
      'Tomorrow',
  '{0} indisponível':
      '{0} unavailable',
  '{0} min':
      '{0} min',
  '{0} h':
      '{0} h',
  'Sem rede: a mostrar os dados de há {0}':
      'No network: showing data from {0} ago',
  'Mostrar jogos sem canal':
      'Show matches without a channel',
  'Futebol':
      'Football',
  'Ténis':
      'Tennis',
  'Basquetebol':
      'Basketball',
  'Sem dados dos jogos deste dia':
      'No match data for this day',
  'Nenhum jogo das tuas competições neste dia':
      'No matches from your competitions on this day',
  'Nenhum jogo com estes filtros':
      'No matches with these filters',
  'Jogos':
      'Matches',
  'A atualizar…':
      'Updating…',
  'Onde dá o jogo e ver com um toque':
      'Where the match is on, and watch it in one click',
  'Atualizar':
      'Update',
  'Ligas':
      'Leagues',
  'Taças':
      'Cups',
  'Competições europeias':
      'European competitions',
  'Seleções':
      'National teams',
  'Circuitos de ténis':
      'Tennis tours',
  'Também os jogos que ainda não têm canal anunciado.':
      'Also the matches that have no channel announced yet.',
  'Qualidade preferida':
      'Preferred quality',
  'Entre fontes igualmente fiáveis, experimenta primeiro esta.':
      'Among equally reliable sources, try this one first.',
  'Equipas favoritas':
      'Favourite teams',
  'Ficam em destaque nos jogos.':
      'They are highlighted in the matches.',
  'Nome da equipa':
      'Team name',
  'Adicionar':
      'Add',
  'Tirar':
      'Remove',
  'As competições que aparecem nos Jogos.':
      'The competitions shown in Matches.',
  'Atualizar os jogos e as grelhas dos canais? São várias dezenas de pedidos pequenos.':
      'Update the matches and the channel schedules? It takes several dozen small requests.',
  'Novo ecrã «Jogos»: os jogos das tuas competições (Liga Portugal, Champions, as grandes ligas e as seleções) e os canais portugueses onde dão, com a hora, o resultado ao vivo e o filtro por dia.':
      'New “Matches” screen: the matches from your competitions (Liga Portugal, Champions League, the big leagues and national teams) and the Portuguese channels showing them, with the time, the live score and a filter by day.',
  '«Onde ver»: para cada canal, as fontes em todas as tuas listas, pela probabilidade de funcionar. «▶ Ver» abre a melhor e, se não der imagem, passa sozinho à seguinte.':
      '“Where to watch”: for each channel, the sources in all your lists, by how likely they are to work. “▶ Watch” opens the best one and, if it shows no picture, moves to the next on its own.',
  'Definições › Jogos: as competições a seguir, as equipas favoritas (ficam em destaque) e a qualidade preferida.':
      'Settings › Matches: the competitions to follow, favourite teams (highlighted) and the preferred quality.',
  'jan':
      'Jan',
  'fev':
      'Feb',
  'mar':
      'Mar',
  'abr':
      'Apr',
  'mai':
      'May',
  'jun':
      'Jun',
  'jul':
      'Jul',
  'ago':
      'Aug',
  'set':
      'Sep',
  'out':
      'Oct',
  'nov':
      'Nov',
  'dez':
      'Dec',
  'Filtros':
      'Filters',
  'Só jogos com canal':
      'Only matches with a channel',
  'Esconde os jogos que ainda não têm canal anunciado.':
      'Hides the matches that have no channel announced yet.',
  'Desporto':
      'Sport',
  'Competições':
      'Competitions',
  'Limpar filtros':
      'Clear filters',
  'Filtros ({0})':
      'Filters ({0})',
  'Ao vivo':
      'Live',
  'Ao vivo ({0})':
      'Live ({0})',
  'Dia anterior':
      'Previous day',
  'Dia seguinte':
      'Next day',
  'Nenhum jogo de «{0}» neste dia':
      'No “{0}” matches on this day',
  'Limpar a pesquisa':
      'Clear the search',
  'Pesquisar equipa':
      'Search team',
  '1 jogo':
      '1 match',
  '{0} jogos':
      '{0} matches',
  'Guia das listas':
      'Lists guide',
  'No telemóvel: os filtros das listas numa só fila que desliza, e «Ordenar» num botão ao lado da pesquisa.':
      'On the phone: the list filters in a single scrolling row, and “Sort” as a button next to the search.',
  'No telemóvel: o número do canal já não se corta, e o logótipo e o nome ficam ao meio da linha.':
      'On the phone: the channel number is no longer cut off, and the logo and name are centred in the row.',
  'No telemóvel: as Estatísticas arrumadas para o ecrã estreito (os totais e os canais mais vistos).':
      'On the phone: Statistics laid out for the narrow screen (the totals and the most watched channels).',
  'Há uma versão nova da app: {0}.': 'A new version of the app is out: {0}.',
  'Gestor › Importar: novas origens «Listas de um site» e «Listas do Telegram». Junte os seus sites e canais públicos e procure as listas publicadas entre duas datas, sem duplicar. Começam vazias.':
      'Manager › Import: new sources «Lists from a site» and «Telegram lists». Add your own sites and public channels and search for the lists posted between two dates, without duplicates. They start empty.',
  'A app avisa quando há uma versão nova e atualiza-se sem sair (Definições › Sobre e licenças › «Procurar atualizações»).':
      'The app tells you when a new version is out and updates itself without leaving (Settings › About and licences › «Check for updates»).',
  'Em inglês, os ecrãs de atualizar, dos sites e outros textos que apareciam em português passam a estar traduzidos.':
      'In English, the update screens, the sites screens and other texts that showed in Portuguese are now translated.',
  'Não é possível atualizar nesta pasta (a app não pode escrever lá). Instala a versão nova à mão.':
      "The app can't update itself in this folder (it can't write there). Install the new version by hand.",
  'Ontem e hoje':
      'Yesterday and today',
  'Últimos 7 dias':
      'Last 7 days',
  'Não foi possível ler: {0}':
      'Could not read: {0}',
  ' e ':
      ' and ',
  '1 das que já tinhas deixou de funcionar.':
      '1 you already had stopped working.',
  '1 destas está em Ver TV':
      '1 of these is in Watch TV',
  '1 fonte falhou':
      '1 source failed',
  '1 fonte falhou. Em Detalhes podes tentar outra vez.':
      '1 source failed. You can try again in Details.',
  '1 lista encontrada':
      '1 list found',
  '1 lista guardada.':
      '1 list saved.',
  '1 lista marcada':
      '1 list selected',
  '1 lista saiu de Ver TV':
      '1 list removed from Watch TV',
  '1 por verificar. Continua quando fechares o canal.':
      '1 left to check. It resumes when you close the channel.',
  '1 é nova.':
      '1 is new.',
  'A decorrer…':
      'Running…',
  'A lista já está na fila.':
      'The list is already queued.',
  'A procurar listas':
      'Looking for lists',
  'O servidor dessa lista fica só para o canal. As outras continuam, mais devagar.':
      'That list’s server is left to the channel. The others go on, more slowly.',
  'A verificar listas':
      'Checking lists',
  'A única lista':
      'The only list',
  'Ainda estão a ser verificadas. Espera pelo resultado para as enviar.':
      'They are still being checked. Wait for the result to send them.',
  'Ainda não há listas aqui. Usa «Atualizar tudo», ou junta-as com um dos botões acima.':
      'No lists here yet. Use “Update everything”, or add them with one of the buttons above.',
  'Arranjar listas para hoje':
      'Get lists for today',
  'As de Ver TV':
      'The ones in Watch TV',
  'As deste filtro (Ctrl+A)':
      'The ones in this filter (Ctrl+A)',
  'As listas de Ver TV só mudam se o pedires aqui.':
      'The lists in Watch TV only change if you ask for it here.',
  'As listas já estão na fila.':
      'The lists are already queued.',
  'As minhas listas':
      'My lists',
  'Atualizar tudo':
      'Update everything',
  'Cada lista é testada com canais a sério':
      'Each list is tested with real channels',
  'Canais de Telegram':
      'Telegram channels',
  'Cancelar esta verificação':
      'Cancel this check',
  'Cola primeiro as listas, uma por linha.':
      'Paste the lists first, one per line.',
  'Como verificar':
      'How to check',
  'Continuar ({0})':
      'Resume ({0})',
  'Copia para o Gestor a lista que tens em Ver TV, sem a repetir. Em Ver TV não muda nada.':
      'Copies the list you have in Watch TV to the Manager, without duplicating it. Nothing changes in Watch TV.',
  'Copia para o Gestor as {0} listas que tens em Ver TV, sem as repetir. Em Ver TV não muda nada.':
      'Copies the {0} lists you have in Watch TV to the Manager, without duplicating them. Nothing changes in Watch TV.',
  'Desmarcar todas':
      'Deselect all',
  'Detalhes':
      'Details',
  'Em pausa enquanto vês':
      'Paused while you watch',
  'Enviar a que funciona':
      'Send the one that works',
  'Enviar as {0} que funcionam':
      'Send the {0} that work',
  'Enviar também as inconclusivas':
      'Send the inconclusive ones too',
  'Escolhe onde procurar':
      'Choose where to look',
  'Escolhe pelo menos um canal.':
      'Choose at least one channel.',
  'Escolhe um ou mais ficheiros: Accounts.json, .ini, .m3u ou .txt.':
      'Choose one or more files: Accounts.json, .ini, .m3u or .txt.',
  'Escolher fontes':
      'Choose sources',
  'Escreve o endereço do site, por exemplo https://blog.exemplo.pt.':
      'Type the site address, for example https://blog.exemplo.pt.',
  'Escreve o nome do canal, por exemplo @nome_do_canal.':
      'Type the channel name, for example @channel_name.',
  'Escrever ou colar':
      'Type or paste',
  'Escrita à mão':
      'Typed in',
  'Estavam em Ver TV e agora não funcionam. As inconclusivas não estão aqui.':
      'They were in Watch TV and no longer work. Inconclusive ones are not listed.',
  'Este aparelho não tem uma app para escolher ficheiros. Em «Escrever ou colar» podes juntar as listas.':
      'This device has no app for choosing files. You can add the lists in “Type or paste”.',
  'Experimenta outras fontes ou mais dias.':
      'Try other sources or more days.',
  'Dar prioridade ao canal que vês':
      'Give priority to the channel you watch',
  'Fechar os detalhes':
      'Close the details',
  'Feito':
      'Done',
  'Ficheiro':
      'File',
  'Guardar em ficheiro':
      'Save to file',
  'Guardar {0} em ficheiro':
      'Save {0} to a file',
  'Há mais 1 inconclusiva.':
      'There is 1 more inconclusive.',
  'Há mais {0} inconclusivas.':
      'There are {0} more inconclusive.',
  'Junta um site ou um canal de Telegram e a app trata do resto.':
      'Add a site or a Telegram channel and the app does the rest.',
  'Juntar as de Ver TV':
      'Add the ones in Watch TV',
  'Juntar de ficheiros':
      'Add from files',
  'Juntar de um ficheiro':
      'Add from a file',
  'Juntar listas':
      'Add lists',
  'Juntar listas coladas':
      'Add pasted lists',
  'Juntar {0}':
      'Add {0}',
  'Já estão a ser verificadas.':
      'They are being checked now.',
  'Listas guardadas.{0}':
      'Lists saved.{0}',
  'Listas publicadas':
      'Lists published',
  'Lê o texto das mensagens de canais públicos (Xtream, M3U e portal MAC). Não lê ficheiros anexados.':
      'Reads the text of messages in public channels (Xtream, M3U and MAC portal). Attached files are not read.',
  'Mais 1 à espera':
      '1 more waiting',
  'Mais {0} à espera':
      '{0} more waiting',
  'Marca pelo menos um canal.':
      'Select at least one channel.',
  'Marca pelo menos um site.':
      'Select at least one site.',
  'Marcar todas':
      'Select all',
  'Mudar datas':
      'Change dates',
  'Mudar datas: {0}':
      'Change dates: {0}',
  'Mudar fontes':
      'Change sources',
  'Nenhuma destas listas é Stalker (portal + MAC).':
      'None of these lists is Stalker (portal + MAC).',
  'Nenhuma lista':
      'No lists',
  'Nenhuma lista encontrada':
      'No lists found',
  'Nenhuma lista funcionou':
      'No list worked',
  'No Gestor, «Atualizar tudo» procura listas, vê quais funcionam e põe-nas aqui.':
      'In the Manager, “Update everything” looks for lists, finds out which ones work and puts them here.',
  'No fim podes enviar para Ver TV as que funcionam.':
      'At the end you can send the working ones to Watch TV.',
  'Nos blogs Blogger ou WordPress lê os posts das datas; noutro site, ou no endereço de um post, lê só essa página.':
      'On Blogger or WordPress blogs it reads the posts in the dates; on any other site, or a post address, it reads only that page.',
  'Não deram imagem no teste, mas podem funcionar. Vão no fim, depois da 2.ª tentativa.':
      'They showed no picture in the test but may work. They go at the end, after the 2nd attempt.',
  'Não se conseguiu guardar em Ver TV: {0}':
      'Could not save to Watch TV: {0}',
  'Não se guardou nada.':
      'Nothing was saved.',
  'O que marcares fica guardado para as próximas vezes.':
      'What you select is kept for next time.',
  'O que é testado':
      'What is tested',
  'Onde procurar':
      'Where to look',
  'Podes fechar isto e continuar a usar a app: tudo segue sozinho e avisa quando termina.':
      'You can close this and keep using the app: everything carries on by itself and tells you when it finishes.',
  'Primeiro as que funcionaram há pouco e as novas; as que falharam ficam para o fim.':
      'First the ones that worked recently and the new ones; the ones that failed go last.',
  'Procura listas {0} {1}, verifica-as com {2} e envia as boas.':
      'Looks for lists {0} {1}, checks them together with {2} and sends the good ones.',
  'Procura listas {0} {1}, verifica-as e envia as boas para Ver TV.':
      'Looks for lists {0} {1}, checks them and sends the good ones to Watch TV.',
  'Procurar em sites':
      'Search sites',
  'Procurar em {0}, {1}':
      'Search {0}, {1}',
  'Procurar nas listas':
      'Search the lists',
  'Procurar nas listas (Ctrl+F)':
      'Search the lists (Ctrl+F)',
  'Procurar no Telegram':
      'Search Telegram',
  'Pronto: 1 lista a funcionar em Ver TV':
      'Ready: 1 working list in Watch TV',
  'Pronto: {0} listas a funcionar em Ver TV':
      'Ready: {0} working lists in Watch TV',
  'Remover {0}':
      'Remove {0}',
  'Remover {0} do Gestor?':
      'Remove {0} from the Manager?',
  'Site':
      'Site',
  'Sites':
      'Sites',
  'Sites, canais de Telegram ou as listas que já tens':
      'Sites, Telegram channels or the lists you already have',
  'Só os favoritos':
      'Favourites only',
  'Tentar outra vez':
      'Try again',
  'Tirar a que falhou':
      'Remove the one that failed',
  'Tirar as {0} que falharam':
      'Remove the {0} that failed',
  'Tirar de Ver TV as que falharam':
      'Remove the failed ones from Watch TV',
  'Tirar também de Ver TV':
      'Remove from Watch TV too',
  'Tirar {0}':
      'Remove {0}',
  'Todas as {0} listas':
      'All {0} lists',
  'Uma destas não funciona. Escolhe o filtro «Funcionam» para enviar só as boas.':
      'One of these does not work. Choose the “Working” filter to send only the good ones.',
  'Uma está a ser verificada: essa verificação é cancelada.':
      'One is being checked: that check is cancelled.',
  'Uma lista por linha':
      'One list per line',
  'Uma segunda volta no fim, com mais tempo para cada lista.':
      'A second round at the end, with more time for each list.',
  'Usar estas datas':
      'Use these dates',
  'Ver TV já':
      'Watch TV now',
  'Ver no Gestor':
      'See in the Manager',
  'Verifica outra vez a lista que já tens':
      'Checks again the list you already have',
  'Verifica outra vez as {0} que já tens':
      'Checks again the {0} you already have',
  'Verifica outra vez {0}. Em Mudar fontes podes juntar sites e canais.':
      'Checks {0} again. You can add sites and channels in Change sources.',
  'Verificar as listas? Cada uma descarrega os canais e testa alguns: pode gastar muitos MB.':
      'Check the lists? Each one downloads its channels and tests some of them: it can use many MB.',
  'Verificar as novas':
      'Check the new ones',
  'Voltar a testar as inconclusivas':
      'Test the inconclusive ones again',
  'a de Ver TV':
      'the one in Watch TV',
  'agora':
      'just now',
  'as {0} de Ver TV':
      'the {0} in Watch TV',
  'de hoje':
      'from today',
  'de ontem e hoje':
      'from yesterday and today',
  'de {0}':
      'from {0}',
  'dos últimos 7 dias':
      'from the last 7 days',
  'em 1 canal de Telegram':
      'in 1 Telegram channel',
  'em 1 site':
      'on 1 site',
  'em {0} canais de Telegram':
      'in {0} Telegram channels',
  'em {0} sites':
      'on {0} sites',
  'hoje':
      'today',
  '{0} Estão em {1}':
      '{0} They are in {1}',
  '{0} canais de Telegram':
      '{0} Telegram channels',
  '{0} das que já tinhas deixaram de funcionar.':
      '{0} you already had stopped working.',
  '{0} de {1} verificadas: {2} funcionam, {3} inconclusivas, {4} não funcionam':
      '{0} of {1} checked: {2} working, {3} inconclusive, {4} not working',
  '{0} destas estão em Ver TV':
      '{0} of these are in Watch TV',
  '{0} destas não funcionam. Escolhe o filtro «Funcionam» para enviar só as boas.':
      '{0} of these do not work. Choose the “Working” filter to send only the good ones.',
  '{0} e {1}':
      '{0} and {1}',
  '{0} estão a ser verificadas: essas verificações são canceladas.':
      '{0} are being checked: those checks are cancelled.',
  '{0} fontes falharam':
      '{0} sources failed',
  '{0} fontes falharam. Em Detalhes podes tentar outra vez.':
      '{0} sources failed. You can try again in Details.',
  '{0} listas encontradas':
      '{0} lists found',
  '{0} listas guardadas.':
      '{0} lists saved.',
  '{0} listas marcadas':
      '{0} lists selected',
  '{0} listas saíram de Ver TV':
      '{0} lists removed from Watch TV',
  '{0} marcadas, {1} fora deste filtro':
      '{0} selected, {1} outside this filter',
  '{0} não funcionam e {1} ficaram inconclusivas. Experimenta outras fontes ou mais dias.':
      '{0} do not work and {1} are inconclusive. Try other sources or more days.',
  '{0} por verificar. Continua quando fechares o canal.':
      '{0} left to check. It resumes when you close the channel.',
  '{0} saiu dos canais':
      '{0} removed from the channels',
  '{0} sites':
      '{0} sites',
  '{0} são novas.':
      '{0} are new.',
  '{0}, fonte {1} de {2}. {3} encontradas.':
      '{0}, source {1} of {2}. {3} found.',
  '{0}, só desta vez':
      '{0}, just this once',
  'Com imagem: {0}':
      'With picture: {0}',
  'Sem imagem: {0}':
      'No picture: {0}',
  'A verificar {0} de {1}':
      'Checking {0} of {1}',
  '1 funciona':
      '1 works',
  '{0} funcionam':
      '{0} work',
  'em pausa':
      'paused',
  'Acabadas de verificar · {0}':
      'Just checked · {0}',
  'A verificação continua nos outros servidores · {0} por verificar':
      'Checking goes on with the other servers · {0} to check',
  'Verificação em pausa enquanto vês · {0} por verificar':
      'Checking paused while you watch · {0} left',
  'Dá em 1 lista que funciona':
      'On 1 working list',
  'Dá em {0} listas que funcionam':
      'On {0} working lists',
  'opções do canal':
      'channel options',
  'pesquisar':
      'search',
  'atualizar':
      'refresh',
  'voltar':
      'back',
  'Botão direito':
      'Right-click',
  'Enter':
      'Enter',
  'Esc':
      'Esc',
  'A ordenar…':
      'Sorting…',
  'escondido':
      'hidden',
  'Pesquisar listas e canais':
      'Search playlists and channels',
  'Nada com «{0}» nas listas nem nos canais.':
      'Nothing matching “{0}” in your playlists or channels.',
  'Canais · {0}':
      'Channels · {0}',
  'editar':
      'edit',
  'remover':
      'remove',
  'Dados guardados':
      'Saved data',
  'este aparelho não conseguiu descodificar o vídeo':
      'this device could not decode the video',
  'canal':
      'channel',
  'grupo':
      'group',
  'Pesquisar equipa (Ctrl+F)':
      'Search team (Ctrl+F)',
  'Atualizar (F5)':
      'Refresh (F5)',
  if (!edicaoPartilha) ...{
    'No stbstalker e nos blogs Blogger ou WordPress lê os posts das datas; noutro site, ou no endereço de um post, lê só essa página.':
        'On stbstalker and on Blogger or WordPress blogs it reads the posts in the dates; on any other site, or a post address, it reads only that page.',
    'Jogos: os jogos de futebol voltam a aparecer. A fonte antiga deixou de responder e passaram a vir de outra. Ficam sem jogos a Liga Portugal 2, a Taça da Liga e as taças da Turquia e da Bélgica, que a fonte nova não tem.':
        'Games: football games appear again. The old source stopped responding and they now come from another one. Liga Portugal 2, the Taça da Liga and the Turkish and Belgian cups have no games, because the new source does not cover them.',
    'Jogos: os canais passam a vir também da grelha de um operador, com os jogos da DAZN 1–5, do Canal 11, da RTP, da SIC, da TVI e dos canais dos clubes. Os da DAZN aparecem como «Provável», porque essa grelha não marca o direto.':
        "Games: channels now also come from a TV operator's guide, with the games on DAZN 1–5, Canal 11, RTP, SIC, TVI and the club channels. DAZN games show as «Likely», because that guide does not mark live broadcasts.",
    // os nomes do stbstalker, do canal do Telegram por omissão e das fontes dos Jogos (só na completa)
    'Gestor › Importar › Listas de um site: além do stbstalker, qualquer site. Nos blogs Blogger e WordPress lêem-se os posts entre as datas; noutros, a página do endereço.':
        'Manager › Import › Lists from a site: besides stbstalker, any site. On Blogger and WordPress blogs the posts between the dates are read; on others, the page at the address.',
    'Gestor › Importar: novo «Listas do Telegram», que junta as listas publicadas num canal público (por omissão o @michelstv4) entre as datas escolhidas.':
        'Manager › Import: new "Telegram lists", which adds the lists posted on a public channel (@michelstv4 by default) between the chosen dates.',
  },
  'Esconder resultados':
      'Hide scores',
  'Para veres o jogo mais tarde sem saberes como acabou. No detalhe do jogo podes mostrá-lo.':
      'So you can watch the match later without knowing the outcome. You can reveal the score in the match details.',
  'Mostrar resultado':
      'Show score',
  'Esconder resultado':
      'Hide score',
  'Ver {0}, {1}':
      'Watch {0}, {1}',
  'Favorito':
      'Favourite',
  'O canal em destaque começa a dar sem som. Com dados móveis ou uma verificação a correr, fica só a imagem.':
      'The highlighted channel starts playing without sound. On mobile data or while a check is running, only the picture is shown.',
  'Abrir a lista {0} neste canal':
      'Open the list {0} at this channel',
  'Abrir a lista':
      'Open list',
  'Ecrã inteiro':
      'Full screen',
  'Ao alto, com os canais por baixo':
      'Portrait, with the channels below',
  'A dar agora':
      'Playing now',
  'Mais ações':
      'More actions',
  'Nenhuma lista aqui. Muda de filtro ou marca listas para usar estas ações.':
      'No lists here. Change the filter or tick some lists to use these actions.',
  'Ver TV: um destaque grande com o canal a dar sem som (desliga-se em Definições › Imagem e som), «Ver» direto no player, «Abrir a lista» e favorito. Na TV, segue o favorito em foco.':
      'Watch TV: a large highlight with the channel playing muted (turn it off in Settings › Picture and sound), "Watch" straight into the player, "Open list" and favourite. On TV, it follows the favourite in focus.',
  'Ver TV: a pesquisa encontra canais em todas as listas.':
      'Watch TV: search finds channels in all your lists.',
  'Ao ver um canal: a lista de canais abre por cima do vídeo (botão ou tecla L). No telemóvel ao alto, os canais ficam por baixo do vídeo, com um botão para rodar.':
      'While watching a channel: the channel list opens over the video (button or L key). On a phone held upright, the channels sit below the video, with a button to rotate.',
  'Gestor: tudo num só ecrã. «Atualizar tudo» procura listas, verifica-as e envia as que funcionam para Ver TV.':
      'Manager: everything on one screen. "Update everything" looks for lists, checks them and sends the working ones to Watch TV.',
  'Gestor: a verificação começa pelas listas que já funcionavam e faz pausa enquanto se vê um canal.':
      'Manager: checking starts with the lists that already worked and pauses while you watch a channel.',
  'Gestor: cada lista tem um menu com todas as ações e «Remover» fica à parte, para não se carregar por engano.':
      'Manager: each list has a menu with every action, and "Remove" is set apart so it is not pressed by mistake.',
  'Telemóvel: barra de navegação nova, em cápsula, e janelas que se fecham a arrastar para baixo.':
      'Phone: a new capsule navigation bar, and panels that close by dragging them down.',
  'Windows: os menus abrem junto do rato, há mais atalhos de teclado (Ctrl+1 a Ctrl+4, Ctrl+F) e a janela abre onde ficou.':
      'Windows: menus open next to the mouse, there are more keyboard shortcuts (Ctrl+1 to Ctrl+4, Ctrl+F) and the window opens where you left it.',
  'Animações mais fluidas, letra mais leve e mensagens mais claras em toda a app.':
      'Smoother animations, lighter type and clearer messages across the app.',
  'Jogos: resultados maiores, deslizar para mudar de dia e «Esconder resultados», para não saber como ficou.':
      'Matches: larger scores, swipe to change day, and "Hide scores" if you would rather not know the result.',
  'Programação': 'Programme guide',
  'Grupos': 'Groups',
  'Lista aberta: ecrã novo, com um destaque em cima (o canal, o programa e a hora) que encolhe ao descer e deixa ver mais canais.':
      'Open list: a new screen, with a highlight on top (the channel, the programme and the time) that shrinks as you scroll down, leaving room for more channels.',
  'Lista aberta: «Atualizar canais» passou para o menu ⋮ (no computador, também F5) e «Programação» está no menu de cada canal. Na TV, a ordem da lista também está no ⋮.':
      'Open list: "Update channels" moved to the ⋮ menu (F5 also works on a computer) and "Programme guide" is in each channel\'s menu. On TV, the list order is also in ⋮.',
  'Telemóvel: na lista aberta, os grupos estão numa fila que desliza, e o botão «Grupos» mostra-os todos, com pesquisa.':
      'Phone: in an open list, the groups are in a row you can swipe, and the "Groups" button shows them all, with search.',
  'Animações mais fluidas: abrir e voltar de uma lista, mudar de canal na lista e andar com o comando, as setas ou a roda do rato.':
      'Smoother animations: opening and leaving a list, moving between channels in the list, and scrolling with the remote, the arrow keys or the mouse wheel.',
  'O vídeo do destaque espera enquanto a lista anda e continua quando ela pára.':
      'The highlight video waits while the list is moving and carries on when it stops.',
  'Android: a app já não abre com um clarão branco.':
      'Android: the app no longer opens with a white flash.',
  'Ver TV: o vídeo do destaque volta a tentar quando o servidor falha à primeira. Em alguns canais ficava só o logótipo.':
      'Watch TV: the highlight video tries again when the server fails the first time. On some channels only the logo was shown.',
  'A lista {0} sai de Ver TV, com os favoritos e os canais guardados.':
      'List {0} leaves Watch TV, along with its favourites and saved channels.',
  '{0} saiu de Ver TV':
      '{0} left Watch TV',
  'A atualização falhou':
      'The update failed',
  'Há uma versão nova':
      'A new version is available',
  'A versão {0} já pode ser instalada. As tuas listas e definições ficam como estão.':
      'Version {0} is ready to install. Your lists and settings stay as they are.',
  'Pronta a instalar':
      'Ready to install',
  'Não dá para atualizar aqui':
      'It cannot be updated here',
  'A cópia tem {0} listas de Ver TV e {1} do Gestor{2}.':
      'The backup has {0} Watch TV lists and {1} from the Manager{2}.',
  'Acrescenta o que falta, sem duplicar, e une favoritos e resultados.':
      'Adds what is missing, without duplicates, and merges favourites and results.',
  'Apaga as listas atuais e fica só com as da cópia.':
      'Deletes the current lists and keeps only those in the backup.',
  ', {0} atualizadas':
      ', {0} updated',
  ', {0} removidas':
      ', {0} removed',
  'Ainda há listas a ser tratadas, e sair pára-as. Carrega outra vez em Voltar para sair.':
      'Lists are still being processed, and leaving stops them. Press Back again to leave.',
  'Acabou: nenhuma lista funciona de certeza.':
      'Finished: no list is confirmed working.',
  'Menu':
      'Menu',
  '{0} fontes deste canal. Escolhe outra sem sair do vídeo.':
      '{0} sources for this channel. Pick another without leaving the video.',
  '{0} fontes. Se a que escolheres falhar, passa à seguinte.':
      '{0} sources. If the one you pick fails, the next one is tried.',
  'Gestor: a verificação é mais rápida. Quando um servidor falha quase sempre, as outras listas dele ficam para o fim e testam-se uma só vez.':
      'Manager: checking is faster. When a server fails almost every time, its other lists are left for the end and tested only once.',
  'Gestor: «Pronto» aparece assim que só faltam as listas difíceis. A app continua a tentá-las sozinha e avisa se mais alguma funcionar.':
      'Manager: “Ready” appears as soon as only the difficult lists are left. The app keeps trying them on its own and tells you if any more work.',
  'Gestor: o tempo que falta é mais certo.':
      'Manager: the remaining time is more accurate.',
  'Telemóvel: ao ver um canal, um toque fora dos comandos esconde-os.':
      'Phone: while watching a channel, a tap outside the controls hides them.',
  'Computador: ao ver um canal, o cursor do rato desaparece pouco depois dos comandos.':
      'Computer: while watching a channel, the mouse cursor disappears shortly after the controls.',
  'Avisos novos: uma pílula em cima, ao centro, com o botão ao lado do texto. «A verificar…» transforma-se no resultado, em vez de aparecer outro aviso.':
      'New notices: a pill at the top centre, with the button next to the text. “Checking…” turns into the result instead of another notice showing up.',
  'Um aviso novo já não apaga o «Desfazer» que ainda está à vista, e os avisos compridos e os erros ficam mais tempo.':
      'A new notice no longer removes an “Undo” that is still showing, and long notices and errors stay for longer.',
  'Ver TV: depois de remover uma lista, há «Desfazer».':
      'Watch TV: after removing a list, you can undo it.',
  'Todas as janelas têm o mesmo aspeto e textos mais claros. As que apagam dizem no botão o que fazem e começam em «Cancelar».':
      'All windows share the same look and clearer texts. The ones that delete say what they do on the button and start on “Cancel”.',
  'Telemóvel: as janelas sobem de baixo, e os avisos com botão atiram-se para cima com o dedo.':
      'Phone: windows slide up from the bottom, and notices with a button can be flicked away upwards.',
  'está quase':
      'almost done',
  'falta cerca de 1 min':
      'about 1 min left',
  'Falta 1 lista difícil. A app continua a tentar sozinha e, se funcionar, junta-a.':
      '1 difficult list left. The app keeps trying on its own and adds it if it works.',
  'Faltam {0} listas difíceis. A app continua a tentar sozinha e junta as que funcionarem.':
      '{0} difficult lists left. The app keeps trying on its own and adds the ones that work.',
  'Um servidor que falha com várias contas e quase nenhuma funciona fica para o fim: as contas que faltam testam-se uma só vez cada, sem insistir.':
      'A server that fails with several accounts, with almost none working, is left for last: its remaining accounts are tested only once each.',
  'Com o resto verificado, a app diz «Pronto» e continua sozinha com as difíceis.':
      'Once the rest is checked, the app says “Done” and carries on with the difficult ones by itself.',
  'Mais 1 lista a funcionar em Ver TV':
      '1 more list working in Watch TV',
  'Mais {0} listas a funcionar em Ver TV':
      '{0} more lists working in Watch TV',
  '1 não funciona':
      '1 does not work',
  '{0} não funcionam':
      '{0} do not work',
  '1 que falhou há menos de 3 dias não se repetiu.':
      '1 that failed less than 3 days ago was not repeated.',
  '{0} que falharam há menos de 3 dias não se repetiram.':
      '{0} that failed less than 3 days ago were not repeated.',
  'A começar':
      'Starting',
  'A começar pelas que funcionavam da última vez.':
      'Starting with the ones that worked last time.',
  'A primeira lista a dar imagem aparece aqui.':
      'The first list with a picture shows up here.',
  'A única que apareceu falhou há menos de 3 dias. Em «Como verificar» podes repetir essas também.':
      'The only one found failed less than 3 days ago. In “How to check” you can have those repeated too.',
  'As {0} que apareceram falharam há menos de 3 dias. Em «Como verificar» podes repetir essas também.':
      'The {0} found failed less than 3 days ago. In “How to check” you can have those repeated too.',
  'Agora as novas, das mais recentes para as mais antigas, uma de cada servidor primeiro.':
      'Now the new ones, from newest to oldest, one from each server first.',
  'Agora as novas. Podes sair daqui, continua sozinha.':
      'Now the new ones. You can leave this screen, it carries on.',
  'Agora as que não deram da última vez. Podes sair daqui, continua sozinha.':
      'Now the ones that did not work last time. You can leave this screen, it carries on.',
  'As primeiras já dão imagem. Podes abrir uma enquanto o resto continua.':
      'The first ones already have a picture. You can open one while the rest carries on.',
  'As que já funcionam estão em Ver TV. As outras continuam quando quiseres.':
      'The ones that work are in Watch TV. The others carry on whenever you like.',
  'Continua do ponto onde ficou, quando quiseres.':
      'It carries on from where it stopped, whenever you like.',
  'Cada ponto são {0} listas':
      'Each dot is {0} lists',
  'Cerca de {0} para chegar às {1}':
      'About {0} to reach {1}',
  'Cerca de {0} para ficar pronto':
      'About {0} until ready',
  'Está quase':
      'Almost there',
  'Já tens {0} a funcionar. As outras {1} ficam guardadas para quando quiseres.':
      'You already have {0} working. The other {1} are kept for whenever you like.',
  'Nenhuma certa, mas há inconclusivas em Ver TV.':
      'None for sure, but there are inconclusive ones in Watch TV.',
  'Nenhuma lista nova para verificar':
      'No new lists to check',
  'O servidor do canal que estás a ver espera. Os outros continuam, mais devagar.':
      'The server of the channel you are watching waits. The others carry on, more slowly.',
  'O servidor {0} falha quase sempre. A lista que falta dele fica para o fim.':
      'The server {0} almost always fails. Its remaining list is left for last.',
  'O servidor {0} falha quase sempre. As outras {1} listas dele ficam para o fim.':
      'The server {0} almost always fails. Its other {1} lists are left for last.',
  'Pronto':
      'Ready',
  'Só faltam as do servidor do canal que estás a ver.':
      'Only the ones from the server of the channel you are watching are left.',
  'Ver já':
      'Watch now',
  'Ver todas em Ver TV':
      'See all in Watch TV',
  'Verificar o resto':
      'Check the rest',
  'lista a funcionar':
      'list working',
  'listas a funcionar':
      'lists working',
  'verificada':
      'checked',
  'verificadas':
      'checked',
  '{0} h {1} min':
      '{0} h {1} min',
  '{0} s':
      '{0} s',
  '{0}, as outras ficam guardadas':
      '{0}, the others are kept',
  '{0}, em {1}':
      '{0}, in {1}',
  '{0}, só falta 1 difícil':
      '{0}, only 1 difficult one left',
  '{0}, só faltam as difíceis':
      '{0}, only the difficult ones left',
  'À espera que feches o canal':
      'Waiting for you to close the channel',
  'A ler os canais':
      'Reading the channels',
  'A ligar ao servidor':
      'Connecting to the server',
  'A lista não tem canais':
      'The playlist has no channels',
  'A ver se dá imagem':
      'Checking for a picture',
  'A verificar':
      'Checking',
  'Acesso recusado':
      'Access refused',
  'Ainda nenhuma':
      'None yet',
  'Antes disto':
      'Before this',
  'Cancelar estas verificações':
      'Cancel these checks',
  'Erro do servidor':
      'Server error',
  'Escolhe um motivo para ver essas listas.':
      'Choose a reason to see those playlists.',
  'Falta o canal de teste':
      'The test channel is missing',
  'Fechar detalhe':
      'Hide details',
  'Fontes':
      'Sources',
  'Ligações a mais ao mesmo tempo':
      'Too many connections at once',
  'MAC em uso noutro aparelho':
      'MAC in use on another device',
  'Mais {0} pelo meio':
      '{0} more in between',
  'Marcar a lista de {0}':
      'Select the playlist from {0}',
  'Marcar as {0} listas de {1}':
      'Select the {0} playlists from {1}',
  'Na fila':
      'In the queue',
  'Nenhuma funciona':
      'None work',
  'O endereço já não existe':
      'The address no longer exists',
  'O servidor não atende':
      'The server is not answering',
  'Os canais não dão imagem':
      'The channels show no picture',
  'Outro motivo':
      'Another reason',
  'Por servidor':
      'By server',
  'Porque não deram':
      'Why they failed',
  'Sem resposta a tempo':
      'No reply in time',
  'Servidores':
      'Servers',
  'Também a decorrer':
      'Also in progress',
  'Tirar este filtro':
      'Remove this filter',
  'Uma a uma':
      'One by one',
  'de {0} verificadas funciona':
      'of {0} checked works',
  'de {0} verificadas funcionam':
      'of {0} checked work',
  '{0} com erro do servidor':
      '{0} with a server error',
  '{0} com ligações a mais':
      '{0} with too many connections',
  '{0} com o MAC em uso':
      '{0} with the MAC in use',
  '{0} com o acesso recusado':
      '{0} with access refused',
  '{0} por outro motivo':
      '{0} for another reason',
  '{0} sem canais':
      '{0} without channels',
  '{0} sem endereço':
      '{0} without an address',
  '{0} sem imagem':
      '{0} without a picture',
  '{0} sem ligação':
      '{0} without a connection',
  '{0} sem o canal de teste':
      '{0} without the test channel',
  '{0} sem resposta a tempo':
      '{0} without a reply in time',
  'abrir ou marcar':
      'open or select',
  'marcar o servidor':
      'select the server',
  'ações desta lista':
      'actions for this playlist',
  'subir':
      'go up',
  'Procurar':
      'Search',
  'Gestor: cartão novo, com as listas que funcionam, as verificadas, as que faltam e o tempo restante.':
      'Manager: a new card with the playlists that work, the ones checked, the ones left and the time remaining.',
  'Gestor: «Ver já» mostra as listas que já funcionam, com uma imagem do canal, para veres enquanto as outras se verificam.':
      'Manager: “Watch now” shows the playlists that already work, with a picture of the channel, so you can watch while the others are checked.',
  'Gestor: as listas aparecem juntas por servidor, com o motivo das que falharam em poucas palavras. Também podes vê-las uma a uma.':
      'Manager: playlists are grouped by server, with a short reason for the ones that failed. You can also see them one by one.',
  'Gestor: Detalhes novos. Toca num motivo, servidor ou fonte para veres essas listas.':
      'Manager: new Details. Tap a reason, server or source to see those playlists.',
  'Gestor: com mais de 200 listas, a verificação pára quando houver 100 a funcionar (podes mudar) e salta as que falharam há menos de 3 dias.':
      'Manager: with more than 200 playlists, checking stops once 100 work (you can change this) and skips the ones that failed less than 3 days ago.',
  'Gestor: a verificação já não pára enquanto vês um canal. Só espera o servidor da lista que estás a ver.':
      'Manager: checking no longer stops while you watch a channel. Only the server of the playlist you are watching waits.',
  'Lista aberta: a imagem do canal já não passa por baixo da lista de canais.':
      'Open list: the channel picture no longer goes under the channel list.',
  'Gestor com o comando: em qualquer sítio, → no fim da linha vai às ações das listas; ← volta onde estavas e ↑ vai às listas.':
      'Manager with the remote: anywhere, → at the end of a row goes to the list actions; ← takes you back and ↑ goes to the lists.',
  'Gestor com o comando: a tecla Menu, fora das listas, abre «Ir para», que leva a cada zona do ecrã.':
      'Manager with the remote: the Menu key, outside the lists, opens “Go to”, which takes you to each part of the screen.',
  'Gestor com o comando: Voltar passa das listas aos filtros, e ↓ já não salta «Procurar», «Marcar todas» e «Como verificar».':
      'Manager with the remote: Back goes from the lists to the filters, and ↓ no longer skips search, mark all and how to check.',
  'Na TV, nas janelas com botões, → vai logo ao botão principal: por exemplo, de um site a «Procurar e verificar».':
      'On TV, in windows with buttons, → goes straight to the main button: for example, from a site to “Search and check”.',
  'Ver TV: as tuas listas aparecem mais acima, logo ao abrir. O destaque ficou mais baixo e os jogos de hoje cabem numa só linha.':
      'Watch TV: your lists appear higher up, as soon as you open it. The highlight is shorter and today’s games fit on a single line.',
  'Ver TV: as tuas listas aparecem mais acima, logo ao abrir, e o destaque ficou mais baixo.':
      'Watch TV: your lists appear higher up, as soon as you open it, and the highlight is shorter.',
  'Ver TV: o tempo visto esta semana é agora um botão ao lado de «Listas». O gráfico dos 7 dias está nas Estatísticas.':
      'Watch TV: the time watched this week is now a button next to “Lists”. The 7-day chart is in Statistics.',
  'Nomes das listas sem o código: só têm número quando há várias do mesmo servidor. Os ficheiros exportados mantêm o nome completo.':
      'List names without the code: they only have a number when there are several from the same server. Exported files keep the full name.',
  'Quando uma lista falha, o cartão mostra o motivo no lugar da validade.':
      'When a list fails, its card shows the reason instead of the expiry date.',
  'Telemóvel deitado: desapareceu a faixa preta do lado da câmara e, ao ver um canal, os botões ficam fora dela.':
      'Phone in landscape: the black strip on the camera side is gone and, when watching a channel, the buttons stay clear of the camera.',
  'Visual mais limpo: a qualidade dos canais numa etiqueta, fundo sem riscas e títulos mais consistentes.':
      'Cleaner look: channel quality in a label, a background without stripes and more consistent titles.',
  'Lista aberta: ecrã novo no computador e na TV, em três colunas, com a imagem do canal grande e sempre no mesmo sítio.':
      'Open list: new screen on computer and TV, in three columns, with a large channel picture that always stays in the same place.',
  'Lista aberta: nomes mais limpos, grupos arrumados por país e grupos fixados no topo (botão direito, toque longo ou OK mantido).':
      'Open list: cleaner names, groups sorted by country and groups pinned to the top (right-click, long press or hold OK).',
  'Lista aberta: uma só pesquisa para grupos, canais e programas, e «Ordem e filtros» num só menu.':
      'Open list: one search for groups, channels and programmes, and “Sort and filter” in a single menu.',
  'Definições novas: têm pesquisa, mostram o valor de cada opção e explicam cada escolha.':
      'New Settings: they have search, show the value of each option and explain every choice.',
  '«Aprender a usar», em Definições › Ajuda e sobre: os gestos e as teclas do teu aparelho, por temas.':
      '“Learn how to use it”, in Settings › Help and about: the gestures and keys of your device, by topic.',
  'Introdução para quem começa: da primeira lista até um canal a dar, com dicas curtas ao ver o primeiro canal. Podes revê-la em Definições.':
      'Introduction for new users: from the first list to a channel playing, with short tips when watching the first channel. You can see it again in Settings.',
  'Gestor: «Ver já», a imagem do canal e a paragem nas 100 listas aparecem agora em todas as verificações, não só em «Atualizar tudo».':
      'Manager: “Watch now”, the channel picture and the stop at 100 lists now appear in every check, not only in “Update everything”.',
  'Ao ver um canal: deslizar devagar para cima já não vai para o canal anterior em vez do seguinte.':
      'Watching a channel: swiping up slowly no longer goes to the previous channel instead of the next one.',
  'Computador: com mais de 200 listas, verifica 16 ao mesmo tempo em vez de 8.':
      'Computer: with more than 200 playlists, checks 16 at the same time instead of 8.',
  'As que funcionam estão em Ver TV.':
      'The ones that work are in Watch TV.',
  'Abre-as em «Ver já» ou envia-as para Ver TV.':
      'Open them in “Watch now” or send them to Watch TV.',
  'Falta 1 lista difícil. A app continua a tentar sozinha.':
      '1 difficult playlist left. The app keeps trying on its own.',
  'Faltam {0} listas difíceis. A app continua a tentar sozinha.':
      '{0} difficult playlists left. The app keeps trying on its own.',
  'As primeiras já dão imagem. No fim podes enviá-las para Ver TV.':
      'The first ones already show a picture. At the end you can send them to Watch TV.',
  '{0} não funcionam e {1} ficaram inconclusivas.':
      '{0} don’t work and {1} were inconclusive.',
  'Ver todas as que funcionam':
      'See all that work',
  'Pronto: 1 lista a funcionar':
      'Done: 1 playlist working',
  'Pronto: {0} listas a funcionar':
      'Done: {0} playlists working',
  'Portugal':
      'Portugal',
  'Brasil':
      'Brazil',
  'Espanha':
      'Spain',
  'França':
      'France',
  'Reino Unido':
      'United Kingdom',
  'Irlanda':
      'Ireland',
  'Estados Unidos':
      'United States',
  'Canadá':
      'Canada',
  'México':
      'Mexico',
  'Alemanha':
      'Germany',
  'Áustria':
      'Austria',
  'Suíça':
      'Switzerland',
  'Itália':
      'Italy',
  'Países Baixos':
      'Netherlands',
  'Bélgica':
      'Belgium',
  'Suécia':
      'Sweden',
  'Noruega':
      'Norway',
  'Dinamarca':
      'Denmark',
  'Finlândia':
      'Finland',
  'Islândia':
      'Iceland',
  'Polónia':
      'Poland',
  'Chéquia':
      'Czechia',
  'Eslováquia':
      'Slovakia',
  'Hungria':
      'Hungary',
  'Roménia':
      'Romania',
  'Bulgária':
      'Bulgaria',
  'Grécia':
      'Greece',
  'Chipre':
      'Cyprus',
  'Malta':
      'Malta',
  'Turquia':
      'Turkey',
  'Albânia':
      'Albania',
  'Ex-Jugoslávia':
      'Ex-Yugoslavia',
  'Sérvia':
      'Serbia',
  'Croácia':
      'Croatia',
  'Bósnia':
      'Bosnia',
  'Eslovénia':
      'Slovenia',
  'Montenegro':
      'Montenegro',
  'Macedónia do Norte':
      'North Macedonia',
  'Ucrânia':
      'Ukraine',
  'Rússia':
      'Russia',
  'Lituânia':
      'Lithuania',
  'Letónia':
      'Latvia',
  'Estónia':
      'Estonia',
  'Arménia':
      'Armenia',
  'Azerbaijão':
      'Azerbaijan',
  'Israel':
      'Israel',
  'Irão':
      'Iran',
  'Curdistão':
      'Kurdistan',
  'Países árabes':
      'Arab countries',
  'Marrocos':
      'Morocco',
  'Índia':
      'India',
  'Paquistão':
      'Pakistan',
  'Bangladexe':
      'Bangladesh',
  'Filipinas':
      'Philippines',
  'Indonésia':
      'Indonesia',
  'Austrália':
      'Australia',
  'Nova Zelândia':
      'New Zealand',
  'Quénia':
      'Kenya',
  'Angola':
      'Angola',
  'Moçambique':
      'Mozambique',
  'Argentina':
      'Argentina',
  'Chile':
      'Chile',
  'Colômbia':
      'Colombia',
  'Peru':
      'Peru',
  'Equador':
      'Ecuador',
  'Venezuela':
      'Venezuela',
  'Uruguai':
      'Uruguay',
  'Suriname':
      'Suriname',
  'Europa':
      'Europe',
  'América':
      'America',
  'América Latina':
      'Latin America',
  'Ásia':
      'Asia',
  'África':
      'Africa',
  'Procurar canal, programa ou grupo':
      'Find a channel, show or group',
  'Ordem e filtros':
      'Sort and filter',
  'Mostrar só':
      'Show only',
  'Com programação':
      'With listings',
  'HD e 4K':
      'HD and 4K',
  'Fixados':
      'Pinned',
  'Grupos da lista':
      'Groups in this list',
  'Fixar em cima':
      'Pin to top',
  'Tirar dos fixados':
      'Unpin',
  '{0} fica em cima':
      '{0} is pinned',
  '{0} volta à lista':
      '{0} is back in the list',
  '{0} grupos':
      '{0} groups',
  'Tirar o filtro {0}':
      'Remove the {0} filter',
  'Voltar à ordem da lista':
      'Back to list order',
  'Nenhum canal com estes filtros.':
      'No channels match these filters.',
  'Nada com esse nome nesta lista.':
      'Nothing by that name in this list.',
  'Esta lista não tem a programação deste canal.':
      'This list has no listings for this channel.',
  'Resultados':
      'Results',
  'Ordem':
      'Order',
  'Da lista':
      'From the list',
  'Fixado':
      'Pinned',
  '1 equipa':
      '1 team',
  '{0} equipas':
      '{0} teams',
  'A app':
      'The app',
  'A mais leve':
      'The lightest',
  'Abre formatos que o outro não abre':
      'Opens formats the other one can’t',
  'Ajustar o ecrã ao canal':
      'Match the screen to the channel',
  'Aproxima o centro':
      'Zooms in on the centre',
  'Avançado reposto':
      'Advanced settings reset',
  'Canais que corrigiste à mão':
      'Channels you corrected by hand',
  'Começar pelas mais prováveis':
      'Start with the most likely ones',
  'Como o Gestor testa as listas. Também abre em «Como verificar».':
      'How the Manager tests lists. Also opens from “How to check”.',
  'Correções apagadas':
      'Corrections cleared',
  'Cópia e estatísticas':
      'Backup and statistics',
  'Direto':
      'Live TV',
  'Enche o ecrã e corta as margens':
      'Fills the screen and crops the edges',
  'Enche o ecrã e deforma':
      'Fills the screen and distorts',
  'Espaço para recuar':
      'Space for rewinding',
  'Evita soluços. A TV pode ficar preta uns segundos ao mudar.':
      'Avoids stutter. The TV may go black for a few seconds when it switches.',
  'Exportar':
      'Export',
  'Importar':
      'Import',
  'Imagem':
      'Picture',
  'Internet':
      'Internet',
  'Som':
      'Sound',
  'Fora do Wi-Fi, pergunta antes de descarregar a programação, carregar os canais de uma lista ou verificar listas.':
      'Away from Wi-Fi, asks before downloading the TV guide, loading a list’s channels or checking lists.',
  'Junta ao que tens ou substitui tudo.':
      'Adds to what you have or replaces everything.',
  'Letras e botões maiores':
      'Larger text and buttons',
  'Listas, favoritos, resultados, o Gestor e as definições num ficheiro. Inclui as credenciais das listas: guarda-o em local seguro.':
      'Lists, favourites, results, the Manager and settings in one file. It includes the lists’ credentials: keep it somewhere safe.',
  'Mais é mais rápido, mas pesa na rede. No computador, com mais de 200 listas, o 8 passa a 16.':
      'More is faster but heavier on the network. On a computer, with more than 200 lists, 8 becomes 16.',
  'Mostra a imagem inteira':
      'Shows the whole picture',
  'Mostra mais em cada ecrã':
      'Shows more on each screen',
  'Nada com esse nome. Experimenta «volume», «idioma» ou «cópia».':
      'Nothing with that name. Try “volume”, “language” or “backup”.',
  'Nenhum':
      'None',
  'Nunca':
      'Never',
  'O do VLC':
      'VLC’s',
  'O mais fluido':
      'The smoothest',
  'O que aparece':
      'What is shown',
  'O que vês':
      'What you watch',
  'O tamanho das letras e dos botões.':
      'The size of text and buttons.',
  'O teste':
      'The test',
  'Obriga ao formato largo':
      'Forces widescreen',
  'Onde ver':
      'Where to watch',
  'Os dados ficam só neste aparelho. Desligam-se ou apagam-se em Definições › Dados guardados.':
      'The data stays on this device only. Turn it off or delete it in Settings › Saved data.',
  'Os que marcaste no «Onde ver» com «Este não é o canal».':
      'The ones you marked in “Where to watch” with “This is not the channel”.',
  'Para canais antigos':
      'For older channels',
  'Para quando algo falha':
      'For when something fails',
  'Para voltares atrás num canal que está a dar.':
      'To go back on a channel that is on air.',
  'Pede uma boa ligação':
      'Needs a good connection',
  'Podes desligar este aviso em Definições › Geral › Poupar dados móveis.':
      'You can turn this notice off in Settings › General › Save mobile data.',
  'Procurar nas definições':
      'Search settings',
  'Que listas':
      'Which lists',
  'Repor':
      'Reset',
  'Repor o Avançado':
      'Reset Advanced',
  'Se vires o ecrã preto ou cores erradas':
      'If you see a black screen or wrong colours',
  'Sempre, mesmo sem ser preciso':
      'Always, even when not needed',
  'Sobre a app':
      'About the app',
  'Só com o motor mpv':
      'Only with the mpv engine',
  'Só o liga quando é preciso':
      'Turns on only when needed',
  'Só precisas disto se a imagem falhar ou se te pedirem um valor.':
      'You only need this if the picture fails or someone asks you for a value.',
  'Tira as riscas de alguns canais.{0}':
      'Removes the lines on some channels.{0}',
  'Usar o do VLC':
      'Use VLC’s',
  'Vale para todos os canais.':
      'Applies to every channel.',
  'Volta aos valores de origem, só nesta página.':
      'Back to the original values, on this page only.',
  'Vídeo no destaque':
      'Video in the featured area',
  'destaque sem vídeo':
      'featured without video',
  'para às {0}':
      'stops at {0}',
  'recua no direto':
      'rewinds live TV',
  'sem recuar':
      'no rewinding',
  'todas':
      'all',
  'vídeo no destaque':
      'featured with video',
  '{0} ao mesmo tempo':
      '{0} at a time',
  '◀ ▶ mudam o valor. OK fecha.':
      '◀ ▶ change the value. OK closes.',
  'Geral':
      'General',
  'Ajuda e sobre':
      'Help and about',
  'Avançado':
      'Advanced',
  '0 a 9':
      '0 to 9',
  'Abre a lista de canais.':
      'Opens the channel list.',
  'Abre a lista ou o canal.':
      'Opens the list or channel.',
  'Abre uma lista enquanto o resto continua.':
      'Opens a list while the rest carries on.',
  'Aprender':
      'Learn',
  'Aprender a usar':
      'Learn how to use it',
  'Aqui, em Definições, Dados guardados.':
      'Here, in Settings, Saved data.',
  'Aqui, no mesmo sítio.':
      'Here, in the same place.',
  'As tuas listas e os teus canais':
      'Your lists and your channels',
  'Com os atalhos do teclado e do rato.':
      'With keyboard and mouse shortcuts.',
  'Com os botões do comando.':
      'With the remote buttons.',
  'Com os gestos do telemóvel.':
      'With phone gestures.',
  'Corrige o canal, e a app lembra-se.':
      'Corrects the channel, and the app remembers.',
  'Deslizar no meio':
      'Swipe in the middle',
  'Deslizar à direita':
      'Swipe on the right',
  'Deslizar à esquerda':
      'Swipe on the left',
  'Ecrã inteiro.':
      'Full screen.',
  'Edita a lista.':
      'Edits the list.',
  'Encontrar listas que funcionam':
      'Finding lists that work',
  'Enter no jogo':
      'Enter on the match',
  'Levar as listas para a TV ou o telemóvel':
      'Taking your lists to the TV or phone',
  'Manter o dedo na lista':
      'Hold a list',
  'Manter o dedo no canal':
      'Hold a channel',
  'Mostra as opções da lista ou do canal.':
      'Shows the options for the list or channel.',
  'Mostra e esconde os comandos.':
      'Shows and hides the controls.',
  'Mostra os canais que o dão.':
      'Shows the channels showing it.',
  'Mostra os comandos.':
      'Shows the controls.',
  'Mostra os detalhes e o que vai dar.':
      'Shows the details and what is on next.',
  'Muda de canal.':
      'Changes channel.',
  'Muda o brilho.':
      'Changes the brightness.',
  'Muda o volume.':
      'Changes the volume.',
  'Mudam de canal.':
      'Change channel.',
  'Mudar de canal, volume e recuar':
      'Changing channel, volume and rewinding',
  'No outro aparelho, em Definições, Dados guardados.':
      'On the other device, in Settings, Saved data.',
  'No outro aparelho, no mesmo sítio.':
      'On the other device, in the same place.',
  'No player':
      'In the player',
  'OK mantido na lista':
      'Hold OK on a list',
  'OK mantido no canal':
      'Hold OK on a channel',
  'OK no jogo':
      'OK on the match',
  'Opções: favorita, editar, remover.':
      'Options: favourite, edit, remove.',
  'Os gestos e os botões, tema a tema.':
      'Gestures and buttons, topic by topic.',
  'Outro aparelho':
      'Another device',
  'Procura listas novas e testa-as.':
      'Finds new lists and tests them.',
  'Procura um canal.':
      'Searches for a channel.',
  'Põe e tira dos favoritos.':
      'Adds to and removes from favourites.',
  'Põe lá as que marcaste.':
      'Puts the ones you ticked there.',
  'Que canal dá cada jogo':
      'Which channel shows each match',
  'Recuam e avançam no direto.':
      'Rewind and fast-forward live TV.',
  'Seta para a direita':
      'Right arrow',
  'Seta para a esquerda':
      'Left arrow',
  'Setas para a esquerda e para a direita':
      'Left and right arrows',
  'Setas para cima e para baixo':
      'Up and down arrows',
  'Tocar':
      'Tap',
  'Tocar no jogo':
      'Tap the match',
  'Vai ao canal com esse número.':
      'Goes to the channel with that number.',
  'Vai aos grupos e ao menu.':
      'Goes to the groups and the menu.',
  'Vai às ações da lista onde estás.':
      'Goes to the actions for the list you are on.',
  'A app mostra os canais das tuas listas. Por onde queres começar?':
      'The app shows the channels in your lists. Where do you want to start?',
  'A app procura na internet e fica com as que funcionam':
      'The app searches the internet and keeps the ones that work',
  'A cópia não tem listas de Ver TV.':
      'The backup has no lists for Watch TV.',
  'A juntar as tuas listas':
      'Adding your lists',
  'A ler a cópia':
      'Reading the backup',
  'A lista está a funcionar.':
      'The list is working.',
  'A lista respondeu, mas sem imagem':
      'The list answered, but with no picture',
  'A procura continua no Gestor.':
      'The search continues in the Manager.',
  'A sintonizar':
      'Tuning in',
  'A testar cada uma':
      'Testing each one',
  'Abrir a cópia':
      'Open the backup',
  'Abrir um ficheiro':
      'Open a file',
  'As listas e os favoritos que já tens noutro lado':
      'The lists and favourites you already have elsewhere',
  'As tuas listas ficam como estão.':
      'Your lists stay as they are.',
  'As tuas listas já cá estão':
      'Your lists are here',
  'Assim que houver imagem, aparece aqui.':
      'As soon as there is a picture, it shows up here.',
  'Cola o link da tua lista':
      'Paste your list link',
  'Colar':
      'Paste',
  'Começar':
      'Get started',
  'Confirma se o link está completo e se a lista ainda está dentro do prazo.':
      'Check that the link is complete and the list has not expired.',
  'Corrigir o link':
      'Fix the link',
  'Escreve o link da tua lista':
      'Type your list link',
  'Escreve primeiro o link.':
      'Type the link first.',
  'Esta lista não respondeu':
      'This list did not answer',
  'Experimentar':
      'Try it',
  'Explorar sem ajuda':
      'Explore on my own',
  'Fica com as que derem imagem. O resto continua no Gestor.':
      'It keeps the ones with a picture. The rest continues in the Manager.',
  'Ficar com a lista':
      'Keep the list',
  'Há 1 lista a funcionar.':
      '1 list is working.',
  'Há {0} listas a funcionar.':
      '{0} lists are working.',
  'Isto não parece o link de uma lista. Confirma se está completo.':
      'This does not look like a list link. Check that it is complete.',
  'Já tenho uma lista':
      'I already have a list',
  'Já tens TV':
      'You have TV',
  'Link da lista':
      'List link',
  'Nenhuma destas listas respondeu':
      'None of these lists answered',
  'Nenhuma lista deu imagem':
      'No list gave a picture',
  'No aparelho onde já tens tudo, abre Definições, Dados guardados, Exportar cópia. Depois passa o ficheiro para aqui.':
      'On the device where you already have everything, open Settings, Saved data, Export backup. Then bring the file here.',
  'Não foi possível procurar':
      'Could not search',
  'O {0} está a dar, e há mais {1} canais.':
      '{0} is on, and there are {1} more channels.',
  'O {0} está a dar.':
      '{0} is on.',
  'Os canais que a app experimentou não abriram. Outros podem abrir: podes ficar com ela e ver.':
      'The channels the app tried did not open. Others might: you can keep it and see.',
  'Os sítios onde a app procura não responderam. Confirma a ligação à internet.':
      'The places the app searches did not answer. Check your internet connection.',
  'Procurar listas por mim':
      'Find lists for me',
  'Procurar outras por mim':
      'Find others for me',
  'Saem listas novas todos os dias: podes tentar mais tarde ou usar um link teu.':
      'New lists come out every day: try again later or use a link of your own.',
  'Serve M3U, Xtream ou portal com MAC. A app percebe qual é.':
      'M3U, Xtream or a MAC portal all work. The app figures out which one it is.',
  'Trazer de outro aparelho':
      'Bring from another device',
  'Um link, um ficheiro ou os dados que te deram':
      'A link, a file or the details you were given',
  'Vamos pôr TV a dar':
      'Let’s get TV on',
  'Veio 1 lista.':
      '1 list came over.',
  'Veio 1 lista. Escolhe um canal em Ver TV.':
      '1 list came over. Pick a channel in Watch TV.',
  'Ver a introdução outra vez':
      'See the introduction again',
  'Ver agora':
      'Watch now',
  'Ver todos os canais':
      'See all channels',
  'Vieram {0} listas.':
      '{0} lists came over.',
  'Vieram {0} listas. Escolhe um canal em Ver TV.':
      '{0} lists came over. Pick a channel in Watch TV.',
  'Vêm as listas, os favoritos e as definições.':
      'It brings the lists, favourites and settings.',
  'À procura de TV':
      'Looking for TV',
  'Abre a lista de canais sem sair daqui.':
      'Opens the channel list without leaving this screen.',
  'Aparecem os comandos.':
      'The controls show up.',
  'Botão direito na lista':
      'Right-click the list',
  'Carrega em L':
      'Press L',
  'Carrega em OK':
      'Press OK',
  'Carrega em Voltar':
      'Press Back',
  'Carrega na seta para cima':
      'Press the up arrow',
  'Carrega para cima':
      'Press up',
  'Desliza para cima no meio':
      'Swipe up in the middle',
  'Desliza à direita':
      'Swipe on the right',
  'Isso mesmo':
      'That’s it',
  'Mantém o dedo na lista':
      'Hold your finger on the list',
  'Mexe o rato':
      'Move the mouse',
  'Muda o volume. À esquerda, o brilho.':
      'Changes the volume. On the left, the brightness.',
  'Muda para o canal seguinte.':
      'Goes to the next channel.',
  'O resto está em Definições, Ajuda e sobre.':
      'The rest is in Settings, Help and about.',
  'Percebi':
      'Got it',
  'Procura listas novas, testa cada uma e deixa-te ver as boas logo que aparecem.':
      'It finds new lists, tests each one and lets you watch the good ones as soon as they show up.',
  'Sai do canal e mostra as tuas listas.':
      'Leaves the channel and shows your lists.',
  'Saltar':
      'Skip',
  'Toca no vídeo':
      'Tap the video',
  'para a editar, pôr nos favoritos ou remover.':
      'to edit it, add it to favourites or remove it.',
  '«Atualizar tudo» faz o trabalho.':
      '“Update everything” does the work.',
  'Dicas na primeira vez':
      'First-time tips',
  'Uma ajuda curta quando abres algo novo.':
      'A short tip when you open something new.',
  'Experimentar num canal':
      'Try it on a channel',
  'esta semana':
      'this week',
  'Ações para as listas':
      'Actions for the lists',
  'Ir para':
      'Go to',
  'ações para as listas':
      'actions for the lists',
  'ir para…':
      'go to…',
  'onde estavas':
      'where you were',
  'filtros':
      'filters',
  'escolher':
      'choose',
  'favorito ou remover':
      'favourite or remove',
  'procurar e verificar':
      'search and check',
  'atualizar tudo':
      'update everything',
  'Juntar e verificar':
      'Add and check',
  'Procurar e verificar':
      'Search and check',
  'Escolher e juntar':
      'Choose and add',
  'Escolher e verificar':
      'Choose and check',
  'Em inglês: os botões das janelas «Juntar listas» já aparecem traduzidos.':
      'In English: the buttons in the “Add lists” windows are now translated.',
  ' em {0}':
      ' in {0}',
  '1 ainda não está em Ver TV.':
      '1 is not in Watch TV yet.',
  '{0} ainda não estão em Ver TV.':
      '{0} are not in Watch TV yet.',
  '1 lista funciona':
      '1 list works',
  '{0} listas funcionam':
      '{0} lists work',
  'nenhuma lista funciona':
      'no list works',
  '1 lista funciona, de {0} verificadas':
      '1 list works, out of {0} checked',
  '{0} listas funcionam, de {1} verificadas':
      '{0} lists work, out of {1} checked',
  'Atenção: 1 das que marcaste não funciona.':
      'Note: 1 of the lists you ticked does not work.',
  'Atenção: {0} das que marcaste não funcionam.':
      'Note: {0} of the lists you ticked do not work.',
  'Desmarca as que queres tirar.':
      'Untick the ones you want to remove.',
  'Marcar':
      'Tick',
  'Desmarcar':
      'Untick',
  'Enviar {0} e tirar {1}':
      'Send {0} and remove {1}',
  'Escolher as que saem':
      'Choose which to remove',
  'Fica':
      'Stays',
  'Sai':
      'Goes',
  'Ficar só com estas':
      'Keep only these',
  'Juntar às que tenho':
      'Add to what I have',
  'Trocar as que falharam':
      'Replace the failed ones',
  'Já estão em Ver TV.':
      'They are already in Watch TV.',
  'Marca as listas que queres: por estado, por servidor ou uma a uma.':
      'Tick the lists you want: by status, by server or one by one.',
  'Não sai nenhuma e as repetidas não se duplicam.':
      'Nothing is removed and repeated lists are not duplicated.',
  'O que fica em Ver TV?':
      'What stays in Watch TV?',
  'Saem as que deixaram de funcionar. As favoritas ficam.':
      'The ones that stopped working are removed. Favourites stay.',
  'Saem todas as outras, menos as favoritas.':
      'All the others are removed, except favourites.',
  'Saem todas as outras.':
      'All the others are removed.',
  'Ver TV fica com {0}':
      'Watch TV will have {0}',
  'Ver resultado':
      'See result',
  'Verificar a que falta':
      'Check the remaining one',
  'Verificar as {0} que faltam':
      'Check the {0} remaining',
  'Voltar atrás':
      'Go back',
  'entra 1':
      '1 added',
  'entram {0}':
      '{0} added',
  'sai 1':
      '1 removed',
  'saem {0}':
      '{0} removed',
  'já lá estão todas':
      'all already there',
  'lista em Ver TV':
      'list in Watch TV',
  'listas em Ver TV':
      'lists in Watch TV',
  'Ainda não estão em Ver TV.':
      'They are not in Watch TV yet.',
  'Gestor: cada filtro tem uma caixa que marca as listas desse estado. Marca «Funcionam», junta «Inconclusivas» e tira à mão as que não queres.':
      'Manager: each filter has a box that ticks the lists with that status. Tick “Working”, add “Inconclusive” and untick by hand the ones you don’t want.',
  'Gestor: os botões de baixo agem só nas listas marcadas e dizem quantas são. Sem nada marcado, propõem enviar as que funcionam.':
      'Manager: the buttons at the bottom only act on the ticked lists and say how many there are. With nothing ticked, they offer to send the ones that work.',
  'Enviar para Ver TV com um toque: juntar às que tens, trocar as que falharam ou ficar só com estas. Vês logo com quantas listas ficas.':
      'Send to Watch TV with one tap: add to what you have, replace the failed ones or keep only these. You see right away how many lists you will have.',
  'Ao enviar, podes escolher uma a uma as listas que saem de Ver TV. Se sair alguma, há «Desfazer».':
      'When sending, you can choose one by one which lists leave Watch TV. If any is removed, you can undo it.',
  'O fim da verificação vê-se bem: o cartão fica verde, e há um aviso se estiveres mais abaixo no Gestor.':
      'The end of the check is easy to see: the card turns green, and there is a notice if you are further down in the Manager.',
  'A verificação em curso não muda: o que marcares vale para a próxima.':
      'The current check doesn’t change: what you tick applies to the next one.',
  'Na TV, os cartões de «Ver já» já mostram uma imagem do canal, também nas boxes com pouca memória ou ocupadas a verificar.':
      'On TV, the “Watch now” cards now show a picture of the channel, even on boxes with little memory or busy checking.',
  'Gestor: «Mudar fontes» está sempre no cartão, também durante e depois de «Atualizar tudo». A meio, o que marcares vale para a próxima.':
      'Manager: “Change sources” is always on the card, also during and after “Update everything”. Halfway through, what you tick applies to the next one.',
};
