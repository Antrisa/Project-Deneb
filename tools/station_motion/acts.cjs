'use strict';
const {profile}=require('./body.cjs');
const {idle,conversation,food}=require('./gestures.cjs');
const {W}=require('./pixel.cjs');
// At a bend where four dark edges meet, finish the outline. This only
// joins one-pixel seams, leaving the open space inside elbows intact.
function seams(c,start=13){
 const a=c.rgba;
 for(let y=start;y<37;y++)for(let x=1;x<W-1;x++){
  const i=y*W+x;
  if(!a[i]&&a[i-1]&&a[i+1]&&a[i-W]&&a[i+W])a[i]=c.pal.k
 }
}
function pose(a,action,dir,k,sit=false){
 const s=profile(a,dir===2?3:dir);
 let c;
 if(action==='idle')c=idle(s,k,sit);
 else if(action==='talk'||action==='wave')c=conversation(s,k,sit,action==='wave');
 else if(action==='eat'||action==='drink')c=food(s,k,sit,action==='drink');
 else c=require('./work.cjs').work(s,action,k,sit);
 seams(c);
 return dir===2?c.flip():c
}
module.exports={pose,seams};
