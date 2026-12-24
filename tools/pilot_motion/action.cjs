'use strict';
const {cel}=require('./ink.cjs');
const {face}=require('./head.cjs');
const {arm}=require('./arms.cjs'),{torso}=require('./coats.cjs');
// Grips use the same south, north, east order as PlayerPoses.PALM.
// Leave room at the edge of the frame for two pixels of fingers.
const grips=[
 [[9,19],[8,17],[11,19]],
 [[4,9],[11,8],[6,9]],
 [[9,22],[8,15],[14,21]],
 [[12,19],[3,15],[14,14]],
 [[4,14],[11,14],[4,12]],
 [[10,19],[5,17],[12,17]],
 [[12,20],[3,17],[14,19]],
 [[9,24],[8,21],[13,23]],
 [[11,7],[11,7],[11,7]],
 [[9,19],[8,15],[14,20]],
 [[8,19],[8,17],[13,19]],
 [[8,20],[8,17],[10,20]],
 [[11,20],[4,17],[12,17]],
 [[11,19],[3,15],[13,15]],
 [[11,17],[3,13],[13,13]]
];
// Helmet and head follow the shoulder. Torso eases back to the hips.
const shift=[
 [[0,0],[0,0],[0,0]], [[-1,-1],[1,-1],[-1,-1]], [[1,1],[-1,1],[1,1]],
 [[0,0],[0,0],[0,0]], [[-1,0],[1,0],[-1,0]], [[1,1],[-1,1],[1,1]],
 [[1,1],[-1,1],[1,1]], [[0,2],[0,1],[1,2]], [[0,-1],[0,-1],[0,-1]],
 [[1,1],[0,0],[0,0]], [[-1,1],[0,1],[-1,1]], [[0,1],[0,0],[1,1]],
 [[0,0],[0,0],[0,0]],[[0,0],[0,0],[0,0]],[[0,0],[0,0],[0,0]]
];
function offset(r,d){
 if(r<5)return [0,+[1,2].includes(r)];
 let [x,y]=shift[r-5][Math.min(2,d)];
 return [d===2?-x:x,y]
}
const east=[
 // Left elbow, right (far) elbow, second hand.
 [8,20,12,18,12,18], [4,13,9,14,7,10], [10,21,13,19,13,21],
 [11,17,13,17,14,17], [3,16,10,18,9,19], [9,19,12,18,12,17],
 [11,20,12,18,13,19], [9,22,13,20,14,23], [],
 [10,20,12,18,13,19], [9,20,11,19,12,18], [8,21,12,19,11,19],
 [9,19,12,18,13,18],[10,18,13,17,14,17],[10,17,13,16,14,15]
];
const south=[
 [12,20,4,20,7,19], [2,13,10,16,7,13], [13,21,5,21,7,22],
 [13,18,4,20,8,20], [2,17,11,19,9,21], [8,19,13,20,12,22],
 [9,21,13,18,13,21], [12,22,4,22,6,24], [],
 [12,20,5,20,7,19], [11,20,3,19,6,19],[12,20,4,20,6,21],
 [13,19,4,20,8,21],[13,19,4,20,8,20],[13,18,4,19,8,19]
];
function coatLean(d,s,sx,sy){
 const t=torso(d,s),result=cel();
 for(let y=16;y<28;y++){
  let k=Math.min(1,Math.max(0,(24-y)/6));
  let dx=Math.round(sx*k),dy=Math.round(sy*k);
  for(let x=0;x<16;x++)if(t.at(x,y)!=='.'){
   if(sy<0)result.px(x+dx,y,t.at(x,y));
   result.px(x+dx,y+dy,t.at(x,y))
  }
 }
 return result
}
function action(d,style,r){
 const v=Math.min(d,2),side=v===2,back=v===1,show=r<5||r===13;
 const [sx,sy]=offset(r,side?3:d);
 const body=cel(),near=cel(),far=cel(),mask=cel();
 const coat=r<5?torso(side?3:v,style).copy(0,sy):coatLean(side?3:v,style,sx,sy);
 // Only a side view has a far arm in shade. Front and back light both sleeves.
 const sleeve=(a,b,c,other=false)=>arm(style,a,b,c,other);
 if(show){
  const bob=r===13?0:sy;
  if(side){
   far.past(sleeve([10,17],[14,13],[12,7],true),0,bob);
   near.past(sleeve([7,17],[5,12],[6,7]),0,bob);
  }else{
   near.past(sleeve([4,17],[1,12],[4,7]),0,bob);
   near.past(sleeve([4,17],[1,12],[4,7]).flip(),0,bob);
  }
  mask.past(near);
 }else{
  const grip=grips[r-5][v],cross=r===6||r===9||r===10||r===11;
  if(side){
   const [ex,ey,fx,fy,hx,hy]=east[r-5];
   far.past(sleeve([10+sx,17+sy],[fx,fy],[hx,hy],true));
   near.past(sleeve([7+sx,17+sy],[ex,ey],grip));
   mask.past(near);
  }else if(back){
   const onLeft=grip[0]<8;
   // Root outside the coat, which covers the sleeve from behind.
   const x=onLeft?3:12;
   const high=grip[1]<=12;
   far.past(sleeve([x+sx,17+sy],[onLeft?2:13,high?13:18],grip));
   far.past(sleeve([15-x+sx,17+sy],[onLeft?12:3,18],[onLeft?10:5,17]));
  }else{
   const [ex,ey,fx,fy,hx,hy]=south[r-5];
   const first=cross?4:11;
   far.past(sleeve([15-first+sx,17+sy],[fx,fy],[hx,hy]));
   near.past(sleeve([first+sx,17+sy],[ex,ey],grip));
   mask.past(near);
  }
 }
 // The far arm is behind the face. Only the near hand may pass over the hair.
 const cheeks=face(side?3:v).copy(sx,sy);
 for(let y=5;y<=15;y++)for(let x=0;x<16;x++){
  if(cheeks.at(x,y)!=='.'&&y<=14+sy)far.px(x,y,'.');
  if(!back&&[11+sy,12+sy].includes(y)&&(side?[10,11]:[5,6,9,10]).includes(x-sx)){
   near.px(x,y,'.');mask.px(x,y,'.');
  }
 }
 if(side||back)body.past(far).past(coat);
 else body.past(coat).past(far);
 body.past(near);
 // The foreground stencil is what wraps around the watering can.
 if(d===2){mask.flip();body.flip()}
 return {body,mask}
}
module.exports={action,offset,grips,shift,coatLean};
