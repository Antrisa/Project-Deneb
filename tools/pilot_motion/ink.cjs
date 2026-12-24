// One swatch represents one square on the 16 × 32 design grid.
// The game preserves the same hue ramps when the wardrobe supplies custom RGB.
'use strict';
const W=16,H=32;
class Cel {
 constructor(){this.p=Array(W*H).fill('.')}
 at(x,y){return this.p[y*W+x]}
 px(x,y,key){
  if(x<0||x>=W||y<0||y>=H||!Number.isInteger(x)||!Number.isInteger(y))throw Error('Outside '+[x,y,key]);
  this.p[y*W+x]=key;return this
 }
 stamp(x,y,rows){
  if(typeof rows==='string') rows=rows.trim().split(/\s+/);
  for(let [j,r] of rows.entries())for(let i=0;i<r.length;i++)if(r[i]!=='.')this.px(i+x,j+y,r[i]==='-'?'.':r[i]);
  return this
 }
 past(src,dx=0,dy=0,fn=null){
  if(!src)return this;
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
   const t=src.at(x,y);
   if(t!=='.'&&x+dx>=0&&x+dx<W&&y+dy>=0&&y+dy<H&&(!fn||fn(x,y,t)))this.px(x+dx,y+dy,t)
  }
  return this
 }
 copy(dx=0,dy=0){return new Cel().past(this,dx,dy)}
 flip(){for(let y=0;y<H;y++){let r=this.p.slice(y*W,y*W+W);for(let x=0;x<W;x++)this.px(x,y,r[15-x])}return this}
 box(x,y,w,h,col){for(let j=0;j<h;j++)for(let i=0;i<w;i++)this.px(x+i,y+j,col);return this}
}
const cel=()=>new Cel();
const fixed={
 k:'21152f', K:'170f23', i:'1f112a', w:'fffdf3', W:'e7e6ff',
 r:'e84a49', R:'7d2542', L:'ff8a68', g:'e9963a', y:'ffe27c', Y:'fff7b3', z:'a95838',
 v:'685774', c:'aa88a0', C:'d9b5a7', V:'423351', U:'71506c', G:'f9d39b', F:'fff2ce',
 b:'2b182c', a:'663042', q:'c45d30', j:'de8040', u:'6fcad3', J:'23808b', Z:'153f61', D:'24213d',
 X:'a6ffee', B:'475688', E:'7a95b0', H:'a3c5d0', M:'e4f0ec'
};
const chips={hair:'dmlh+',top:'01234',bottom:'56789',skin:'pntsf',eye:'eoI'};
const rgb=s=>s.replace('#','').match(/../g).map(c=>parseInt(c,16));
const hex=c=>c.map(i=>Math.min(255,Math.max(0,Math.round(i))).toString(16).padStart(2,'0')).join('');
const mix=(a,b,f)=>a.map((v,i)=>v*(1-f)+b[i]*f);
function ramp(group,value){
 let a=rgb(value),v=Math.max(...a)/255;
 if(group==='skin')return [
  mix(a,[57,15,51],.86),mix(a,[107,28,70],.67),mix(a,[208,47,85],.40),
  mix(a,[255,172,151],.16),mix(a,[255,246,239],.11+.58*v)
 ].map(hex);
 if(group==='eye')return [mix(a,[36,44,65],.05),mix(a,[148,255,229],.24),mix(a,[27,13,41],.83)].map(hex);
 const hair=group==='hair',leg=group==='bottom';
 let base=a.map((n,i)=>n*(v>.83?.89:1)+(Math.max(0,54-v*255)*[.68,.54,.82][i]));
 const sun=hair?mix([255,146,105],[119,121,172],Math.max(0,1-3*v)):[165,247,247];
 return [
  mix(base,[29,14,52],.85),
  mix(base,[41,22,67],.5),
  base,
  mix(base,leg?[208,171,221]:sun,hair?.48:leg?.29:.39),
  mix(base,hair?mix([255,219,145],[124,141,198],Math.max(0,1-3*v)):[219,255,250],hair?.76:.64)
 ].map(hex)
}
const starts=[
 {hair:0,top:2,bottom:1,hairColor:'82482e',skinColor:'f5b88a',eyeColor:'42613a',topColor:'397881',bottomColor:'64434b'},
 {hair:2,top:4,bottom:0,hairColor:'892c42',skinColor:'ce835e',eyeColor:'2f8385',topColor:'b5603e',bottomColor:'53546a'}
];
function palette(look=starts[0]){
 let colors={...fixed};
 for(let [group,chars] of Object.entries(chips)){
  let tones=ramp(group,look[group+'Color']);
  for(let j=0;j<chars.length;j++)colors[chars[j]]=tones[j]
 }
 return colors
}
module.exports={W,H,Cel,cel,fixed,chips,starts,palette,ramp};
