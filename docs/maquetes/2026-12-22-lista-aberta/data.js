/* [nome, grupo, a dar, início, fim, a seguir, descrição]; «#» = título no meio dos canais */
const RAW=[
 ['# Generalistas'],
 ['PT: Canal Um','Portugal','Jornal da Noite','19:58','21:15','Debate da semana','As notícias do dia, com reportagem na ponte nova da Ribeira.'],
 ['PT: Canal Dois','Portugal','Recifes do Atlântico','19:30','20:25','Baleias dos Açores','Uma equipa mergulha nas montanhas submarinas ao largo das ilhas.'],
 ['PT: Mar TV','Portugal','A Casa da Praia','19:45','20:40','Perdidos na Serra','Rita volta à vila e encontra a casa vendida.'],
 ['PT: Canal Norte','Portugal','Portugal à Mesa','20:00','20:50','Noite de Fado','Receitas de inverno em Trás-os-Montes.'],
 ['PT: Ribeira TV','Portugal','Preço Final','19:50','20:35','Jornal da Ribeira','Seis concorrentes, uma montra e um minuto para decidir.'],
 ['# Informação'],
 ['PT: Notícias 24','Portugal','Hora de Fecho','20:00','21:00','Mapa do Mundo','O resumo dos mercados e a previsão do tempo para amanhã.'],
 ['PT: Direto Informação','Portugal','Frente a Frente','19:30','20:30','Edição da Noite','Dois autarcas discutem os transportes da área metropolitana.'],
 ['# Desporto'],
 ['Desporto 1 FHD','Desporto','Vale do Tejo – Atlético da Barra','18:45','20:50','Resumo da jornada','Liga Nacional, 15.ª jornada, em direto do Estádio do Rio.'],
 ['Desporto 2 FHD','Desporto','Serra FC – Ribeira','20:00','21:55','Ciclismo: melhores momentos','Liga Nacional, 15.ª jornada.'],
 ['Desporto 3 HD','Desporto','Basquetebol: Naval – Olival','19:30','21:15','Futsal em revista','Primeiro jogo da meia-final.'],
 ['Desporto 4 HD','Desporto','Volta à Costa','19:00','20:45','Vela: Taça das Ilhas','A etapa rainha, com três subidas.'],
 ['Motor Total','Desporto','Rali do Pinhal','20:05','21:00','Oficina','Terceira especial noturna.'],
 ['# Cinema e séries'],
 ['Cinema Um','Cinema','A Estrada do Norte','19:10','21:05','O Farol','Um camionista aceita levar uma passageira que não diz para onde vai.'],
 ['Cinema Dois','Cinema','Última Carreira','20:00','21:40','Noite Branca','O condutor do elétrico 12 faz a volta de despedida.'],
 ['Cinema Clássico','Cinema','O Homem do Cais','19:20','21:10','Rua Sem Saída','Policial de 1951, em cópia restaurada.'],
 ['Séries HD','Cinema','Arquivo Morto','20:00','20:50','Linha Cruzada','Uma caixa sem etiqueta reabre um caso com vinte anos.'],
 ['# Documentários'],
 ['Mar Azul','Documentários','Jardins de Coral','19:40','20:30','O Grande Azul','Como um recife recupera de um verão quente.'],
 ['Terra Viva','Documentários','Lobos do Barroso','19:55','20:50','Aves de Passagem','Um inverno com a alcateia.'],
 ['História HD','Documentários','A Rota do Sal','19:15','20:20','Castelos da Raia','Do Algarve às salinas do interior.'],
 ['Planeta 4K','Documentários','Céus do Alentejo','20:00','21:00','Vulcões','Uma noite inteira a olhar para cima.'],
 ['# Infantil'],
 ['Bolinha TV','Infantil','Os Amigos da Horta','20:00','20:25','Boa Noite, Lua','A Cenoura perdeu o chapéu.'],
 ['Pirilampo','Infantil','Piratas de Banheira','19:50','20:15','Letras Dançantes','O barco de borracha sai para o mar alto.'],
 ['# Internacionais'],
 ['UK: Northwick One','Reino Unido','The Evening Post','20:00','20:30','Harbour Lane','News and weather.'],
 ['UK: Northwick Two','Reino Unido','Garden Rescue Week','19:30','20:30','Quiz Night','A back yard in three days.'],
 ['UK: Harrow Sport','Reino Unido','Northwick – Harrow Vale','19:45','21:45','Post Match','Taça Inglesa, em direto.'],
 ['ES: Castellar Uno','Espanha','Telediario','20:00','20:45','La Plaza','Las noticias del día.'],
 ['ES: Los Molinos TV','Espanha','Cocina de Casa','19:45','20:30','Cine de Barrio','Tres platos con garbanzos.'],
 ['# Rádio'],
 ['Rádio Ribeira','Rádios','Fim de Tarde','18:00','21:00','Noite Calma','Música e trânsito.'],
 ['Rádio Serra','Rádios','Discos Pedidos','20:00','22:00','Madrugada','Pedidos dos ouvintes.']];
const SCN={Portugal:'noticias',Desporto:'jogo',Cinema:'filme','Documentários':'mar',Infantil:'mar','Reino Unido':'noticias',Espanha:'noticias','Rádios':'filme'};
const mins=s=>{const[a,b]=s.split(':');return a*60+ +b},NOW=mins('20:12');
let num=0;
const CH=RAW.map((r,i)=>{
 if(r[0][0]=='#')return{i,sep:r[0].slice(2)};
 const[name,grp,now,from,to,next,desc]=r,w=name.replace(/^[A-Z]{2}: /,'').replace(/ (FHD|HD|4K)$/,'').split(' ');
 /* a cor sai do nome: o mesmo canal tem sempre a mesma */
 let h=7;for(const c of name)h=(h*31+c.charCodeAt(0))%3600;
 return{i,n:++num,name,grp,now,from,to,next,desc,tag:(w[1]?w[0][0]+w.at(-1)[0]:w[0].slice(0,2)).toUpperCase(),hue:h*137%360,
  sc:{'UK: Harrow Sport':'jogo','PT: Canal Dois':'mar','PT: Mar TV':'filme'}[name]||SCN[grp],p:Math.round((NOW-mins(from))/(mins(to)-mins(from))*100),left:mins(to)-NOW}});
/* os que vêm depois do seguinte (hoje a app mostra até três) */
const LATER={Portugal:['Última Edição','Cinema da Meia-Noite'],Desporto:['Jornal do Desporto','Repetição: Ribeira – Naval'],Cinema:['Sessão da Noite','Curtas'],'Documentários':['Rios de Portugal','Máquinas'],Infantil:['Histórias de Embalar','Fim de emissão'],'Reino Unido':['Late News','Night Film'],Espanha:['Noticias 2','Cine'],'Rádios':['Noite Dentro','Alvorada']};
const hm=m=>String(Math.floor(m/60)%24).padStart(2,'0')+':'+String(m%60).padStart(2,'0');
for(const c of CH)if(!c.sep)c.later=LATER[c.grp].map((t,k)=>[hm(mins(c.to)+(k+1)*50),t]);
const GR=Object.keys(SCN),byN=n=>CH.find(c=>c.n==n).i;
const FAV=new Set([2,8,10,15].map(byN)),SEEN=[10,8,1,15,18].map(byN);
