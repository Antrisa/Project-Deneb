'use strict';
const {Cell,clamp}=require('./pixel.cjs');
const {boot}=require('./gait.cjs');
const eyes=require('./eyes.json');
const arms=/^(Arms|Arms and hands|Near arm|Paws|Hands and tool|Front arms)$/;
const carried=/^(Model rocket|Orb|Glow|Kitchen towel|Towel|Wrench|Crayon|Crayon behind)$/;
// All coordinates are local to the full-height rig, including when seated.
function profile(a,d){
 const hip=a.hip,side=d>=2,back=d===1,moog=a.family==='moogli';
 const eye=eyes[a.actor][Number(side)][0];
 const mouth=moog?({bram:15,guest_03:15,stu:12,nub:20,merrow:14,tobbin:15})[a.actor]:
  eye+(a.family==='ervani'||a.family==='zaash'?4:3);
 const shoulder=a.bug?18:a.small?hip-5:moog?hip-6:hip-5;
 return {a,d,side,back,hip,eye,mouth,moog,shoulder}
}
function closeEyes(c,s,dy=0){
 if(s.back)return;
 const {a,side,eye}=s;
 const xs=eyes[a.actor][Number(side)].slice(1);
 const frog=s.moog,insect=a.bug,fox=a.family==='ervani';
 const fill=frog?'l':insect?'m':fox?'f':'s',line='k';
 const source=a.keys[s.d][0].Head;
 if(frog){
  for(let y=eye-1;y<=eye+2;y++)for(let x=0;x<16;x++){
   const code=source[1+y-source[0]]?.[x];
   if(code&&'wL1234ie'.includes(code))c.dot(x,y+dy,fill);
  }
 }
 for(const x of xs){
  c.dot(x,eye+dy,fill);
  c.dot(x,eye+dy+1,line);
 }
}
function seated(c,s){
 const {a,hip:h,side,back}=s;
 if(a.bug){
  const anchors=side?[5,7,10,12]:[2,5,10,13];
  for(let i=0;i<4;i++){
   const x=anchors[i],u=side?clamp(x+3,7,16):x+(i<2?-1:1),y=h+2+(i%2);
   c.line(x,h-1,u,h,'k',2).line(u,h,u-1,y,'k',2).line(x,h-1,u,h,i%2?'l':'m').dot(u,y-1,'m');
  }
  return
 }
 const tiny=a.small||h>24;
 if(back){
  c.stamp(4,h-1,'kABBBBAk kAAkkAAk .kk..kk.');
 }else if(side){
  c.stamp(5,h-1,'kABBBAAkk kBBCBCCBBk kBBBBAABBk .kkkkkkABk');
  const toe=h+(tiny?4:5);
  c.box(10,h+1,3,3,'k').box(11,h+1,1,3,'A');
  boot(c,11,toe-1,false,true,false,true,false);
  c.box(13,h,3,4,'k').box(14,h,1,4,a.actor==='pip'?'s':'B').dot(14,h,'C');
  boot(c,14,toe,true,true,false,true,false);
 }else{
  c.stamp(3,h-1,'kABBBBBBAk kBCBkkBCBk kBAk..kABk');
  for(const x of [5,10]){
   c.box(x-1,h+1,3,3,'k').box(x,h+1,1,3,a.actor==='pip'?'s':'B');
   boot(c,x,h+(tiny?4:5),true,false,false,tiny,false)
  }
 }
}
function torso(s,o={}){
 const {a,d,hip,back}=s,c=new Cell(a),frame=a.keys[d][o.stride??0];
 const dy=o.lift?-1:0,fold=hip-3;
 const sway=o.sway||0;
 for(const [n,r] of Object.entries(frame)){
  if(n===a.legName){
   if(o.sit)seated(c,s);
   else if(o.spread)c.source(r,0,0,(x,y,col)=>{
    const dx=(x<8?-1:1)*clamp(y-hip-1,0,o.spread);
    c.dot(x+dx,y,col)
   });
   else c.source(o.legStep?a.keys[d][o.legStep][n]:r);
   continue
  }
  if(o.active&&(arms.test(n)||carried.test(n)))continue;
  const head=n==='Head'||/Cap|cap|Glasses|Pencil|Circlet|Ponytail|Low bun/.test(n);
  const tail=n.startsWith('Tail');
  const limb=arms.test(n)||carried.test(n)||n==='Rear arms';
  if(tail){
   c.source(r,0,0,(x,y,ch)=>{
    const tip=s.side?x<4:y>25;
    const shift=sway&&tip?(s.side?-Math.sign(sway):Math.sign(sway)):0;
    c.dot(x+(s.side?0:shift),y+(s.side?shift:0),ch);
   })
  }else if(head){
   c.source(r,0,dy);
   if(n==='Head'&&o.blink)closeEyes(c,s,dy);
  }else if(limb)c.source(r,0,dy);
  else c.source(r,0,0,(x,y,ch)=>{
    if(dy&&y<=fold)c.dot(x,y-1,ch);
    if(!dy||y>=fold)c.dot(x,y,ch)
  })
 }
 return c
}
// Arms are posed from shoulder through elbow to the grip. A palm can be
// redrawn over the held object to show the thumb on the near edge.
function sleeves(a){
 if(a.bug)return ['k','m','l','d','l','h'];
 if(a.actor==='pip')return ['k','r','p','n','s','f'];
 if(a.actor==='nub')return ['k','o','u','p','l','h'];
 if(a.family==='moogli')return ['k','o','u','p','l','f'];
 if(a.family==='ervani')return ['k','o','u','d','s','f'];
 return ['k','o','u','n','s','f']
}
function grip(c,x,y,sign=1,dim=false){
 const [, , ,line,skin,light]=sleeves(c.a);
 c.box(x-1,y-1,3,3,line).box(x-1,y,3,1,skin).dot(x,y-1,skin).dot(x,y,dim?skin:light).dot(x+sign,y+1,line);
}
function reach(c,s,sign,x,y,opt={}){
 const {a,side,back}=s;
 const near=!side||sign<0;
 const [line,sleeve,light,edge,palm]=sleeves(a);
 // Seen from the front or back an upper arm is as slim as the forearm, or a bent
 // elbow fills in to a solid block beside the coat.
 const short=a.small,wide=a.bug||short||!side?3:4;
 const sx=side?(near?7:10):sign<0?3:12,sy=s.shoulder-(opt.lift?1:0);
 const ex=opt.elbow?.[0]??(side?Math.round((2*sx+x)/3)+(near?-1:1):sign<0?2:13);
 const ey=opt.elbow?.[1]??Math.min(s.hip+1,Math.max(sy+1,Math.round((sy+y)/2)+1));
 const skin=opt.bare??(['freya','saffi','guest_01'].includes(a.actor)&&!a.id.endsWith('winter'));
 // Freya's vest has no sleeves at all. The others wear short ones.
 const vest=skin&&a.actor==='freya';
 const dark=vest?palm:near||!side?sleeve:'j',bright=vest?sleeves(a)[5]:near||!side?light:sleeve;
 const cuffX=Math.round(ex+(x-ex)*.63),cuffY=Math.round(ey+(y-ey)*.63);
 c.line(sx-1,sy-1,ex-1,ey-1,vest?edge:line,wide).line(ex-1,ey-1,x-1,y-1,skin?edge:line,3);
 c.line(sx,sy,ex,ey,dark,wide-2);
 if(wide===4)c.line(sx,sy,ex,ey-1,bright);else c.dot(sx,sy,bright);
 c.line(ex,ey,cuffX,cuffY,skin?palm:dark);
 c.line(cuffX,cuffY,x,y,palm);
 if(!skin&&Math.abs(x-ex)+Math.abs(y-ey)>=3)c.dot(cuffX,cuffY,bright);
 if(opt.grip!==false)grip(c,x,y,sign,!near)
}
function settle(c,s,sign,lift=false){
 const arm=Object.entries(s.a.keys[s.d][0]).find(([name])=>arms.test(name));
 if(!arm)return;
 c.source(arm[1],0,lift?-1:0,(x,y,key)=>{
  if(s.side||(sign<0?x<8:x>=8))c.dot(x,y,key);
 })
}
module.exports={profile,torso,seated,grip,reach,settle,closeEyes,sleeves};
