/* cenas desenhadas em função do tempo: dois ecrãs com o mesmo canal mostram a mesma imagem */
const V={
 jogo(x,w,h,t){
  let s=x.createLinearGradient(0,0,0,h*.3);s.addColorStop(0,'#0b1420');s.addColorStop(1,'#26384a');x.fillStyle=s;x.fillRect(0,0,w,h);
  for(let r=0;r<7;r++)for(let i=0;i<70;i++){const k=(i*37+r*91)%11;x.fillStyle=['#c8322f','#e8e4da','#1d57c9','#6b7a8c','#31404f'][k%5];x.globalAlpha=.35+.25*Math.sin(t*3+i*1.7+r);x.fillRect(i*w/68+(r%2)*3-4,h*(.045+r*.031),w*.007,h*.018)}
  x.globalAlpha=1;x.fillStyle='#0a2a55';x.fillRect(0,h*.265,w,h*.045);x.fillStyle='#dfe9ff';x.font=`600 ${h*.03}px Inter,sans-serif`;for(let i=0;i<6;i++)x.fillText('Liga Nacional',((i*w*.24-t*w*.02)%(w*1.44)+w*1.44)%(w*1.44)-w*.24,h*.298);
  const pan=Math.sin(t*.22)*w*.12;
  for(let i=0;i<14;i++){x.fillStyle=i%2?'#2c8a45':'#257b3c';const a=(i-3)*w*.13-pan,b=(i-7)*w*.3+w*.5-pan*2.2+w*.0;x.beginPath();x.moveTo(a,h*.31);x.lineTo(a+w*.131,h*.31);x.lineTo(b+w*.31,h);x.lineTo(b,h);x.fill()}
  x.strokeStyle='rgba(255,255,255,.75)';x.lineWidth=h*.005;x.beginPath();x.moveTo(w*.5-pan,h*.31);x.lineTo(w*.5-pan*1.9,h);x.stroke();x.beginPath();x.ellipse(w*.5-pan*1.4,h*.6,w*.13,h*.11,0,0,7);x.stroke();x.beginPath();x.moveTo(0,h*.33);x.lineTo(w,h*.33);x.stroke();
  const P=[];for(let i=0;i<14;i++){const f=i%2,d=.36+((i*53)%60)/100*.95;P.push({d:Math.min(d,.93),u:((i*.137+.08+.05*Math.sin(t*.5+i*2)+.02*Math.sin(t*1.3+i))%1),f,i})}
  P.sort((a,b)=>a.d-b.d).forEach(p=>{const z=.35+p.d*.9,X=(p.u-.1)*w*1.25-pan*(1+p.d),Y=h*p.d,H=h*.1*z,run=Math.sin(t*7+p.i*2);
   x.fillStyle='rgba(0,0,0,.25)';x.beginPath();x.ellipse(X+H*.2,Y,H*.3,H*.07,0,0,7);x.fill();
   x.strokeStyle='#d9a27c';x.lineWidth=H*.1;x.beginPath();x.moveTo(X,Y-H*.45);x.lineTo(X+run*H*.2,Y);x.moveTo(X,Y-H*.45);x.lineTo(X-run*H*.2,Y);x.stroke();
   x.fillStyle=p.f?'#1d57c9':'#c8322f';x.fillRect(X-H*.14,Y-H*.84,H*.28,H*.36);x.fillStyle=p.f?'#fff':'#f3e9e6';x.fillRect(X-H*.14,Y-H*.5,H*.28,H*.14);x.fillStyle='#c98f6a';x.beginPath();x.arc(X,Y-H*.93,H*.1,0,7);x.fill()});
  const bx=w*(.5+.28*Math.sin(t*.6))-pan*1.5,by=h*(.62+.12*Math.sin(t*.9));x.fillStyle='#fff';x.beginPath();x.arc(bx,by-Math.abs(Math.sin(t*2.2))*h*.05,h*.011,0,7);x.fill();
  if(w>300){x.fillStyle='#0c1a33';x.fillRect(w*.035,h*.06,w*.25,h*.062);x.fillStyle='#c8322f';x.fillRect(w*.035,h*.06,w*.006,h*.062);x.fillStyle='#1d57c9';x.fillRect(w*.279,h*.06,w*.006,h*.062);x.fillStyle='#fff';x.font=`600 ${h*.036}px Inter,sans-serif`;x.fillText('VTJ  2 – 1  ATB',w*.052,h*.104);x.font=`500 ${h*.03}px Inter,sans-serif`;x.fillText("67'",w*.235,h*.102)}},
 noticias(x,w,h,t){
  let s=x.createLinearGradient(0,0,w,h);s.addColorStop(0,'#3d0b12');s.addColorStop(1,'#0c1631');x.fillStyle=s;x.fillRect(0,0,w,h);
  for(let i=0;i<9;i++){x.fillStyle=`rgba(255,${90+i*12},110,.07)`;x.fillRect(((i*w*.17+t*w*.012*(i%3+1))%(w*1.3))-w*.2,0,w*.09,h)}
  x.fillStyle='#16315f';x.fillRect(w*.56,h*.14,w*.37,h*.42);x.fillStyle='#3e78c9';x.beginPath();x.moveTo(w*.56,h*.5);for(let i=0;i<=12;i++)x.lineTo(w*(.56+.37*i/12),h*(.4-.1*Math.sin(i*.9+t*.4)-.008*i));x.lineTo(w*.93,h*.56);x.lineTo(w*.56,h*.56);x.fill();
  const b=Math.sin(t*1.4)*h*.004;x.fillStyle='#1d2433';x.beginPath();x.ellipse(w*.32,h*.8+b,w*.14,h*.3,0,Math.PI,0);x.fill();x.fillStyle='#f2efe9';x.beginPath();x.moveTo(w*.295,h*.52+b);x.lineTo(w*.345,h*.52+b);x.lineTo(w*.32,h*.7+b);x.fill();x.fillStyle='#d79f7e';x.fillRect(w*.303,h*.45+b,w*.034,h*.08);x.beginPath();x.ellipse(w*.32,h*.36+b,w*.046,h*.115,0,0,7);x.fill();x.fillStyle='#33211a';x.beginPath();x.ellipse(w*.32,h*.31+b,w*.052,h*.09,0,Math.PI,0);x.fill();x.fillRect(w*.268,h*.3+b,w*.014,h*.12);x.fillRect(w*.358,h*.3+b,w*.014,h*.12);x.fillStyle='#7a2b2b';x.beginPath();x.ellipse(w*.32,h*.425+b,w*.012,h*(.006+.008*Math.abs(Math.sin(t*6))),0,0,7);x.fill();
  x.fillStyle='#b3262e';x.fillRect(0,h*.77,w,h*.13);x.fillStyle='#fff';x.font=`600 ${h*.055}px Inter,sans-serif`;x.fillText('Ponte nova abre ao trânsito na sexta-feira',w*.05,h*.855);x.fillStyle='#f2efe9';x.fillRect(0,h*.9,w,h*.1);x.fillStyle='#1b1b1b';x.font=`500 ${h*.042}px Inter,sans-serif`;x.fillText('Chuva no Norte até quarta   |   Comboios repostos na linha da costa   |   Museu da Ribeira reabre em janeiro',w*.05-(t*w*.05)%(w*1.2),h*.965)},
 filme(x,w,h,t){
  let s=x.createLinearGradient(0,0,0,h*.75);s.addColorStop(0,'#20183f');s.addColorStop(.55,'#a8465a');s.addColorStop(1,'#f3a45c');x.fillStyle=s;x.fillRect(0,0,w,h);
  x.fillStyle='#ffe2a8';x.beginPath();x.arc(w*.68,h*.5,h*.11,0,7);x.fill();
  [['#7c3a5c',.5,.1,.01],['#4d2748',.6,.09,.025],['#28172f',.7,.07,.06]].forEach(([c,y,a,v],k)=>{x.fillStyle=c;x.beginPath();x.moveTo(0,h);for(let i=0;i<=60;i++){const q=i/60*6+t*v*4+k*9;x.lineTo(w*i/60,h*(y-a*Math.sin(q)*.6-a*Math.sin(q*2.3)*.4))}x.lineTo(w,h);x.fill()});
  x.fillStyle='#140d18';x.fillRect(0,h*.8,w,h*.2);x.fillStyle='#e9c27a';for(let i=0;i<9;i++)x.fillRect(((i*w*.14-t*w*.35)%(w*1.26)+w*1.26)%(w*1.26)-w*.1,h*.89,w*.06,h*.009);
  const cx=w*(.36+.03*Math.sin(t*.5)),cy=h*.84+Math.sin(t*9)*h*.002;x.fillStyle='#d8432f';x.beginPath();x.roundRect(cx-w*.085,cy-h*.055,w*.17,h*.055,h*.02);x.fill();x.beginPath();x.moveTo(cx-w*.05,cy-h*.053);x.lineTo(cx-w*.03,cy-h*.1);x.lineTo(cx+w*.022,cy-h*.1);x.lineTo(cx+w*.052,cy-h*.053);x.fill();x.fillStyle='#ffd9a0';x.beginPath();x.moveTo(cx-w*.036,cy-h*.057);x.lineTo(cx-w*.023,cy-h*.09);x.lineTo(cx+w*.016,cy-h*.09);x.lineTo(cx+w*.036,cy-h*.057);x.fill();
  [-.05,.05].forEach(d=>{x.fillStyle='#0a0a0c';x.beginPath();x.arc(cx+w*d,cy,h*.026,0,7);x.fill();x.fillStyle='#9a9aa5';x.beginPath();x.arc(cx+w*d,cy,h*.011,0,7);x.fill()});x.fillStyle='rgba(255,232,170,.2)';x.beginPath();x.moveTo(cx+w*.085,cy-h*.035);x.lineTo(cx+w*.34,cy-h*.07);x.lineTo(cx+w*.34,cy+h*.05);x.fill();
  x.fillStyle='#000';x.fillRect(0,0,w,h*.06);x.fillRect(0,h*.94,w,h*.06)},
 mar(x,w,h,t){
  let s=x.createLinearGradient(0,0,0,h);s.addColorStop(0,'#1c9dc0');s.addColorStop(1,'#04263f');x.fillStyle=s;x.fillRect(0,0,w,h);
  for(let i=0;i<6;i++){x.fillStyle='rgba(210,250,255,.07)';const a=w*(i*.19+.03*Math.sin(t*.4+i));x.beginPath();x.moveTo(a,0);x.lineTo(a+w*.07,0);x.lineTo(a-w*.05,h);x.lineTo(a-w*.2,h);x.fill()}
  for(let i=0;i<16;i++){const X=w*i/15,H=h*(.1+(i*37%10)/70);x.strokeStyle=['#e2657a','#f0a04b','#7a4fb0','#2f9c86'][i%4];x.lineWidth=h*.022;x.lineCap='round';x.beginPath();for(let k=-1;k<2;k++){x.moveTo(X,h);x.quadraticCurveTo(X+k*w*.01,h-H*.5,X+k*w*.02+Math.sin(t+i)*w*.006,h-H)}x.stroke()}
  for(let i=0;i<13;i++){const v=.03+(i%4)*.012,d=i%3?1:-1,L=w*(.025+(i*29%7)/210),X=(((i*.17+t*v)%1.3)-.15),Y=h*(.18+(i*41%55)/100+.012*Math.sin(t*1.5+i)),px=d>0?X*w:w-X*w;x.save();x.translate(px,Y);x.scale(d,1);x.fillStyle=['#ffcf4a','#ff7d4d','#dff4ff'][i%3];x.beginPath();x.ellipse(0,0,L,L*.48,0,0,7);x.fill();x.beginPath();const k=Math.sin(t*8+i)*L*.15;x.moveTo(-L*.8,0);x.lineTo(-L*1.5,-L*.42+k);x.lineTo(-L*1.5,L*.42+k);x.fill();x.fillStyle='#0b2233';x.beginPath();x.arc(L*.55,-L*.1,L*.09,0,7);x.fill();x.restore()}
  x.strokeStyle='rgba(255,255,255,.45)';x.lineWidth=1.5;for(let i=0;i<14;i++){x.beginPath();x.arc(w*((i*.31)%1)+Math.sin(t+i)*4,h-((t*h*.09+i*h*.17)%(h*1.1)),h*.006+i%3*h*.004,0,7);x.stroke()}}};
const draw=(cv,sc,t)=>{const x=cv.getContext('2d');x.save();V[sc](x,cv.width,cv.height,t);x.restore()};
