'use strict';
// Event gestures are drawn from the very same head, outfit and walk keys as
// the station. The six poses are anticipation, action, contact and recovery.
const {clamp}=require('./pixel.cjs');
const {profile,torso,reach,grip,settle}=require('./body.cjs');
const {BEATS}=require('./gait.cjs');
const {seams}=require('./acts.cjs');
const {alloy:I,icon,steam}=require('./props.cjs');
const {bounds,draw}=require('./scene_props.cjs');
const progress=[0,1,2,3,2,1];
const tall=new Set(['spear','shaft','sword','rod']);
function cap(c,s,bob){
 const x=s.side?4:2,y=s.eye-8+bob;
 c.stamp(x,y,s.side?
  '..kkkkkk... .klllmmmk.. klmmmgdddk. kdmddydddk. kkkkkkkkkkk ......kmmmk':
  '..kkkkkkkk.. .kllmmmmmkk. klmmmygmmmdk kdmddggddddk .kkkkkkkkkk. ..kmmmmmmk..',I)
}
function divingHelmet(c,s,bob){
 const y=s.eye-7+bob;
 c.stamp(0,y,'....kkkkkkkk.... ..kkgyyyggggkk.. .kgygggooooaaak. kggokkkkkkkkoaak kgojk......kjoak kgoj........joak kgo..........oak kgo..........oak kgo..........oak kgoj........joak kgojk......kjoak kgaokkkkkkkkooak .kaaoooooggooak. ..kkkkkkkkkkkk..',I);
 if(s.side)c.stamp(1,y+5,'kkk. kgok kgt kgb kkk',I);
 if(s.back)c.stamp(3,y+4,'kggggggggk kgggyyggok koaooooook koakkkkaok koakllkaok koakkkkaok kgaaaaaaok kkkkkkkkkk',I)
}
// The captain surfaces bareheaded. Keep the eyes, tendrils and outline
// of his normal rig, replacing just the orange crown and brim with skin.
function wetHead(c,s,bob){
 c.box(0,2+bob,16,8,0);
 c.stamp(2,4+bob,s.side?
  '...kkkkkkk... ..ksfffsstk.. .ksffssssttk. ksffsssstttnk ksfssstttttnk ksssttttttnnk':
  '...kkkkkk... ..ksfffsstk. .ksffsssstk. ksfsssstttnk ksssstttttnk ktstttttttnk')
}
function replaceHat(c,s,k,bob){
 const x=[16,16,15][k],y=[15,12,9][k]+bob;
 const near=s.side?-1:1;
 if(!s.side)settle(c,s,-1,bob<0);
 reach(c,s,near,x,y,{elbow:[14,16+bob],lift:bob<0});
 draw(c,'hat',x-3,y-4);
 grip(c,x,y,near)
}
function hands(c,s,style,k,bob){
 const {hip:h,side,back,eye,mouth,shoulder}=s;
 const t=progress[k],up=t>=2,y=shoulder+bob;
 const near=side?-1:1,hand=(n,u,v,elbow)=>reach(c,s,n,u,v,{lift:bob<0,elbow});
 const rest=n=>settle(c,s,n,bob<0);
 const both=(l,r)=>{if(!side)hand(-1,...l);hand(near,...r)};
 switch(style){
 case 'lap_idle':case 'sleep':
  both([6,h-1],[side?11:9,h-1+bob]);break;
 case 'kiss':
  if(!side)rest(-1);
  hand(near,side?11+Math.min(4,t*2):12-t,y+4-t);break;
 case 'laugh':case 'wet_laugh':case 'whistle':
  if(!side)hand(-1,6,h-2+bob);
  hand(near,side?12:9,Math.max(mouth+1+bob,y+1-t));break;
 case 'sad':case 'relief':case 'pledge':case 'collar':case 'shy':case 'wince':
  if(!side)hand(-1,style==='collar'?5:7,style==='collar'?y:h-2+bob);
  if(style==='shy'||style==='wince')hand(near,side?5:13,y-t,[side?4:14,y+2]);
  else hand(near,side?11:9,y+(style==='sad'?2:0)+Number(!up));break;
 case 'salute':case 'watch':case 'listen':case 'hat':
  if(!side)rest(-1);
  hand(near,side?(style==='listen'?4:15):14,Math.max(eye-1+bob,y-Math.min(6,t*2)),[side?10:15,y+1]);break;
 case 'dance':
  both([2,shoulder+[3,1,-2,0,2,3][k]],[side?14:13,shoulder+[0,2,3,3,1,-2][k]]);break;
 case 'jump':case 'exercise':case 'dive':case 'surface':{
  const r=style==='surface'?3-t:t,dy=[3,0,-3,-5][r];
  if(side)hand(-1,13+r,y+dy,[12,y+Math.min(1,Math.max(-1,dy+1))]);
  else both([1-Math.min(2,r),y+dy,[1,y+Math.min(2,dy+2)]],[14+Math.min(2,r),y+dy,[14,y+Math.min(2,dy+2)]]);
  break
 }
 case 'row':{
  const u=side?14:12,v=y+3-t;
  both([4,y+t],[u-t,v]);
  c.line(u-6-t,v+2,u+3-t,v-2,I.b,2).line(u-6-t,v+2,u+3-t,v-2,I.g);
  c.stamp(u-7-t,v+2,'bao ago bb.',I);grip(c,u-t,v,near);break
 }
 case 'hammer':
  if(!side)hand(-1,6,h-2);
  hand(near,15,y+2-t*2);
  icon(c,'hammer',13,y-3-t*2);grip(c,15,y+2-t*2,near);
  c.box(side?11:4,h+1,7,2,I.d).box(side?11:4,h+1,7,1,I.l);
  icon(c,'gem',side?12:5,h-3);break;
 case 'patrol':{
  const swing=c.beat===1?2:c.beat===3?-2:0;
  both([3,y+4],[side?9+swing:12,y+4]);break
 }
 case 'run':{
  const swing=c.beat===1?3:c.beat===3?-3:0;
  both([3,y+2+Math.sign(swing)],[side?9+swing:12,y+1-Math.sign(swing)]);break
 }
 case 'ready':case 'scramble':case 'brace':
  both([3,y+1+t],[side?13:12,y+3-t]);break;
 case 'light':case 'light_sad':case 'light_talk':{
  // The separate paper lantern detaches from this pin on the release cue.
  const left=s.a.actor==='maren'&&!side,sign=left?-1:near;
  const sad=style==='light_sad',talk=style==='light_talk';
  const u=side?16:left?0:15,v=y+1-Number(up)+Number(sad)*2;
  if(!side){
   if(sad)hand(-sign,sign<0?10:5,y+1);
   else if(talk)hand(-sign,sign<0?13+t:2-t,y+3-t);
   else rest(-sign)
  }else if(talk&&!s.back&&k%2===1)c.box(11,mouth+bob,2,1,'p');
  hand(sign,u,v);c.pins.push({x:u,y:v});break
 }
 case 'comfort':case 'release':case 'bless':case 'halt':case 'point':
  if(!side){
   if(style==='bless'||style==='release')hand(-1,2-t,y+3-t);
   else rest(-1)
  }
  hand(near,14+t,y+2-t);
  if(style==='point')c.dot(16+t,y+2-t,'s');break;
 case 'lap_wave':case 'wave':case 'wet_talk':
  if(!side)hand(-1,6,h-1);
  hand(near,14+Number(k===2),y+2-t*2);break;
 default:throw Error(style)
 }
}
function propPose(c,s,style,name,k,bob,moving){
 const {side,back,hip:h,shoulder}=s,near=side?-1:1;
 const [w,height]=bounds(name),t=moving?0:progress[k];
 const long=tall.has(name),small=!long&&w<=5;
 // Small keepsakes read beside the cheek or coat. Both thumbs together
 // would cover the entire bell, ribbon, crest or pendant from the front.
 const lift=bob<0,base=shoulder+bob;
 let u=long?16:side?14:back?15:small?(style==='lift'||style==='ring'?14:11):8,v=h-2+bob;
 if(style==='lap'||style==='kneel')v+=2;
 if(style==='offer'){v-=t;if(side)u+=Math.ceil(t/2)}
 if(style==='show'||style==='open'||style==='turn')v-=1+Number(t>=2);
 if(style==='lift'||style==='sip'||style==='ring'||style==='cast')v-=2*t;
 if(style==='hide'){u=side?14-4*t:8+2*t;v+=t}
 if(style==='lower')v+=t*2;
 if(style==='tilt'){u+=t;v-=t}
 if(style==='guard'||style==='oath')v-=2;
 if(style==='wave'){u=side?7:back?1:2;v+=2}
 if(name==='case'){u=15;v+=2}
 if(name==='rod')u=14;
 const x=clamp(u-Math.floor(w/2),-3,20-w);
 const top=long?v-height+4:Math.max(s.eye+3+bob,v-Math.floor(height/2));
 const y=top+(long?height-4:Math.floor(height/2));
 const left=x,right=Math.min(18,x+w-1);
 // Hands come in from opposite sides. The palm facing the viewer belongs
 // over the near edge of the item. Long tools are kept outside the face.
 const single=long||small||back||name==='case'||style==='oath'||style==='wave';
 const busy=style==='write'||style==='work'||style==='turn';
 let gx=side?left:right,gy=y+Number(!long&&height>4);
 if(long)gx=x+Math.floor(w/2);
 if(small){gx=left+1;gy=top+height-1}
 if(style==='wave')gx=left;
 if(busy){
  gx=long?gx:clamp(side?left+1+t:right-1-Math.min(w-2,t),left,Math.min(17,right));
  gy=long?y-t:top+(style==='write'?1:t)
 }
 const arm=(sign,ax,ay)=>reach(c,s,sign,ax,ay,{lift,grip:false});
 if(!side&&style==='wave')arm(1,14,base+1-t*2);
 else if(!side&&style==='oath')arm(-1,5,base+1);
 else if(!side&&single)settle(c,s,-1,lift);
 else if(!single)arm(side?1:-1,side?right:left,y+1);
 arm(style==='wave'&&!side?-1:near,gx,gy);
 draw(c,name,x,top);
 if(!single&&!side)grip(c,left,y+1,-1,true);
 if(style==='write')c.line(gx-1,gy+1,gx+2,gy-3,I.b,1).line(gx,gy+1,gx+2,gy-2,I.g).dot(gx-1,gy+1,I.k);
 if(name==='can')c.dot(x+2,top+1,I.t);
 if(name==='rod'){
  const end=style==='cast'?top+8+t*2:top+7;
  c.line(x+4,top,18,top,I.h).line(18,top,18,end,I.l);
  c.box(17,end,2,2,I.p).dot(18,end+2,I.w)
 }
 if(style==='tilt'&&t>=2)c.line(x+1,top+2,x-1,top+2,I.c).line(x-1,top+2,x-1,top+5,I.c);
 if(name==='cocoa'||name==='mug'||name==='teapot')steam(c,side||back?x+4:1,Math.max(top-1,s.eye+5+bob),k);
 grip(c,gx,gy,near);
 if(style==='wave'&&!side)grip(c,14,base+1-t*2,1);
 if(style==='oath'&&!side)grip(c,5,base+1,-1)
}
function scenePose(a,recipe,dir,k,sit=false,moving=false){
 const s=profile(a,dir===2?3:dir);
 let [style,object]=recipe.split(' ');
 const uniform=style==='cap';
 if(uniform){
  style={badge:'show',wait:'patrol',stamp:'work'}[object]||object;
  object=object==='stamp'?'paper':object==='badge'?'badge':''
 }
 const stride=moving?BEATS[k]:0;
 const peak=k===2||k===3;
 const blink=!moving&&(style==='sleep'||(style==='kiss'||style==='light_sad'?k>=2&&k<=4:
  ['laugh','wet_laugh','wince','relief'].includes(style)?peak:k===4));
 const flat=['breathe','diver','wet','sleep'].includes(style);
 const lift=!moving&&(flat?k===1||k===3:peak);
 const sitting=sit||['lap','lap_idle','lap_wave','kneel'].includes(style);
 const bob=moving?stride%2:-Number(lift);
 const legStep=style==='dance'?[0,1,1,0,3,3][k]:s.side&&peak&&['jump','exercise'].includes(style)?1:0;
 const spread=style==='exercise'&&!s.side?Math.max(progress[k]-1,0):0;
 const c=torso(s,{active:!flat||style==='sleep',sit:sitting,lift,blink,stride,legStep,spread,sway:lift?1:0});
 c.beat=stride;
 const wet=style.startsWith('wet')||style==='surface'||object==='hat'||(style==='hat'&&k<3);
 if(wet)wetHead(c,s,bob);
 if(style==='hat'&&k<3)replaceHat(c,s,k,bob);
 else if(object)propPose(c,s,style,object,k,bob,moving);
 else if(!flat||style==='sleep')hands(c,s,style==='wet_pledge'?'pledge':style,k,bob);
 if(uniform)cap(c,s,bob);
 if(style==='diver')divingHelmet(c,s,bob);
 if(wet){
  c.dot(2,16+k,I.c).dot(13,17+k,I.t);
  if(k===3)c.dot(13,19,I.i)
 }
 seams(c,tall.has(object)?4:13);
 return dir===2?c.flip():c
}
module.exports={scenePose};
