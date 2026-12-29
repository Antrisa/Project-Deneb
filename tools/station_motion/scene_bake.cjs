'use strict';
// Keep the additional story poses out of memory on a normal station walk.
// Rows of a held pose share coordinates with their seated counterpart.
const fs=require('node:fs'),path=require('node:path');
const {W,H,blit,png}=require('./pixel.cjs');
const {catalog}=require('./scene_catalog.cjs');
const {scenePose}=require('./scene_poses.cjs');
const eyes=require('./eyes.json');
function build(a,root){
 const {cues,carry}=catalog(a),unique=[...new Set(Object.values(cues))];
 const poses={},walking={},pins={},tempo=[];
 const width=W*24,rows=unique.length*2+carry.length;
 if(rows*H>4096)throw Error(a.id+' needs another page');
 const atlas=new Uint32Array(width*H*rows);
 for(const [name,recipe] of Object.entries(cues))poses[name]=2*unique.indexOf(recipe);
 for(const [i,recipe] of unique.entries()){
  const [style]=recipe.split(' ');
  tempo.push(recipe==='cap jump'?'jump':style);
  for(let seat=0;seat<2;seat++)for(let d=0;d<4;d++)for(let k=0;k<6;k++){
   const cell=scenePose(a,recipe,d,k,!!seat);
   blit(atlas,width,cell,(d*6+k)*W,(i*2+seat)*H);
   if(!seat&&style.startsWith('light')){
    const name=Object.keys(cues).find(key=>cues[key]===recipe);
    (pins[name]??=[]).push([cell.pins[0].x,cell.pins[0].y])
   }
  }
 }
 for(const [i,name] of carry.entries()){
  const row=2*unique.length+i;
  walking[name]=row;
  for(let d=0;d<4;d++)for(let k=0;k<4;k++){
   blit(atlas,width,scenePose(a,cues[name],d,k,false,true),(d*4+k)*W,row*H)
  }
 }
 const dest=path.join(root,'art/scene_motion');
 fs.mkdirSync(dest,{recursive:true});
 fs.writeFileSync(path.join(dest,a.id+'.png'),png(atlas,width));
 return {poses,walking,tempo,eye:eyes[a.actor][0][0],pins}
}
module.exports={build};
