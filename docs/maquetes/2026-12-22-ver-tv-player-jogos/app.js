{
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)];
const dev=$('#dev'),calm=matchMedia('(prefers-reduced-motion: reduce)');
const S={dev:innerWidth<760?'phone':'win',hero:'big',sec:'ver',day:1,ch:0,hide:false,vivo:false,flt:'Todas',q:'',jog:0,slow:false,net:false,land:false,heroVis:true};
let pl,ghost,lay,cur,scale=1,ht,gt,pt,fh;
const K=()=>calm.matches?0.001:S.slow?4:1;
const IN='cubic-bezier(.05,.7,.1,1)',MV='cubic-bezier(.4,0,.1,1)',OUT='cubic-bezier(.3,0,.8,.15)';
const an=(e,f,d,o={})=>e.animate(f,{duration:d*K(),easing:IN,fill:'both',...o});
const once=(e,f,d,o)=>an(e,f,d,o).finished.then(a=>a.cancel(),()=>{});
const now=()=>performance.now()/1000;

/* ícones */
const P={
 tv:'<rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="m8 3 4 4 4-4M10.5 11v5l4-2.5z"/>',
 ball:'<circle cx="12" cy="12" r="9"/><path d="m12 8 3.8 2.8-1.5 4.4H9.7l-1.5-4.4zM12 8V3.200M15.800 10.800l4.600-1.500M14.300 15.200l2.900 4M9.700 15.200l-2.900 4M8.200 10.800 3.600 9.300"/>',
 box:'<rect x="3" y="4" width="18" height="5" rx="1.5"/><path d="M5 9v9.500A1.500 1.500 0 0 0 6.500 20h11a1.500 1.500 0 0 0 1.500-1.500V9M10 13h4"/>',
 gear:'<circle cx="12" cy="12" r="3"/><circle cx="12" cy="12" r="6.500"/><path d="M12 2.800v2.700M12 18.500v2.700M2.800 12h2.700M18.500 12h2.700M5.500 5.500l1.900 1.900M16.600 16.600l1.900 1.900M18.500 5.500l-1.900 1.900M7.400 16.600l-1.900 1.900"/>',
 find:'<circle cx="10.500" cy="10.500" r="6.500"/><path d="m20 20-4.800-4.800"/>',
 back:'<path d="M20 12H5M11 5.500 4.500 12l6.500 6.500"/>',
 list:'<path d="M9 6h11M9 12h11M9 18h11M4.500 6h.01M4.500 12h.01M4.500 18h.01"/>',
 full:'<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>',
 swap:'<path d="M4 8h15l-4-4M20 16H5l4 4"/>',
 rate:'<path d="M4.500 17.500a9 9 0 1 1 15 0M12 14l4-5"/>',
 src:'<path d="M12 4 3 9l9 5 9-5zM3 14.500l9 5 9-5"/>',
 vol:'<path d="M4 9.500v5h3.500L12 19V5L7.500 9.500zM15.500 9a4 4 0 0 1 0 6M18 6.500a8 8 0 0 1 0 11"/>',
 mute:'<path d="M4 9.500v5h3.500L12 19V5L7.500 9.500zM16 9.500l5 5M21 9.500l-5 5"/>',
 b10:'<path d="M5 5v5h5M5.500 10a8 8 0 1 1-1 5"/>',f10:'<path d="M19 5v5h-5M18.500 10a8 8 0 1 0 1 5"/>',
 eye:'<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12z"/><circle cx="12" cy="12" r="2.800"/>',
 eyex:'<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM4 4l16 16"/>',
 edit:'<path d="M4 20h4L19 9l-4-4L4 16z"/>',bin:'<path d="M5 7h14M9 7V4h6v3M7 7l1 13h8l1-13"/>',ok:'<path d="m5 12.500 4.500 4.500L19 7.500"/>',
 more:'<path d="M12 5.500h.01M12 12h.01M12 18.500h.01" stroke-width="3"/>',
 star:'<path d="m12 3.500 2.600 5.500 6 .8-4.400 4.200 1.100 6-5.300-2.900L6.700 20l1.100-6L3.400 9.800l6-.8z"/>'};
const F={play:'<path d="M8 5.200v13.600a1 1 0 0 0 1.500.9l11-6.800a1 1 0 0 0 0-1.800l-11-6.800a1 1 0 0 0-1.500.9z"/>',
 pause:'<rect x="6" y="5" width="4.500" height="14" rx="1.200"/><rect x="13.500" y="5" width="4.500" height="14" rx="1.200"/>',
 prev:'<path d="M18 6v12l-9-6zM6 6h1.500v12H6z"/>',next:'<path d="M6 6v12l9-6zM16.500 6H18v12h-1.500z"/>'};
const I=n=>`<svg ${F[n]?'class="f" ':''}viewBox="0 0 24 24" aria-hidden="true">${F[n]||P[n]}</svg>`;
const FV=`<svg class="f fv" viewBox="0 0 24 24" aria-hidden="true">${P.star}</svg>`;
const em=k=>`<svg viewBox="0 0 20 22" aria-hidden="true"><path d="M1 2 10 0l9 2v10c0 5-4 8-9 10-5-2-9-5-9-10z" fill="${T[k][1]}"/><path d="M10 0v22c5-2 9-5 9-10V2z" fill="${T[k][2]}" opacity=".3"/><circle cx="10" cy="10" r="3.500" fill="${T[k][2]}"/></svg>`;
const lg=c=>`<span class="lg" style="background:${c.c}">${c.tag}</span>`;
const big=()=>S.dev!='phone';
const left=c=>{const m=s=>{const[a,b]=s.split(':');return a*60+ +b};return Math.round((m(c.to)-m(c.from))*(1-c.p/100))};

