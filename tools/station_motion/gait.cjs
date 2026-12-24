'use strict';
const {Cell,clamp}=require('./pixel.cjs');
// Four body keys. Each step has a foot planted on the world grid, a passing
// foot, and a toe lift. Shorter legs turn over more quickly at the same speed.
function span(a,d){
 if(a.bug||d<2)return 6;
 return a.small?7:8;
}
const mix=(x,y,t)=>Math.round(x+(y-x)*t);
function path(s,n){
 const step=Math.floor(n/s)%2,t=(n%s)/s;
 const transfer=0.5-0.5*Math.cos(t*Math.PI);
 const reach=Math.floor(s/2);
 const plant=reach-n%s;
 const swing=mix(reach-s+1,reach,transfer);
 return {step,t,plant,swing,lift:Math.round(2*Math.sin(Math.PI*t)),key:(step*2+Math.round(2*t)+1)%4}
}
function boot(c,x,y,near,side,back,compact,lifted){
 const id=c.a.actor,child=id==='pip',metal=id==='garo'||id==='guest_06';
 const two=compact||child||id==='nub';
 let pattern;
 if(child)pattern=side?(near?'kprk kkkk':'kqk kkk'):'kprk kkkk';
 else if(metal)pattern=side?(near?'kBCz kazzb':'kBBk bbbb'):'kCBk kazz';
 else if(two)pattern=side?(near?'bzab bbbb':'bab bbb'):back?'baab bbbb':'bzab bbbb';
 else if(side)pattern=near?'bzb. bzab bbbb':'bab bab bbb';
 else pattern=back?'bab. baab bbbb':'bzb. bzab bbbb';
 if(!near&&!side)pattern=child?'kqk kkk':compact?'bab bbb':'bab bab bbb';
 const rows=pattern.split(' '),left=!side&&x<8&&near?x-2:x-1;
 if(!side&&x<8)for(let i=0;i<rows.length;i++)rows[i]=rows[i].split('').reverse().join('');
 c.stamp(left,y-rows.length+1,rows);
}
function joint(c,x0,y0,x1,y1,light,thick=3){
 const n=Math.max(1,Math.abs(y1-y0),Math.abs(x1-x0));
 for(let i=0;i<=n;i++){
  let x=mix(x0,x1,i/n),y=mix(y0,y1,i/n);
  c.box(x-1,y,thick,1,'k').dot(x,y,light);
  if(thick===4)c.dot(x+1,y,light==='B'?'C':light==='s'?'f':light);
 }
}
function leg(c,side,back,hip,x,y,near,raised,foot){
 const a=c.a,child=a.actor==='pip',short=a.small;
 const h0=side?(x<7?6:8):foot?10:5;
 let ankle=y-(child||short||y-hip<=4?1:2);
 let knee=side?clamp(mix(h0,x,0.5)+(raised?1:0),2,13):h0;
 const low=child?(near?'s':'t'):(near?'B':'A');
 let mid=hip+Math.floor(Math.max(0,ankle-hip)*.47);
 if(ankle>=hip){
  joint(c,h0,hip,knee,mid,near?'B':'A',side?4:3);
  joint(c,knee,mid,x,ankle,low,!short&&side?4:3);
  if(!child&&near&&mid>hip&&y-hip>=5)c.dot(knee,mid,'C');
 }else c.box(x-1,ankle,3,hip-ankle+1,'k');
 boot(c,x,y,near,side,back,short||y-hip<=4,raised);
}
function biped(c,d,p){
 const a=c.a,side=d===3,back=d===1,hip=a.hip+(p.key%2);
 const n1=p.step===0,lo=a.small?1:2;
 // Bridge the two thighs under the coat or shorts.
 c.stamp(side?5:4,hip-1,side?'kBBBBAk kBBBAAk':'kABBBBAk kBBkkBBk');
 if(side){
  for(const near of [false,true]){
   const planted=near===n1;
   const bend=planted?0:Math.round(2*Math.sin(p.t*Math.PI));
   const x=7+(planted?p.plant:p.swing-bend),y=30-(planted?0:Math.min(p.lift,lo));
   leg(c,true,false,hip,x,y,near,!planted&&p.lift>0,planted);
   if(planted)c.pins.push({x,y,foot:near?1:0});
  }
 }else{
  for(const foot of [0,1]){
   const planted=!!foot===n1;
   const x=foot?10:5;
   const along=(back?-1:1)*(planted?p.plant:p.swing);
   // In the overhead view a stride rolls from heel to toe. Bend the knee
   // on recovery, keeping both boots below the hem of the short coats.
   const low=a.small?-1:-2;
   const stride=along-(back?0:1);
   const depth=planted?stride:clamp(Math.round(stride*.8)-Math.min(p.lift,1),low,1);
   const y=30+depth;
   // Let the cuff sit over the ankle of the shortest boots at toe-off.
   const sole=Math.max(y,a.hip+1);
   leg(c,false,back,hip,x,sole,planted,!planted&&p.lift>0,foot);
   if(planted)c.pins.push({x,y,foot});
  }
 }
}
function arachnay(c,d,p){
 const horizontal=d===3, sign=d===1?-1:1;
 const hip=25+p.key%2;
 c.stamp(3,hip,'kkkkkkkkkk');
 // Split the two weight-bearing pairs at the underside of the thorax.
 const sockets=[4,6,9,11], spread=[1,5,10,14];
 for(const planted of [false,true])for(let leg=0;leg<4;leg++){
  const anchor=leg%2===p.step;
  if(planted!==anchor)continue;
  const reach=anchor?p.plant:p.swing,outer=leg===0||leg===3,side=leg>1?1:-1;
  const tx=spread[leg]+(horizontal?reach:0);
  const ty=30+(horizontal?0:anchor?reach*sign-(sign>0?1:0):clamp(reach*sign,-1,1))-(anchor?0:1);
  const x0=sockets[leg],x1=(horizontal?Math.round((x0+tx)*.5):tx)+side*(outer?0:1);
  const shin=tx+(outer?side:0),y1=Math.min(hip+1,ty-2);
  const edge=anchor?'l':'m',body=anchor?'m':'d';
  for(const outline of [true,false]){
    const points=[[x0,hip],[x1,y1],[shin,ty-2],[tx,ty-1]];
    for(let i=1;i<points.length;i++){
      let [x,y]=points[i-1],[u,v]=points[i],n=Math.max(1,Math.abs(u-x),Math.abs(v-y));
      for(let j=0;j<=n;j++){
       const px=mix(x,u,j/n),py=mix(y,v,j/n);
       if(outline)c.box(px-(side<0?1:0),py,2,1,'k').dot(px,py-1,'k');
       else if(py<ty-1)c.dot(px,py,i===1?edge:body)
      }
    }
  }
  c.dot(tx,ty-1,'k').dot(tx,ty,'k');
  if(anchor)c.pins.push({x:tx,y:ty,foot:leg})
 }
}
function walk(a,d,n,haul=false){
 const face=d===2?3:d,c=new Cell(a);
 const p=path(span(a,face),n);
 c.beat=p.key;
 const frame=a.keys[face][p.key];
 for(const [name,layer] of Object.entries(frame)){
  if(name===a.legName){
   if(a.bug)arachnay(c,face,p);else biped(c,face,p)
  }else if(haul&&name==='Arms and hands'){
   if(face!==3)c.source(layer,0,0,(x,y,col)=>{if(x<8)c.dot(x,y,col)})
  }else c.source(layer)
 }
 if(haul){
  const {profile,reach,grip}=require('./body.cjs');
  const x=15,y=20+p.key%2,sign=face===3?-1:1;
  reach(c,profile(a,face),sign,x,y,{elbow:[face===3?8:13,20+p.key%2]});
  require('./props.cjs').icon(c,'suitcase',x-3,y);
  grip(c,x,y,sign);
  require('./acts.cjs').seams(c)
 }
 // A cuff on a short sleeve can uncover a one-pixel pocket at toe-off.
 if(face===3&&n===1&&!c.at(4,25)&&c.at(4,24)&&c.at(3,25)&&c.at(5,25)&&c.at(4,26))c.dot(4,25,'k');
 if(face===3&&n===3&&a.small&&!c.at(6,28)&&c.at(6,27)&&c.at(5,28)&&c.at(7,28)&&c.at(6,29))c.dot(6,28,'k');
 return d===2?c.flip():c
}
module.exports={span,path,walk,boot};
