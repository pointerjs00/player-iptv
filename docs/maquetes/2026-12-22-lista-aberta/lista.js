(()=>{
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)];
const dev=$('#dev'),calm=matchMedia('(prefers-reduced-motion: reduce)');
const S={dev:innerWidth<760?'phone':'win',pos:'cima',guia:true,g:'Todos',gq:'',q:'',c:1,az:false,hid:new Set(['Rádios']),showHid:false,slow:false};
let pl=null,lay=null,cur=null,scale=1,ht,rt,hold,held=false,hov,p0,okDown=false;
const K=()=>calm.matches?.001:S.slow?4:1,IN='cubic-bezier(.05,.7,.1,1)',MV='cubic-bezier(.4,0,.1,1)';
const an=(e,f,d,o={})=>e.animate(f,{duration:d*K(),easing:IN,fill:'both',...o});
const once=(e,f,d,o)=>an(e,f,d,o).finished.then(a=>a.cancel(),()=>{});
const now=()=>performance.now()/1000,phone=()=>S.dev=='phone',tv=()=>S.dev=='tv';
const P={back:'<path d="M20 12H5M11 5.500 4.500 12l6.500 6.500"/>',find:'<circle cx="10.500" cy="10.500" r="6.500"/><path d="m20 20-4.800-4.800"/>',more:'<path d="M12 5.500h.01M12 12h.01M12 18.500h.01" stroke-width="3"/>',
 star:'<path d="m12 3.500 2.600 5.500 6 .8-4.400 4.200 1.100 6-5.300-2.900L6.700 20l1.100-6L3.400 9.800l6-.8z"/>',clock:'<circle cx="12" cy="12" r="8.500"/><path d="M12 7v5.300l3.300 2"/>',sort:'<path d="M5 7h14M5 12h9M5 17h5"/>',ref:'<path d="M19.500 12a7.500 7.500 0 1 1-2.300-5.400M19.500 3.500v4h-4"/>',
 eyex:'<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM4 4l16 16"/>',eye:'<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12z"/><circle cx="12" cy="12" r="2.800"/>',ok:'<path d="m5 12.500 4.500 4.500L19 7.500"/>',list:'<path d="M9 6h11M9 12h11M9 18h11M4.500 6h.01M4.500 12h.01M4.500 18h.01"/>'};