/* --- montagem --- */
const fora=(t,p)=>`<div class="out"><div class="ti">${t}</div><p>${p}</p></div>`;
const nav=()=>`<nav aria-label="Secções">${big()?'<div class="logo">TV</div>':''}<i class="pill"></i>${[['ver','tv','Ver TV'],['jogos','ball','Jogos'],['gestor','box','Gestor'],['def','gear','Definições']].map(([k,i,n])=>`<button data-f data-go="${k}">${I(i)}${n}</button>`).join('')}</nav>`;
function mount(){
 closeLay(true);closePlayer(true);S.land=false;dev.className=S.dev+(S.hero=='small'?' small':'');dev.style.setProperty('--k',K());
 $('#remote').hidden=S.dev!='tv';
 $$('#segDev button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.dev));$$('#segHero button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.hero));
 dev.innerHTML=`${S.dev=='win'?'<div class="tit"><span>TVIntel</span><i>–</i><i>□</i><i>✕</i></div>':''}${S.dev=='phone'?'<div class="stat"><span>20:12</span><span>5G</span></div>':''}
 <div class="app">${big()?nav():''}<main><div class="sec" data-s="ver"></div><div class="sec" data-s="jogos"></div>
 <div class="sec" data-s="gestor">${fora('Gestor','O Gestor já foi redesenhado. Desta vez leva só os acertos do relatório: «Remover» afastado das outras ações, uma explicação quando elas estão desligadas, e «Atualizar tudo» a passar a barra de progresso.')}</div>
 <div class="sec" data-s="def">${fora('Definições','Entram aqui dois interruptores: «Vídeo no destaque», ligado de origem, e «Esconder resultados», desligado de origem.')}</div></main>${big()?'':'<div class="veil"></div>'+nav()}</div>`;
 fit();ver();jogos();go(S.sec,true);
 if(S.dev=='tv')focus($('.sec.on [data-f]'));
}
function pill(box,b){const p=box&&$('.pill',box);if(!b||!p)return;p.style.width=b.offsetWidth+'px';p.style.height=b.offsetHeight+'px';p.style.transform=`translate(${b.offsetLeft}px,${b.offsetTop}px)`}
const ORD=['ver','jogos','gestor','def'];
function go(s,first){
 const old=$('.sec.on'),nw=$(`.sec[data-s=${s}]`),d=Math.sign(ORD.indexOf(s)-ORD.indexOf(S.sec))||1;S.sec=s;
 $$('nav button',dev).forEach(b=>b.dataset.go==s?b.setAttribute('aria-current','page'):b.removeAttribute('aria-current'));pill($('nav',dev),$(`[data-go=${s}]`));
 if(old==nw)return;old?.classList.remove('on');nw.classList.add('on');$$('.chips',nw).forEach(c=>pill(c,$('[aria-pressed=true]',c)));edges();
 if(!first){const p=big()?`translateY(${d*18}px)`:`translateX(${d*22}px)`;once(nw,[{opacity:0,transform:p},{opacity:1,transform:'none'}],220);if(s=='jogos'&&S.net)games(0)}
 armHero();tries();
}

/* --- Ver TV --- */
const card=c=>`<button class="chan" data-f data-ch="${c.id}"><span class="tp">${lg(c)}<span>${c.name}</span></span><span class="nw">${c.now}</span><span class="bar"><i style="width:${c.p}%"></i></span></button>`;
const favs=()=>CH.filter(c=>FAVC.has(c.id)).map(card).join('');
function ver(){
 const e=$('[data-s=ver]'),hoje=GM[1].filter(x=>x.ch&&x.st!='fim');
 e.innerHTML=`<section class="hero"><div class="img"><canvas width="720" height="405"></canvas></div><div class="tx"></div><span class="mute">${I('mute')}Sem som</span></section>
 <h2>Favoritos</h2><div class="row" id="favs">${favs()}</div>
 <h2>Hoje há jogo</h2><div class="row">${hoje.map(x=>`<button class="gm" data-f data-game="${GM[1].indexOf(x)}"><span class="w">${x.st=='vivo'?`<span class="live">Ao vivo ${x.min}'</span>`:`<span>${x.t}</span>`}<span>${x.ch}</span></span><span class="tm">${em(x.a)}<span>${T[x.a][0]}</span></span><span class="sc">${sc(x,'sa')}</span><span class="tm">${em(x.b)}<span>${T[x.b][0]}</span></span><span class="sc">${sc(x,'sb')}</span></button>`).join('')}</div>
 <h2>As tuas listas<small>${LI.length}</small></h2><div class="find"><label class="inp" data-f>${I('find')}<input id="q" placeholder="Pesquisar listas e canais" aria-label="Pesquisar listas e canais"></label></div>
 <div class="row"><div class="chips" id="flt"></div></div><div class="grid" id="lists"></div>
 <h2>A tua semana</h2><div class="wk"><div><strong>9 h 18</strong><p>mais 1 h 05 do que na semana passada</p></div><div>${[34,60,22,75,48,100,30].map(h=>`<i style="height:${h}%"></i>`).join('')}</div></div>`;
 S.heroVis=true;hero(true);chips();lists();$$('.row',e).forEach(r=>r.onscroll=()=>edge(r));
 e.onscroll=()=>{const v=e.scrollTop<230;if(v!=S.heroVis){S.heroVis=v;armHero()}};
 $('#q').value=S.q;$('#q').oninput=x=>{S.q=x.target.value;lists()};
}
function hero(quiet){
 const c=CH[S.ch],t=$('.hero .tx');if(!t)return;
 t.innerHTML=`<div class="by"><span class="live">Em direto</span><b>${c.name}</b></div><div class="ti">${c.now}</div><div class="by">${c.from} – ${c.to}<span>Faltam ${left(c)} min</span></div><div class="bar"><i style="width:${c.p}%"></i></div><div class="act"><button class="cta" data-f data-ch="${c.id}">${I('play')}Ver</button><button class="sec2" data-f data-star="${c.id}"><span class="st ${FAVC.has(c.id)?'on':''}">${I('star')}</span>Favorito</button></div>`;
 draw($('.hero canvas'),c.sc,S.ch*40+3);
 if(!quiet){[...t.children].slice(0,4).forEach((x,i)=>an(x,[{opacity:0,transform:'translateY(10px)'},{opacity:1,transform:'none'}],260,{delay:i*25*K()}));once($('.hero .img'),[{opacity:.2},{opacity:1}],300)}
 armHero();
}
function armHero(){clearTimeout(ht);const h=$('.hero');if(!h)return;h.classList.remove('play');if(S.sec!='ver'||pl||!S.heroVis||calm.matches)return;ht=setTimeout(()=>h.classList.add('play'),1500)}
const fl=(l,k)=>k=='Todas'||(k=='Favoritas'?!!l.fav:l.st=={Funcionam:'Funciona',Inconclusivas:'Inconclusiva','Não funcionam':'Não funciona'}[k]);
function chips(){const b=$('#flt');b.innerHTML='<i class="pill"></i>'+['Todas','Funcionam','Inconclusivas','Não funcionam','Favoritas'].map(k=>`<button data-f data-flt="${k}" aria-pressed="${k==S.flt}">${k}<small>${LI.filter(l=>fl(l,k)).length}</small></button>`).join('');pill(b,$('[aria-pressed=true]',b))}
function lists(){
 const q=S.q.trim().toLowerCase(),r=LI.filter(l=>fl(l,S.flt)&&(l.name+l.h).toLowerCase().includes(q)),c=q?CH.filter(c=>c.name.toLowerCase().includes(q)):[];
 $('#lists').innerHTML=r.map(l=>{const i=LI.indexOf(l);return`<div class="lst" data-f role="button" tabindex="0" data-li="${i}"><span class="ic">${I('list')}</span><div><b>${l.name}${l.fav?FV:''}</b><p>${l.t}, ${l.h}</p><p><i class="dot ${l.st[0]=='I'?'i':l.st[0]=='N'?'m':''}"></i>${l.st}${l.n?`, ${l.n} canais`:''}</p></div><button class="more" data-more="${i}" aria-label="Mais ações de ${l.name}">${I('more')}</button></div>`}).join('')+c.map(card).join('')||'<div class="vz">Nada com este nome ou filtro.<br><button data-f data-clr>Mostrar todas as listas</button></div>';
}
const edge=r=>{r.classList.toggle('l',r.scrollLeft>4);r.classList.toggle('r',r.scrollLeft+r.clientWidth<r.scrollWidth-4)},edges=()=>$$('.sec.on .row').forEach(edge);

/* --- Jogos --- */
function sc(x,k){return x.sa==null?'':S.hide?'•':x[k]}
function jogos(){
 $('[data-s=jogos]').innerHTML=`<div class="jt"><div class="ti">Jogos</div><div class="act"><button class="ib" data-f data-vivo aria-pressed="${S.vivo}"><i class="dot m"></i>Ao vivo ${GM[1].filter(x=>x.st=='vivo').length}</button><button class="ib" data-f data-hide aria-pressed="${S.hide}" aria-label="Esconder resultados">${I(S.hide?'eyex':'eye')}<span>Esconder resultados</span></button></div></div>
 <div class="row"><div class="chips" id="days"><i class="pill"></i>${DAYS.map((d,i)=>`<button data-f data-day="${i}" aria-pressed="${i==S.day}">${d}</button>`).join('')}</div></div><div class="jw"><div class="jl" id="jl"></div><aside class="side" id="side"></aside></div>`;
 $$('[data-s=jogos] .row').forEach(r=>r.onscroll=()=>edge(r));paintG();
}
function paintG(){
 const all=GM[S.day],r=all.filter(x=>!S.vivo||x.st=='vivo'),ks=[...new Set(r.map(x=>x.k))];if(!r.includes(all[S.jog]))S.jog=all.indexOf(r[0]);
 $('#jl').innerHTML=ks.map(k=>`<h3>${k}</h3>`+r.filter(x=>x.k==k).map(x=>{const i=all.indexOf(x);return`<button class="jg ${big()&&i==S.jog?'sel':''}" data-f data-j="${i}"><span class="t">${x.st=='vivo'?`<span class="live">${x.min}'</span>`:x.st=='fim'?'Terminado':x.t}</span><span class="tm A">${em(x.a)}<span>${T[x.a][0]}</span>${FAVT.has(x.a)?FV:''}</span>${x.sa==null?'<span class="no">–</span>':`<span class="sc sa">${sc(x,'sa')}</span><span class="dash">–</span><span class="sc sb">${sc(x,'sb')}</span>`}<span class="tm B">${em(x.b)}<span>${T[x.b][0]}</span>${FAVT.has(x.b)?FV:''}</span><span class="ch">${x.ch||'Sem canal'}</span></button>`}).join('')).join('')||'<div class="vz">Nenhum jogo ao vivo neste dia.<br><button data-f data-vivo>Mostrar todos os jogos</button></div>';
 side();
}
const wh=x=>`<div class="big"><span>${em(x.a)}${T[x.a][0]}</span><span class="sc">${x.sa==null?x.t:sc(x,'sa')+' – '+sc(x,'sb')}</span><span>${em(x.b)}${T[x.b][0]}</span></div><p>${x.k}${x.st=='vivo'?`, ${x.min} minutos`:x.st=='fim'?', terminado':', '+DAYS[S.day].toLowerCase()+' às '+x.t}</p><h4>${x.src?'Onde dá':'Ainda sem canal anunciado'}</h4>${[['Casa','a que usaste da última vez'],['Desporto HD','funciona'],['Sala do Zé','funciona'],['Férias','funciona']].slice(0,x.src).map(([l,p],i)=>`<button class="src ${i?'':'um'}" data-f data-play="${x.ch}"><span>${x.ch}<small>${l}, ${p}</small></span><em>${I('play')}Ver</em></button>`).join('')}`;
function side(){const x=GM[S.day][S.jog],e=$('#side');e.style.display=x&&big()?'':'none';if(x)e.innerHTML=wh(x)}
function games(d){
 clearTimeout(gt);const l=$('#jl'),show=()=>{l.style.opacity='';paintG();once(l,d?[{opacity:0,transform:`translateX(${d*36}px)`},{opacity:1,transform:'none'}]:[{opacity:.3},{opacity:1}],230)};
 $('.jt [data-vivo]').setAttribute('aria-pressed',S.vivo);$$('#days button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.day==S.day));pill($('#days'),$('#days [aria-pressed=true]'));
 if(!S.net)return show();
 /* até 700 ms nada muda; só depois aparece a forma das linhas */
 l.style.opacity=.35;gt=setTimeout(()=>{l.style.opacity='';l.innerHTML='<h3>A carregar os jogos…</h3>'+'<div class="sk"></div>'.repeat(5);gt=setTimeout(()=>{d=0;show()},1700)},700);
}
function goal(){
 if(S.sec!='jogos')go('jogos');if(S.day!=1||S.vivo){S.day=1;S.vivo=false;const n=S.net;S.net=false;games(0);S.net=n}
 $('.sec.on').scrollTo(0,0);const x=GM[1][0],b=$('[data-j="0"]'),s=b&&$('.sa',b);if(!s)return;x.sa=x.sa>4?1:x.sa+1;x.min=Math.min(90,x.min+1);$('.live',b).textContent=x.min+"'";side();
 if(S.hide)return toast('O resultado mudou, mas continua escondido');
 an(s,[{transform:'none',opacity:1},{transform:'translateY(-60%)',opacity:0}],130,{easing:OUT}).finished.then(()=>{s.textContent=x.sa;an(s,[{transform:'translateY(70%)',opacity:0},{transform:'none',opacity:1}],240)});
 once(b,[{background:'#1c4aa6'},{background:'#1c4aa6',offset:.5},{background:'#10204a'}],1600,{easing:'linear'});
}

/* --- folhas, menus, avisos --- */
function openLay(html,btn){
 closeLay(true);lay=document.createElement('div');lay.className='lay';const ph=!big();lay.innerHTML=`<div class="scrim"></div><div class="${ph?'sheet':'pop'}" role="dialog">${html}</div>`;dev.append(lay);
 const b=lay.lastChild;lay.firstChild.onclick=()=>closeLay();an(lay.firstChild,[{opacity:0},{opacity:1}],200);
 if(ph){once(b,[{transform:'translateY(100%)'},{transform:'none'}],280);drag(b)}
 else if(S.dev=='win'){const r=rectOf(btn),h=b.offsetHeight,up=r.top+r.height+h+10>740;b.style.left=r.left+r.width-250+'px';b.style.top=(up?r.top-h-6:r.top+r.height+6)+'px';b.style.transformOrigin=up?'92% 100%':'92% 0';an(b,[{opacity:0,transform:'scale(.92)'},{opacity:1,transform:'none'}],180)}
 else{an(b,[{opacity:0,transform:'scale(.96)'},{opacity:1,transform:'none'}],200);lay.back=cur;focus($('[data-f]',b))}
}
function closeLay(q){
 const l=lay;if(!l)return;lay=null;if(q)return l.remove();const b=l.lastChild;l.style.pointerEvents='none';an(l.firstChild,[{opacity:1},{opacity:0}],140);
 an(b,big()?[{opacity:1},{opacity:0,transform:'scale(.97)'}]:[{transform:`translateY(${b._y||0}px)`},{transform:'translateY(100%)'}],big()?120:190,{easing:big()?OUT:'cubic-bezier(.3,0,.9,.6)'}).finished.then(()=>l.remove());if(l.back?.isConnected)focus(l.back)}
/* arrastar a folha: segue o dedo; ao largar, uma mola parte com a velocidade dele */
function drag(b){
 let y0=null,y=0,v=0,ly,lt;
 b.onpointerdown=e=>{if(e.target.closest('button'))return;y0=ly=e.clientY;lt=e.timeStamp;v=0;b.getAnimations().forEach(a=>a.cancel());b.setPointerCapture(e.pointerId)};
 b.onpointermove=e=>{if(y0==null)return;const d=(e.clientY-y0)/scale;y=d<0?d*.2:d;v=(e.clientY-ly)/scale/Math.max(1,e.timeStamp-lt);ly=e.clientY;lt=e.timeStamp;b._y=y;b.style.transform=`translateY(${y}px)`};
 b.onpointerup=b.onpointercancel=()=>{if(y0==null)return;y0=null;if(y>b.offsetHeight*.4||v>.6)return closeLay();let s=v*1000,t=performance.now();
  const f=n=>{if(!b.isConnected||y0!=null)return;const d=Math.min(.02,Math.max(0,n-t)/1000)/Math.max(1,K());t=n;s+=(-320*y-26*s)*d;y+=s*d;b._y=y;b.style.transform=`translateY(${y}px)`;if(Math.abs(y)+Math.abs(s)>.5)requestAnimationFrame(f);else{b.style.transform='';b._y=y=0}};requestAnimationFrame(f)};
}
const listMenu=(i,btn)=>openLay(`${big()?'':`<div class="nm">${LI[i].name}</div>`}${[['play','Abrir'],['star',LI[i].fav?'Tirar das favoritas':'Pôr nas favoritas'],['ok','Verificar agora'],['edit','Editar']].map(([a,n])=>`<button class="mi" data-f data-mi="${n}" data-i="${i}">${I(a)}${n}</button>`).join('')}<button class="mi x" data-f data-mi="Remover" data-i="${i}">${I('bin')}Remover lista…</button>`,btn);
function toast(t){$('.toast')?.remove();const e=document.createElement('div');e.className='toast';e.setAttribute('role','status');e.textContent=t;dev.append(e);an(e,[{opacity:0,transform:'translateY(12px)'},{opacity:1,transform:'none'}],220);setTimeout(()=>{if(e.isConnected)an(e,[{opacity:1},{opacity:0}],150).finished.then(()=>e.remove())},2400)}
function star(id,b){
 const on=!FAVC.has(id);on?FAVC.add(id):FAVC.delete(id);$$(`[data-star="${id}"]`).forEach(x=>(x.matches('.st')?x:$('.st',x)).classList.toggle('on',on));
 an($('svg',b),on?[{transform:'scale(.6)'},{transform:'scale(1.35)',offset:.55},{transform:'none'}]:[{transform:'scale(.8)'},{transform:'none'}],on?320:150);$('#favs').innerHTML=favs();edges()}

/* --- player --- */
const vt=()=>pl.paused??now()-pl.late;
const inner=()=>$('.in',pl.e)||pl.e;
function rectOf(b){const d=dev.getBoundingClientRect(),r=b.getBoundingClientRect();return{left:(r.left-d.left)/scale,top:(r.top-d.top)/scale,width:r.width/scale,height:r.height/scale}}
const px=r=>Object.fromEntries(Object.entries(r).map(([k,v])=>[k,v+'px']));
const full=()=>S.dev=='tv'?{left:0,top:0,width:1280,height:720}:S.land?{left:0,top:0,width:800,height:390}:{left:0,top:44,width:390,height:219};
function openPlayer(i,from){
 closeLay(true);if(ghost){ghost.e.remove();ghost=null}const e=document.createElement('div'),w=S.dev=='win';pl={i,e,late:0,paused:null,from,prev:null,list:false};S.ch=i;
 const r=from?.isConnected?rectOf(from.closest('.hero')?$('.hero .img'):from):null,h='<div class="pv"><canvas width="960" height="540"></canvas></div><div class="ui"></div>';
 e.innerHTML=w?`<div class="pw"><div class="tit"><span></span><i>–</i><i>□</i><button data-close aria-label="Fechar">✕</button></div><div class="in">${h}</div></div>`:`<div class="bk"></div>${h}`;
 dev.append(e);armHero();draw($('canvas',e),CH[i].sc,now()+i*40);const v=$('.pv',e);
 if(w){v.style.inset='0';once($('.pw',e),[{opacity:0,transform:'scale(.97)'},{opacity:1,transform:'none'}],220)}
 else{const f=full();Object.assign(v.style,px(f));once($('.bk',e),[{opacity:0},{opacity:1}],280);
  if(r)once(v,[{...px(r),borderRadius:'18px'},{...px(f),borderRadius:'0px'}],380,{easing:MV});else once(v,[{opacity:0},{opacity:1}],220);
  once($('.ui',e),[{opacity:0},{opacity:1}],200,{delay:220*K()})}
 ui();tries();if(S.dev=='tv')focus($('.pp',e));wake();
}
function ui(){
 const c=CH[pl.i],e=pl.e,ph=S.dev=='phone',up=ph&&!S.land,b=(k,i,t,x='')=>`<button class="pb ${x}" data-f data-p="${k}" title="${t}" aria-label="${t}">${I(i)}</button>`;
 e.className='pl '+(up?'up':'ov')+(pl.list?' cl':'');const tt=$('.tit span',e);if(tt)tt.textContent=c.name+' – TVIntel';
 const ex=b('last','swap','Canal visto antes','x')+b('src','src','Outras fontes','x')+b('rate','rate','Velocidade','x')+b('def','gear','Definições','x');
 const lv='<button class="dir" data-f data-p="live"></button>';
 $('.ui',e).innerHTML=`<div class="pt">${S.dev=='win'?'':b('back','back','Voltar')}<span class="g"></span><button class="pb st ${FAVC.has(c.id)?'on':''}" data-f data-star="${c.id}" aria-label="Favorito">${I('star')}</button>${up?'':b('list','list','Canais da lista',pl.list?'on':'')}${S.dev=='tv'?'':b('full','full',ph?'Rodar':'Ecrã inteiro')}</div>
 <div class="pi"><div class="by">${lg(c)}<b>${c.n}</b><b>${c.name}</b></div><div class="ti">${c.now}</div><div class="tl"><span>${c.from}</span><span class="bar"><i style="width:${c.p}%"></i></span><span>${c.to}</span></div>${S.land?'':`<div class="nx">A seguir: ${c.next}, às ${c.nt}</div>`}
 <div class="ct">${b('prev','prev','Canal anterior')}${b('b10','b10','Recuar 10 s')}<button class="pb pp" data-f data-p="pp" aria-label="Pausa ou reproduzir">${I(pl.paused==null?'pause':'play')}</button>${b('f10','f10','Avançar 10 s')}${b('next','next','Canal seguinte')}${up?'':`<span class="g"></span>${lv}<span class="g"></span>${ph?'':b('mute','vol','Som','x')+'<span class="bar vol"><i></i></span>'}${ex}`}</div>${up?`<div class="xt">${lv}<span style="display:flex">${ex}</span></div>`:''}</div>`;
 dir();chan();
}
function dir(){const d=$('.dir',pl.e);if(!d)return;const l=Math.round(now()-vt()),m=`${Math.floor(l/60)}:${String(l%60).padStart(2,'0')} atrás`;d.classList.toggle('late',l>0);const s=l<=0?'Em direto':S.dev=='phone'?m:m+'. Voltar ao direto';if(d.textContent!=s)d.textContent=s}
function chan(){
 const up=S.dev=='phone'&&!S.land,c=$('.pc',pl.e);
 if(!up&&!pl.list){if(c)an(c,[{transform:'none'},{transform:'translateX(100%)'}],150,{easing:OUT}).finished.then(()=>c.remove());return}
 const h=`<h4>Casa<small>${CH.length} canais</small></h4>`+CH.map((c,i)=>`<button class="cr ${i==pl.i?'cur':''}" data-f data-z="${i}"><i>${c.n}</i>${lg(c)}<span><b>${c.name}</b><small>${c.now}</small></span></button>`).join('');
 if(c)return c.innerHTML=h;const n=document.createElement('div');n.className='pc';n.innerHTML=h;inner().append(n);once(n,up?[{opacity:0,transform:'translateY(16px)'},{opacity:1,transform:'none'}]:[{transform:'translateX(100%)'},{transform:'none'}],220)}
function zap(i){/* troca imediata: só o número desvanece, no fim */
 i=(i+CH.length)%CH.length;if(i==pl.i)return;const d=S.dev=='tv'&&cur?.isConnected?{...cur.dataset}:{};pl.prev=pl.i;pl.i=S.ch=i;pl.late=0;pl.paused=null;ui();const c=CH[i];
 $('.num',pl.e)?.remove();const n=document.createElement('div');n.className='num';n.innerHTML=`${c.n}<small>${c.name}</small>`;inner().append(n);if(pl.list)n.style.right=(S.dev=='tv'?450:390)+'px';an(n,[{opacity:1},{opacity:1,offset:.8},{opacity:0}],1500,{easing:'linear'}).finished.then(()=>n.remove());
 if(S.dev=='tv')focus(d.z!=null?$(`[data-z="${i}"]`):$(`[data-p="${d.p||'pp'}"]`,pl.e))}
function wake(){clearTimeout(pt);if(!pl)return;pl.e.classList.remove('hid');if(S.dev=='phone'&&!S.land)return;pt=setTimeout(()=>{if(pl&&!pl.list&&pl.paused==null)pl.e.classList.add('hid')},4500)}
function closePlayer(q){
 if(ghost){ghost.e.remove();ghost=null}if(!pl)return;const p=pl,e=p.e;pl=null;clearTimeout(pt);if(q)return e.remove();
 if(S.land){S.land=false;dev.classList.remove('land');fit()}
 hero(true);const h=S.sec=='ver'&&S.heroVis?rectOf($('.hero .img')):null,end=()=>{e.remove();if(ghost==p)ghost=null};e.style.pointerEvents='none';ghost=p;
 if(S.dev=='win')an($('.pw',e),[{opacity:1},{opacity:0,transform:'scale(.98)'}],150,{easing:OUT}).finished.then(end);
 else{$('.ui',e).remove();$('.pc',e)?.remove();const v=$('.pv',e);an($('.bk',e),[{opacity:1},{opacity:0}],240);
  if(h)an(v,[{...px(rectOf(v)),opacity:1},{...px(h),opacity:1,offset:.55},{...px(h),opacity:0}],290,{easing:MV}).finished.then(end);else an(v,[{opacity:1},{opacity:0,transform:'scale(.97)'}],180).finished.then(end)}
 tries();if(S.dev=='tv')focus(p.from?.isConnected?p.from:$('.sec.on [data-f]'));
}
function rotate(){S.land=!S.land;dev.classList.toggle('land',S.land);pl.list=false;$('.pc',pl.e)?.remove();fit();Object.assign($('.pv',pl.e).style,px(full()));ui();wake();once(dev,[{opacity:.2},{opacity:1}],240)}
function act(k){
 if(k=='back')return closePlayer();if(k=='prev')zap(pl.i-1);if(k=='next')zap(pl.i+1);if(k=='last')zap(pl.prev??pl.i+1);
 if(k=='pp'){if(pl.paused==null)pl.paused=vt();else{pl.late=now()-pl.paused;pl.paused=null}$('.pp',pl.e).innerHTML=I(pl.paused==null?'pause':'play');an($('.pp svg',pl.e),[{transform:'scale(.6)',opacity:.3},{transform:'none',opacity:1}],160)}
 if(k=='b10')pl.paused!=null?pl.paused-=10:pl.late+=10;if(k=='f10')pl.paused!=null?pl.paused=Math.min(now(),pl.paused+10):pl.late=Math.max(0,pl.late-10);
 if(k=='live'){pl.late=0;pl.paused=null;$('.pp',pl.e).innerHTML=I('pause')}
 if(k=='list'){pl.list=!pl.list;pl.e.classList.toggle('cl',pl.list);$('[data-p=list]',pl.e)?.classList.toggle('on',pl.list);chan();if(S.dev=='tv')focus(pl.list?$('.cr.cur',pl.e):$('[data-p=list]',pl.e))}
 if(k=='full')S.dev=='phone'?rotate():$('.pw',pl.e).classList.toggle('fs');
 if(['mute','src','rate','def'].includes(k))toast('Continua como na app de hoje');dir()}

/* --- toques e rato --- */
const hold=(q,f)=>{const b=typeof q=='string'?$(q,dev):q;if(!b)return;b.classList.add('press');setTimeout(()=>b.classList.remove('press'),160*K());f(b)};
const tap=b=>b.click();
dev.addEventListener('click',e=>{
 const b=e.target.closest('button,[data-li]');
 if(!b){if(pl&&!e.target.closest('.pc,.pi,.tit')){if(pl.e.classList.contains('hid'))wake();else if(pl.list)act('list');else if(S.dev!='phone'||S.land)pl.e.classList.add('hid')}return}
 const d=b.dataset;if(S.dev=='tv'&&b.matches('[data-f]'))focus(b);
 if(d.go)go(d.go);else if(d.star)star(d.star,b);else if(d.ch)openPlayer(CH.findIndex(c=>c.id==d.ch),b);
 else if(d.flt){S.flt=d.flt;$$('#flt button').forEach(x=>x.setAttribute('aria-pressed',x==b));pill($('#flt'),b);lists();once($('#lists'),[{opacity:.3},{opacity:1}],180)}
 else if('clr'in d){S.q=$('#q').value='';S.flt='Todas';chips();lists();if(S.dev=='tv')focus($('#flt button'))}
 else if(d.more)listMenu(+d.more,b);else if(d.li)S.dev=='tv'?listMenu(+d.li):toast('Abre os canais desta lista, como hoje');
 else if(d.mi){const l=LI[d.i],i=d.i;closeLay();if(d.mi.includes('favoritas')){l.fav=!l.fav;chips();lists();if(S.dev=='tv')focus($(`[data-li="${i}"]`)||$('#flt button'))}else toast(d.mi=='Remover'?'Pede confirmação, com o botão a vermelho':`«${d.mi}» funciona como hoje`)}
 else if(d.game){S.day=1;S.vivo=false;S.jog=+d.game;const x=GM[1][S.jog];if(x.st=='vivo')openPlayer(CH.findIndex(c=>c.name==x.ch),b);else{go('jogos');games(0);if(!big())openLay(wh(x))}}
 else if(d.day){const o=S.day;S.day=+d.day;S.jog=0;if(o!=S.day)games(Math.sign(S.day-o))}
 else if('vivo'in d){S.vivo=!S.vivo;if(S.vivo)S.day=1;games(0);if(S.dev=='tv')focus($('.jt [data-vivo]'))}
 else if('hide'in d){S.hide=!S.hide;jogos();pill($('#days'),$('#days [aria-pressed=true]'));edges();if(S.dev=='tv')focus($('[data-hide]'));$$('#jl .sc').forEach(s=>once(s,[{opacity:0},{opacity:1}],180));ver()}
 else if(d.j){S.jog=+d.j;if(big()){$$('.jg').forEach(x=>x.classList.toggle('sel',x==b));side();once($('#side'),[{opacity:.4},{opacity:1}],160);if(S.dev=='tv'&&$('#side .src'))focus($('#side .src'))}else openLay(wh(GM[S.day][S.jog]))}
 else if(d.play)openPlayer(CH.findIndex(c=>c.name==d.play),b);else if('close'in d)closePlayer();
 else if(d.p){act(d.p);wake()}else if(d.z){zap(+d.z);wake()}
});
dev.addEventListener('pointermove',()=>pl&&S.dev!='tv'&&wake());

/* --- comando da TV --- */
function focus(b){
 if(!b)return;cur?.classList.remove('foc');cur=b;b.classList.add('foc');
 const r=b.closest('.row'),s=b.closest('.sec,.pc'),behavior=K()<.1?'auto':'smooth',a=rectOf(b);
 if(r){const q=rectOf(r);if(a.left<q.left+60||a.left+a.width>q.left+q.width-60)r.scrollBy({left:a.left-q.left-(q.width-a.width)/2,behavior})}
 if(s){const q=rectOf(s);if(b.closest('.hero'))s.scrollTo({top:0,behavior});else if(a.top<q.top+70||a.top+a.height>q.top+q.height-60)s.scrollBy({top:a.top-q.top-q.height*.42,behavior})}
 clearTimeout(fh);if(b.closest('#favs')&&!pl)fh=setTimeout(()=>{const i=CH.findIndex(c=>c.id==b.dataset.ch);if(i!=S.ch){S.ch=i;hero()}},350)}
function move(k){
 const root=lay||(pl?(pl.list?$('.pc',pl.e):pl.e):$('.app',dev)),els=$$('[data-f]',root).filter(e=>e!=cur&&(!e.closest('.sec')||e.closest('.sec.on')));if(!cur?.isConnected||!root.contains(cur))return focus(els[0]);
 const a=cur.getBoundingClientRect(),v=k=='ArrowUp'||k=='ArrowDown',s=k=='ArrowDown'||k=='ArrowRight'?1:-1,cn=!!cur.closest('nav');let best,bs=1e6;
 for(const e of els){const b=e.getBoundingClientRect(),en=!!e.closest('nav'),p=v?(s>0?b.top-a.bottom:a.top-b.bottom):(s>0?b.left-a.right:a.left-b.right);if(p<-12*scale||v&&en!=cn)continue;
  const ov=v?Math.min(a.right,b.right)-Math.max(a.left,b.left):Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top);if(!v&&ov<=0&&en==cn&&!e.closest('#side')&&!cur.closest('#side'))continue;
  if(!v&&en&&!cn&&!e.hasAttribute('aria-current'))continue;
  const z=p*(en!=cn?20:1)+(ov>0?0:-ov)*(v?.35:1.5);if(z<bs){bs=z;best=e}}
 if(best)focus(best)}
function key(k){
 if(pl){const hid=pl.e.classList.contains('hid');
  if(k=='Escape'){if(pl.list){act('list');return wake()}if(hid)return closePlayer();clearTimeout(pt);return pl.e.classList.add('hid')}
  if(hid){if(k=='ArrowUp')return zap(pl.i+1);if(k=='ArrowDown')return zap(pl.i-1);wake();return focus($('.pp',pl.e))}wake()}
 if(k=='Escape'){if(lay)return closeLay();if(S.sec!='ver')go('ver');return focus(cur?.closest('nav')?$('.hero .cta'):$('nav [aria-current]',dev))}
 if(k=='Enter'){if(cur?.matches('.inp'))return $('#q').focus();return hold(cur,tap)}move(k)}
addEventListener('keydown',e=>{
 if(e.target.id=='q'){if(e.key=='Escape'||e.key=='Enter')e.target.blur();return}
 if(e.target.closest?.('header,#try,#remote')&&['Enter',' '].includes(e.key))return;
 if(S.dev=='tv'&&/^(Arrow\w+|Enter|Escape)$/.test(e.key)){e.preventDefault();return key(e.key)}
 if(e.key=='Escape'){if(lay)closeLay();else if(pl)closePlayer()}
 if((e.key=='Enter'||e.key==' ')&&e.target.matches?.('[data-li]')){e.preventDefault();e.target.click()}
 if(pl&&(e.key=='ArrowUp'||e.key=='ArrowDown')){e.preventDefault();zap(pl.i+(e.key=='ArrowUp'?1:-1))}});
$('#remote').onclick=e=>{const b=e.target.closest('button');if(b)key(b.dataset.k)};

/* --- página à volta --- */
function fit(){const w=dev.offsetWidth,h=dev.offsetHeight,m=S.dev=='phone'?12:S.dev=='tv'?10:0,aw=$('#stage').clientWidth-32-m*2,ah=Math.max(420,innerHeight-(S.dev=='tv'?250:200));scale=Math.min(1.15,aw/w,Math.max(ah/h,S.dev=='phone'?.8:.5));dev.style.transform=`translate(${m}px,${m}px) scale(${scale})`;$('#fit').style.width=w*scale+m*2+'px';$('#fit').style.height=h*scale+m*2+'px'}
const top0=()=>{$('.sec.on').scrollTo(0,0);S.heroVis=true};
const TR={
 ver:[['Vídeo no destaque','Começa sem som, ao fim de 1,5 s parado. Fecha ao sair do ecrã ou ao descer.',()=>{top0();hero()}],
  ['Abrir o canal',()=>S.dev=='win'?'Abre noutra janela, como hoje, a crescer só um pouco.':'A imagem do destaque cresce até ser o player.',()=>{top0();hold('.hero .cta',tap)}],
  ['Mudar de filtro','O fundo azul desliza até ao filtro novo.',()=>{const r=$('#flt').closest('.row');$('.sec.on').scrollTo(0,r.offsetTop-260);const b=$$('#flt button'),i=b.findIndex(x=>x.getAttribute('aria-pressed')=='true');hold(b[(i+1)%b.length],tap)}],
  ['Menu de uma lista',()=>S.dev=='win'?'Abre a partir do botão, e não ao centro.':S.dev=='tv'?'Abre ao centro, com «Remover» separado.':'Sobe de baixo. Arrasta-a para fechar.',()=>{const c=$('#lists .lst');if(!c)return;$('.sec.on').scrollTo(0,$('#lists').offsetTop-200);S.dev=='tv'?c.click():$('.more',c).click()}]],
 jogos:[['Mudar de dia','A lista entra do lado para onde se andou.',()=>hold(`[data-day="${(S.day+1)%5}"]`,tap)],['Marcar um golo','O número roda e a linha acende uma vez.',goal],
  ['Esconder resultados','Para quem vai ver o jogo mais tarde.',()=>$('[data-hide]').click()],
  ['Onde dá',()=>big()?'O jogo escolhido mostra as listas ao lado.':'Sobe de baixo, com as listas que têm o canal.',()=>{if(S.day!=1||S.vivo){S.day=1;S.vivo=false;games(0)}const g=$('[data-j="1"]');g&&hold(g,tap)}]],
 pl:[['Canal seguinte','Muda logo, sem animação. Nada fica à espera.',()=>zap(pl.i+1)],['Pausar e voltar ao direto','O botão diz quanto ficaste para trás.',()=>{act('pp');wake()}],
  ['Canais da lista',()=>S.dev=='phone'?'Novo. Ao alto, ficam sempre por baixo do vídeo.':'Novo. Escolher outro canal sem sair do que se está a ver.',()=>{if(S.dev=='phone'&&!S.land)$('.pc').scrollTo({top:120,behavior:'smooth'});else act('list')}],
  ['Voltar',()=>S.dev=='win'?'Fecha mais depressa do que abriu.':'A imagem volta ao sítio de onde saiu.',()=>closePlayer()]]};
function tries(){const l=TR[pl?'pl':S.sec]||[];$('#try h2').textContent=l.length?'Experimentar '+(pl?'no player':S.sec=='ver'?'em Ver TV':'nos Jogos'):'';
 $('#tries').innerHTML=l.map((x,i)=>`<button data-i="${i}"><b>${x[0]}</b><span>${typeof x[1]=='function'?x[1]():x[1]}</span></button>`).join('')+(pl&&S.dev=='phone'?'<button data-i="r"><b>Rodar</b><span>Hoje o player obriga a deitar o telemóvel. Aqui fica à escolha.</span></button>':'')}
$('#tries').onclick=e=>{const b=e.target.closest('button');if(!b)return;closeLay(true);if(b.dataset.i=='r')return rotate();TR[pl?'pl':S.sec][b.dataset.i][2]()};
$('#segDev').onclick=e=>{const v=e.target.dataset.v;if(v){S.dev=v;mount()}};$('#segHero').onclick=e=>{const v=e.target.dataset.v;if(v){S.hero=v;S.sec='ver';mount()}};
$('#tSlow').onclick=e=>{S.slow=!S.slow;e.target.setAttribute('aria-pressed',S.slow);dev.style.setProperty('--k',K())};
$('#tNet').onclick=e=>{S.net=!S.net;e.target.setAttribute('aria-pressed',S.net);if(S.net&&!pl){if(S.sec=='jogos')games(0);else go('jogos')}};
addEventListener('resize',fit);
let lf=0;
function loop(n){
 requestAnimationFrame(loop);if(n-lf<32||document.hidden)return;lf=n;const p=pl||ghost;
 if(p){if(!calm.matches||p.dr!==p.i)draw($('.pv canvas',p.e),CH[p.i].sc,(p.paused??now()-p.late)+p.i*40);p.dr=p.i;if(pl)dir()}
 const h=$('.hero.play canvas');if(h)draw(h,CH[S.ch].sc,now()+S.ch*40)}
/* #phone-jogos, #tv-ver-player… abrem logo nesse sítio */
const H=location.hash.slice(1).split('-');if(['phone','win','tv'].includes(H[0]))S.dev=H[0];if(ORD.includes(H[1]))S.sec=H[1];if(H.includes('compacto'))S.hero='small';
mount();requestAnimationFrame(loop);
document.fonts?.ready.then(()=>{pill($('nav',dev),$('nav [aria-current]',dev));$$('.sec.on .chips').forEach(c=>pill(c,$('[aria-pressed=true]',c)))});
if(H.includes('player'))openPlayer(0,$('.hero .cta'));if(H.includes('canais'))act('list');if(H.includes('deitado'))rotate();if(H.includes('menu'))TR.ver[3][2]();if(H.includes('onde'))$('[data-j="0"]').click();
}
