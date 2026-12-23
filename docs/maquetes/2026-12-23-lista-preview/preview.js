{
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)],dev=$('#dev'),calm=matchMedia('(prefers-reduced-motion:reduce)');
const TAM={win:[1240,740],big:[1920,1040],tv:[1280,720]};
const mod=(k,r)=>c=>c.i%k==r;
const G=[['Todos os canais',()=>true,'todos'],['Favoritos',c=>S.fav.has(c.i),'est'],['Vistos há pouco',c=>[4,10,0].includes(c.i),'hist'],
 ['Portugal',()=>true],['Desporto',c=>c.v=='jogo'],['Filmes e séries',c=>c.v=='filme'],['Notícias',c=>c.v=='noticias'],['Natureza e ciência',c=>c.v=='mar'],['Infantis',c=>[19,20].includes(c.i)],['Regionais',c=>[2,24,25,27,28].includes(c.i)],
 ['Full HD',mod(3,0),,'Estados Unidos'],['Filmes premium',mod(4,1),,'Estados Unidos'],['Desporto premium',mod(5,2),,'Estados Unidos'],['Locais ABC',mod(3,1),,'Estados Unidos'],['Locais CBS',mod(4,2),,'Estados Unidos'],['Locais Fox',mod(5,3),,'Estados Unidos'],['Costa Oeste',mod(6,1),,'Estados Unidos'],
 ['Geral',mod(4,3),,'Reino Unido'],['Desporto',mod(6,2),,'Reino Unido'],['Cinema',mod(7,3),,'Reino Unido'],['Geral',mod(5,1),,'Canadá'],['Em francês',mod(7,2),,'Canadá'],['Natal',mod(9,2)],['Rádios',mod(8,3)]];
const P={jogo:[['Vila Torre x Atlético da Barra','Liga Nacional, jornada 15. O primeiro contra o terceiro, com casa cheia.'],['Snooker: Open da Serra','A final, segunda sessão. À melhor de 19 partidas.'],['Resumo da jornada','Todos os golos do fim de semana em meia hora.']],
 filme:[['A estrada do sul','Dois irmãos atravessam o país num carro velho para entregar uma carta que chegou com vinte anos de atraso.'],['Acerto de contas','Um contabilista descobre um erro que ninguém quer ver corrigido.'],['Noite de estreia','Uma atriz volta ao teatro onde tudo começou.']],
 noticias:[['Jornal da noite','As notícias do dia, com ligação em direto à ponte nova.'],['24 horas','Atualização permanente, com o tempo e o trânsito.'],['Fronteira','Reportagem sobre as aldeias que ficaram dos dois lados.']],
 mar:[['O recife à noite','O que acontece no fundo do mar quando a luz se apaga.'],['Espião no oceano','Câmaras escondidas seguem os golfinhos durante um ano.'],['Terra selvagem','Um ano na vida de uma alcateia.']]};
