{
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)];
const dev=$('#dev'),calm=matchMedia('(prefers-reduced-motion:reduce)');
let PRONTO,FIM,N,L,BOAS,FR,G;
const I={tv:'<rect x="3" y="5" width="18" height="13" rx="2"/><path d="M10 9l4 2.5-4 2.500z"/>',caixa:'<path d="M4 8h16v11H4zM3 4h18v4H3zM10 12h4"/>',def:'<circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.600 5.600l2 2M16.400 16.400l2 2M18.400 5.600l-2 2M7.600 16.400l-2 2"/>',parar:'<rect x="7" y="7" width="10" height="10" rx="2"/>',det:'<path d="M8 7h12M8 12h12M8 17h12M4 7h.01M4 12h.01M4 17h.01"/>',play:'<path d="M8 5l11 7-11 7z"/>',info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',lupa:'<circle cx="11" cy="11" r="6"/><path d="M16 16l4 4"/>',seta:'<path d="M9 6l6 6-6 6"/>',mais:'<path d="M12 6h.01M12 12h.01M12 18h.01"/>',x:'<path d="M6 6l12 12M18 6L6 18"/>',certo:'<path d="M5 12l5 5 9-10"/>',ver:'<path d="M4 6h9M4 12h6M4 18h6M14 15l3 3 4-6"/>',guardar:'<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',lixo:'<path d="M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13"/>',roda:'<path d="M20 11a8 8 0 10-2 6M20 5v6h-6"/>'};
const ic=n=>`<svg viewBox="0 0 24 24" aria-hidden="true">${I[n]}</svg>`;
const CAN=[['Canal Um','#0f5fd7','noticias'],['Desporto 1','#c22a2a','jogo'],['Mar TV','#0d7f8c','filme'],['Cinema Um','#6a2fb3','filme'],['Notícias 24','#a81f3a','noticias'],['Canal Norte','#1f7a4d','noticias'],['Motor Total','#d2551b','jogo'],['Séries HD','#38439b','filme'],['Canal Dois','#137a9e','filme'],['Desporto 2','#8c1d1d','jogo']];
const HOST=['mira','atlas','faro','serra','lince','onda','vega','duna','zimbro','tejo','cais','norte'];
const nome=l=>String(l.id).padStart(3,'0')+l.h.toUpperCase();
/* cada lista: começa, acaba, resultado. Os tempos seguem a simulação. */
function gera(g){
 G=g;L=[];const por=(h,a,b,r,dif)=>L.push({h,a,b,r,dif,id:L.length+1});
 if(!g){PRONTO=198;FIM=456;
  for(let i=0;i<40;i++)por(HOST[i%11],Math.max(0,1+i-6),4+i*.96,'ok');
  for(let i=0;i<8;i++)por('faro',42+i*8,54+i*9.1,'ok');
  for(let i=0;i<8;i++)por(HOST[(i*3)%11],40+i*3,47+i*3.4,'mau');
  for(let i=0;i<19;i++)por(HOST[(i*5)%11],46+i*4,52+i*4.3,'inc');
  for(let i=0;i<9;i++)por('serra',70+i*13,86+i*13.8,'inc');
  for(let i=0;i<5;i++)por('norte',90+i*18,104+i*18,'mau');
  por('norte',160,178,'ok');
  for(let i=0;i<5;i++)por('norte',100+i*18,PRONTO-20+i*5,'inc');
  for(let i=0;i<17;i++)por('norte',PRONTO+i*15,PRONTO+13+i*(FIM-PRONTO-13)/16,'inc',1);
  FR=[[0,'A começar pelas que funcionavam da última vez.'],[9,'As primeiras já dão imagem. Podes abrir uma enquanto o resto continua.'],[44,'As que já conhecias estão feitas. Agora as novas e as que falharam da última vez.'],[88,'O servidor «serra» está lento. As listas dele vão uma a uma.'],[140,'O servidor «norte» falha quase sempre. As outras 17 listas dele ficam para o fim.'],[PRONTO,'A app continua a tentar as 17 difíceis sozinha e junta as que funcionarem. Podes sair daqui.'],[FIM,'Verificação terminada. As inconclusivas voltam a ser testadas na próxima vez.']];
 }else{PRONTO=929;FIM=2118;
  const M=[[0,3],[10,18],[20,25],[40,42],[50,53],[100,132],[200,322],[300,513],[400,705],[441,925]];
  for(let i=1;i<=441;i++){const k=M.findIndex(m=>m[0]>=i),[a,x]=M[k-1],[c,y]=M[k],t=x+(y-x)*(i-a)/(c-a);por(HOST[(i*7)%12],Math.max(0,t-5),t,'ok')}
  for(let i=0;i<414;i++){const t=48+i*(PRONTO-52)/413;por(HOST[(i*5)%12],t-6,t,i%7<2?'mau':'inc')}
  for(let i=0;i<153;i++)por('norte',PRONTO+i*7.7,PRONTO+12+i*(FIM-PRONTO-12)/152,'inc',1);
  FR=[[0,'A começar pelas que funcionavam da última vez.'],[9,'As primeiras já dão imagem. Podes abrir uma enquanto o resto continua.'],[50,'Agora as novas, das mais recentes para as mais antigas, uma de cada servidor primeiro.'],[190,'O servidor «norte» falha quase sempre. As outras 153 listas dele ficam para o fim.'],[420,'Já dá para ver TV à vontade. O resto continua sozinho.'],[PRONTO,'A app continua a tentar as 153 difíceis sozinha e junta as que funcionarem. Podes sair daqui.'],[FIM,'Verificação terminada. As inconclusivas voltam a ser testadas na próxima vez.']];
 }
 N=L.length;BOAS=L.filter(l=>l.r=='ok').sort((a,b)=>a.b-b.b);BOAS.forEach((l,i)=>{l.c=CAN[i%CAN.length];l.q=1200+(i*739)%7800});
 L.forEach((l,i)=>{l.f=l.b<43?0:i%3?1:2;l.val=['25/04/2027','31/01/2027','15/03/2027','02/02/2027','30/09/2027'][i%5];l.m=l.r=='ok'?null:l.r=='mau'?(i%3?'rec':'teste'):l.h=='norte'?(i%4?'uso':'tempo'):l.h=='serra'?'tempo':i%3?'vazio':'tempo'});
 TOT={};for(const l of L)TOT[l.h]=(TOT[l.h]||0)+(l.r=='ok'?1:.001);
 $('#tT').max=FIM;S.sel=new Set();S.ab=new Set();S.fil=S.mot=null;S.q='';
}
let S={dev:innerWidth<700?'phone':'win',t:0,play:true,real:false,pl:null,parado:false,meta:100,cont:false,v:'srv',ab:new Set(),sel:new Set(),fil:null,mot:null,q:'',det:false},last={},foco=null,scale=1,prev=0;
const tv=()=>S.dev=='tv',phone=()=>S.dev=='phone';
/* até onde vai: à meta escolhida ou ao «Pronto» */
const alvo=()=>G&&S.meta&&!S.cont?BOAS[S.meta-1].b:Infinity;
const falta=t=>{const s=Math.min(alvo(),PRONTO)-t;if(s<10)return['quase','']; if(s<55)return[Math.round(s/10)*10,'s'];return[Math.max(1,Math.round(s/60)),'min']};
const est=(l,t)=>t>=l.b?l.r:t>=l.a?'e':'';
const nav=['tv|Ver TV','caixa|Gestor','def|Definições'].map((x,i)=>{const[a,b]=x.split('|');return`<b class="${i==1?'on':''}">${ic(a)}${b}</b>`}).join('');
function mount(){
 dev.className=S.dev;S.pl=null;S.det=false;last={};fk='';
 dev.innerHTML=(S.dev=='win'?'<div class="tit"><span>TVIntel</span><i>–</i><i>□</i><i>✕</i></div>':phone()?'<div class="stat"><span>21:46</span><span>88%</span></div>':'')
 +`<div class="app">${phone()?'':`<div class="rail">${nav}</div>`}<div class="col"><main><h2>Gestor</h2>
 <div class="card"><div class="cima"><div class="gr"><div><span class="g" id="n">0</span><p id="ti"></p></div><div><span class="g m" id="nv"></span><p>verificadas</p></div><div><span class="g m" id="nf"></span><p>por verificar</p></div><div id="tp"></div></div><div class="acts" id="ac"></div></div>
 <div id="meta" hidden></div><div id="pts" role="img"></div><div class="leg" id="leg"></div><div id="frase">${ic('info')}<span aria-live="polite"></span></div></div>
 <div class="vja"><div class="vj"><h3>Ver já</h3><span id="vs"></span></div><div id="fila"></div></div>
 <div class="lst"><div class="lh"><h3>As minhas listas</h3><div class="sg"><button data-v2="srv" data-k="v-srv">Por servidor</button><button data-v2="todas" data-k="v-todas">Uma a uma</button></div><label class="pq">${ic('lupa')}<input id="q" placeholder="Procurar servidor ou número" aria-label="Procurar"></label><button class="lk" data-a="todas" data-k="todas">Marcar todas</button><button class="lk" data-a="como" data-k="como">${ic('def')}Como verificar</button></div><div class="fl" id="fl"></div><div id="ls"></div></div></main><div id="bar"></div></div>${phone()?`<div class="nav">${nav}</div>`:''}</div>`;
 $('#pts').innerHTML='<i></i>'.repeat(112);
 $('#remote').hidden=!tv();$$('#segDev button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.dev));
 foco=null;fit();render(true);if(tv())focar($('#fila .c')||$('#ac button:last-child'));
}
const set=(k,v,f)=>{if(last[k]!==v){const o=last[k];last[k]=v;f(v,o)}};
function render(seco){
 const t=S.t=Math.min(S.t,alvo()),mt=t>=alvo(),fim=t>=FIM,pr=t>=PRONTO,ct={ok:0,inc:0,mau:0,e:0,'':0};
 const es=L.map(l=>{const s=est(l,t);ct[s]++;return s});
 if(mt)ct.e=0;
 /* muitas: cada ponto são 9, juntos por resultado */
 let ps=es;if(G){ps=[];for(const k of['ok','inc','mau','e'])for(let i=Math.ceil(ct[k]/9);i-->0;)ps.push(k);ps.length=112}
 $$('#pts i').forEach((e,i)=>{const s=ps[i]||'';if(e.className!=s)e.className=s});
 const feitas=ct.ok+ct.inc+ct.mau;
 set('n',ct.ok,(v,o)=>{const e=$('#n');e.textContent=v;if(!seco&&v>o){e.classList.remove('bump');void e.offsetWidth;e.classList.add('bump')}});
 set('ti',ct.ok==1?'lista a funcionar':'listas a funcionar',v=>$('#ti').textContent=v);
 const[a,u]=S.parado?['Parada','']:mt||pr?['Pronto','']:falta(t);
 set('nv',feitas,v=>$('#nv').textContent=v);set('nf',N-feitas,v=>$('#nf').textContent=v);
 set('tp',S.parado?'<b>Parada</b>':fim?`<b>Pronto</b>, ${N} listas em ${G?'35 min':'7 min 36 s'}`:mt?'<b>Pronto</b>, as outras ficam guardadas':pr?`<b>Pronto</b>, só ${N-feitas==1?'falta 1 difícil':'faltam as difíceis'}`:a=='quase'?'<b>Está quase</b>':`Cerca de <b>${a} ${u}</b> para ${G&&S.meta&&!S.cont?`chegar às ${S.meta}`:'ficar pronto'}`,v=>$('#tp').innerHTML=v);
 set('me',G?`${S.meta}|${S.cont}`:'',v=>{const e=$('#meta');e.hidden=!v;if(v){const tem=foco&&foco.dataset?.m;e.innerHTML='<span>Parar quando houver</span>'+[50,100,200,0].map(m=>`<button data-m="${m}" aria-pressed="${(S.cont?0:S.meta)==m}">${m||'Verificar todas'}</button>`).join('');if(tem&&tv())focar($(`[data-m="${tem}"]`))}});
 $('#pts').setAttribute('aria-label',`${feitas} de ${N} verificadas`);
 set('leg',`${ct.ok}|${ct.inc}|${ct.mau}|${N}`,()=>$('#leg').innerHTML=`<span class="ok">${ct.ok} ${ct.ok==1?'funciona':'funcionam'}</span><span class="inc">${ct.inc} ${ct.inc==1?'inconclusiva':'inconclusivas'}</span><span class="mau">${ct.mau} não ${ct.mau==1?'funciona':'funcionam'}</span>${G?'<span class="rst">Cada ponto são 9 listas</span>':''}`);
 set('ac',S.parado?'p':mt?'m':fim?'f':pr?'r':'v',v=>{const tinha=foco&&foco.closest?.('#ac');$('#ac').innerHTML=v=='p'?`<button class="b p" data-a="cont">${ic('play')}Continuar</button>`:v=='m'?`<button class="b" data-a="resto">${ic('play')}Verificar o resto</button><button class="b p" data-a="vertv">${ic('tv')}Ver TV</button>`:v=='f'?`<button class="b" data-a="ini">${ic('roda')}Atualizar tudo</button><button class="b p" data-a="vertv">${ic('tv')}Ver TV</button>`:v=='r'?`<button class="b" data-a="det">${ic('det')}Detalhes</button><button class="b p" data-a="vertv">${ic('tv')}Ver TV</button>`:`<button class="b" data-a="parar">${ic('parar')}Parar</button><button class="b" data-a="det">${ic('det')}Detalhes</button>`;if(tinha&&tv())focar($('#ac button:last-child'))});
 let f=FR[0];for(const x of FR)if(t>=x[0])f=x;
 if(mt)f=[0,`Já tens ${S.meta} a funcionar. As outras ${N-feitas} ficam guardadas para quando quiseres.`];
 set('f',f[1],v=>{const e=$('#frase span');e.textContent=v;if(!seco){e.className='';void e.offsetWidth;e.className='in'}});
 const vis=BOAS.filter(l=>t>=l.b);
 set('fila',Math.min(20,vis.length),(v,o=0)=>{const q=$('#fila');
  if(!v){q.innerHTML='<div class="vaz">A primeira lista a dar imagem aparece aqui.</div>';return}
  if(v<o||!o)q.innerHTML='';
  for(let i=q.children.length;i<v;i++){const l=BOAS[i],b=document.createElement('button');b.className='c'+(seco?'':' new');b.dataset.l=i;b.setAttribute('aria-label',`Ver ${l.c[0]}, lista ${nome(l)}`);
   b.innerHTML=`<span class="lg" style="background:${l.c[1]}">${l.c[0].split(' ').map(x=>/\d/.test(x)?x:x[0]).join('')}${ic('play')}</span><strong>${l.c[0]}</strong><small>${nome(l)}, ${l.q.toLocaleString('pt-PT')} canais</small>`;q.append(b)}
  if(v==20)q.insertAdjacentHTML('beforeend','<button class="c mais" data-a="vertv">Ver todas em Ver TV</button>');
  if(tv()&&!foco?.isConnected)focar($('#fila .c'))});
 set('vs',vis.length?'As novas entram à direita':'',v=>$('#vs').textContent=v);
 lista(es,t);if(S.det)detalhes(es,t);
 $('#tT').value=t;$('#tO').textContent=`${Math.floor(t/60)}:${String(Math.floor(t%60)).padStart(2,'0')}`;
 $('#tPlay').textContent=S.t>=FIM||mt?'Repetir':S.play&&!S.parado?'Pausa':'Continuar';
 if(S.pl)set('pill',pr||mt?'pronto':'',(v,o)=>{$('#pill')?.remove();if(v&&o===''){$('#pl').insertAdjacentHTML('beforeend',`<div id="pill" role="status">Pronto: ${ct.ok} listas a funcionar</div>`);setTimeout(()=>$('#pill')?.remove(),5000)}});
}
function ver(i){const l=BOAS[i];S.pl={i,de:i};delete last.pill;
 dev.insertAdjacentHTML('beforeend',`<div id="pl"><canvas width="960" height="540"></canvas><div class="in"><p><b>${l.c[0]}</b><small>${nome(l)}. O servidor «${l.h}» espera; os outros continuam.</small></p><button class="b p" data-a="fechar">Voltar ao Gestor</button></div></div>`);
 last.pill=S.t>=Math.min(PRONTO,alvo())?'pronto':'';if(tv())focar($('#pl button'));desenha()}
function fechar(){const i=S.pl.i;$('#pl').remove();S.pl=null;if(tv())focar($(`#fila [data-l="${i}"]`))}
function desenha(){if(S.pl)draw($('#pl canvas'),BOAS[S.pl.i].c[2],performance.now()/1000+S.pl.i*9)}
function agir(a){
 if(a=='fechar')fechar();
 if(a=='fdet')fecharDet();if(a=='det')abrirDet();
 if(a=='menu')nota('Menu: verificar, enviar, guardar, remover');if(a=='como')nota('«Como verificar» fica como hoje');
 if(a=='todas'){const v=L.filter(l=>serve(l,S.t)),td=v.every(l=>S.sel.has(l.id));v.forEach(l=>td?S.sel.delete(l.id):S.sel.add(l.id));render()}
 if(a=='parar'){S.parado=true;render()}
 if(a=='cont'){S.parado=false;S.play=true;render()}
 if(a=='ini')ir(0);
 if(a=='resto'){S.cont=true;S.play=true;render()}
 if(a=='vertv')nota('Abre Ver TV, como hoje');
}
/* ---------- as listas ---------- */
const MOT={uso:['MAC em uso noutro aparelho','com o MAC em uso'],tempo:['Sem resposta a tempo','sem resposta a tempo'],vazio:['A lista não tem canais','sem canais'],rec:['Acesso recusado','com o acesso recusado'],teste:['Falta o canal de teste','sem o canal de teste']};
const dom=h=>h+({norte:'.gentv.to',serra:'.123tv.to'}[h]||'-tv.com');
const FON=['Ver TV','listas-do-dia.net','@canal_listas'];
const cont=(ls,t)=>{const c={ok:0,inc:0,mau:0,e:0,'':0};for(const l of ls)c[est(l,t)]++;return c};
const barra=(c,n)=>`<span class="bb" aria-hidden="true">${['ok','inc','mau','e'].map(k=>c[k]?`<i class="${k}" style="flex:${c[k]}"></i>`:'').join('')}${c['']?`<i style="flex:${c['']}"></i>`:''}</span>`;
const serve=(l,t)=>(!S.fil||est(l,t)==S.fil)&&(!S.mot||(est(l,t)==l.r&&l.m==S.mot))&&(!S.q||(dom(l.h)+' '+String(l.id).padStart(3,'0')).includes(S.q.toLowerCase()));
const grupos=ls=>{const g=new Map();for(const l of ls)(g.get(l.h)||g.set(l.h,[]).get(l.h)).push(l);return[...g].sort((a,b)=>TOT[b[0]]-TOT[a[0]])};
let TOT={};
const cx1=(on,meio)=>`<span class="cb${on?' on':meio?' meio':''}">${on?ic('certo'):''}</span>`;
function porque(ls,t){const c={};for(const l of ls)if(est(l,t)==l.r&&l.m)c[l.m]=(c[l.m]||0)+1;return Object.entries(c).sort((a,b)=>b[1]-a[1])}
const linha=(l,t,so)=>{const s=est(l,t),on=S.sel.has(l.id);return`<div class="li${on?' sel':''}"><button class="lb" data-id="${l.id}" data-k="i${l.id}" aria-pressed="${on}">${cx1(on)}<b>${String(l.id).padStart(3,'0')}${so?'':` <span>${dom(l.h)}</span>`}</b><small class="${s}">${s=='ok'?`Funciona, até ${l.val}`:s=='e'?'A verificar':s?MOT[l.m][0]:'Na fila'}</small>${s=='ok'?`<span class="etv" title="Em Ver TV">${ic('tv')}</span>`:''}</button><button class="mm" data-a="menu" data-k="n${l.id}" aria-label="Ações da lista ${l.id}">${ic('mais')}</button></div>`};
function lista(es,t){
 const vis=L.filter(l=>serve(l,t)),c=cont(L,t),sig=[c.ok,c.inc,c.mau,c.e,N,S.v,[...S.ab],S.sel.size,[...S.sel][0],S.fil,S.mot,S.q].join('|');
 set('lista',sig,()=>{
 $$('[data-v2]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v2==S.v));
 const todas=vis.length&&vis.every(l=>S.sel.has(l.id));$('[data-a=todas]').textContent=todas?'Desmarcar todas':'Marcar todas';
 $('#fl').innerHTML=[[null,'Todas',N],['ok','Funcionam',c.ok],['inc','Inconclusivas',c.inc],['mau','Não funcionam',c.mau]].map(([k,a,b])=>`<button data-f="${k||''}" data-k="f${k}" class="${k||''}" aria-pressed="${S.fil==k&&!S.mot}">${a} <em>${b}</em></button>`).join('')+(S.mot?`<button data-f="" data-k="fm" aria-pressed="true">${MOT[S.mot][0]} ${ic('x')}</button>`:'');
 let h='';
 if(!vis.length)h='<p class="nada">Nenhuma lista com este filtro.</p>';
 else if(S.v=='todas')h=`<div class="gl">${vis.slice(0,60).map(l=>linha(l,t)).join('')}</div>`+(vis.length>60?`<p class="nada">Mais ${vis.length-60} ao descer (na app aparecem à medida que desces).</p>`:'');
 else h=grupos(vis).map(([k,ls])=>{const c=cont(ls,t),ab=S.ab.has(k),n=ls.filter(l=>S.sel.has(l.id)).length,pq=porque(ls,t)[0],fe=c.ok+c.inc+c.mau;
  const res=!fe?(c.e?'A verificar':'Na fila'):c.ok?`<b class="ok">${c.ok==1?'1 funciona':c.ok+' funcionam'}</b>`:c.e||c['']?'Ainda nenhuma':`<b class="nn">Nenhuma funciona</b>`;
  return`<div class="gp${ab?' ab':''}"><div class="gh"><button class="gc" data-g="${k}" data-k="c${k}" aria-label="Marcar as ${ls.length} de ${dom(k)}" aria-pressed="${n==ls.length}">${cx1(n==ls.length,n)}</button><button class="gb" data-ab="${k}" data-k="g${k}" aria-expanded="${ab}"><span class="gn"><b>${dom(k)}</b><small>${ls.length==1?'1 lista':ls.length+' listas'}</small></span>${barra(c,ls.length)}<span class="gr2">${res}<small>${pq?`${pq[1]} ${MOT[pq[0]][1]}`:c.ok?`até ${ls.filter(l=>l.r=='ok').map(l=>l.val).sort((a,b)=>b.slice(-4)-a.slice(-4))[0]}`:''}</small></span>${ic('seta')}</button></div>${ab?`<div class="gl">${ls.slice(0,60).map(l=>linha(l,t,1)).join('')}</div>`:''}</div>`}).join('');
 $('#ls').innerHTML=h;
 const k=S.sel.size,al=k?`${k==1?'1 lista marcada':k+' listas marcadas'}`:vis.length==N?`Todas as ${N} listas`:`${vis.length} listas deste filtro`;
 $('#bar').className=k?'on':'';$('#bar').innerHTML=`<span>${al}</span>${[['ver','Verificar'],['tv','Enviar para Ver TV','p'],['guardar','Guardar'],['lixo','Remover','rm']].map(([i,x,cl])=>`<button class="b ${cl||''}" data-a="demo" data-k="b${i}" data-x="${x}">${ic(i)}<span>${phone()&&i=='tv'?'Enviar':x}</span></button>`).join('')}`;
 reporFoco()})}
/* ---------- detalhes ---------- */
const PAS=['A ligar ao servidor','A ler os canais','A ver se dá imagem'];
function abrirDet(){if(S.det)return;S.det=true;delete last.det;dev.insertAdjacentHTML('beforeend',`<div id="dt" role="dialog" aria-label="Detalhes"><div id="dtf" data-a="fdet"></div><div id="dtp"><div class="dh"><h3>Detalhes</h3><button class="ib" data-a="fdet" data-k="fdet" aria-label="Fechar">${ic('x')}</button></div><div id="dtc"></div></div></div>`);render();if(tv())focar($('#dt .ib'))}
function fecharDet(){$('#dt')?.remove();S.det=false;if(tv())focar($('[data-a=det]')||$('#ac button:last-child'))}
function detalhes(es,t){const c=cont(L,t),fe=c.ok+c.inc+c.mau,mt=t>=alvo(),fim=t>=FIM,ag=mt||S.parado?[]:L.filter(l=>est(l,t)=='e').slice(0,phone()?4:5);
 const f3=ag.map(l=>Math.min(2,Math.floor((t-l.a)/(l.b-l.a)*3)));
 set('det',[c.ok,c.inc,c.mau,ag.map(l=>l.id),f3,S.parado].join('|'),()=>{
 const pq=porque(L,t),mx=pq[0]?.[1]||1,gs=grupos(L).map(([k,ls])=>[k,ls,cont(ls,t)]).filter(x=>x[2].ok+x[2].inc+x[2].mau).sort((a,b)=>b[2].ok/b[1].length-a[2].ok/a[1].length||b[2].ok-a[2].ok);
 const max=6,gm=gs.length>max?[...gs.slice(0,3),...gs.slice(-3)]:gs;
 $('#dtc').innerHTML=`<section class="rs"><b class="ok">${c.ok}</b><span>de ${fe} verificadas funcionam</span>${barra(c,N)}</section>
 ${ag.length?`<section><h4>Agora</h4>${ag.map((l,i)=>`<div class="ag"><span class="ps" aria-hidden="true">${[0,1,2].map(k=>`<i class="${k<f3[i]?'f':k==f3[i]?'a':''}"></i>`).join('')}</span><p><b>${String(l.id).padStart(3,'0')} ${dom(l.h)}</b><small>${PAS[f3[i]]}</small></p><button class="ib" data-a="demo" data-x="Cancelar só esta lista" data-k="x${l.id}" aria-label="Cancelar esta">${ic('x')}</button></div>`).join('')}${c['']?`<p class="nt">Mais ${c['']} à espera</p>`:''}</section>`:''}
 ${pq.length?`<section><h4>Porque não deram</h4>${pq.map(([m,n])=>`<button class="mo" data-mot="${m}" data-k="mo${m}"><span>${MOT[m][0]}</span><em>${n}</em><i style="width:${n/mx*100}%"></i></button>`).join('')}<p class="nt">Escolhe um motivo para ver essas listas.</p></section>`:''}
 ${gm.length?`<section><h4>Servidores</h4>${gm.map(([k,ls,c],i)=>`${gs.length>max&&i==3?`<p class="nt">Mais ${gs.length-max} pelo meio</p>`:''}<div class="sv"><b>${dom(k)}</b><span>${c.ok} de ${c.ok+c.inc+c.mau}</span>${barra(c,ls.length)}</div>`).join('')}</section>`:''}
 <section><h4>Fontes</h4>${FON.map((f,i)=>{const ls=L.filter(l=>l.f==i),c=cont(ls,t);return`<div class="fo"><p><b>${f}</b><small>${ls.length} listas</small></p><span class="ok">${c.ok} ${c.ok==1?'funciona':'funcionam'}</span></div>`}).join('')}<div class="fo er"><p><b>@listas_antigas</b><small>O canal não respondeu.</small></p><button class="b" data-a="demo" data-x="Volta a procurar só nesta fonte" data-k="rep">${ic('roda')}Tentar outra vez</button></div></section>
 <section><h4>Antes disto</h4><div class="fo"><p><b>Enviar para Ver TV</b><small>Terminada às 21:44, 12 listas</small></p></div><div class="fo"><p><b>Verificação</b><small>Terminada às 18:10, 38 de 96 funcionam</small></p></div></section>`;
 reporFoco()})}
let nt;function nota(x){$('#pill')?.remove();clearTimeout(nt);dev.insertAdjacentHTML('beforeend',`<div id="pill" role="status" style="z-index:12">${x}</div>`);nt=setTimeout(()=>$('#pill')?.remove(),2500)}
function ir(t){if(S.pl)fechar();if(S.det)fecharDet();S.t=t;S.play=true;S.parado=false;S.cont=false;const q=$('#fila');last={};q.innerHTML='';q.scrollLeft=0;render(true);if(tv())focar($('#fila .c')||$('#ac button:last-child'))}
/* comando: o foco anda para o vizinho mais perto nessa direção */
const cx=e=>{const r=e.getBoundingClientRect();return{x:(r.left+r.right)/2,y:(r.top+r.bottom)/2,l:r.left,r:r.right,t:r.top,b:r.bottom}};
const chaveDe=e=>e?.dataset.k||(e?.dataset.l!=null?'l'+e.dataset.l:e?.dataset.a?'a'+e.dataset.a:e?.dataset.m!=null?'m'+e.dataset.m:'');
let fk='';
function focar(e){if(!e)return;$$('.foc').forEach(x=>x.classList.remove('foc'));foco=e;fk=chaveDe(e);e.classList.add('foc');
 const q=e.closest('#fila'),suave=calm.matches?'auto':'smooth';if(q)q.scrollTo({left:e.offsetLeft-q.offsetLeft-60,behavior:suave});
 const c=e.closest('#dtc,main');if(c){const a=e.getBoundingClientRect(),z=c.getBoundingClientRect(),m=70*scale;if(e.closest('.card')&&c.tagName=='MAIN')c.scrollTo({top:0,behavior:suave});else if(a.top<z.top+m)c.scrollBy({top:(a.top-z.top-m)/scale,behavior:suave});else if(a.bottom>z.bottom-m)c.scrollBy({top:(a.bottom-z.bottom+m)/scale,behavior:suave})}}
const ambito=()=>$('#pl')||$('#dt')||$('.app');
const porChave=k=>$$('button',ambito()).find(e=>chaveDe(e)==k);
function reporFoco(){if(tv()&&fk&&!foco?.isConnected){const e=porChave(fk);if(e){foco=e;e.classList.add('foc')}}}
function tecla(k){
 if(S.pl){if(k=='Escape'||k=='Enter')fechar();return}
 if(k=='Enter'){foco?.click();return}
 if(k=='Escape'){if(S.det)fecharDet();else focar($('#ac button:last-child'));return}
 if(!foco?.isConnected){focar($('button',ambito()));return}
 const o=cx(foco),h=k=='ArrowLeft'||k=='ArrowRight',d=k=='ArrowLeft'||k=='ArrowUp'?-1:1;let m=null,mv=1e9;
 for(const e of $$('button:not(:disabled)',ambito())){if(e==foco)continue;const p=cx(e);if(!(p.r-p.l))continue;
  let v;if(h){if((p.x-o.x)*d<=2||Math.min(p.b,o.b)-Math.max(p.t,o.t)<4)continue;v=Math.abs(p.x-o.x)}
  else{if(d>0?p.t<o.b-6:p.b>o.t+6)continue;v=Math.abs(p.y-o.y)*3+Math.max(0,p.l-o.x,o.x-p.r)}
  if(v<mv){mv=v;m=e}}
 focar(m)}
dev.addEventListener('click',e=>{const c=e.target.closest('.c:not(.mais)'),a=e.target.closest('[data-a]'),m=e.target.closest('[data-m]'),o=e.target.closest('[data-id],[data-g],[data-ab],[data-f],[data-v2],[data-mot]')?.dataset;if(o){const al=(ids)=>{const td=ids.every(x=>S.sel.has(x));ids.forEach(x=>td?S.sel.delete(x):S.sel.add(x))};if(o.id)al([+o.id]);else if(o.g)al(L.filter(l=>l.h==o.g&&serve(l,S.t)).map(l=>l.id));else if(o.ab)S.ab.has(o.ab)?S.ab.delete(o.ab):S.ab.add(o.ab);else if(o.f!=null){S.fil=o.f||null;S.mot=null}else if(o.v2)S.v=o.v2;else if(o.mot){fecharDet();S.mot=o.mot;S.fil=null;S.v='srv';S.ab=new Set();rolarListas()}render();if(o.mot&&tv())focar($('#fl button:last-child'))}else if(m){S.meta=+m.dataset.m;S.cont=false;S.play=true;render()}else if(c)ver(+c.dataset.l);else if(a)a.dataset.a=='demo'?nota(a.dataset.x):agir(a.dataset.a)});
dev.addEventListener('input',e=>{if(e.target.id=='q'){S.q=e.target.value.trim();render()}});
function rolarListas(l=$('.lst')){const m=$('main');m.scrollTop+=(l.getBoundingClientRect().top-m.getBoundingClientRect().top)/scale-14}
addEventListener('keydown',e=>{if(e.target.closest?.('header,#try,#remote,#tempo')||e.target.id=='q'&&!['Escape','ArrowDown'].includes(e.key))return;if(!tv()){if(e.key=='Escape')S.pl?fechar():S.det&&fecharDet();return}if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Enter','Escape'].includes(e.key)){e.preventDefault();tecla(e.key)}});
$$('#remote button').forEach(b=>b.onclick=()=>tecla(b.dataset.k));
$('#segDev').onclick=e=>{const v=e.target.dataset.v;if(v){S.dev=v;mount()}};
$('#segN').onclick=e=>{const v=e.target.dataset.n;if(v)tam(v=='1000')};
function tam(g){if(S.pl)fechar();if(S.det)fecharDet();gera(g);S.t=0;S.play=true;S.parado=S.cont=false;$$('#segN button').forEach(b=>b.setAttribute('aria-pressed',(b.dataset.n=='1000')==g));mount()}
$('#tReal').onclick=e=>{S.real=!S.real;e.target.setAttribute('aria-pressed',S.real)};
$('#tPlay').onclick=()=>{if(S.t>=FIM||S.t>=alvo())return ir(0);if(S.parado){S.parado=false;S.play=true}else S.play=!S.play;render()};
$('#tT').oninput=e=>{const p=S.play;S.t=+e.target.value;S.parado=false;if(S.t>alvo())S.cont=true;if(G&&S.meta&&S.t<BOAS[S.meta-1].b)S.cont=false;render(true);S.play=p};
const T=[['As listas por servidor','O motivo aparece uma vez por servidor. Abre um para ver as listas dele.',()=>{tam(false);ir(FIM);S.ab.add('norte');render();rolarListas($('.gp.ab').previousElementSibling.previousElementSibling);if(tv())focar($('[data-ab=norte]'))}],
 ['Os Detalhes','O que está a acontecer, porque falharam, e que servidores e fontes valem a pena.',()=>{tam(false);ir(150);abrirDet()}],
 ['Ver as primeiras a chegar','O número sobe, os pontos acendem e as listas entram em «Ver já».',()=>{tam(false);ir(0)}],
 ['Abrir uma a meio','O canal abre logo. Só o servidor dessa lista espera; os outros continuam.',()=>{tam(false);ir(30);ver(3)}],
 ['Um servidor que falha','A frase explica porque é que 17 listas ficam para o fim.',()=>{tam(false);ir(136)}],
 ['1000 listas, parar às 100','Pára sozinha quando há listas que cheguem. O resto fica guardado.',()=>{S.meta=100;tam(true);ir(70)}],
 ['1000 listas, todas','Sem meta, para quando a queres deixar a trabalhar.',()=>{S.meta=0;tam(true);ir(60)}],
 ['O momento do «Pronto»','«Ver TV» passa a botão principal e as difíceis continuam sozinhas.',()=>{tam(false);ir(PRONTO-12)}],
 ['Pronto, com um canal aberto','Um aviso curto por cima do vídeo, sem o interromper.',()=>{tam(false);ir(PRONTO-20);ver(6)}],
 ['Tudo acabado','O resumo final, com o tempo que demorou.',()=>{tam(false);ir(FIM)}]];
$('#tries').innerHTML=T.map(x=>`<button><b>${x[0]}</b><span>${x[1]}</span></button>`).join('');
$$('#tries button').forEach((b,i)=>b.onclick=()=>{T[i][2]();$('#stage').scrollIntoView({block:'center',behavior:calm.matches?'auto':'smooth'})});
function fit(){const w=dev.offsetWidth,h=dev.offsetHeight,m=phone()?12:tv()?10:0,aw=$('#stage').clientWidth-32-m*2,ah=Math.max(420,innerHeight-(tv()?310:190));scale=Math.min(1.1,aw/w,Math.max(ah/h,phone()?.8:.5));dev.style.transform=`scale(${scale})`;dev.style.left=dev.style.top=m+'px';$('#fit').style.width=w*scale+m*2+'px';$('#fit').style.height=h*scale+m*2+'px'}
addEventListener('resize',fit);
function anda(now){const d=Math.min(.1,(now-prev)/1000);prev=now;if(S.play&&!S.parado&&S.t<FIM){S.t=Math.min(FIM,S.t+d*(S.real?1:G?24:8));render()}if(!calm.matches)desenha();requestAnimationFrame(anda)}
const h=location.hash.slice(1).split('-');gera(h[0].endsWith('k'));h[0]=h[0].replace('k','');$$('#segN button').forEach(b=>b.setAttribute('aria-pressed',(b.dataset.n=='1000')==!!G));if(['phone','win','tv'].includes(h[0]))S.dev=h[0];
mount();if(h[1]){ir(+h[1]);S.play=false;render(true);if(h[2]=='l'){S.ab.add('norte');render(true);rolarListas($('.gp.ab').previousElementSibling.previousElementSibling)}else if(h[2]=='d'){abrirDet();if(h[3])$('#dtc').scrollTop=+h[3]}else if(h[2])ver(+h[2])}
requestAnimationFrame(x=>{prev=x;anda(x)});
}
