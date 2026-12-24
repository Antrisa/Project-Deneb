// Pixel coordinates are the original 16 by 32 design grid. Four pixels of
// overscan allow a toe or prop to cross the edge without moving the anchor.
'use strict';
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib');
const W=24,H=40,P=4,SKIP=0;
const clamp=(n,a,b)=>Math.max(a,Math.min(n,b));
function rgba(hex){return parseInt(hex.replace('#','')+'ff',16)>>>0}
function rig(id){
 const a=require('./rig/'+id+'.json');
 if(!a.pal){
  a.pal=Object.fromEntries(Object.entries(a.ink).map(([ch,col])=>[ch,rgba(col)]));
  a.small=['kit','pip','nub'].includes(a.actor);
  a.bug=a.family==='arachnay';
  a.legName=Object.keys(a.keys[0][0]).find(k=>/^(Leg|Walking|Shoes|Feet|Shorts)/.test(k));
  a.hip=a.keys[0][0][a.legName][0]+1;
 }
 return a
}
const roster=()=>fs.readdirSync(path.join(__dirname,'rig')).filter(f=>f.endsWith('.json')).map(f=>rig(f.slice(0,-5)));
class Cell{
 constructor(a){this.a=a;this.pal=a.pal;this.rgba=new Uint32Array(W*H);this.pins=[]}
 col(s){
  if(typeof s==='number')return s;
  if(s[0]==='#')return rgba(s);
  if(s==='-')return SKIP;
  if(!this.pal[s])throw Error(this.a.id+' no swatch '+s);
  return this.pal[s]
 }
 at(x,y){return this.rgba[(y+P)*W+x+P]}
 dot(x,y,c){
  if(!Number.isInteger(x)||!Number.isInteger(y)||x<-P||x>=W-P||y<-P||y>=H-P)throw Error('Outside cell '+[this.a.id,x,y,c]);
  this.rgba[(y+P)*W+x+P]=this.col(c);
  return this
 }
 box(x,y,w,h,c){for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)this.dot(i,j,c);return this}
 line(x,y,tx,ty,c,thickness=1){
  const n=Math.max(1,Math.abs(tx-x),Math.abs(ty-y));
  for(let i=0;i<=n;i++)this.box(x+Math.round((tx-x)*i/n),y+Math.round((ty-y)*i/n),thickness,thickness,c);
  return this
 }
 stamp(x,y,rows,palette=this.pal){
  if(typeof rows==='string')rows=rows.trim().split(/\s+/);
  for(const [j,r] of rows.entries())for(let i=0;i<r.length;i++)if(r[i]!=='.'){
   const token=r[i];
   this.dot(x+i,y+j,token==='-'?0:palette[token]??token);
  }
  return this
 }
 source(layer,dx=0,dy=0,fn=null){
  if(!layer)return this;
  for(let r=1;r<layer.length;r++){
   let y=layer[0]+r-1;
   for(let x=0;x<layer[r].length;x++)if(layer[r][x]!=='.'){
    let col=layer[r][x];
    if(!fn)this.dot(x+dx,y+dy,col);
    else fn(x+dx,y+dy,col)
   }
  }
  return this
 }
 flip(){
  for(let y=0;y<H;y++)this.rgba.subarray(y*W,(y+1)*W).reverse();
  for(let p of this.pins)p.x=15-p.x;
  return this
 }
}
function blit(dst,stride,cell,x,y){
 for(let j=0;j<H;j++)dst.set(cell.rgba.subarray(j*W,(j+1)*W),(y+j)*stride+x)
}
const crcTable=Array.from({length:256},(_,i)=>{let v=i;for(let j=0;j<8;j++)v=(v&1)?0xedb88320^(v>>>1):v>>>1;return v>>>0});
function png(pixels,width){
 const height=pixels.length/width,stride=width*4+1;
 const lines=Buffer.alloc(stride*height);
 for(let y=0;y<height;y++)for(let x=0;x<width;x++)lines.writeUInt32BE(pixels[y*width+x],y*stride+1+x*4);
 function chunk(name,data){
  let b=Buffer.alloc(data.length+12);b.writeUInt32BE(data.length);b.write(name,4);data.copy(b,8);
  let crc=0xffffffff;for(let i=4;i<b.length-4;i++)crc=crcTable[(crc^b[i])&255]^(crc>>>8);
  b.writeUInt32BE((~crc)>>>0,b.length-4);return b
 }
 const info=Buffer.alloc(13);info.writeUInt32BE(width);info.writeUInt32BE(height,4);info[8]=8;info[9]=6;
 return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',info),chunk('IDAT',zlib.deflateSync(lines,{level:9})),chunk('IEND',Buffer.alloc(0))])
}
module.exports={W,H,P,Cell,clamp,rgba,rig,roster,blit,png};
