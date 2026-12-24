'use strict';
const fs=require('node:fs'),path=require('node:path');
const {png,rgba}=require('../station_motion/pixel.cjs');
const {chips,palette,starts,cel}=require('./ink.cjs');
const {face,hair}=require('./head.cjs');
const {legs}=require('./legs.cjs');
const {gear}=require('./gear.cjs');
const {walkTop}=require('./arms.cjs');
const {action}=require('./action.cjs');
const {extra}=require('./rest.cjs');
const target=path.resolve(process.argv[2]||'art/player');
fs.mkdirSync(target,{recursive:true});
const paint=palette(starts[0]);
const dyes=Object.keys(chips);
const encoded={},flat={},masks={};
for(let [key,value] of Object.entries(paint)){
 let col=rgba(value);
 let i=dyes.findIndex(k=>chips[k].includes(key));
 flat[key]=col;
 if(i===-1){
  encoded[key]=col; masks[key]=0;
 }else{
  const tone=chips[dyes[i]].indexOf(key);
  // Wardrobe masks retain the red / green / blue channel contract. The
  // low bits in blue distinguish the five shade stops for the new art.
  encoded[key]=(1<<24)|(i<<16)|(tone<<8)|255;
  const channel=i===3?0x00ff0000:0xff000000;
  masks[key]=i===4?0x0000ffff:((channel|((128+tone)<<8)|255)>>>0);
  if(i===4)flat[key]=(tone<<24)|0x008381ff;
 }
}
const xMap=[0,1,1,2,3,3,4,5,5,6,7,7,8,8,9,10,10,11,12,12,13,14,14,15];
// A 24 × 48 copy keeps a centered pair of eyes for the old sheet and all
// its UI clients. Every design pixel survives a nearest 2/3 downsample.
function bake(name,across,rows,frame,mode='paint'){
 const native=mode==='indexed',w=native?16:24,h=w*2,stride=w*across*4;
 const pixels=new Uint32Array(stride*h*rows);
 const mask=new Uint32Array(pixels.length);
 for(let index=0;index<across;index++)for(let r=0;r<rows;r++)for(let d=0;d<4;d++){
  const cell=frame(index,r,d);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const u=native?x:xMap[x],v=native?y:y===16?10:Math.floor((y+.5)*2/3);
   const swatch=cell.at(u,v);
   if(swatch==='.')continue;
   const n=(r*h+y)*stride+(4*index+d)*w+x;
   if(flat[swatch]===undefined)throw Error(name+' invalid swatch '+swatch);
   pixels[n]=mode==='stencil'?0xffffffff:native?encoded[swatch]:flat[swatch];
   mask[n]=masks[swatch]
  }
 }
 function write(name,p){fs.writeFileSync(path.join(target,name+'.png'),png(p,stride))}
 write(name,pixels);
 if(mode==='paint')write(name+'_mask',mask)
}
const count={hair:14,faces:10,tops:10,bottoms:10};
for(let [key,n]of Object.entries(count)){
 bake(key,1,n*5,(_,row,d)=>{
  let i=Math.floor(row/5),r=row%5,bob=Number(r===1||r===2);
  if(key==='hair')return hair(d,i,r).copy(0,bob);
  if(key==='faces')return face(d).copy(0,bob);
  if(key==='bottoms')return legs(d,i,r);
  return walkTop(d,i,r)
 })
}
bake('gear',1,50,(_,row,d)=>gear(d,Math.floor(row/5),row%5),'fixed');
bake('action_tops',10,20,(i,r,d)=>action(d,i,r).body);
bake('action_front_mask',10,20,(i,r,d)=>action(d,i,r).mask,'stencil');
bake('watering_arm_mask',10,4,(i,r,d)=>action(d,i,[17,18,19,8][r]).mask,'stencil');
bake('pilot',10,29,(i,r,d)=>extra(r,i,d),'indexed');
console.log('Baked wardrobe layers to '+target);
