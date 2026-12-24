'use strict';
const {alloy:I,icon,spark}=require('./props.cjs');
const {grip,reach,settle}=require('./body.cjs');
const chores=['cut','knead','measure','saw','borer'];
const bob=[0,1,2,3,2,1],arc=[0,1,3,4,3,1];
function shift(c,s,action,k){
 const {hip:h,side,shoulder:q}=s;
 const dir=side?-1:1,t=bob[k],x=side?10:4,y=h-4;
 const far=side?x+6:x;
 if(chores.includes(action)){
  reach(c,s,-dir,far,y+2);
  c.stamp(x-1,y+2,'bbbbbbbbbb oBggoBBBoa baaaaaaaab',I);
  let hx=x+(side?1:5),hy=y-t;
  if(action==='knead'){
   hy=y+Number(t>1);hx-=dir*Number(t>1);
   c.stamp(x,y+Number(t>1),t>1?'.wwwwe. weeeeeB .BBBBB.':'..wwee. .weeeeB .eBBBe.',I);
   reach(c,s,-dir,far+dir,hy);
  }else if(action==='cut'){
   c.box(x+1,y+1,5,2,I.f).dot(x+1,y+1,I.v).dot(x+2,y+1,I.o);
   hy=y+1-[0,1,3,1,0,0][k];
   c.line(hx,hy,hx-dir*3,hy,I.k,2).line(hx,hy,hx-dir*3,hy,I.h);
   c.dot(hx-dir*3,hy+1,I.l)
  }else if(action==='measure'){
   hx+=dir*(t-2);hy=y;
   c.line(far,y,hx,y,I.g,2).line(far,y,hx,y,I.y);
   for(let n=1;n<=Math.abs(far-hx);n+=2)c.dot(far+dir*n,y,I.a)
  }else if(action==='saw'){
   hx+=dir*(t-2);hy=y-1;
   c.line(hx,hy,hx-dir*5,y+1,I.d,2).line(hx,hy,hx-dir*5,y+1,I.h);
   c.dot(hx-dir*4,y+1,I.l);
  }else{
   hy=y-2+Number(t>=2);
   c.box(hx-2,hy-2,5,4,I.k).box(hx-1,hy-1,3,2,I.o).dot(hx,hy-1,I.y);
   c.line(hx-dir,hy,hx-dir*2,y+2,I.d,2).line(hx-dir,hy,hx-dir*2,y+2,I.h);
   if(t>1)spark(c,hx-dir*2,y+2,k===3)
  }
  reach(c,s,dir,hx,hy);
  if(action!=='knead')grip(c,far,y+2,-dir,true);
  return c
 }
 if(action==='pray'){
  const hx=side?11:8,hy=q+2-Math.min(2,t);
  if(!side)reach(c,s,-1,hx-2,hy);
  reach(c,s,dir,hx+Number(!side),hy);
  c.line(hx,hy,hx,hy+3,I.g).dot(hx,hy+3,I.i);return c
 }
 if(action==='darts'){
  const hx=side?10+arc[k]:13,hy=q+2-t;
  if(!side)settle(c,s,-1);
  reach(c,s,dir,hx,hy,{elbow:[side?7+Math.floor(arc[k]/2):14,hy+2]});
  if(k<4)c.stamp(hx-1,hy-2,'i... ctcg i...',I);
  else if(k===4)spark(c,17,hy-2,true);
  return c
 }
 const up=Math.min(t,2),hy=y+1-up,hx=side?x:x+6;
 reach(c,s,-dir,far,hy+1);
 reach(c,s,dir,hx,hy+1);
 if(action==='serve'){
  icon(c,'tray',x-1,hy);icon(c,'bread',x-1,hy-2)
 }else if(action==='check_case'){
  icon(c,'package',x,hy-2);c.box(x+1,hy-1-up,6,1,I.g).box(x+2,hy,4,1,I.t)
 }else if(action==='test_current'){
  icon(c,'slim',x,hy-3);icon(c,'slim',x+4,hy-3+up,{r:I.t,p:I.i});
  c.box(x+1,hy-1,2,2,k<=2?I.g:I.v)
 }else if(action==='lamp'){
  c.stamp(x+1,hy-4,'.kkk. .k.kk kkkkk kgogk kywyk kygok kkkkk',I);
  if(t>=2)c.box(x+2,hy-1,3,2,I.y).dot(x+3,hy-1,I.w)
 }else if(action==='appraise'){
  icon(c,'gem',x+2,hy-1);icon(c,'lens',hx-2,hy-4);
  if(k===3)spark(c,x+3,hy-1,true)
 }else throw Error('No motion for '+action);
 grip(c,far,hy+1,-dir,true);grip(c,hx,hy+1,dir);return c
}
module.exports={shift};
