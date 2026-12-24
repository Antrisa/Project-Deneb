'use strict';
const {cel}=require('./ink.cjs');
const {runningTop}=require('./run.cjs');
const {arm}=require('./arms.cjs');
const {face}=require('./head.cjs');
const {legs}=require('./legs.cjs');
const {torso}=require('./coats.cjs');
// Extra leg poses share the same gear strips as the additional boots.
function seat(d,style,boots=0,justBoots=false){
 let base=legs(d<2?d:3,style,0,boots,justBoots),h=cel();
 if(d<2){
  if(!justBoots){
   h.past(base,0,0,(x,y)=>y<=23);
   h.stamp(4,23,d===0?'k88kk88k k77kk77k k65kk65k .kk..kk.':'k766667k k655556k .kkkkkk.');
   if(style===5)h.stamp(3,23,'k87878787k k67676766k .kkkkkkkk');
  }
  if(d===0)h.past(base,0,-2,(x,y)=>y>=27)
 }else{
  if(!justBoots){
   h.stamp(5,21,'kkkkkk k68776kkk k68777887k k56666776k .kkkkk66k ......k6k ......k6k');
   if(style===4)h.stamp(10,24,'k7stp .psp .psp .psp');
   if(style===5)h.stamp(5,22,'k8787878k k87676787k k76567666k .kkkkkkkk');
   if(style===1)h.stamp(6,23,'897 676');
  }
  h.past(base,3,-1,(x,y)=>y>=28&&x>=8);
  // The heel is one pixel behind the knee.
  if(!justBoots)h.px(11,26,'k').px(13,26,'k');
 }
 return d===2?h.flip():h
}
function restTop(d,style,item){
 const side=d>=2,back=d===1;
 let shirt=torso(side?3:d,style),h=cel(),far=cel(),near=cel();
 const sleeve=(a,b,c,f=false)=>arm(style,a,b,c,f);
 if(item===0){
  // Bent elbows resting over the knees.
  if(side){
   near.past(sleeve([7,16],[7,20],[11,21]));
   far.past(sleeve([10,16],[11,19],[13,20],true));
  }else{
   near.past(sleeve([4,16],[3,20],[back?4:6,22]));
   near.past(near.copy().flip())
  }
 }else if(item===1||item===2||item===3){
  const rise=item>1?2:0,tap=Number(item===3);
  if(side){
   near.past(sleeve([7,16],[8,21-Math.floor(rise/2)],[12,20-rise]));
   far.past(sleeve([10,16],[12,19-rise],[13,19-rise+tap],true));
   near.stamp(10,18-rise,'kDDk BXXB kBBk');
   if(tap)near.stamp(11,17,'nst');
  }else if(back){
   far.past(sleeve([4,16],[2,20],[6,19-rise],true));
   far.past(sleeve([11,16],[13,20],[9,18-rise+tap],true));
   far.px(2,18-rise,'u');
  }else{
   near.past(sleeve([11,16],[12,20],[8,20-rise]));
   near.stamp(8,18-rise,'kDDk BXXB kBBk');
   near.past(sleeve([4,16],[3,19],[7+tap,18-rise+tap]));
   if(tap)near.px(9,17,'s')
  }
 }else{
  // Hands retract to the chest, then lower during the swallow.
  const end=[[4,12],[5,16],[5,19],[4,21]][item-4];
  near.past(sleeve([4,16],[[1,15],[3,19],[3,20],[3,19]][item-4],end));
  near.past(near.copy().flip())
 }
 if(side||back)h.past(far);
 h.past(shirt).past(near);
 if(d===2)h.flip();
 return h
}
const expressions=['open','half','blink','down','up','smile','chew','gulp'];
function extra(row,choice,d){
 if(row<=7){
  const boots=row>=4;
  if(boots&&choice>3)return cel();
  const type=row%4;
  if(type===3)return seat(d,boots?0:choice,boots?choice+1:0,boots);
  return legs(d,boots?0:choice,type+5,boots?choice+1:0,boots)
 }
 if(row>=25)return runningTop(d,choice,row-24);
 if(row>=21)return choice<4?legs(d,0,row-13,choice+1,true):cel();
 if(row>=17)return legs(d,choice,row-9);
 if(row===16)return choice<expressions.length?face(d,expressions[choice]):cel();
 if(row>=12&&d!==0)return cel();
 return restTop(d,choice,row-8)
}
module.exports={extra,seat,restTop};
