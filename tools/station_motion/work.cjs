'use strict';
const {torso,reach,settle,grip}=require('./body.cjs');
const {alloy:I,icon,spark,steam}=require('./props.cjs');
const rise=[0,1,2,3,2,1],shift=[0,1,2,2,1,0],sweep=[-2,-1,1,2,1,-1];
const readers=['study','read','write','ledger','sketch','draw','chart','mail'];
const screens=['console','tune','treat','hologame','survey','tinker','sort'];
const giving=['shelve','restock','counter','crate','arrange','herbs','luggage','bell','toy','beckon','play','chess'];
const craft=['knots','weave','polish','valve','wipe','sweep','weld'];
const strike=['hammer','build','mine','chop','spar','drill'];
const gaze=['watch','patrol','stargaze','observe','guard','ponder','campfire','fish'];
// Behind the character show only what would emerge beyond the silhouette.
// A lifted hand or elbow is enough to read an action facing a console.
function away(c,s,action,k){
 const {hip:h,shoulder:q,a}=s;
 const up=rise[k],heavy=strike.includes(action);
 const x=14+(up>=2?1:0),y=h-2-up-(heavy?[0,2,4,-2,-1,0][k]:0);
 const both=!gaze.includes(action)&&action!=='luggage';
 if(both)reach(c,s,-1,1,q+3-shift[k],{elbow:[1,q+3]});else settle(c,s,-1);
 const px=action==='sweep'?14+sweep[k]:x;
 reach(c,s,1,px,y,{elbow:[14,q+3-Number(up>1)]});
 if(heavy){
  if(['spar','drill'].includes(action))c.line(x,y,18,y-7,I.k,2).line(x,y,18,y-7,I.h).dot(18,y-7,I.y);
  else if(action==='mine')pick(c,x,y);
  else icon(c,'hammer',x-2,y-6)
 }else if(action==='sweep')broom(c,px,y,px,30);
 else if(action==='luggage')icon(c,'suitcase',12,y);
 else if(['toy','play'].includes(action))icon(c,action==='toy'?'rocket':'ball',x-2,y-4);
 else if(action==='bell')icon(c,'bell',x-1,y-4);
 else if(action==='fish')rod(c,x,y,up);
 else if(action==='weld'){
  c.line(x,y,17,y-2,I.l,2).line(x,y,17,y-2,I.d);
  if(k===2||k===3)spark(c,18,y-2,k===3)
 }else if(['tend','garden'].includes(action)){
  c.dot(x-2,y-3,I.k);icon(c,'can',x-2,y-3);c.line(x+1,y,18,y-2,I.j,2).line(x+1,y,18,y-2,I.c);
  if(up>1)c.dot(18,y+1,I.i).dot(18,y+up+2,I.c)
 }else if(action==='pour'||action==='sort')icon(c,'slim',x-1,y-4);
 else if(['cook','mix'].includes(action)){
  c.line(x,y,x+2,y-5,I.b,2).line(x,y,x+2,y-5,I.B).box(x+1,y-6,3,2,I.a);
  if(k===2||k===3)steam(c,16,y-7,k)
 }else if(['herbs','arrange'].includes(action))icon(c,'leaf',x-2,y-4);
 else if(['crate','restock','shelve','mail'].includes(action)){
  c.box(x-1,y-4,4,5,I.k).box(x,y-3,2,3,action==='shelve'?I.p:I.o).dot(x+1,y-3,I.y)
 }else if(readers.includes(action)||screens.includes(action)){
  c.line(x,y,x+2,y-3,I.k,2).line(x,y,x+2,y-3,readers.includes(action)?I.o:I.c);
 }else if(action==='weave'||action==='knots')icon(c,'spool',x-2,y-3);
 else if(action==='polish')icon(c,'cloth',x-2,y-2);
 else if(action==='valve')icon(c,'spanner',x-1,y-4);
 else if(action==='wipe')icon(c,'cloth',x-2,y);
 else if(action==='beckon')icon(c,'gem',x-2,y-4);
 grip(c,px,y);
 return c
}
function paper(c,s,action,k){
 const {side,hip:h,shoulder:q,a}=s;
 const reading=action==='read'||action==='study',mail=action==='mail';
 const x=side?10:4,y=h-6-Number(k===1&&reading);
 const left=side?x+6:x,right=side?x-1:x+6;
 reach(c,s,side?1:-1,left,y+4);
 const name=reading?'book':mail?'envelope':['sketch','chart'].includes(action)?'map':'ledger';
 icon(c,name,x,y);
 if(action==='draw'){
  c.dot(x+3,y+2,I.p).dot(x+2,y+3,I.p).dot(x+3,y+4,I.o);
  if(k>=2)c.dot(x+4,y+3,I.p)
 }
 if(reading){
  const page=[6,6,5,3,1,1][k];
  if(k>=1&&k<=4){
   c.line(x+3,y+4,x+page,y+1,I.B,2).line(x+3,y+3,x+page,y,I.w);
   c.line(x+page,y,x+page,y+3,I.w).dot(x+page,y-1,I.e)
  }
  const hand=side?x+[0,1,3,3,1,0][k]:x+Math.max(3,page);
  reach(c,s,side?-1:1,hand,y+(k===3?2:4));
 }else if(mail){
  const t=rise[k];
  if(t)c.box(x+1,y-t,5,t+1,I.e).box(x+2,y-t,3,1,I.w);
  c.box(x+2,y+2,3,2,I.r).dot(x+3,y+2,I.g);
  reach(c,s,side?-1:1,right,y+3-t)
 }else{
  const px=x+[2,3,4,3,2,4][k],py=y+[1,2,2,3,4,4][k];
  const hx=side?px-3:px+3,hy=py;
  reach(c,s,side?-1:1,hx,hy);
  c.line(hx+Number(!side),hy-1,px,py+1,I.b,2).line(hx,hy-1,px,py+1,action==='draw'?I.p:I.g);
  c.dot(px,py+1,I.k);grip(c,hx,hy,side?-1:1)
 }
 grip(c,left,y+4,side?1:-1,true);
 return c
}
function technology(c,s,action,k){
 const {a,side,hip:h,shoulder:q}=s;
 const x=side?10:3,y=h-7+Number(action==='hologame'),dir=side?-1:1;
 reach(c,s,-dir,side?x+6:x,y+5);
 const display=action==='treat'?'board':action==='sort'?'slim':'slate';
 icon(c,display,x,y);
 if(action==='treat'){
  c.box(x+1,y+1,4,4,I.h).box(x+1,y+2,4,2,I.r).box(x+2,y+1,2,4,I.p);
  c.dot(x+2,y+2,I.x)
 }else if(action==='sort'){
  c.box(x+1,y+3,2,2,k<3?I.t:I.v);
  icon(c,'slim',x+4,y-Number(k===3),{r:I.t,p:I.i})
 }else{
  const tx=x+2+[0,1,2,3,2,1][k];
  c.box(x+2,y+2,4,3,I.j).box(x+2,y+4,4,1,I.t).dot(tx,y+2,I.i);
  if(action==='console')c.box(x+2,y+2,1,3,I.c).dot(tx,y+3,I.g);
  if(action==='hologame'){
   c.box(x+2,y+2,4,2,I.u).dot(tx,y+2,I.x).dot(x+3,y+3,I.g);
   c.stamp(x+2,y-3-Number(k===2),'..i. .ici cttc .t..',I)
  }
  if(action==='tune'||action==='survey')c.dot(tx,y+3,I.c).dot(x+2,y+2,I.g);
 }
 const hx=side?x-1+shift[k]:x+7-shift[k],hy=y+4-Number(k>1&&k<5);
 reach(c,s,dir,hx,hy);
 if(action==='treat'||action==='survey'){
  const tx=hx+dir*2;
  c.box(tx-1,hy-4,3,5,I.k).box(tx,hy-3,1,4,I.l).box(tx-1,hy-4,3,1,I.t);
  if(k>=2&&k<5)c.box(tx-1,hy-4,3,1,I.i);
  c.line(tx,hy,hx,hy,I.l);
 }else if(action==='tinker'){
  icon(c,'spanner',hx-1,hy-5);
  if(k===3)spark(c,hx,hy-5,true)
 }else c.dot(hx-dir,hy-1,I.w);
 grip(c,hx,hy,dir);grip(c,side?x+6:x,y+5,-dir,true);
 return c
}
function carry(c,s,action,k){
 const {a,side,hip:h,shoulder:q}=s;
 const up=rise[k],dir=side?-1:1;
 if(action==='luggage'){
  if(!side)settle(c,s,-1);
  const x=side?11:14,y=h+1-up;
  reach(c,s,dir,x,y);
  icon(c,'suitcase',x-3,y);grip(c,x,y,dir);return c
 }
 if(action==='bell'||action==='play'||action==='toy'||action==='beckon'){
  if(!side)settle(c,s,-1);
  const ball=action==='play',rocket=action==='toy',bell=action==='bell';
  const x=action==='play'?13+shift[k]:side?12+shift[k]:11+shift[k],y=h-2-up;
  reach(c,s,dir,x,y);
  if(ball)icon(c,'ball',x-2,y-4-[0,0,2,4,2,0][k]);
  else if(rocket){
   icon(c,'rocket',x-3,y-6);
   if(k===2||k===3)c.box(x,y+1,1,k===2?1:2,I.o).dot(x,y+1,I.y)
  }else if(bell){
   icon(c,'bell',x-2,y-4);
   if(k===3||k===4){
    c.line(x+3,y-3,x+4,y-4,I.y).dot(x+4,y-1,I.w);
    c.line(x-3,y-3,x-4,y-4,I.y)
   }
  }else{
   icon(c,'gem',x-2,y-5);
   if(k===2||k===3)spark(c,x+3,y-6,k===3)
  }
  grip(c,x,y,dir);return c
 }
 if(action==='chess'){
  const x=side?10:4,y=h-2;
  reach(c,s,-dir,side?x+6:x,y+1);
  c.stamp(x,y,'keBeBeBk kBeBeBek kbbbbbbk',I);
  const px=x+(side?3:0)+dir*[2,2,1,0,-1,-1][k]+(side?-1:2);
  const py=y-[3,4,6,6,4,3][k];
  reach(c,s,dir,px+dir*2,py);
  icon(c,'pawn',px-1,py);grip(c,px+dir*2,py,dir);return c
 }
 const x=side?9+Number(up>=2):4,y=h-6-(action==='shelve'?up:action==='arrange'?Math.min(up,1)-1:shift[k]);
 const left=side?x+6:x,right=side?x:x+6;
 reach(c,s,-dir,left,y+4);
 reach(c,s,dir,right,y+4);
 if(action==='shelve'){
  c.stamp(x,y,'kkkkkkk kgkpkkk kgkcktk klkpktk kgkpklk kgkcktk kkkkkkk',I)
 }else if(action==='counter'){
  icon(c,'tray',x-1,y+2);icon(c,'gem',x+1,y);
  if(k===3)spark(c,x+5,y-1,true)
 }else if(['herbs','arrange'].includes(action)){
  icon(c,'pot',x,y+3);
  if(action==='herbs')icon(c,'leaf',x+1,y-1);
  else {icon(c,'leaf',x,y-1);icon(c,'blossom',x+1,y-3)}
 }else icon(c,action==='restock'?'package':'crate',x,y);
 grip(c,left,y+4,-dir,true);grip(c,right,y+4,dir);
 return c
}
function broom(c,x,y,tx,ty){
 const tip=x+Math.round((x-tx)*.4);
 c.line(tip,y-5,tx,ty-4,I.b,2).line(tip,y-5,tx,ty-4,I.B);
 c.stamp(tx-2,ty-4,'..kk.. .kgok. .baab. kogggk obagao',I)
}
function craftwork(c,s,action,k){
 const {a,hip:h,side,shoulder:q}=s;
 const dir=side?-1:1,t=rise[k];
 if(action==='sweep'){
  const tx=(side?13:10)+sweep[k],y=h-3,x=(side?10:7)+Math.floor(sweep[k]/2);
  if(!side)reach(c,s,-1,x-1,y-2);
  reach(c,s,dir,x+1,y+2);
  broom(c,x,y,tx,30);grip(c,x+1,y+2,dir);
  if(!side)grip(c,x-1,y-2,-1);
  return c
 }
 if(action==='wipe'){
  const x=(side?12:9)+sweep[k],y=h-1-Number(k===3);
  if(!side)settle(c,s,-1);
  reach(c,s,dir,x,y-1);
  icon(c,'cloth',x-3,y);grip(c,x,y-1,dir);return c
 }
 if(action==='weld'){
  const x=side?10:8,y=h-3;
  if(!side)reach(c,s,-1,4,y+1);
  const tx=side?16:5,ty=y+1-Number(k===3),hx=(side?12:10)+Math.trunc(sweep[k]/2);
  reach(c,s,dir,hx,y-2);
  c.box(side?12:3,y+1,7,2,I.d).box(side?12:3,y+1,7,1,I.l);
  c.line(hx,y-2,tx,ty,I.k,2).line(hx,y-2,tx,ty,I.t);
  if(k>0&&k<5){
   c.dot(tx,ty,I.i).dot(tx+1,ty,I.w);
   if(k===3||k===2){
    spark(c,tx,ty-1,k===3);c.dot(tx+2,ty-3,I.y).dot(tx-2,ty-2,I.g);
    if(k===3)c.dot(tx+1,ty-5,I.i)
   }
  }
  grip(c,hx,y-2,dir);return c
 }
 const x=side?10:4,y=h-6;
 const left=side?x+6:x;
 reach(c,s,-dir,left,y+4);
 if(action==='valve'){
  c.stamp(x,y,'..kkk.. .kpppk. kpbbbrk kpkhkrk krbbbpk .krrrk. ..kkk..',I);
  const dx=[1,2,3,4,3,2][k],dy=[5,4,3,2,3,4][k];
  c.line(x+3,y+3,x+dx,y+dy,I.h,2);
  reach(c,s,dir,x+dx+dir,y+dy)
 }else if(action==='polish'){
  icon(c,'shield',x+1,y);
  const hx=x+3+sweep[k],hy=y+3-Number(k===2);
  reach(c,s,dir,hx,hy+1);
  icon(c,'cloth',hx-2,hy);grip(c,hx,hy+1,dir);
  if(k===4)spark(c,x+5,y,true)
 }else{
  const thread=action==='knots'?I.g:I.x;
  if(action==='weave')icon(c,'spool',left-2,y);
  else c.stamp(x+1,y,'..gg. .gbbg gbbbg gbggb .ggb.',I);
  const hx=side?11-t:10+t,hy=y+4-shift[k];
  reach(c,s,dir,hx,hy);
  c.line(left,y+2,hx,hy,I.b,2).line(left,y+2,hx,hy,thread);
  if(action==='weave')c.line(hx-1,hy-2,hx+2,hy+1,I.h);
  grip(c,hx,hy,dir)
 }
 grip(c,left,y+4,-dir,true);return c
}
function pick(c,x,y){
 c.line(x,y,x,y-5,I.b,2).line(x,y,x,y-5,I.B);
 c.stamp(x-3,y-7,'..kkk.. .khhhk. kmmkmmk lk...kl',I)
}
function hit(c,s,action,k){
 const {hip:h,side,shoulder:q}=s;
 const dir=side?-1:1,blade=['spar','drill'].includes(action);
 const x=blade?(side?12:11)+[0,0,1,2,1,0][k]:[14,15,16,13,13,14][k],y=h-[3,5,7,2,2,3][k];
 if(!side){
  if(blade){reach(c,s,-1,4,q+2);icon(c,'shield',2,q-1);grip(c,4,q+3,-1)}
  else settle(c,s,-1)
 }
 reach(c,s,dir,x,y,{elbow:[side?8:14,q+2]});
 if(blade){
  const dx=[2,1,3,4,4,3][k],dy=[-6,-7,-5,0,-3,-5][k];
  c.line(x,y,x+dx,y+dy,I.k,2).line(x,y,x+dx,y+dy,I.h);
  c.line(x+1,y-1,x+dx,y+dy,action==='drill'?I.c:I.l);
  c.line(x,y-2,x+2,y,I.g);
 }else{
  const down=k===3||k===4;
  if(down){
   const end=side?16:6;
   c.line(x,y,end,h,I.b,2).line(x,y,end,h,I.B);
   if(action==='mine')c.stamp(end-2,h-3,'..kk. .kmhk kmmk. kmk.. kk...',I);
   else if(action==='chop')c.stamp(end-2,h-2,'kkk.. khmmk klhlk .kkk.',I);
   else c.stamp(end-1,h-2,'kkk khk khk kmk kkk',I);
   if(k===3)spark(c,end,h+2,true)
  }else if(action==='mine')pick(c,x,y);
  else if(action==='chop'){
   c.line(x,y,x,y-6,I.b,2).line(x,y,x,y-6,I.B);
   c.stamp(x-1,y-7,'kkkkk kmmlk .kmlk ..khk ...kk',I)
  }else icon(c,'hammer',x-2,y-6)
 }
 grip(c,x,y,dir);return c
}
function rod(c,x,y,t){
 const end=x+3,ty=y-9-t;
 c.line(x,y,end,ty,I.b,2).line(x,y,end,ty,I.B);
 c.line(end,ty,end+1,ty+2,I.h).line(end+1,ty+2,end+1,y+4-t,I.m);
 c.box(end,y+4-t,2,2,I.p).dot(end,y+4-t,I.w)
}
function look(c,s,action,k){
 const {a,side,eye,hip:h,shoulder:q}=s;
 const t=rise[k],dir=side?-1:1;
 if(action==='fish'){
  if(!side)settle(c,s,-1);
  const x=side?13:11,y=h-2-t;
  reach(c,s,dir,x,y);rod(c,x,y,t);grip(c,x,y,dir);return c
 }
 if(action==='campfire'){
  const x=side?12:8,y=h-t-2;
  if(!side)reach(c,s,-1,x-4,y);
  reach(c,s,dir,side?x:x+3,y);
  c.line(x,y,x+4,y-2,I.b,2).line(x,y,x+4,y-2,I.a).box(x+4,y-3,3,2,I.e).dot(x+5,y-3,I.w);return c
 }
 if(!side)settle(c,s,-1);
 const lens=action==='stargaze'||action==='observe';
 const x=lens?(side?14:15):action==='ponder'?11:15;
 const low=action==='ponder'?q-2:Math.max(eye+2,q-5);
 const y=Math.round(h-2+(low-(h-2))*t/3);
 const hx=action==='ponder'?x-2:x;
 reach(c,s,dir,hx,y,{elbow:[side?8:14,q+2]});
 if(lens){
  if(side){
   c.line(hx-1,y-1,hx+3,y-3,I.k,3).line(hx-1,y-1,hx+3,y-3,I.l,2);
   c.box(hx+3,y-4,3,4,I.j).box(hx+4,y-3,1,2,I.i)
  }else icon(c,'lens',hx-2,y-5);
  grip(c,hx,y,dir)
 }else if(action==='guard'||action==='patrol'){
  icon(c,'ray',hx-2,y-4);grip(c,hx,y,dir)
 }else if(t===3&&action==='watch')c.line(hx-1,y-1,hx+2,y-1,a.bug?'m':'s');
 return c
}
function service(c,s,action,k){
 const {a,side,hip:h,shoulder:q}=s;
 const dir=side?-1:1,t=rise[k];
 if(action==='garden'||action==='tend'){
  const x=side?10:6,y=h-5-shift[k];
  if(!side)reach(c,s,-1,x-1,y+3);
  const hx=side?x-1:x+4;
  reach(c,s,dir,hx,y+3);
  icon(c,'can',x,y);
  c.line(x+3,y+3,x+7,y+1+shift[k],I.j,2).line(x+3,y+3,x+7,y+1+shift[k],I.c);
  if(k>0&&k<5){
   c.dot(x+7,y+4+k%3,I.i).dot(x+8,y+6+k%2,I.c);
   if(k===3)c.dot(x+7,y+9,I.t)
  }
  grip(c,hx,y+3,dir);return c
 }
 if(action==='pour'){
  const x=side?15:5,y=h-3;
  if(!side)reach(c,s,-1,x-1,y+2);
  icon(c,'glass',x-1,y-1);
  const hx=x+dir*(5-shift[k]),hy=y-1-t;
  reach(c,s,dir,hx,hy);
  const neck=x+dir*(3-shift[k]);
  c.line(hx-dir,hy-2,neck,hy,I.k,3).line(hx-dir,hy-2,neck,hy,I.f,2);
  c.line(neck+1,hy+1,x+1,hy+1,I.v).dot(x+1,hy+1,I.g);
  if(k>1&&k<5)c.line(x+1,hy+2,x,y,I.y);
  grip(c,hx,hy,dir);return c
 }
 const mix=action==='mix';
 const x=side?10:3,y=h-3-Number(!mix&&t>1),handle=side?x:x+7;
 reach(c,s,-dir,side?x+6:x,y+2);
 const hx=handle+(mix?sweep[k]:0),hy=y-2-Number(t>1);
 reach(c,s,dir,hx,hy);
 c.line(hx,hy-2,x+3+Math.trunc(sweep[k]/2),y+1,I.b,2).line(hx,hy-2,x+3+Math.trunc(sweep[k]/2),y+1,I.B);
 icon(c,mix?'bowl':'potpan',x,y);
 if(!mix&&k>=1&&k<5){
  const u=[0,1,3,4,2,0][k];
  c.box(x+2,y-u,2,2,I.o).dot(x+2,y-u,I.y).dot(x+4,y-u+1,I.v)
 }else if(k===0||k===5)steam(c,x+5,y-1,k);
 grip(c,hx,hy,dir);grip(c,side?x+6:x,y+2,-dir,true);return c
}
function work(s,action,k,sit){
 const lift=strike.includes(action)?k===2:(k===2||k===3);
 const c=torso(s,{sit,active:true,lift,sway:k===3?1:0});
 if(s.back)return away(c,s,action,k);
 if(readers.includes(action))return paper(c,s,action,k);
 if(screens.includes(action))return technology(c,s,action,k);
 if(giving.includes(action))return carry(c,s,action,k);
 if(craft.includes(action))return craftwork(c,s,action,k);
 if(strike.includes(action))return hit(c,s,action,k);
 if(gaze.includes(action))return look(c,s,action,k);
 if(['cook','mix','pour','garden','tend'].includes(action))return service(c,s,action,k);
 return require('./shifts.cjs').shift(c,s,action,k)
}
module.exports={work};