const N=[['Canal Um','noticias'],['Canal Dois','mar'],['Canal Norte','noticias'],['Notícias 24','noticias'],['Desporto 1','jogo'],['Desporto 2','jogo'],['Desporto 3','jogo'],['Desporto 4','jogo',1],['Desporto 5','jogo',1],['Motor Total','jogo',1],['Cinema Um','filme'],['Cinema Dois','filme'],['Cinema Clássico','filme'],['Séries HD','filme'],['Séries Mais','filme',1],['História','mar'],['Mar TV','mar'],['Natureza','mar'],['Viagens','mar',1],['Pequenos','filme',1],['Desenhos','filme'],['Cozinha TV','noticias'],['Música Um','filme',1],['Fado TV','filme'],['Canal da Serra','noticias'],['Canal do Sul','noticias'],['Memória','filme'],['Açores TV','noticias'],['Madeira TV','noticias'],['Mundo','noticias'],['Tribunal','noticias',1],['Clube TV','jogo'],['Ténis TV','jogo'],['Cinema Três','filme'],['Ciência','mar']];
const hh=m=>String(Math.floor(m/60)%24).padStart(2,'0')+':'+String(Math.round(m)%60).padStart(2,'0'),AG=21*60+46;
const C=N.map(([n,v,sem],i)=>{const a=AG-(10+i*17%50),b=AG+(8+i*23%70),p=P[v],o=i%3;return{i,n,v,q:['','HD','','4K','HD'][i%5],num:501+i,a,b,cor:['#0f5fd7','#c22a2a','#0d7f8c','#6a2fb3','#a81f3a','#1f7a4d','#d2551b'][i*5%7],g:sem?null:[p[o],p[(o+1)%3],p[(o+2)%3]]}});
const I={todos:'<rect x="4" y="4" width="7" height="7" rx="2"/><rect x="13" y="4" width="7" height="7" rx="2"/><rect x="4" y="13" width="7" height="7" rx="2"/><rect x="13" y="13" width="7" height="7" rx="2"/>',hist:'<path d="M4 12a8 8 0 1 0 2.500-5.800L4 8.500M4 4v4.500h4.500M12 8v4.500l3 2"/>',pin:'<path d="M9 4h6l-1 6 3 3H7l3-3zM12 13v7"/>',seta:'<path d="M9 6l6 6-6 6"/>',x:'<path d="M6 6l12 12M18 6L6 18"/>',certo:'<path d="M5 12l5 5 9-10"/>',afina:'<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',volta:'<path d="M15 6l-6 6 6 6"/>',lupa:'<circle cx="11" cy="11" r="6"/><path d="M16 16l4 4"/>',mais:'<path d="M12 6h.01M12 12h.01M12 18h.01"/>',filtro:'<path d="M4 7h16M7 12h10M10 17h4"/>',est:'<path d="M12 4l2.500 5 5.500.8-4 3.900 1 5.500-5-2.700-5 2.700 1-5.500-4-3.900 5.500-.8z"/>',ordem:'<path d="M4 7h14M4 12h9M4 17h5"/>'};
const ic=n=>`<svg viewBox="0 0 24 24" aria-hidden="true">${I[n]}</svg>`;
let S={dev:'win',i:4,g:3,q:'',fav:new Set([4,10]),z:'l',pin:new Set([3,4]),ab:new Set(),az:0,so:new Set(),men:0,fg:0},scale=1,vis=C,tm=0,mostra=4;
const tv=()=>S.dev=='tv';
const sg=c=>c.n.split(' ').map(x=>x[0]).join('').slice(0,2).toUpperCase();
const pc=c=>(AG-c.a)/(c.b-c.a);
const mk=t=>{const q=S.q.toLowerCase(),i=q?t.toLowerCase().indexOf(q):-1;return i<0?t:t.slice(0,i)+'<mark>'+t.slice(i,i+q.length)+'</mark>'+t.slice(i+q.length)};
const linha=c=>`<div class="l${c.i==S.i?' on':''}" data-i="${c.i}" role="option" aria-selected="${c.i==S.i}"><i class="lg" style="background:${c.cor}">${sg(c)}</i><p><b>${mk(c.n)}${c.q?`<s>${c.q}</s>`:''}</b>${c.g?`<small><span>${mk(c.g[0][0])}</span><time>${hh(c.b)}</time></small><u style="--p:${pc(c)}"></u>`:''}</p><button class="es${S.fav.has(c.i)?' sim':''}" data-f="${c.i}" aria-label="Favorito" tabindex="-1">${ic('est')}</button><em>${c.num}</em></div>`;
function monta(){const[w,h]=TAM[S.dev];dev.className=S.dev;dev.style.width=w+'px';dev.style.height=h+'px';
 dev.innerHTML=`${tv()?'':'<div class="tit"><span>TVIntel</span><i>–</i><i>□</i><i>✕</i></div>'}<div class="ec"><div id="pv" role="button" aria-label="Abrir o canal"><canvas></canvas></div>
 <div class="gs"><div class="nm"><button class="ib" data-n="Volta a Ver TV" aria-label="Voltar">${ic('volta')}</button><p><b>mira-tv.com</b><small>Funciona, até 25/04/2027</small></p></div><div id="gl"></div></div>
 <div class="ls"><div class="cb"><label class="cp">${ic('lupa')}<input id="q" placeholder="Procurar canal, programa ou grupo" aria-label="Pesquisar"></label><button class="ib" data-n="Ordem, grupos escondidos e atualizar" aria-label="Mais opções">${ic('mais')}</button></div><div class="cg"><h2></h2><span id="ct"></span><button data-m aria-label="Ordem e filtros">${ic('afina')}Ordem e filtros</button></div><div id="at"></div><div id="cs" role="listbox" aria-label="Canais"></div></div>
 <div class="inf" id="inf"></div>
 <div class="tc">${(tv()?[['OK','ver'],['OK mantido','favorito'],['◀','grupos'],['0–9','ir para o canal'],['Menu','opções']]:[['Enter','ver'],['Botão direito','opções'],['0–9','ir para o canal'],['Ctrl+F','pesquisar'],['Esc','voltar']]).map(x=>`<kbd>${x[0]}</kbd>${x[1]}`).join('')}</div></div>`;
 const v=$('#pv'),c=$('#pv canvas');c.width=v.offsetWidth;c.height=v.offsetHeight;$('#inf').style.setProperty('--px',v.offsetHeight-6+'px');
 $$('#segDev button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.dev));$('#remote').hidden=!tv();
 gru();lis();info(1);fit()}
const gb=(k,mini)=>{const g=G[k];return`<button data-g="${k}" class="${k==S.g&&!S.q?'on':''}${mini?' mi':''}">${g[2]?ic(g[2]):''}<span>${g[0]}</span>${g[2]?'':`<a data-p="${k}" class="${S.pin.has(k)?'sim':''}" title="${S.pin.has(k)?'Tirar dos fixados':'Fixar em cima'}">${ic('pin')}</a>`}<em>${C.filter(g[1]).length}</em></button>`};
function gru(){const k=G.map((_,i)=>i),l=k.filter(i=>!G[i][2]&&!S.pin.has(i)),vistos=new Set();let h=k.filter(i=>G[i][2]).map(i=>gb(i)).join('');
 if(S.pin.size)h+='<h5>Fixados</h5>'+[...S.pin].map(i=>gb(i)).join('');h+='<h5>Grupos da lista</h5>';
 for(const i of l){const p=G[i][3];if(!p){h+=gb(i);continue}if(vistos.has(p))continue;vistos.add(p);const d=l.filter(x=>G[x][3]==p),a=S.ab.has(p);h+=`<button data-pa="${p}" title="${d.length} grupos" class="pa${a?' ab':''}" aria-expanded="${a}">${ic('seta')}<span>${p}</span><em>${d.length}</em></button>${a?`<div class="de">${d.map(x=>gb(x,1)).join('')}</div>`:''}`}
 $('#gl').innerHTML=h}
const SO={prog:['Com programação',c=>c.g],fav:['Favoritos',c=>S.fav.has(c.i)],hd:['HD e 4K',c=>c.q]};
function lis(){const q=S.q.toLowerCase(),f=l=>{l=l.filter(c=>[...S.so].every(k=>SO[k][1](c)));return S.az?[...l].sort((a,b)=>a.n.localeCompare(b.n)):l};let h;
 if(q){const n=f(C.filter(c=>c.n.toLowerCase().includes(q))),p=f(C.filter(c=>!n.includes(c)&&(c.g?.[0][0]||'').toLowerCase().includes(q))),g=G.map((x,k)=>k).filter(k=>(G[k][0]+' '+(G[k][3]||'')).toLowerCase().includes(q)).slice(0,4);vis=[...n,...p];
  h=(g.length?`<h5>Grupos</h5><div class="gq">${g.map(k=>`<button data-g="${k}">${mk(G[k][0])}${G[k][3]?` <small>${G[k][3]}</small>`:''}</button>`).join('')}</div>`:'')+(n.length?'<h5>Canais</h5>'+n.map(linha).join(''):'')+(p.length?'<h5>A dar agora</h5>'+p.map(linha).join(''):'')}
 else{vis=f(C.filter(G[S.g][1]));h=vis.map(linha).join('')}
 $('.cg h2').textContent=q?'Resultados':G[S.g][0]+(G[S.g][3]?', '+G[S.g][3]:'');$('#cs').innerHTML=h||'<p class="nada">'+(q?'Nada com esse nome nesta lista.':'Nenhum canal com estes filtros.')+'</p>';
 $('#at').innerHTML=[...S.so].map(k=>`<button data-so="${k}" aria-label="Tirar o filtro ${SO[k][0]}">${SO[k][0]}${ic('x')}</button>`).join('')+(S.az?`<button data-az="0" aria-label="Voltar à ordem da lista">A–Z${ic('x')}</button>`:'');cont()}
const cont=()=>{const k=vis.findIndex(c=>c.i==S.i);$('#ct').textContent=k<0?vis.length+' canais':`${k+1} de ${vis.length}`};
function menu(){if(S.men){S.men=0;$('#mn')?.remove();return}S.men=1;const o=(a,t,on)=>`<button ${a} aria-pressed="${!!on}"><span>${t}</span>${ic('certo')}</button>`;$('.ls').insertAdjacentHTML('beforeend',`<div id="mn"><h5>Ordem</h5>${o('data-az="0"','Da lista',!S.az)}${o('data-az="1"','A–Z',S.az)}<h5>Mostrar só</h5>${Object.keys(SO).map(k=>o(`data-so="${k}"`,SO[k][0],S.so.has(k))).join('')}</div>`);if(tv())focm($('#mn button'))}
const focm=e=>{if(!e)return;$$('#mn .foc').forEach(x=>x.classList.remove('foc'));e.classList.add('foc')};
function refaz(){const f=$('#mn .foc'),k=f&&$$('#mn button').indexOf(f);lis();if(S.men){S.men=0;$('#mn').remove();menu();if(f)focm($$('#mn button')[k])}if(vis[0]&&!vis.some(c=>c.i==S.i))vai(vis[0].i)}
function info(ja){const c=C[S.i],f=()=>{mostra=S.i;$('#inf').innerHTML=`<div class="ct1"><i class="lg" style="background:${c.cor}">${sg(c)}</i><span>${c.n}</span><small>Canal ${c.num}</small></div>`+(c.g?`<h3>${c.g[0][0]}</h3><div class="tp"><span>${hh(c.a)}</span><u style="--p:${pc(c)}"></u><span>${hh(c.b)}</span><small>faltam ${c.b-AG} min</small></div><p>${c.g[0][1]}</p><h4>A seguir</h4><ul>${[1,2].map(k=>`<li><span>${hh(c.b+(k-1)*50)}</span>${c.g[k][0]}</li>`).join('')}</ul>`:'<h3>Em direto</h3><p>Esta lista não tem a programação deste canal.</p>');pinta(1)};clearTimeout(tm);ja?f():tm=setTimeout(f,220)}
function vai(i,rola){if(i==S.i)return;S.i=i;$$('.l').forEach(l=>{const o=+l.dataset.i==i;l.classList.toggle('on',o);l.setAttribute('aria-selected',o)});cont();info();if(rola){const l=$('.l.on'),b=$('#cs');b.scrollTo({top:l.offsetTop-b.clientHeight/2+l.offsetHeight/2,behavior:calm.matches?'auto':'smooth'})}}
let nt;function nota(x){$('#pill')?.remove();clearTimeout(nt);dev.insertAdjacentHTML('beforeend',`<div id="pill" role="status">${x}</div>`);nt=setTimeout(()=>$('#pill')?.remove(),2200)}
const abre=()=>nota(`Abre o ${C[S.i].n} em ecrã inteiro`);
dev.addEventListener('mouseover',e=>{const l=e.target.closest('.l');if(l&&!tv()&&performance.now()-rolou>140)vai(+l.dataset.i)});
let rolou=0;dev.addEventListener('scroll',()=>rolou=performance.now(),true);
function grupo(k){S.g=k;S.q='';$('#q').value='';if(G[k][3])S.ab.add(G[k][3]);gru();$('#cs').scrollTop=0;refaz()}
function fixa(k){S.pin.has(k)?S.pin.delete(k):S.pin.add(k);const y=$('#gl').scrollTop;gru();$('#gl').scrollTop=y;nota(S.pin.has(k)?`${G[k][0]} fica em cima`:`${G[k][0]} volta à lista`)}
dev.addEventListener('contextmenu',e=>{const g=e.target.closest('[data-g]');if(g&&!G[g.dataset.g][2]){e.preventDefault();fixa(+g.dataset.g)}});
dev.addEventListener('click',e=>{const t=e.target,p=k=>t.closest(`[data-${k}]`)?.dataset[k],l=t.closest('.l');
 if(S.men&&!t.closest('#mn')&&p('m')==null)menu();
 if(p('f')!=null){const i=+p('f');S.fav.has(i)?S.fav.delete(i):S.fav.add(i);t.closest('[data-f]').classList.toggle('sim');gru()}
 else if(p('p')!=null)fixa(+p('p'));else if(p('pa')){const x=p('pa'),y=$('#gl').scrollTop;S.ab.has(x)?S.ab.delete(x):S.ab.add(x);gru();$('#gl').scrollTop=y}
 else if(p('g')!=null)grupo(+p('g'));else if(p('m')!=null)menu();else if(p('so')){S.so.has(p('so'))?S.so.delete(p('so')):S.so.add(p('so'));refaz()}else if(p('az')!=null){S.az=+p('az');refaz()}
 else if(l){vai(+l.dataset.i);abre()}else if(p('n'))nota(p('n'));else if(t.closest('#pv'))abre()});
dev.addEventListener('input',e=>{if(e.target.id=='q'){S.q=e.target.value.trim();$('#cs').scrollTop=0;gru();refaz()}});
/* comando: ◀ grupos, ▶ canais, ▲ no primeiro canal vai a «Ordem e filtros» */
const gbs=()=>$$('#gl button');
function zona(z){S.z=z;$('.ls').classList.toggle('sem',z!='l');$('.cg button').classList.toggle('foc',z=='o');gbs().forEach((b,i)=>b.classList.toggle('foc',z=='g'&&i==S.fg));if(z=='g')gbs()[S.fg]?.scrollIntoView({block:'nearest'})}
function tecla(k){const d=k=='ArrowDown'?1:k=='ArrowUp'?-1:0;
 if(S.men){const b=$$('#mn button'),i=b.findIndex(x=>x.classList.contains('foc'));if(d)focm(b[i+d]);else if(k=='Enter')b[i]?.click();else menu();return}
 if(S.z=='g'){const b=gbs()[S.fg];if(k=='ArrowRight')return zona('l');if(k=='Enter'){const g=b.dataset.g;b.click();S.fg=Math.max(0,gbs().findIndex(x=>g!=null?x.dataset.g==g:x.dataset.pa==b.dataset.pa));return zona(g!=null?'l':'g')}if(d&&gbs()[S.fg+d]){S.fg+=d;zona('g')}return}
 if(S.z=='o'){if(k=='Enter')return menu();if(k=='ArrowDown'||k=='Escape')zona('l');return}
 if(k=='Enter')return abre();if(k=='ArrowLeft'){S.fg=Math.max(0,gbs().findIndex(b=>b.dataset.g==S.g));return zona('g')}if(k=='Escape')return nota('Volta a Ver TV');const p=vis.findIndex(c=>c.i==S.i)+d;if(p<0)return zona('o');if(vis[p])vai(vis[p].i,1)}
addEventListener('keydown',e=>{if(e.target.matches?.('input')&&e.key.length<2||e.target.closest?.('header,#try,#remote'))return;if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Enter','Escape'].includes(e.key)){if(e.target.matches?.('input')&&!['ArrowDown','Enter'].includes(e.key))return;e.preventDefault();e.target.blur?.();tecla(e.key)}});
$$('#remote button').forEach(b=>b.onclick=()=>tecla(b.dataset.k));
$('#segDev').onclick=e=>{if(e.target.dataset.v){S.dev=e.target.dataset.v;S.z='l';S.q='';S.men=0;monta()}};
const zera=()=>{S.q='';S.pin=new Set([3,4]);S.g=3;S.so.clear();S.az=S.men=0;S.ab.clear();S.z='l'};
const T=[['Descer até ao fundo','A imagem fica do mesmo tamanho.',()=>{monta();vai(26,1)}],['Pesquisar «desporto»','Um campo só: encontra grupos, canais e o que está a dar.',()=>{S.q='desporto';monta();$('#q').value='desporto';refaz()}],['Abrir um país','Os grupos do mesmo país juntam‑se numa linha, que abre quando queres.',()=>{S.ab.add('Estados Unidos');monta()}],['Fixar um grupo','Passa o rato por um grupo e carrega no alfinete. Fica logo em cima.',()=>{monta();fixa(6)}],['Ordem e filtros','Num só menu. O que estiver ligado fica à vista e sai com um toque.',()=>{S.so.add('prog');monta();menu()}],['Um canal sem programação','A imagem continua grande; por baixo fica só o canal.',()=>{monta();vai(7,1)}]];
$('#tries').innerHTML=T.map(x=>`<button><b>${x[0]}</b><span>${x[1]}</span></button>`).join('');$$('#tries button').forEach((b,i)=>b.onclick=()=>{zera();T[i][2]();$('#stage').scrollIntoView({block:'center',behavior:calm.matches?'auto':'smooth'})});
function fit(){const[w,h]=TAM[S.dev],m=tv()?10:0,aw=$('#stage').clientWidth-32-m*2,ah=Math.max(420,innerHeight-(tv()?270:110));scale=Math.min(1.1,aw/w,Math.max(ah/h,.45));dev.style.transform=`scale(${scale})`;dev.style.left=dev.style.top=m+'px';$('#fit').style.width=w*scale+m*2+'px';$('#fit').style.height=h*scale+m*2+'px'}
addEventListener('resize',fit);
let ult=0;function pinta(f){const n=performance.now();if(!f&&n-ult<33)return;ult=n;const c=$('#pv canvas');if(c)draw(c,C[mostra].v,n/1000+4+mostra*7)}
(function anda(){if(!calm.matches)pinta();requestAnimationFrame(anda)})();
const h=location.hash.slice(1).split('-');if(TAM[h[0]])S.dev=h[0];monta();if(T[h[1]]){zera();T[h[1]][2]()};
}
