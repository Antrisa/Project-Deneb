'use strict';
const {torso,grip,reach,settle}=require('./body.cjs');
const {alloy:I,icon,spark,steam}=require('./props.cjs');
const manner={
 ana:'watch',pip:'strap',jasper:'tail',bram:'pin',artie:'collar',freya:'goggles',job:'lamp',garrick:'salute',
 maren:'pulse',owen:'collar',merrow:'tool',tobbin:'pencil',stu:'pin',nub:'crayon',kit:'toy',rusk:'tail',
 saffi:'tail',wren:'tail',corvin:'sash',quill:'glasses',evarra:'apron',ilvessa:'chain',tikka:'tool',okko:'brace',
 sesska:'shawl',eshu:'cap',ixali:'harness',tavrin:'collar',vzzket:'tail',tarbesh:'chain',moro:'cap',zaas:'hat',
 garo:'strap',ooma:'orb',guest_01:'scarf',guest_02:'ear',guest_03:'cap',guest_04:'pin',guest_05:'glasses',
 guest_06:'cap',guest_07:'chain',guest_08:'brace',guest_09:'tail',guest_10:'hat'
};
function idle(s,k,sit){
 const {a,side,back,eye,hip,shoulder}=s;
 const mannerism=manner[a.actor];
 const blink=k===2||k===3,lift=k===1||k===3;
 if(k<4)return torso(s,{lift,blink,sit});
 const up=k===5;
 if(mannerism==='tail')return torso(s,{sit,lift:up,sway:up?1:0});
 if(['orb','lamp','tool','crayon','toy'].includes(mannerism)){
  let c=torso(s,{sit,lift:up});
  if(!back){
   if(mannerism==='orb')spark(c,side?14:13,up?17:19,up);
   if(mannerism==='lamp')spark(c,side?13:8,up?5:6,up);
   if(mannerism==='tool')spark(c,side?14:12,up?17:18,up);
   if(mannerism==='crayon')spark(c,side?12:13,up?20:21);
   if(mannerism==='toy')spark(c,side?13:10,up?19:21);
  }
  return c
 }
 const hat=['goggles','cap','hat','ear','salute','pencil','glasses'].includes(mannerism);
 let c=torso(s,{sit,active:!back,lift:false});
 if(back)return torso(s,{sit,lift:up});
 let x=side?10:11,y=shoulder+2;
 if(hat){
  x=side?7:13;
  y=up?Math.max(shoulder-5,eye+(mannerism==='salute'?-1:0)):shoulder-1;
 }else if(mannerism==='watch'||mannerism==='pulse'){
  x=side?12:7;y=shoulder+(up?1:3);
 }else{
  x=side?(up?10:11):(up?9:12);
  y=shoulder+(up?0:3);
 }
 if(!side)settle(c,s,-1);
 reach(c,s,side?-1:1,x,y,{elbow:hat?[side?6:14,shoulder]:undefined});
 if(['watch','pulse'].includes(mannerism)){
  const q=side?x-2:x+2;
  c.box(q-1,y,3,2,I.k).dot(q,y,up?I.i:I.t);
 }else if(up&&['harness','pin','chain','sash','brace'].includes(mannerism))c.dot(x-1,y-1,I.y);
 return c
}
function conversation(s,k,sit,wave=false){
 const {a,side,back,eye,mouth,hip,shoulder}=s;
 const moving=k>0&&k<5,up=k===2||k===3;
 const c=torso(s,{sit,active:true,blink:k===4,lift:up,sway:up?1:0});
 const sign=side?-1:1;
 if(!side)settle(c,s,-1,up);
 let x=side?12:13,y=shoulder+4;
 if(moving){
  if(wave){x=side?16:15;y=shoulder-(up?4:2);if(k===3){x++;y++}}
  // From the front the hand opens out to the side, clear of the elbow.
  else{x=side?15:16;y=shoulder+(up?side?0:1:side?2:3)}
 }
 reach(c,s,sign,x,y,{lift:up,elbow:moving?side?[10,shoulder+(wave?1:3)]:[wave?14:13,shoulder+(wave?1:3)]:undefined});
 if(!back&&!wave&&[1,3].includes(k)){
  const m=mouth-Number(up);
  if(s.moog)c.box(side?9:7,m,2,1,'k').box(side?9:7,m+1,2,1,I.r);
  else if(!a.bug&&a.family!=='scyldar')c.box(side?11:7,m,2,1,a.family==='ervani'?'n':'p');
 }
 return c
}
function food(s,k,sit,drink=false){
 const {a,side,back,hip,shoulder,mouth}=s;
 const lift=k===4;
 let c=torso(s,{sit,active:true,blink:k===3,lift});
 const base=hip-(s.moog?4:3);
 const t=[0,.23,.72,1,.76,.16][k];
 const point=(start,end)=>Math.round(start+(end-start)*t);
 if(back){
  if(!side)settle(c,s,-1);
  const x=14,y=point(base+1,shoulder-2);
  reach(c,s,1,x,y,{elbow:[14,shoulder+3]});
  if(drink)icon(c,'cup',12,y-3);
  else c.line(x,y,14,y-3,I.h).box(13,y-4,2,2,I.g);
  grip(c,x,y);return c
 }
 if(drink){
  const x=side?point(13,13):point(10,8),y=point(base-1,mouth-1);
  if(!side)settle(c,s,-1);
  reach(c,s,side?-1:1,side?x-1:x+2,y+2);
  icon(c,['rusk','vzzket','garo'].includes(a.actor)?'cup':'mug',x-2,y);
  grip(c,side?x-1:x+2,y+2);
  if(k===0||k===5)steam(c,side?x+2:x+4,y-1,k);
  return c
 }
 const arm=side?-1:1;
 const bowlX=side?14:7,bowlY=base-1;
 if(!side)reach(c,s,-1,4,base+1);
 const snack=['kit','pip','nub','guest_01','guest_03','guest_05','guest_10','guest_09'].includes(a.actor);
 if(snack){
  const x=side?13:8,y=point(base-1,mouth-1);
  if(!side)reach(c,s,-1,5,y+2);
  reach(c,s,arm,side?x-2:x+2,y+2);
  icon(c,'bun',x-3,y);
  grip(c,side?x-2:x+2,y+2);
  if(!side)grip(c,5,y+2,-1);
  return c
 }
 icon(c,'bowl',bowlX-3,bowlY);
 if(!side)grip(c,4,base+1,-1);
 else grip(c,15,base+1);
 const tx=point(side?15:10,side?12:8),ty=point(base-1,mouth);
 const px=side?tx-3:tx+3,py=ty+2;
 reach(c,s,arm,px,py);
 c.line(px,py,tx,ty,I.k,2).line(px,py,tx,ty,I.l);
 c.dot(tx,ty,I.h).dot(tx+(side?1:-1),ty,k<4?I.g:I.w);
 grip(c,px,py,arm);
 return c
}
module.exports={idle,conversation,food,manner};
