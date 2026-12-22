const CH=[
 {n:101,id:'d1',name:'Desporto 1',tag:'D1',c:'#0d7a4a',sc:'jogo',now:'Vale do Tejo – Atlético da Barra',from:'18:45',to:'20:50',p:54,next:'Resumo da jornada',nt:'20:50',grp:'Desporto'},
 {n:102,id:'n24',name:'Notícias 24',tag:'24',c:'#b3262e',sc:'noticias',now:'Jornal da Noite',from:'19:58',to:'21:15',p:12,next:'Debate da semana',nt:'21:15',grp:'Informação'},
 {n:103,id:'cin',name:'Cinema Um',tag:'C1',c:'#8a4b12',sc:'filme',now:'A Estrada do Norte',from:'19:10',to:'21:05',p:58,next:'O Farol',nt:'21:05',grp:'Cinema'},
 {n:104,id:'mar',name:'Mar Azul',tag:'MA',c:'#0b6b8f',sc:'mar',now:'Recifes do Atlântico',from:'19:30',to:'20:25',p:80,next:'Baleias dos Açores',nt:'20:25',grp:'Documentários'},
 {n:105,id:'d2',name:'Desporto 2',tag:'D2',c:'#0d5a7a',sc:'jogo',now:'Serra FC – Ribeira',from:'20:00',to:'21:55',p:9,next:'Ciclismo: melhores momentos',nt:'21:55',grp:'Desporto'},
 {n:106,id:'cin2',name:'Cinema Dois',tag:'C2',c:'#5d3a86',sc:'filme',now:'Última Carreira',from:'20:00',to:'21:40',p:8,next:'Noite Branca',nt:'21:40',grp:'Cinema'}];
const LI=[
 ['Casa','Portal','casa.exemplo','Funciona',412,1],['Sala do Zé','M3U','ze.exemplo','Funciona',1280,0],['Desporto HD','Xtream','hd.exemplo','Funciona',236,1],
 ['Reserva','Portal','reserva.exemplo','Inconclusiva',98,0],['Férias','M3U','ferias.exemplo','Funciona',540,0],['Antiga','Portal','antiga.exemplo','Não funciona',0,0]]
 .map(([name,t,h,st,n,fav])=>({name,t,h,st,n,fav}));
const T={vt:['Vale do Tejo','#c8322f','#fff'],ab:['Atlético da Barra','#1d57c9','#fff'],sf:['Serra FC','#138a52','#f4d54a'],ri:['Ribeira','#f0b429','#1b1b1b'],pn:['Porto Novo','#5b7fd8','#fff'],ol:['Olival','#4a8f2a','#fff'],mf:['Monte Frio','#8c97a8','#1b2a4a'],es:['Estrela da Costa','#e2632b','#fff'],na:['Naval','#0f3f8f','#fff'],cp:['Campo Alto','#7b3fa0','#fff'],nw:['Northwick','#b01f3b','#fff'],hv:['Harrow Vale','#2b9bd1','#fff'],ca:['Castellar','#e9c22e','#8a1420'],lm:['Los Molinos','#ddd','#b01f3b']};
const DAYS=['Seg 21','Hoje','Qua 23','Qui 24','Sáb 26'];
const g=(k,t,st,a,b,sa,sb,ch,src)=>({k,t,st,a,b,sa,sb,ch,src});
const GM=[
 [g('Liga Nacional','18:00','fim','na','cp',1,1,'Desporto 1',2),g('Liga Nacional','20:15','fim','ol','mf',0,3,'Desporto 2',2)],
 [g('Liga Nacional','18:45','vivo','vt','ab',2,1,'Desporto 1',4),g('Liga Nacional','20:00','vivo','sf','ri',0,0,'Desporto 2',3),g('Liga Nacional','21:15','','pn','ol',null,null,'Desporto 1',4),g('Liga Nacional','15:30','fim','es','mf',3,0,'Desporto 1',4),
  g('Taça Inglesa','20:30','','nw','hv',null,null,'Desporto 2',3),g('Liga Espanhola','21:00','','ca','lm',null,null,null,0)],
 [g('Taça da Liga','19:00','','ab','sf',null,null,'Desporto 1',4),g('Taça da Liga','21:15','','ri','vt',null,null,'Desporto 1',4)],
 [g('Liga Espanhola','17:00','','lm','ca',null,null,'Desporto 2',2)],
 [g('Taça Inglesa','15:00','','hv','nw',null,null,'Desporto 2',3),g('Liga Nacional','18:00','','mf','vt',null,null,'Desporto 1',4),g('Liga Nacional','20:30','','cp','es',null,null,null,0)]];
GM[1][0].min=67;GM[1][1].min=9;
const FAVT=new Set(['vt']);const FAVC=new Set(['d1','n24','cin','mar','d2']);
