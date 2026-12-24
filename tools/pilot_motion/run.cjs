'use strict';
const {cel}=require('./ink.cjs');
const {arm}=require('./arms.cjs'),{torso}=require('./coats.cjs');
// The head stays in the walk grid and the hips trail behind the shoulders.
// The nearer hand comes forward opposite its foot, then drops at the pass.
function runningTop(d,style,r){
 const side=d>=2,front=d===0,pass=r>=3,flip=r===2||r===4;
 const coat=torso(side?3:d,style),bob=+!pass;
 const h=cel();
 if(side){
  const rear=pass?[4,19,7,21]:[3,18,4,20];
  const forward=pass?[9,20,12,19]:[10,19,14,17];
  const reach=(root,pose,isFar)=>arm(style,root,pose.slice(0,2),pose.slice(2),isFar);
  h.past(reach([9,16],flip?rear:forward,true));
  h.past(coat,0,0,(x,y)=>y<19).past(coat,-1,0,(x,y)=>y>=19);
  h.past(reach([7,16],flip?forward:rear,false));
  if(d===2)h.flip()
 }else{
  const elbow=pass?[3,20]:[3,19];
  const frontHand=pass?[4,20]:[6,17];
  const backHand=pass?[3,21]:[2,20];
  if(front){
   h.past(arm(style,[4,16],elbow,backHand,true).flip());
   h.past(coat);
   h.past(arm(style,[4,16],elbow,frontHand))
  }else{
   h.past(arm(style,[4,16],elbow,[5,17],true));
   h.past(coat);
   h.past(arm(style,[4,16],elbow,pass?[4,21]:[4,20]).flip())
  }
  if(flip)h.flip()
 }
 return h.copy(0,bob)
}
module.exports={runningTop};
