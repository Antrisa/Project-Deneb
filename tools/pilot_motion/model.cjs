'use strict';
const {wornHair}=require('./gear.cjs');
const {cel}=require('./ink.cjs'),{hair,face}=require('./head.cjs'),{legs}=require('./legs.cjs'),{walkTop}=require('./arms.cjs');
function dress(s,d=0,r=0,lids='open'){
 const drop=Number(r===1||r===2);
 return cel().past(legs(d,s.bottom,r,s.boots||0)).past(face(d,lids),0,drop).past(walkTop(d,s.top,r)).past(wornHair(hair(d,s.hair,r).copy(0,drop),d,s,r));
}
const {runningTop}=require('./run.cjs');
function running(s,d,r){
 if(!r)return dress(s,d,0);
 const drop=Number(r===1||r===2);
 return cel().past(legs(d,s.bottom,r+7,s.boots||0)).past(face(d),0,drop).past(runningTop(d,s.top,r))
  .past(wornHair(hair(d,s.hair,r).copy(0,drop),d,s,r));
}
module.exports={dress,running};
const {action,offset}=require('./action.cjs');
function working(s,d,r){
 let [x,y]=offset(r,d),{body,mask}=action(d,s.top,r);
 return cel().past(legs(d,s.bottom,r<5?r:r===12?7:[7,10,11].includes(r)?6:[5,6,9,14,15,16].includes(r)?5:0,s.boots||0))
  .past(face(d),x,y).past(body).past(wornHair(hair(d,s.hair,r<5?r:0),d,s),x,y).past(mask);
}
module.exports.working=working;
