{
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)],dev=$('#dev'),calm=matchMedia('(prefers-reduced-motion:reduce)');
const I={tv:'<rect x="3" y="5" width="18" height="13" rx="2"/><path d="M10 9l4 2.5-4 2.5z"/>',bola:'<circle cx="12" cy="12" r="9"/><path d="M12 8l4 3-1.500 4.500h-5L8 11zM12 3v5M21 11h-5M17 19l-2.500-3.500M7 19l2.500-3.500M3 11h5"/>',caixa:'<path d="M4 8h16v11H4zM3 4h18v4H3zM10 12h4"/>',def:'<circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2 2M16.4 16.4l2 2M18.4 5.6l-2 2M7.6 16.4l-2 2"/>',app:'<rect x="4" y="4" width="7" height="7" rx="2"/><rect x="13" y="4" width="7" height="7" rx="2"/><rect x="4" y="13" width="7" height="7" rx="2"/><rect x="13" y="13" width="7" height="7" rx="2"/>',imagem:'<path d="M4 8h9M17 8h3M4 16h3M11 16h9"/><circle cx="15" cy="8" r="2"/><circle cx="9" cy="16" r="2"/>',ver:'<path d="M4 6h9M4 12h6M4 18h6M14 15l3 3 4-6"/>',info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',chave:'<path d="M20.500 7.500a5 5 0 0 1-6.600 5.300L7.500 19.200a2 2 0 0 1-2.800-2.800l6.500-6.400A5 5 0 0 1 17 3.600L14.200 6.500l.6 2.700 2.700.6z"/>',lupa:'<circle cx="11" cy="11" r="6"/><path d="M16 16l4 4"/>',seta:'<path d="M9 6l6 6-6 6"/>',volta:'<path d="M15 6l-6 6 6 6"/>',x:'<path d="M6 6l12 12M18 6L6 18"/>',certo:'<path d="M5 12l5 5 9-10"/>',link:'<path d="M10 14a4 4 0 0 0 6 0l3-3a4 4 0 0 0-6-6l-1 1M14 10a4 4 0 0 0-6 0l-3 3a4 4 0 0 0 6 6l1-1"/>',troca:'<rect x="3" y="5" width="12" height="9" rx="2"/><rect x="15" y="10" width="6" height="10" rx="1.5"/><path d="M6 18h5"/>',play:'<path d="M8 5l11 7-11 7z"/>',livro:'<path d="M12 6C10 4.500 7 4 4 4.500V18c3-.5 6 0 8 1.500 2-1.500 5-2 8-1.500V4.500C17 4 14 4.500 12 6zM12 6v13.500"/>',fich:'<path d="M6 3h8l4 4v14H6zM14 3v4h4"/>'};
const ic=n=>`<svg viewBox="0 0 24 24" aria-hidden="true">${I[n]}</svg>`;
const CN=[['Canal Um','Jornal da manhã','noticias'],['Desporto 1','Liga Nacional','jogo'],['Cinema Um','A estrada do sul','filme'],['Mar TV','O recife à noite','mar']];
const COR=[['#0c1d45','#dfe8f5'],['#0e224f','#e3c04c'],['#112759','#38b7c9'],['#132c64','#3cae6b'],['#112759','#b254b8'],['#0e224f','#d9493f'],['#0c1d45','#2f6fe8']];
let S={v:'intro',dev:innerWidth<700?'phone':'win',p:'como',cat:'geral',q:'',ab:null,guia:null,tema:null,ch:0,lic:0,modo:'lista',dica:{}},foco=null,scale=1,tms=[];
OP.forEach(o=>val[o.k]=o.sw??(o.sl?o.sl[3]:o.m?new Set([0,1,2].slice(0,o.k=='eq'?2:3)):o.tx?'':o.i??0));
const tv=()=>S.dev=='tv',phone=()=>S.dev=='phone',lt=()=>S.dev[0],tem=o=>(!o.s||o.s.includes(lt()))&&(!o.so||o.so());
const depois=(f,ms)=>tms.push(setTimeout(f,ms)),limpa=()=>{tms.forEach(clearTimeout);tms=[]};

/* ---------- introdução ---------- */
const PALCO=['como','colar','copia','teste','pronto','erro'];
const esc=(k,i,b,s)=>`<button class="esc" data-a="${k}" data-k="${k}"><span>${ic(i)}</span><span><b>${b}</b><small>${s}</small></span>${ic('seta')}</button>`;
const voltar='<button class="lk" data-a="como" data-k="volta">Voltar</button>';
const PAS={lista:['A ligar ao servidor','A ler os canais','A ver se dá imagem'],busca:['A procurar listas','A testar cada uma','A ver se dá imagem'],copia:['A ler a cópia','A juntar as tuas listas','A ver se dá imagem']};
const TX={
 como:()=>`<h2>Vamos pôr TV a dar</h2><p class="s">A app mostra os canais das tuas listas. Por onde queres começar?</p><div class="esco">${esc('colar','link','Já tenho uma lista','Um link, um ficheiro ou os dados que te deram')}${esc('busca','lupa','Procurar listas por mim','A app procura na internet e fica com as que funcionam')}${esc('copia','troca','Trazer de outro aparelho','As listas e os favoritos que já tens noutro lado')}</div><button class="lk" data-a="vertv" data-k="saltar" style="align-self:flex-start">Explorar sem ajuda</button>`,
 colar:()=>`<h2>${tv()?'Escreve o link da tua lista':'Cola o link da tua lista'}</h2><div class="campo"><input id="lk" aria-label="Link da lista" placeholder="http://servidor.com:8080/get.php?…">${tv()?'':'<button class="lk" data-a="col" data-k="col">Colar</button>'}</div><p class="aceita">Serve M3U, Xtream ou portal com MAC. A app percebe qual é.</p><div class="lin"><button class="b p" data-a="testar" data-k="testar">Experimentar</button><button class="b" data-a="testar" data-k="fich">${ic('fich')}Abrir um ficheiro</button>${voltar}</div>`,
 copia:()=>`<h2>Trazer de outro aparelho</h2><p class="s">No aparelho onde já tens tudo, abre Definições, Dados guardados, Exportar cópia. Depois passa o ficheiro para aqui.</p><p class="aceita">Vêm as listas, os favoritos e as definições.</p><div class="lin"><button class="b p" data-a="lercopia" data-k="lercopia">${ic('fich')}Abrir a cópia</button>${voltar}</div>`,
 teste:()=>`<h2>${S.modo=='busca'?'À procura de TV':'A sintonizar'}</h2><p class="s">${S.modo=='busca'?'Fica com as primeiras que derem imagem. O resto continua no Gestor.':'Assim que houver imagem, aparece aqui.'}</p><ul class="pas" aria-live="polite">${PAS[S.modo].map((x,i)=>`<li data-i="${i}"><i></i>${x}<b></b></li>`).join('')}</ul><div class="lin">${voltar}</div>`,
 pronto:()=>`<h2>Já tens TV</h2><p class="s">${S.modo=='busca'?`Há 3 listas a funcionar. O ${CN[0][0]} está a dar.`:`O ${CN[0][0]} está a dar, e há mais 235 canais.`}</p><div class="lin"><button class="b p" data-a="ver" data-k="ver">${ic('play')}Ver agora</button><button class="b" data-a="vertv" data-k="vertv">Ver todos os canais</button></div>`,
 erro:()=>`<h2>Esta lista não respondeu</h2><p class="s">Confirma se o link está completo e se a lista ainda está dentro do prazo.</p><div class="lin"><button class="b p" data-a="colar" data-k="colar">Corrigir o link</button><button class="b" data-a="busca" data-k="busca">Procurar outras por mim</button></div>`};
function intro(p){limpa();S.p=p;
 if(!$('#palco'))casca(`<div id="palco"><canvas width="900" height="620" data-sc="0"></canvas><div id="mira">${COR.map((c,i)=>`<i style="--b:${c[0]};--c:${c[1]};--i:${i}"></i>`).join('')}</div></div><div id="ic"></div>`);
 $('#palco').className=p;$('#ic').innerHTML=TX[p]();
 if(p!='pronto')$$('#mira i').forEach(x=>x.classList.remove('l'));else desenha(1);
 if(p=='teste')testa();if(tv())focar($('#ic .b')||$('#ic .esc')||$('#ic button'))}
function testa(){const li=i=>$$('.pas li').forEach((x,k)=>{x.className=k<i?'ft':k==i?'on':'';$('i',x).innerHTML=k<i?ic('certo'):''}),m=$$('#mira i'),busca=S.modo=='busca',falha=S.falha;S.falha=0;li(0);
 for(let i=0;i<7;i++)depois(()=>{if(falha&&i>1)return;m[i].classList.add('l');li(Math.floor((i+1)/2.4));const n=k=>$(`.pas [data-i="${k}"] b`);if(busca){n(0).textContent=[12,27,41][Math.min(i,2)];if(i>1)n(1).textContent=['','','1 boa','1 boa','2 boas','3 boas','3 boas'][i]}else if(i>2)n(1).textContent=S.modo=='copia'?'4 listas':'236'},500+i*(busca?620:480));
 depois(()=>intro(falha?'erro':'pronto'),falha?2300:busca?5200:4100)}

/* ---------- player com lições ---------- */
const LI={phone:[['<i class="dedo toque"></i>','Toca no vídeo','Aparecem os comandos.','toque'],['<i class="dedo sobe"></i>','Desliza para cima no meio','Muda para o canal seguinte.','canal'],['<i class="dedo sobe dir"></i>','Desliza à direita','Muda o volume. À esquerda, o brilho.','vol']],
 win:[['<i class="dedo rato"></i>','Mexe o rato','Aparecem os comandos.','toque'],['<kbd>▲</kbd>','Carrega na seta para cima','Muda para o canal seguinte.','canal'],['<kbd>L</kbd>','Carrega em L','Abre a lista de canais sem sair daqui.','lista']],
 tv:[['<kbd>OK</kbd>','Carrega em OK','Aparecem os comandos.','toque'],['<kbd>▲</kbd>','Carrega para cima','Muda para o canal seguinte.','canal'],['<kbd>↩</kbd>','Carrega em Voltar','Sai do canal e mostra as tuas listas.','sair']]};
function player(l=0){limpa();S.p='player';S.lic=l;S.t0=performance.now();casca(`<div id="pl"><canvas width="1240" height="700" data-sc="${S.ch}"></canvas><div class="cmd">${ic('play')}<p><b></b><small></small></p>${ic('def')}</div><div id="hud"><i></i></div><div id="lc">${CN.map(c=>`<p><b>${c[0]}</b><br><small>${c[1]}</small></p>`).join('')}</div><div id="lb"></div></div>`);canal(0);licao();foco=null}
function licao(){const x=LI[S.dev][S.lic];$('#lb').innerHTML=x&&val.dicas?`<div id="lic" role="status"><div class="g">${x[0]}</div><p><b>${x[1]}</b><small>${x[2]}</small></p><div class="pe">${LI[S.dev].map((_,i)=>`<i class="${i==S.lic?'on':''}"></i>`).join('')}<button class="lk" data-a="semdicas" data-k="sd">Saltar</button></div></div>`:''}
function fez(a){const x=LI[S.dev][S.lic],e=$('#lic');if(!x||x[3]!=a||!e||e.className=='fez')return;e.className='fez';$('.g',e).innerHTML=ic('certo');$('b',e).textContent='Isso mesmo';depois(()=>{S.lic++;licao();if(!LI[S.dev][S.lic])nota('O resto está em Definições, Ajuda e sobre')},1000)}
function canal(d){S.ch=(S.ch+d+CN.length)%CN.length;const c=CN[S.ch];$('#pl canvas').dataset.sc=S.ch;$('.cmd b').textContent=c[0];$('.cmd small').textContent=c[1];$$('#lc p').forEach((p,i)=>p.className=i==S.ch?'on':'');desenha(1)}
let ct;const mostra=()=>{$('#pl').classList.add('on');clearTimeout(ct);ct=setTimeout(()=>$('#pl')?.classList.remove('on'),2600)};
const age={toque(){mostra();fez('toque')},canal(d){canal(d);mostra();fez('canal')},lista(){$('#lc').classList.toggle('on');fez('lista')},sair(){secao('tv')}};
let dn=null;
dev.addEventListener('pointerdown',e=>{if($('#pl')&&!e.target.closest('button'))dn={x:e.clientX,y:e.clientY,v:S.vol??.4}});
addEventListener('pointermove',e=>{if(!$('#pl'))return;if(S.dev=='win'&&!dn&&e.target.closest?.('#pl')&&performance.now()-S.t0>900&&!$('#pl.on'))age.toque();
 if(dn&&phone()){const r=dev.getBoundingClientRect(),q=(dn.x-r.left)/r.width;if(q>.66&&Math.abs(e.clientY-dn.y)>6){S.vol=Math.max(0,Math.min(1,dn.v+(dn.y-e.clientY)/200));$('#hud').className='on';$('#hud i').style.transform=`scaleY(${S.vol})`;dn.vol=1}}});
addEventListener('pointerup',e=>{const p=dn;dn=null;if(!p||!$('#pl'))return;const d=p.y-e.clientY;if(p.vol){fez('vol');setTimeout(()=>{const h=$('#hud');if(h)h.className=''},700)}else if(phone()&&Math.abs(d)>30)age.canal(d>0?1:-1);else age.toque()});

/* ---------- a casca da app ---------- */
const NV=[['tv','tv','Ver TV'],['jogos','bola','Jogos'],['gestor','caixa','Gestor'],['defs','def','Definições']];
function casca(h,sec){dev.className=S.dev;const nav=NV.map(n=>`<button data-sec="${n[0]}" data-k="n${n[0]}" class="${n[0]==sec?'on':''}">${ic(n[1])}${n[2]}</button>`).join('');
 dev.innerHTML=(S.dev=='win'?'<div class="tit"><span>TVIntel</span><i>–</i><i>□</i><i>✕</i></div>':phone()?'<div class="stat"><span>21:46</span><span>88%</span></div>':'')+(sec?`<div class="app">${phone()?'':`<div class="rail">${nav}</div>`}${h}${phone()?`<div class="nav">${nav}</div>`:''}</div>`:h)}
const dica=(k,b,s)=>S.dica[k]||!val.dicas?'':`<div class="dica" role="status"><p><b>${b}</b> ${s}</p><button data-a="ok${k}" data-k="ok${k}">Percebi</button></div>`;
const gs=(p,w,t)=>phone()?p:tv()?t:w;
function secao(s){if(s=='jogos')return nota('Jogos fica como hoje');limpa();S.p='s'+s;
 if(s=='defs'){S.v='defs';S.cat=phone()?null:'geral';S.guia=S.tema=null;marca();defs();if(tv())focar($('.ct.on'));return}
 if(s=='tv')casca(`<main><div class="heroi"><canvas width="1100" height="${phone()?660:330}" data-sc="${S.ch}"></canvas><div><p><b>${CN[S.ch][0]}</b>${CN[S.ch][1]}</p><button class="b p" data-a="rever" data-k="ver">${ic('play')}Ver</button></div></div><h3>As tuas listas</h3><div class="lts"><button class="lt" data-a="rever" data-k="l1"><b>mira-tv.com</b><small>236 canais, até 25/04/2027</small></button></div>${dica('tv',gs('Mantém o dedo na lista','Botão direito na lista','OK mantido na lista'),'para a editar, pôr nos favoritos ou remover.')}</main>`,'tv');
 if(s=='gestor')casca(`<main><h2 style="font:600 28px/1.2 'Space Grotesk'">Gestor</h2><div class="gcard"><p><b>Tens 1 lista a funcionar</b><small>Procura nos teus sites e canais de Telegram.</small></p><button class="b p" data-a="nada" data-k="at">Atualizar tudo</button></div>${dica('gestor','«Atualizar tudo» faz o trabalho.','Procura listas novas, testa cada uma e deixa‑te ver as boas logo que aparecem.')}</main>`,'gestor');
 desenha(1);if(tv())focar($('.dica button')||$('main .b'))}

/* ---------- Definições ---------- */
const op=k=>OP.find(o=>o.k==k),nor=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const pt=o=>o.mpv&&val.motor==0&&lt()!='w';
const vt=o=>pt(o)?'Só com o motor mpv':o.sl?(val[o.k]+' '+o.sl[4]).trim():o.m?(val[o.k].size==o.o.length?'Todos':val[o.k].size+' de '+o.o.length):o.tx?(val[o.k]||'O do VLC'):o.o?o.o[val[o.k]][0]:'';
const RES={geral:()=>[vt(op('lingua')),val.dest?'vídeo no destaque':'destaque sem vídeo'],som:()=>[vt(op('fmt')),val.rec==2?'sem recuar':'recua no direto'],ver:()=>[`${val.par} ao mesmo tempo`,val.parar==3?'todas':'pára às '+parseInt(vt(op('parar')))],jogos:()=>[val.eq.size==1?'1 equipa':`${val.eq.size} equipas`,vt(op('qual'))],dados:()=>['Cópia e estatísticas'],ajuda:()=>['Versão 1.0.46, atualizada'],av:()=>['Para quando algo falha']};
const mk=t=>{if(!S.q)return t;const i=nor(t).indexOf(nor(S.q));return i<0?t:t.slice(0,i)+'<mark>'+t.slice(i,i+S.q.length)+'</mark>'+t.slice(i+S.q.length)};
function linha(o){const tx=`<span><b>${mk(o.t)}</b><small>${o.d}</small></span>`,k=`data-o="${o.k}" data-k="o${o.k}"`;
 if(pt(o))return`<button class="op des" ${k} aria-disabled="true">${tx}<span class="vl">${vt(o)}</span></button>`;
 if(o.sw!=null)return`<button class="op" role="switch" aria-checked="${!!val[o.k]}" ${k}>${tx}<span class="sw"></span></button>`;
 if(o.sl&&!tv())return`<div class="op r">${tx}<span class="sl"><input type="range" min="${o.sl[0]}" max="${o.sl[1]}" step="${o.sl[2]}" value="${val[o.k]}" data-r="${o.k}" aria-label="${o.t}"><output>${vt(o)}</output></span></div>`;
 return`<button class="op${o.mau?' mau':''}" ${k}>${tx}<span class="vl">${o.ac||(o.ir?'':vt(o))}${o.ac?'':ic('seta')}</span></button>`}
const grupos=(os,t)=>{const g=new Map();os.forEach(o=>{const n=t(o);(g.get(n)||g.set(n,[]).get(n)).push(o)});return[...g].map(([n,l])=>`<h3 class="gt">${n}</h3><div class="cx">${l.map(linha).join('')}</div>`).join('')};
const busca=()=>`<label class="busca">${ic('lupa')}<input id="q" placeholder="Procurar nas definições" aria-label="Procurar nas definições" value="${S.q}"></label>`;
const cats=()=>CATS.map(([k,n,i])=>`<button class="ct${k==S.cat&&!S.q?' on':''}${k=='av'&&!phone()?' sep':''}" data-c="${k}" data-k="c${k}"><span>${ic(i)}</span><span><b>${n}</b><small>${RES[k]().join(', ')}</small></span>${phone()?ic('seta'):''}</button>`);
const ajd=`<button class="ajd" data-a="guia" data-k="ajd"><span>${ic('livro')}</span><span><b>Aprender a usar</b><small>Os gestos e os botões, tema a tema</small></span>${ic('seta')}</button>`;
function pagina(){const cab=(a,t)=>`<div class="tl">${a?`<button class="vt" data-a="${a}" data-k="vt" aria-label="Voltar">${ic('volta')}</button>`:''}<h2>${t}</h2></div>`;
 if(S.q){const r=OP.filter(o=>tem(o)&&nor(o.t+' '+o.d+' '+(o.o||[]).join(' ')).includes(nor(S.q)));return r.length?grupos(r,o=>CATS.find(c=>c[0]==o.c)[1]):`<p class="nada">Nada com esse nome. Experimenta «volume», «idioma» ou «cópia».</p>`}
 if(S.tema){const g=GUIA.find(x=>x[0]==S.tema);return cab('guia',g[1])+`<p class="nt">${g[3]}</p><div class="cx gu">${g[4][lt()].map(([a,b])=>`<div class="op"><span class="kk"><kbd>${a}</kbd></span><span>${b}</span></div>`).join('')}</div>${g[0]=='play'?`<div class="lin" style="margin-top:20px"><button class="b p" data-a="treino" data-k="treino">Experimentar num canal</button></div>`:''}`}
 if(S.guia)return cab('fguia','Aprender a usar')+`<p class="nt">Com os ${gs('gestos do telemóvel','atalhos do teclado e do rato','botões do comando')}.</p><div class="tm">${GUIA.map(g=>`<button class="esc" data-t="${g[0]}" data-k="t${g[0]}"><span>${ic(g[2])}</span><span><b>${g[1]}</b><small>${g[3]}</small></span></button>`).join('')}</div>`;
 const c=CATS.find(x=>x[0]==S.cat);return cab(phone()?'catoff':'',c[1])+(S.cat=='av'?'<p class="nt">Só precisas disto se a imagem falhar ou se te pedirem um valor.</p>':S.cat=='ver'?'<p class="nt">Como o Gestor testa as listas. Também abre em «Como verificar».</p>':'')+grupos(OP.filter(o=>o.c==S.cat&&tem(o)),o=>o.g)}
const inicio=()=>{const c=cats();return`${ajd}<div class="cx">${c.slice(0,6).join('')}</div><div class="cx" style="margin-top:14px">${c[6]}</div>`};
function defs(dir=''){S.p='defs';const home=phone()&&!S.cat&&!S.guia&&!S.tema;
 casca(phone()?`<div class="pg"><div class="in ${dir}">${home?`<h2 class="tl">Definições</h2>${busca()}<div id="res">${S.q?pagina():inicio()}</div>`:pagina()}</div></div>`:`<div class="df"><div class="cols"><h2>Definições</h2>${busca()}${cats().join('')}</div><div class="pg"><div class="in">${pagina()}</div></div></div>`,'defs')}
const resumos=()=>{if(!phone())$$('.ct').forEach(x=>{x.classList.toggle('on',x.dataset.c==S.cat&&!S.q);$('small',x).textContent=RES[x.dataset.c]().join(', ')})};
function soPagina(){const g=$('.pg'),y=g.scrollTop,r=$('#res'),e=r||$('.pg .in');e.innerHTML=r&&!S.q?inicio():pagina();e.style.animation='none';resumos();g.scrollTop=y;repoe()}
function painel(k){const o=op(k);S.ab=k;const f=$(`[data-o="${k}"]`);let h=`<h3 id="pt">${o.t}</h3><p>${o.d}</p>`;
 if(o.fmt)h+=`<div class="fm">${o.o.map((x,i)=>`<button role="radio" data-e="${i}" data-k="e${i}" aria-checked="${val[k]==i}"><span><canvas width="320" height="180"></canvas></span>${x[0]}<small>${x[1]}</small></button>`).join('')}</div>`;
 else if(o.sl)h+='<div class="gd"><span></span></div><div class="br"><i></i></div><p>◀ ▶ mudam o valor. OK guarda.</p>';
 else if(o.tx)h+=`<div class="campo" style="margin:0 8px 12px"><input id="ua" value="${val[k]}" placeholder="VLC/3.0.20" aria-label="${o.t}"></div><div class="lin" style="padding:0 8px"><button class="b p" data-a="uaok" data-k="uaok">Guardar</button><button class="b" data-a="uarep" data-k="uarep">Usar o do VLC</button></div>`;
 else h+=o.o.map((x,i)=>`<button class="ox" role="${o.m?'checkbox':'radio'}" aria-checked="${o.m?val[k].has(i):val[k]==i}" data-e="${i}" data-k="e${i}"><span><b>${x[0]}</b>${x[1]?`<small>${x[1]}</small>`:''}</span><i>${ic('certo')}</i></button>`).join('')+(o.m?'<button class="b p" style="margin:10px 8px 0" data-a="fecha" data-k="feito">Feito</button>':'');
 dev.insertAdjacentHTML('beforeend',`<div id="sc" data-a="fecha"></div><div id="pn" role="dialog" aria-labelledby="pt" class="${o.fmt?'lg':''}">${h}</div>`);
 const p=$('#pn');if(S.dev=='win'){const r=f.getBoundingClientRect(),d=dev.getBoundingClientRect();p.style.right=(d.right-r.right)/scale+10+'px';p.style.top=Math.max(44,Math.min((r.top-d.top)/scale+8,740-p.offsetHeight-14))+'px'}
 if(o.fmt)formatos();if(o.sl)valor(0);const e=$('[aria-checked=true]',p)||$('button',p);if(tv())focar(e);else e?.focus({focusVisible:false})}
function formatos(){const s=document.createElement('canvas');s.width=320;s.height=240;draw(s,'filme',3);$$('#pn canvas').forEach((c,i)=>{const x=c.getContext('2d');x.fillStyle='#000';x.fillRect(0,0,320,180);x.drawImage(s,...[[40,0,240,180],[0,-30,320,240],[0,0,320,180],[0,0,320,180],[40,0,240,180],[-45,-64,410,308]][i])})}
function valor(d){const o=op(S.ab),[a,b,p]=o.sl;val[o.k]=Math.max(a,Math.min(b,val[o.k]+d*p));$('.gd span').textContent=vt(o);$('.br i').style.transform=`scaleX(${(val[o.k]-a)/(b-a)})`}
function fecha(){const k=S.ab;$('#pn')?.remove();$('#sc')?.remove();S.ab=null;if(S.v!='defs'||!k)return;soPagina();const e=$(`[data-o="${k}"]`);if(tv())focar(e);else e?.focus({focusVisible:false})}
function escolhe(i){const o=op(S.ab),b=$$('#pn [data-e]');if(o.m){const s=val[o.k];if(s.has(i)&&s.size==1&&o.k=='ct')return nota('Escolhe pelo menos um canal');s.has(i)?s.delete(i):s.add(i);b[i].setAttribute('aria-checked',s.has(i));return}
 val[o.k]=i;b.forEach((x,k)=>x.setAttribute('aria-checked',k==i));setTimeout(fecha,170)}
function opcao(k){const o=op(k);if(pt(o))return nota('Escolhe o motor mpv para mudar isto');
 if(o.sw!=null){val[k]=val[k]?0:1;$(`[data-o="${k}"]`).setAttribute('aria-checked',!!val[k]);resumos();return}
 if(o.ir=='guia')return agir('guia');if(o.ir){S.v='intro';marca();return intro('como')}
 if(k=='repor'){OP.filter(x=>x.c=='av').forEach(x=>{if(x.sw!=null)val[x.k]=x.sw;else if(x.o)val[x.k]=0;else if(x.tx)val[x.k]=''});soPagina()}
 if(o.ac)return nota(o.r);painel(k)}
function verCat(k,d){S.cat=k;S.guia=S.tema=null;if(S.q){S.q='';const q=$('#q');if(q)q.value=''}if(phone())return defs(d);resumos();const e=$('.pg');e.innerHTML=`<div class="in">${pagina()}</div>`;e.scrollTop=0}
function agir(a){
 if(a=='como'||a=='colar'||a=='copia')intro(a);
 if(a=='busca'){S.modo='busca';intro('teste')}if(a=='testar'){S.modo='lista';intro('teste')}if(a=='lercopia'){S.modo='copia';intro('teste')}
 if(a=='col')$('#lk').value='http://mira-tv.com:8080/get.php?username=…';
 if(a=='ver')player(0);if(a=='rever')player(9);if(a=='vertv')secao('tv');if(a=='semdicas'){S.lic=9;licao()}
 if(a=='oktv'||a=='okgestor'){S.dica[a.slice(2)]=1;$('.dica').remove();if(tv())focar($('main .b'))}
 if(a=='nada')nota('Começa a procurar, como hoje');
 if(a=='guia'){S.guia=1;S.tema=null;S.q='';if(!phone())S.cat='ajuda';defs('dir');if(tv())focar($('.tm button'))}
 if(a=='fguia'){S.guia=null;defs('esq');if(tv())focar($('[data-o=guia]'))}
 if(a=='catoff'){S.cat=null;defs('esq')}
 if(a=='treino'){S.v='intro';marca();player(0)}
 if(a=='fecha')fecha();if(a=='uaok'){val.ua=$('#ua').value.trim();fecha()}if(a=='uarep'){val.ua='';fecha()}}
let nt;function nota(x){$('#pill')?.remove();clearTimeout(nt);dev.insertAdjacentHTML('beforeend',`<div id="pill" role="status">${x}</div>`);nt=setTimeout(()=>$('#pill')?.remove(),2600)}
dev.addEventListener('click',e=>{const b=e.target.closest('[data-a],[data-c],[data-o],[data-e],[data-t],[data-sec]');if(!b)return;const d=b.dataset;if(d.a)agir(d.a);else if(d.c)verCat(d.c,'dir');else if(d.o)opcao(d.o);else if(d.e)escolhe(+d.e);else if(d.t){S.tema=d.t;defs('dir');if(tv())focar($('#dev .pg .b')||$('.vt'))}else if(d.sec)secao(d.sec)});
dev.addEventListener('input',e=>{const t=e.target;if(t.id=='q'){S.q=t.value.trim();S.guia=S.tema=null;soPagina()}else if(t.dataset.r){val[t.dataset.r]=+t.value;t.nextElementSibling.textContent=vt(op(t.dataset.r));resumos()}});

/* ---------- comando ---------- */
const cx=e=>{const r=e.getBoundingClientRect();return{x:(r.left+r.right)/2,y:(r.top+r.bottom)/2,l:r.left,r:r.right,t:r.top,b:r.bottom}};let fk='';
function focar(e){if(!e)return;$$('.foc').forEach(x=>x.classList.remove('foc'));foco=e;fk=e.dataset.k||'';e.classList.add('foc');if(e.dataset.c&&(S.cat!=e.dataset.c||S.guia||S.tema))verCat(e.dataset.c);
 const c=e.closest('.pg,.cols,#pn,main');if(c){const a=e.getBoundingClientRect(),z=c.getBoundingClientRect(),m=90*scale,b=calm.matches?'auto':'smooth';if(a.top<z.top+m)c.scrollBy({top:(a.top-z.top-m)/scale,behavior:b});else if(a.bottom>z.bottom-m)c.scrollBy({top:(a.bottom-z.bottom+m)/scale,behavior:b})}}
function repoe(){if(tv()&&fk&&!foco?.isConnected)focar($(`#dev [data-k="${fk}"]`))}
function tecla(k){
 if($('#pl')){if(k=='Enter')age.toque();else if(k=='ArrowUp')age.canal(1);else if(k=='ArrowDown')age.canal(-1);else if(k=='Escape')age.sair();else age.toque();return}
 if(S.ab&&op(S.ab).sl){if(k=='ArrowLeft')valor(-1);else if(k=='ArrowRight')valor(1);else if(k=='Enter'||k=='Escape')fecha();return}
 if(k=='Enter'){foco?.click();return}
 if(k=='Escape'){if(S.ab)fecha();else if(S.tema)agir('guia');else if(S.guia)agir('fguia');else if(S.p=='defs')focar(foco?.closest('.pg')?$('.ct.on'):$('.rail .on'));else if(PALCO.includes(S.p)){if(S.p!='como')intro('como')}else focar($('.rail .on'));return}
 const am=$('#pn')||dev;if(!foco?.isConnected){focar($('button',am));return}
 const o=cx(foco),h=k=='ArrowLeft'||k=='ArrowRight',d=k=='ArrowLeft'||k=='ArrowUp'?-1:1,zona=e=>e.closest('.rail,.cols,.pg,#pn');let m=null,mv=1e9;
 for(const e of $$('button',am)){if(e==foco||(!h||S.p=='defs')&&zona(e)!=zona(foco))continue;const p=cx(e);if(!(p.r-p.l))continue;let v;if(h){if((p.x-o.x)*d<=2||Math.min(p.b,o.b)-Math.max(p.t,o.t)<4)continue;v=Math.abs(p.x-o.x)}else{if(d>0?p.t<o.b-6:p.b>o.t+6)continue;v=Math.abs(p.y-o.y)*3+Math.max(0,p.l-o.x,o.x-p.r)}if(v<mv){mv=v;m=e}}
 if(!m&&!S.ab&&S.p=='defs'){if(k=='ArrowLeft')m=foco.closest('.pg')?$('.ct.on'):$('.rail .on');if(k=='ArrowRight')m=foco.closest('.rail')?$('.ct.on'):foco.closest('.cols')?$('.pg button'):null}
 if(!m&&h&&d<0)m=$('.rail .on');focar(m)}
addEventListener('keydown',e=>{if(e.target.closest?.('header,#try,#remote'))return;const cp=e.target.matches?.('input');
 if(tv()){if(cp&&!['Escape','ArrowDown','Enter'].includes(e.key))return;if(cp){e.target.blur();if(e.key!='Escape'){e.preventDefault();return focar(e.target.id=='q'?$('.pg button'):$('#ic .b,#pn .b'))}}if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Enter','Escape'].includes(e.key)){e.preventDefault();tecla(e.key)}return}
 if($('#pl')){const f=e.key=='Escape'?age.sair:S.dev=='win'&&{ArrowUp:()=>age.canal(1),ArrowDown:()=>age.canal(-1),l:age.lista,L:age.lista}[e.key];if(f){e.preventDefault();f()}return}
 if(e.key=='Escape'){if(S.ab)fecha();else if(S.q){S.q='';$('#q').value='';soPagina()}}
 if(S.ab&&['ArrowUp','ArrowDown'].includes(e.key)&&!cp){const b=$$('#pn button'),i=b.indexOf(document.activeElement);e.preventDefault();b[(i+(e.key=='ArrowDown'?1:-1)+b.length)%b.length].focus()}});
$$('#remote button').forEach(b=>b.onclick=()=>tecla(b.dataset.k));

/* ---------- página ---------- */
function marca(){$$('#segDev button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.dev));$$('#segV button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v==S.v));$('#remote').hidden=!tv()}
function abre(){limpa();S.ab=S.guia=S.tema=null;S.q='';S.ch=0;S.dica={};dev.innerHTML='';dev.className=S.dev;marca();fit();if(S.v=='intro')intro('como');else{S.cat=phone()?null:'geral';defs();if(tv())focar($('.ct.on'))}}
$('#segDev').onclick=e=>{const v=e.target.dataset.v;if(v){S.dev=v;abre()}};$('#segV').onclick=e=>{const v=e.target.dataset.v;if(v){S.v=v;abre()}};
const vai=(v,f)=>()=>{S.v=v;abre();f&&f()};
const T=[['A primeira abertura','Uma pergunta só: por onde começar.',vai('intro')],['Do link até à imagem','As barras acendem enquanto testa e abrem quando há canal.',vai('intro',()=>agir('testar'))],['Um link que não funciona','Diz o que confirmar e dá dois caminhos.',vai('intro',()=>{S.falha=1;agir('testar')})],['Aprender no próprio canal','Três dicas. Cada uma sai quando fazes o gesto.',vai('intro',()=>player(0))],['A dica do Gestor','Uma só, na primeira vez que lá entras.',vai('intro',()=>secao('gestor'))],
 ['Definições','Categorias com o valor atual à vista.',vai('defs')],['Escolher o formato da imagem','Vês o efeito antes de escolher.',vai('defs',()=>{verCat('som');painel('fmt')})],['Procurar «canal»','Mudas as opções logo nos resultados.',vai('defs',()=>{S.q='canal';$('#q').value='canal';soPagina()})],['O Avançado','O que é técnico fica separado do resto.',vai('defs',()=>verCat('av'))],['Aprender a usar','Os gestos certos para este aparelho.',vai('defs',()=>agir('guia'))]];
$('#tries').innerHTML=T.map(x=>`<button><b>${x[0]}</b><span>${x[1]}</span></button>`).join('');$$('#tries button').forEach((b,i)=>b.onclick=()=>{T[i][2]();$('#stage').scrollIntoView({block:'center',behavior:calm.matches?'auto':'smooth'})});
function fit(){const w=dev.offsetWidth,h=dev.offsetHeight,m=phone()?12:tv()?10:0,aw=$('#stage').clientWidth-32-m*2,ah=Math.max(420,innerHeight-(tv()?270:130));scale=Math.min(1.1,aw/w,Math.max(ah/h,phone()?.8:.5));dev.style.transform=`scale(${scale})`;dev.style.left=dev.style.top=m+'px';$('#fit').style.width=w*scale+m*2+'px';$('#fit').style.height=h*scale+m*2+'px'}
addEventListener('resize',fit);
let ult=0;function desenha(f){const n=performance.now();if(!f&&n-ult<33)return;ult=n;const c=$('#dev canvas[data-sc]');if(!c||(c.closest('#palco')&&S.p!='pronto'))return;draw(c,CN[+c.dataset.sc][2],n/1000+4)}
(function anda(){if(!calm.matches)desenha();requestAnimationFrame(anda)})();
/* hashes para fotografias: aparelho-n, aparelho-categoria, aparelho-opção, aparelho-guia_tema */
const h=location.hash.slice(1).split('-');if(['phone','win','tv'].includes(h[0]))S.dev=h[0];
if(T[h[1]])T[h[1]][2]();else{if(h[1])S.v='defs';abre();if(CATS.some(c=>c[0]==h[1]))verCat(h[1]);else if(h[1]?.startsWith('guia_')){S.tema=h[1].slice(5);defs()}else if(op(h[1])){verCat(op(h[1]).c);painel(h[1])}}
if(h[2]=='pronto')intro('pronto');if(h[2]=='tv')secao('tv');
}
