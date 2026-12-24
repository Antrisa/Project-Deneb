'use strict';
const {cel}=require('./ink.cjs');
const {arm,walkTop}=require('./arms.cjs'),{torso}=require('./coats.cjs');
// The head stays in the walk grid and the hips trail behind the shoulders.
// The nearer hand comes forward opposite its foot, then drops at the pass.
// Toward or away from the camera the arms swing as they do in the walk. A
// folded elbow there only sticks out of the coat, so the legs carry the pace.
function runningTop(d,style,r){
 if(d<2)return walkTop(d,style,r);
 const pass=r>=3,flip=r===2||r===4;
 const coat=torso(3,style),bob=+!pass;
 const h=cel();
 const rear=pass?[4,19,7,21]:[3,18,4,20];
 const forward=pass?[9,20,12,19]:[10,19,14,17];
 const reach=(root,pose,isFar)=>arm(style,root,pose.slice(0,2),pose.slice(2),isFar);
 h.past(reach([9,16],flip?rear:forward,true));
 h.past(coat,0,0,(x,y)=>y<19).past(coat,-1,0,(x,y)=>y>=19);
 h.past(reach([7,16],flip?forward:rear,false));
 if(d===2)h.flip();
 return h.copy(0,bob)
}
module.exports={runningTop};