const I=n=>n=='play'?'<svg class="f" viewBox="0 0 24 24" aria-hidden="true"><path d="M8 5.200v13.600a1 1 0 0 0 1.500.9l11-6.800a1 1 0 0 0 0-1.800l-11-6.800a1 1 0 0 0-1.500.9z"/></svg>':`<svg viewBox="0 0 24 24" aria-hidden="true">${P[n]}</svg>`;
const lg=c=>`<span class="lg" style="--h:${c.hue}">${c.tag}</span>`,bar=p=>`<span class="bar"><i style="width:${p}%"></i></span>`;
const plain=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase(),esc=s=>s.replace(/[&<>"]/g,c=>`&#${c.charCodeAt(0)};`);
const mark=(s,q)=>{const i=q?plain(s).indexOf(q):-1;return i<0?s:s.slice(0,i)+'<mark>'+s.slice(i,i+q.length)+'</mark>'+s.slice(i+q.length)};
const query=()=>plain(S.q.trim());

/* --- o que está à vista --- */
const real=CH.filter(c=>!c.sep);
const inG=g=>g=='Todos'?real.filter(c=>!S.hid.has(c.grp)):g=='Favoritos'?real.filter(c=>FAV.has(c.i)):g=='Vistos'?SEEN.map(i=>CH[i]):real.filter(c=>c.grp==g);
const label=g=>g=='Todos'?'Todos os canais':g;
function view(){
 const q=query(),l=inG(S.g);
 if(q)return l.filter(c=>plain(c.name).includes(q)||''+c.n==q||S.guia&&(plain(c.now).includes(q)||plain(c.next).includes(q)));
 if(S.az)return[...l].sort((a,b)=>a.name.localeCompare(b.name,'pt'));
 if(S.g!='Todos'&&S.g!='Portugal')return l;
 /* um título só aparece se tiver canais à vista por baixo */
 const r=CH.filter(c=>c.sep||l.includes(c));return r.filter((c,i)=>!c.sep||r[i+1]&&!r[i+1].sep)}
const chans=()=>view().filter(c=>!c.sep);
const groups=()=>GR.filter(g=>(S.showHid||!S.hid.has(g))&&plain(g).includes(plain(S.gq.trim())));

/* --- peças --- */
const field=(id,ic,ph,v,x='')=>`<label class="inp ${x}" data-f>${ic?I(ic):''}<input id="${id}" placeholder="${ph}" aria-label="${ph}" value="${esc(v)}"></label>`;
const gBtn=g=>`<button class="g" data-f data-g="${g}" aria-pressed="${g==S.g}">${g=='Favoritos'?I('star'):g=='Vistos'?I('clock'):S.hid.has(g)?I('eyex'):''}<span class="ell">${label(g)}</span><em>${inG(g).length}</em></button>`;
const gList=()=>'<i class="pill"></i>'+(S.gq?'':['Todos','Favoritos','Vistos'].map(gBtn).join('')+'<div class="gap"></div>')+(groups().map(gBtn).join('')||'<div class="vz">Nenhum grupo</div>');
function row(c){
 if(c.sep)return`<div class="sepa">${c.sep}</div>`;
 const q=query(),fav=FAV.has(c.i),later=q&&!plain(c.name).includes(q)&&!plain(c.now).includes(q)&&plain(c.next).includes(q);
 const sub=S.guia?(later?`Às ${c.to}: ${mark(c.next,q)}`:mark(c.now,q)):q?c.grp:'';
 return`<div class="r ${c.i==S.c?'sel':''} ${pl&&pl.i==c.i?'now':''}" data-f data-c="${c.i}" role="button" tabindex="${tv()?-1:0}" aria-label="${c.name}${S.guia?', '+c.now:''}"><span class="no">${c.n}</span>${lg(c)}<span class="tx"><b class="ell">${mark(c.name,q)}</b>${sub?`<small class="ell">${sub}</small>`:''}${phone()&&S.guia?bar(c.p):''}</span>${S.guia?`<span class="pg">${bar(c.p)}<span>${c.to}</span></span>`:''}<button class="st ${fav?'on':''}" data-star="${c.i}" tabindex="-1" aria-label="${fav?'Tirar dos favoritos':'Pôr nos favoritos'}">${I('star')}</button></div>`}
const more=`<button class="ib" data-f data-menu aria-label="Mais opções">${I('more')}</button>`;

/* --- montagem --- */
function mount(){
 shut(true);stop(true);dev.className=S.dev+(phone()?'':' '+S.pos);dev.style.setProperty('--k',K());
 $('#remote').hidden=!tv();$('#tGuia').setAttribute('aria-pressed',!S.guia);
 $$('#segDev button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.dev));
 const up=S.pos=='cima',hero='<div class="hero" data-hero><canvas width="720" height="405"></canvas></div>',find=field('q','find',phone()?'Pesquisar canais ou programas':'Pesquisar canais',S.q,'find');
 const name=`<button class="ib" data-f data-back aria-label="Voltar a Ver TV">${I('back')}</button><div class="nm">Casa<small><i class="dot"></i>${phone()?'Funciona, válida até 14 de março':'Funciona até 14 mar'}</small></div><span class="sp"></span>`;
 dev.innerHTML=phone()
 ?`<div class="app"><div class="glow"></div><div class="stat"><span>20:12</span><span>5G</span></div><div class="ph"><div class="top">${name}${more}</div>${find}<div class="chips"></div></div><div class="cols"><div class="cs"><div class="hd"></div><div class="sc fade" id="cl"></div></div></div></div>`
 :`${tv()?'':'<div class="tit"><span>TVIntel</span><i>–</i><i>□</i><i>✕</i></div>'}<div class="app"><div class="glow"></div>${up?hero:''}<div class="top">${name}${find}${up?more:''}</div>
 <div class="cols"><div class="gs">${field('gq','','Filtrar grupos',S.gq)}<div class="sc fade" id="gl"></div></div><div class="cs">${up?'<div class="info"></div>':''}<div class="hd"></div><div class="sc fade" id="cl"></div></div>${up?'':`<div class="sd">${hero}<div class="info"></div></div>`}</div>
 ${tv()?'<div class="hint"><span><kbd>OK</kbd>ver</span><span><kbd>OK mantido</kbd>favorito</span><span><kbd>◀</kbd>grupos</span></div>':''}</div>`;
 fit();paintG();paintC();info(true);const cl=$('#cl');cl.onscroll=slim;cl.onwheel=cl.onpointerdown=still;slim();
 $('#q').oninput=e=>{S.q=e.target.value;paintC(true)};const f=$('#gq');if(f)f.oninput=e=>{S.gq=e.target.value;paintG()};
 tries();if(tv())focusOn($('.r.sel')||$('.r'),true)}
/* O destaque segue o andar da lista: p vai de 0 (inteiro) a 1 (faixa) nos primeiros GAIN pontos.
   Nada muda de tamanho: a lista tem sempre a mesma altura e tudo o resto só desliza e esbate. */
const gain=()=>phone()||S.pos!='cima'?0:tv()?106:102;
function slim(){
 const b=$('#cl'),g=gain();if(!b||!g)return;const p=Math.min(1,Math.max(0,b.scrollTop/g)).toFixed(4);
 for(const e of[$('.info'),$('.hero'),$('.hd')])e.style.setProperty('--p',p);
 clearTimeout(slim.t);if(!gl.on&&b.scrollTop>0&&b.scrollTop<g)slim.t=setTimeout(()=>glide(b,b.scrollTop<g*.4?0:g),110)}
/* mola sem ressalto: um destino novo a meio aproveita a velocidade que já leva, sem parar e arrancar */
const gl={on:0,v:0};
function glide(b,to){
 to=Math.max(0,Math.min(to,b.scrollHeight-b.clientHeight));if(calm.matches){b.scrollTop=to;slim();return}
 if(gl.b!=b||!gl.on){gl.v=0;gl.x=b.scrollTop}gl.b=b;gl.to=to;if(gl.on)return;let last=performance.now();
 const f=n=>{
  if(!gl.b.isConnected){gl.on=0;return}
  const dt=Math.min(.034,Math.max(0,(n-last)/1000))/K(),w=17,d=gl.x-gl.to,c=gl.v+w*d,e=Math.exp(-w*dt);last=n;
  gl.x=gl.to+(d+c*dt)*e;gl.v=(gl.v-w*c*dt)*e;const end=Math.abs(gl.x-gl.to)<.3&&Math.abs(gl.v)<6;if(end)gl.x=gl.to;
  gl.b.scrollTop=gl.x;if(end)gl.on=0;slim();if(!end)gl.on=requestAnimationFrame(f)};
 gl.on=requestAnimationFrame(f)}
const still=()=>{if(gl.on)cancelAnimationFrame(gl.on);gl.on=0};
/* a lista ou cabe inteira ou anda o bastante para a faixa se completar */
function room(){const b=$('#cl'),g=gain();if(!g)return;b.style.paddingBottom='';const m=b.scrollHeight-b.clientHeight;if(m>0&&m<g)b.style.paddingBottom=parseFloat(getComputedStyle(b).paddingBottom)+g-m+'px'}
function pill(box){const p=box&&$('.pill',box),b=box&&$('[aria-pressed=true]',box);if(!p)return;p.style.opacity=b?1:0;if(!p.on){p.style.transition='none';requestAnimationFrame(()=>requestAnimationFrame(()=>p.style.transition=''));p.on=1}if(b){p.style.height=b.offsetHeight+'px';p.style.transform=`translateY(${b.offsetTop}px)`}}
function paintG(keep){
 if(phone()){const b=$('.chips');b.innerHTML=`<button data-sheet>${I('list')}Grupos</button>`+['Todos','Favoritos','Vistos',...groups()].map(g=>`<button data-g="${g}" aria-pressed="${g==S.g}">${g}</button>`).join('');const a=$('[aria-pressed=true]',b);if(a)b.scrollLeft=a.offsetLeft-$('[data-sheet]',b).offsetWidth-6;return}
 const b=$('#gl');
 if(keep){$$('.g',b).forEach(x=>x.setAttribute('aria-pressed',x.dataset.g==S.g));const f=$('[data-g=Favoritos] em',b);if(f)f.textContent=FAV.size}else b.innerHTML=gList();
 pill(b)}
function paintC(stay){
 const l=view(),r=l.filter(c=>!c.sep),b=$('#cl');if(r[0]&&!r.some(c=>c.i==S.c)){S.c=r[0].i;info()}
 b.innerHTML=r.length?l.map(row).join(''):`<div class="vz">${S.g=='Favoritos'&&!S.q?'Ainda não há favoritos nesta lista.<br>Marca a estrela de um canal para o teres aqui.':`Nada com «${esc(S.q)}» em ${label(S.g)}.<br><button data-f data-clr>${S.g=='Todos'?'Limpar a pesquisa':'Procurar em todos os canais'}</button>`}</div>`;
 head();still();room();if(!stay){b.scrollTop=0;const s=$('.r.sel',b);if(s&&s.offsetTop>b.clientHeight-140)b.scrollTop=s.offsetTop-b.clientHeight/2}slim()}
function head(){
 const r=chans(),i=r.findIndex(c=>c.i==S.c);
 $('.hd').innerHTML=`<b class="ell">${label(S.g)}</b><em>${tv()&&i>=0?`${i+1} de ${r.length}`:r.length==1?'1 canal':r.length+' canais'}</em><span class="sp"></span>${phone()?'':`<button class="ib" data-f data-ord style="padding:0 10px">${I('sort')}${S.az?'A–Z':'Ordem da lista'}</button>${S.pos=='lado'?more:''}`}`}
function info(quiet){
 const c=CH[S.c],e=$('.info',$('.app'));dev.style.setProperty('--hue',c.hue);if(!e)return;const g=S.guia;
 e.innerHTML=`<div class="w">${lg(c)}<b class="ell">${g?c.name:`Canal ${c.n}`}</b><span class="ell">${c.grp}</span></div><h2>${g?c.now:c.name}</h2>${g?`<div class="time"><span>${c.from}</span>${bar(c.p)}<span>${c.to}</span>${S.pos=='cima'?`<span class="lf">Faltam ${c.left} min</span>`:''}</div><p>${c.desc}</p><div class="nx"><span>${c.to}</span><b class="ell">${c.next}</b>${S.pos=='lado'?c.later.map(([h,t])=>`<span>${h}</span><i class="ell">${t}</i>`).join(''):''}</div>`:'<p>Esta lista não traz programação.</p>'}`;
 e.classList.toggle('sg',!g);draw($('.hero canvas'),c.sc,c.i*40+3);if(!quiet)once($('.hero'),[{opacity:.35},{opacity:1}],220);arm()}
/* o vídeo só começa ao fim de 1,5 s parado no mesmo canal */
function arm(){clearTimeout(ht);const h=$('.hero');if(!h)return;h.classList.remove('play');if(!pl&&!calm.matches)ht=setTimeout(()=>h.classList.add('play'),1500)}
function pick(i){if(i==S.c)return;S.c=i;$$('.r').forEach(r=>r.classList.toggle('sel',r.dataset.c==i));if(tv())head();clearTimeout(rt);rt=setTimeout(info,tv()?90:0)}
function group(g){S.g=g;S.q=$('#q').value='';paintG(true);paintC();once($('#cl'),[{opacity:.25,transform:'translateY(6px)'},{opacity:1,transform:'none'}],200)}
function star(i){
 const on=!FAV.has(i);on?FAV.add(i):FAV.delete(i);
 if(S.g=='Favoritos'){paintC(true);if(tv())focusOn($('.r.sel')||$('[data-g=Favoritos]'))}
 $$(`[data-star="${i}"]`).forEach(b=>{b.classList.toggle('on',on);an($('svg',b),on?[{transform:'scale(.6)'},{transform:'scale(1.35)',offset:.55},{transform:'none'}]:[{transform:'scale(.8)'},{transform:'none'}],on?320:150)});
 if(!phone())paintG(true);if(tv()||S.g=='Favoritos')toast(on?'Nos favoritos':'Tirado dos favoritos')}

/* --- menus e folhas --- */
function show(html,at){
 shut(true);lay=document.createElement('div');lay.className='lay';lay.innerHTML=`<div class="scrim" ${S.dev=='win'?'style="background:none"':''}></div><div class="${phone()?'sheet':'pop'}" role="dialog">${html}</div>`;dev.append(lay);
 const b=lay.lastChild;lay.firstChild.onclick=()=>shut();lay.back=cur;an(lay.firstChild,[{opacity:0},{opacity:1}],180);
 if(phone())return once(b,[{transform:'translateY(100%)'},{transform:'none'}],280);
 if(!tv()){b.style.left=Math.min(at.x,1240-322)+'px';b.style.top=Math.min(at.y,740-b.offsetHeight-12)+'px';b.style.transformOrigin='0 0'}
 once(b,[{opacity:0,transform:'scale(.95)'},{opacity:1,transform:'none'}],170);if(tv())focusOn($('[data-f]',b))}
function shut(q){
 const l=lay;if(!l)return;lay=null;if(q)return l.remove();l.style.pointerEvents='none';an(l.firstChild,[{opacity:1},{opacity:0}],130);
 an(l.lastChild,phone()?[{transform:'none'},{transform:'translateY(100%)'}]:[{opacity:1},{opacity:0}],phone()?190:110).finished.then(()=>l.remove());
 if(tv())focusOn(l.back?.isConnected?l.back:$('.r.sel'))}
const mi=(a,ic,t,ok)=>`<button class="mi" data-f data-mi="${a}">${I(ic)}<span>${t}</span>${ok?`<i>${I('ok')}</i>`:''}</button>`;
const menu=at=>show(`${phone()?'<h3>Casa</h3>':''}${mi('ord','sort','Ordem da lista',!S.az)}${mi('az','sort','Ordem A–Z',S.az)}<hr>${S.hid.size?mi('hid',S.showHid?'eyex':'eye',S.showHid?'Ocultar grupos escondidos':`Mostrar grupos escondidos (${S.hid.size})`):''}${mi('ref','ref','Atualizar canais')}<div class="cap">Verificada hoje às 14:05. Canais guardados às 14:06.</div>`,at);
const gMenu=(g,at)=>show(`${phone()?`<h3>${g}</h3>`:`<div class="cap">${g}</div>`}<button class="mi" data-f data-hg="${g}">${I(S.hid.has(g)?'eye':'eyex')}<span>${S.hid.has(g)?'Mostrar':'Esconder'} o grupo</span></button>`,at);
const cMenu=(i,at)=>show(`<button class="mi" data-open="${i}">${I('play')}<span>Ver</span></button><button class="mi" data-fv="${i}">${I('star')}<span>${FAV.has(i)?'Tirar dos favoritos':'Pôr nos favoritos'}</span></button>`,at);
function details(i){const c=CH[i];show(`<div class="info"><div class="w">${lg(c)}<b>${c.name}</b><span>Canal ${c.n}</span></div>${S.guia?`<h2 style="font-size:24px">${c.now}</h2><div class="time"><span>${c.from}</span>${bar(c.p)}<span>${c.to}</span></div><p style="-webkit-line-clamp:4">${c.desc}</p><div class="nx"><span>${c.to}</span><b>${c.next}</b></div>`:'<p style="margin-top:14px">Esta lista não traz programação.</p>'}</div><div class="two"><button data-fv="${i}">${I('star')}${FAV.has(i)?'Tirar favorito':'Favorito'}</button><button class="cta" data-open="${i}">${I('play')}Ver</button></div>`)}
function sheet(){show(`<h3>Grupos</h3>${field('sq','find','Pesquisar grupos','')}<div id="sl"></div>`);const f=v=>{S.gq=v;$('#sl').innerHTML=gList();S.gq='';pill($('#sl'))};f('');$('#sq').oninput=e=>f(e.target.value)}
function toast(t){$('.toast')?.remove();const e=document.createElement('div');e.className='toast';e.setAttribute('role','status');e.textContent=t;dev.append(e);an(e,[{opacity:0,transform:'translateY(12px)'},{opacity:1,transform:'none'}],200);setTimeout(()=>e.remove(),2000)}

/* --- player --- */
const rect=b=>{const d=dev.getBoundingClientRect(),r=b.getBoundingClientRect();return{left:(r.left-d.left)/scale,top:(r.top-d.top)/scale,width:r.width/scale,height:r.height/scale}};
const px=r=>Object.fromEntries(Object.entries(r).map(([k,v])=>[k,v+'px']));
const cap=c=>`${lg(c)}<span><b>${S.guia?c.now:c.name}</b>${S.guia?c.name:c.grp}</span>`;
const under=()=>{const c=CH[pl.i];$('.pu',pl.e).innerHTML=`${lg(c)}<div><b class="ell">${S.guia?c.now:c.name}</b><small class="ell">${S.guia?`${c.name}, até às ${c.to}`:c.grp}</small></div>`};
function play(i){
 shut(true);const c=CH[i];
 if(pl){if(!phone())return;pl.i=i;pick(i);under();$$('.r').forEach(r=>r.classList.toggle('now',r.dataset.c==i));return}
 const src=phone()?$(`.r[data-c="${i}"] .lg`):$('.hero');if(S.c!=i){pick(i);clearTimeout(rt);info(true)}
 const from=src?rect(src):null,e=document.createElement('div'),v='<div class="pv"><canvas width="960" height="540"></canvas></div>';e.className='pl';pl={i,e};
 if(S.dev=='win'){e.innerHTML=`<div class="pw"><div class="tit"><span>${c.name} – TVIntel</span><i>–</i><i>□</i><button data-end aria-label="Fechar">✕</button></div>${v}<div class="pb">${cap(c)}</div></div>`;dev.append(e);$('.pv',e).style.inset='34px 0 0';once($('.pw',e),[{opacity:0,transform:'scale(.97)'},{opacity:1,transform:'none'}],220)}
 else{const f=phone()?{left:0,top:44,width:390,height:219}:{left:0,top:0,width:1280,height:720};
  e.innerHTML=`<div class="bk"></div>${v}${phone()?'<div class="pu"></div>':`<div class="pb">${cap(c)}</div>`}<button class="bkb" data-end aria-label="Voltar">${I('back')}</button>`;dev.append(e);
  Object.assign($('.pv',e).style,px(f));once($('.bk',e),[{opacity:0},{opacity:1}],240);if(from)once($('.pv',e),[{...px(from),borderRadius:'10px'},{...px(f),borderRadius:'0px'}],360,{easing:MV});
  if(phone()){under();dev.classList.add('ver');paintC(true);const s=$('.r.now');if(s)$('#cl').scrollTop=Math.max(0,s.offsetTop-80);once($('.pu',e),[{opacity:0},{opacity:1}],220,{delay:160*K()})}}
 arm();tries()}
function stop(q){
 if(!pl)return;const p=pl,gone=()=>p.e.remove();pl=null;dev.classList.remove('ver');if(q)return gone();
 p.e.style.pointerEvents='none';if(phone()){paintC(true);$('#cl').scrollTop=Math.max(0,($('.r.sel')?.offsetTop||0)-260)}
 const h=$('.hero'),v=$('.pv',p.e);
 if(tv()){$('.pb',p.e).remove();$('.bkb',p.e).remove();an($('.bk',p.e),[{opacity:1},{opacity:0}],240);an(v,[{...px(rect(v)),opacity:1},{...px(rect(h)),offset:.6,opacity:1},{...px(rect(h)),opacity:0}],290,{easing:MV}).finished.then(gone)}
 else an(p.e,[{opacity:1},{opacity:0}],150).finished.then(gone);
 arm();tries()}

/* --- toque e rato --- */
const at=e=>{const d=dev.getBoundingClientRect();return{x:(e.clientX-d.left)/scale,y:(e.clientY-d.top)/scale}};
dev.addEventListener('click',e=>{
 if(held){held=false;return}
 const b=e.target.closest('button,.r,.hero');if(!b)return;
 const d=b.dataset,r=rect(b),p={x:r.left,y:r.top+r.height+4};if(tv()&&b.matches('[data-f]')&&!lay)focusOn(b);
 if(d.star)star(+d.star);else if(d.c)play(+d.c);else if('hero'in d)play(S.c);
 else if(d.g){if(lay)shut();group(d.g);if(phone())paintG()}
 else if('sheet'in d)sheet();else if('menu'in d)menu(p);
 else if('ord'in d){S.az=!S.az;paintC();if(tv())focusOn($('[data-ord]'));once($('#cl'),[{opacity:.25},{opacity:1}],180)}
 else if('clr'in d){if(S.g=='Todos')S.q=$('#q').value='';else S.g='Todos';paintG();paintC();if(tv())focusOn($('.r')||$('[data-clr]'))}
 else if(d.mi){shut();if(d.mi=='ref')return toast('Vai buscar os canais de novo, como hoje');if(d.mi=='hid')S.showHid=!S.showHid;else S.az=d.mi=='az';if(!S.showHid&&S.hid.has(S.g))S.g='Todos';paintG();paintC();if(tv())focusOn($('[data-menu]'))}
 else if(d.hg){const g=d.hg;shut();S.hid.has(g)?S.hid.delete(g):S.hid.add(g);if(S.g==g&&S.hid.has(g))S.g='Todos';paintG();paintC();if(tv())focusOn($('#gl [aria-pressed=true]'));toast(S.hid.has(g)?`«${g}» escondido. Volta a mostrá-lo em ⋮`:`«${g}» à vista`)}
 else if(d.open){shut(true);play(+d.open)}else if(d.fv){shut();star(+d.fv)}else if('end'in d)stop();else if('back'in d)toast('Volta a Ver TV')});
/* o destaque segue o rato só quando ele pára: passar por cima não troca o canal */
dev.addEventListener('pointerover',e=>{if(S.dev!='win'||e.pointerType=='touch')return;const r=e.target.closest('.r');clearTimeout(hov);if(r&&!pl&&!lay)hov=setTimeout(()=>pick(+r.dataset.c),220)});
dev.addEventListener('contextmenu',e=>{e.preventDefault();if(S.dev!='win')return;const r=e.target.closest('.r'),g=e.target.closest('.g')?.dataset.g;if(r){pick(+r.dataset.c);cMenu(+r.dataset.c,at(e))}else if(GR.includes(g))gMenu(g,at(e))});
dev.addEventListener('pointerdown',e=>{
 held=false;if(S.dev=='win'||lay||e.target.closest('.st'))return;const r=e.target.closest('.r'),g=e.target.closest('[data-g]')?.dataset.g;p0=[e.clientX,e.clientY];clearTimeout(hold);
 hold=setTimeout(()=>{if(r){held=true;phone()?details(+r.dataset.c):star(+r.dataset.c)}else if(GR.includes(g)){held=true;gMenu(g)}},500)});
for(const x of['pointerup','pointercancel'])dev.addEventListener(x,()=>clearTimeout(hold));
dev.addEventListener('pointermove',e=>{if(p0&&Math.hypot(e.clientX-p0[0],e.clientY-p0[1])>8)clearTimeout(hold)});

/* --- comando da TV --- */
function focusOn(b,quiet){
 if(!b)return;cur?.classList.remove('foc');cur=b;b.classList.add('foc');const s=b.closest('.sc');
 if(s){
  /* fica sempre uma linha à vista para lá do foco, e pára no começo de uma linha */
  const o=b.offsetTop,h=s.clientHeight,rh=b.offsetHeight,g=s.id=='cl'?gain():0,y=gl.on&&gl.b==s?gl.to:s.scrollTop,k=[...s.children].filter(x=>!x.matches('.pill')),top=x=>x.offsetTop-8;let t=y;
  if(o+rh*2>y+h-20){const n=o+rh*2-h+20;t=top(k.find(x=>top(x)>=n)||b)}
  else if(o-rh<y+8){const i=k.indexOf(b);t=top(k[Math.max(0,i-1)])}
  if(!k.slice(0,k.indexOf(b)).some(x=>x.matches('[data-f]')))t=0;else if(t<g)t=t>0&&t>=y?g:t<y?Math.max(t,g):t;
  if(t!=y)quiet?(still(),s.scrollTop=t,slim()):glide(s,t)}
 if(b.dataset.c&&!quiet)pick(+b.dataset.c)}
function move(k){
 const root=lay||$('.app',dev);if(!cur?.isConnected||!root.contains(cur))return focusOn(lay?$('[data-f]',lay):$('.r.sel')||$('.g'));
 const v=k=='ArrowUp'?-1:k=='ArrowDown'?1:0,h=k=='ArrowRight'?1:k=='ArrowLeft'?-1:0,list=$('.r.sel')||$('.r')||$('[data-clr]'),chosen=$('#gl [aria-pressed=true]')||$('.g');
 if(lay){const l=$$('[data-f]',lay),n=l[l.indexOf(cur)+v];return n&&focusOn(n)}
 const step=(l,d)=>l[l.indexOf(cur)+d];
 if(cur.closest('.gs')){if(h>0)return focusOn(list);const n=v&&step($$('.gs [data-f]'),v);return n?focusOn(n):v<0&&focusOn($('[data-back]'))}
 if(cur.closest('#cl')){if(h)return focusOn(h<0?chosen:$('[data-ord]'));const n=v&&step($$('#cl [data-f]'),v);return n?focusOn(n):v<0&&focusOn($('[data-ord]'))}
 const hd=!!cur.closest('.hd');
 if(h){const n=step($$(hd?'.hd [data-f]':'.top [data-f]'),h);return n?focusOn(n):hd&&h<0&&focusOn(chosen)}
 if(hd)return focusOn(v>0?list:$('.top .inp'));if(v>0)focusOn(cur.matches('[data-back]')?$('.gs .inp'):$('[data-ord]'))}
function key(k,down=true,rep=false){
 if(k=='Enter'){
  if(cur?.matches('.inp')&&!lay&&!pl){if(down&&!rep)$('input',cur).focus();return}
  if(down){if(rep||okDown)return;okDown=true;held=false;if(pl)return;cur?.classList.add('press');hold=setTimeout(()=>{if(lay)return;const d=cur?.dataset||{};if(d.c){held=true;star(+d.c)}else if(GR.includes(d.g)){held=true;gMenu(d.g)}},500)}
  else{clearTimeout(hold);cur?.classList.remove('press');if(!okDown)return;okDown=false;if(held)held=false;else if(!pl)cur?.click()}
  return}
 if(!down)return;
 if(k=='Escape'){if(pl)return stop();if(lay)return shut();if(S.q){S.q=$('#q').value='';paintC();return focusOn($('.r.sel'))}return cur?.closest('.gs')?toast('Volta a Ver TV'):focusOn($('#gl [aria-pressed=true]'))}
 if(pl){const l=chans(),n=l[(l.findIndex(c=>c.i==pl.i)+(k=='ArrowUp'?1:k=='ArrowDown'?-1:0)+l.length)%l.length];if(n&&n.i!=pl.i){pl.i=n.i;$('.pb',pl.e).innerHTML=cap(n);focusOn($(`.r[data-c="${n.i}"]`))}return}
 move(k)}
addEventListener('keydown',e=>{
 if(e.target.matches?.('#dev input')){if(e.key=='Escape'||e.key=='Enter'||tv()&&e.key=='ArrowDown'){e.preventDefault();e.target.blur();if(tv())focusOn(e.target.id=='gq'?$('.g'):$('.r')||$('[data-clr]'))}return}
 if(e.target.closest?.('header,#try,#remote')&&['Enter',' '].includes(e.key))return;
 if(tv()&&/^(Arrow\w+|Enter|Escape)$/.test(e.key)){e.preventDefault();return key(e.key,true,e.repeat)}
 if(e.key=='Escape'){if(lay)shut();else if(pl)stop();else if(S.q){S.q=$('#q').value='';paintC()}return}
 if(e.ctrlKey&&e.key=='f'&&S.dev=='win'){e.preventDefault();return $('#q').focus()}
 const r=e.target.closest?.('.r');if(!r)return;
 if((e.key=='Enter'||e.key==' ')&&e.target==r){e.preventDefault();play(+r.dataset.c)}
 if(/^Arrow(Up|Down)$/.test(e.key)){e.preventDefault();const l=$$('.r'),n=l[l.indexOf(r)+(e.key=='ArrowDown'?1:-1)];if(n){n.focus();pick(+n.dataset.c)}}});
addEventListener('keyup',e=>{if(tv()&&e.key=='Enter'&&!e.target.matches?.('input')&&!e.target.closest?.('header,#try,#remote'))key('Enter',false)});
$$('#remote button').forEach(b=>{const k=b.dataset.k;b.onpointerdown=()=>key(k);b.onpointerup=b.onpointerleave=()=>key(k,false);b.onclick=e=>{if(!e.detail){key(k);key(k,false)}}});

/* --- página à volta --- */
function fit(){const w=dev.offsetWidth,h=dev.offsetHeight,m=phone()?12:tv()?10:0,aw=$('#stage').clientWidth-32-m*2,ah=Math.max(420,innerHeight-(tv()?250:200));scale=Math.min(1.15,aw/w,Math.max(ah/h,phone()?.8:.5));dev.style.transform=`translate(${m}px,${m}px) scale(${scale})`;$('#fit').style.width=w*scale+m*2+'px';$('#fit').style.height=h*scale+m*2+'px'}
const reset=()=>{shut(true);if(pl)stop(true);S.q=$('#q').value='';paintG();paintC(true)};
const next=()=>{const l=chans();return l[(l.findIndex(c=>c.i==S.c)+1)%l.length].i};
function tries(){
 const t=[
 ['Mudar de grupo',phone()?'Os grupos ficam numa fila. «Grupos» abre a lista toda, com pesquisa.':'Os grupos perdem a caixa. O azul desliza até ao grupo novo.',()=>{reset();const g=['Portugal','Desporto','Cinema','Documentários'];group(g[(g.indexOf(S.g)+1)%4]);if(phone())paintG()}],
 phone()?['Abrir um canal','A imagem cresce para cima e a lista continua por baixo. É esse o destaque no telemóvel.',()=>{reset();play(next())}]
 :['Passar para outro canal',tv()?'O texto muda logo. O vídeo só começa ao fim de 1,5 s parado.':'O destaque segue o rato só quando ele pára. Clicar abre o canal, como hoje.',()=>{reset();const i=next();tv()?focusOn($(`.r[data-c="${i}"]`)):pick(i)}],
 ...phone()?[]:[['Descer na lista','O destaque encolhe para uma faixa e cabem mais canais. No topo volta a crescer.',descend]],
 ['Pesquisar «baleias»','Encontra também pelo programa que vem a seguir.',search],
 phone()?['Detalhes de um canal','Manter o dedo num canal, como hoje.',()=>{reset();details(S.c)}]:['Mais opções','Ordem, grupos escondidos e atualizar juntam-se num só menu.',()=>{reset();$('[data-menu]').click()}]];
 $('#tries').innerHTML=t.map(x=>`<button><b>${x[0]}</b><span>${x[1]}</span></button>`).join('');$$('#tries button').forEach((b,i)=>b.onclick=t[i][2])}
function descend(){
 reset();group('Todos');paintG();const c=$('#cl');
 if(!tv())return glide(c,320);
 let i=0;const f=()=>{focusOn($$('#cl .r')[i]);if(++i<11)setTimeout(f,190*K())};f()}
function search(){reset();S.g='Todos';S.q=$('#q').value='baleias';paintG();paintC();if(tv())focusOn($('.r'))}
$('#segDev').onclick=e=>{const v=e.target.dataset.v;if(v){S.dev=v;S.q=S.gq='';mount()}};
$('#tGuia').onclick=()=>{S.guia=!S.guia;mount()};$('#tSlow').onclick=e=>{S.slow=!S.slow;e.target.setAttribute('aria-pressed',S.slow);dev.style.setProperty('--k',K())};
addEventListener('resize',fit);
let lf=0;
function loop(n){
 requestAnimationFrame(loop);if(n-lf<32||document.hidden)return;lf=n;
 if(pl){if(!calm.matches||pl.dr!=pl.i)draw($('.pv canvas',pl.e),CH[pl.i].sc,now()+pl.i*40);pl.dr=pl.i;return}
 const h=$('.hero.play canvas');if(h)draw(h,CH[S.c].sc,now()+S.c*40)}
/* #tv-cima, #phone-player… abrem logo nesse sítio */
const H=location.hash.slice(1).split('-');if(['phone','win','tv'].includes(H[0]))S.dev=H[0];if(H.includes('lado'))S.pos='lado';if(H.includes('semguia'))S.guia=false;
mount();requestAnimationFrame(loop);document.fonts?.ready.then(()=>pill($('#gl')));
if(H.includes('player'))play(next());if(H.includes('menu'))$('[data-menu]').click();if(H.includes('grupos'))sheet();if(H.includes('detalhes'))details(2);if(H.includes('pesquisa'))search();if(H.includes('descer'))descend();
})();
