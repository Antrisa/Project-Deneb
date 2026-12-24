'use strict';
const {Cell}=require('./pixel.cjs');
// The walk plays the four drawn poses in each rig: a contact, a stand, the other
// contact, a stand. One foot is always on the ground line and the free foot lifts
// a single pixel, so nobody hops and no leg grows as the body passes over it.
const BEATS=[1,2,3,0];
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
function walk(a,d,n,haul=false){
 const face=d===2?3:d,c=new Cell(a),key=BEATS[n%4];
 c.beat=key;
 for(const [name,layer] of Object.entries(a.keys[face][key])){
  if(haul&&name==='Arms and hands'){
   if(face!==3)c.source(layer,0,0,(x,y,col)=>{if(x<8)c.dot(x,y,col)})
  }else c.source(layer)
 }
 if(haul){
  const {profile,reach,grip}=require('./body.cjs');
  const x=15,y=20+key%2,sign=face===3?-1:1;
  reach(c,profile(a,face),sign,x,y,{elbow:[face===3?8:13,20+key%2]});
  require('./props.cjs').icon(c,'suitcase',x-3,y);
  grip(c,x,y,sign);
  require('./acts.cjs').seams(c)
 }
 return d===2?c.flip():c
}
module.exports={BEATS,walk,boot};
