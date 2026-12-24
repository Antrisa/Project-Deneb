'use strict';
const {cel}=require('./ink.cjs');
const {torso}=require('./coats.cjs');
function line([x,y],[tx,ty]){
 let n=Math.max(1,Math.abs(tx-x),Math.abs(ty-y));
 return Array.from({length:n+1},(_,j)=>[Math.round(x+(tx-x)*j/n),Math.round(y+(ty-y)*j/n)])
}
// Sleeves have a rooted shoulder, a bent elbow and a separate gripping hand.
function arm(style,root,elbow,hand,far=false){
 const [x,y]=hand,h=cel();
 let chain=line(root,elbow).slice(0,-1).concat(line(elbow,hand));
 for(let [u,v] of chain)h.box(u-1,v-1,3,3,'k');
 const edge=chain.length-1;
 const short=style===0||style===1||style===8;
 for(let [i,[u,v]] of chain.entries()){
  const f=i/edge;
  let mid=far?'1':i===0?'3':i===1?'3':'2';
  if(style===4&&i===2)mid=far?'c':'G';
  if(style===2&&i===1)mid=far?'2':'u';
  if(short&&f>.41)mid=far?'t':'s';
  if(i===edge-2&&!short)mid=far?'0':'1';
  if(i===edge-1)mid=far?'n':short?'t':'0';
  h.px(u,v,mid);
  if(!far&&i>0&&i<edge-1&&v!==y&&u>1){h.px(u-1,v,i===1?'3':i===2?'2':short?'t':'1');if(u>=2&&h.at(u-2,v)==='.')h.px(u-2,v,'k')}
 }
 if(far)h.stamp(x-1,y-1,'ntp nts .pp');
 else h.stamp(x-1,y-1,'ntp sfp pp-');
 return h
}
function trim(str,style){
 const cuff=['ttsn','Gttn','u221','22g1','2G21','2131','122c','E312','1tss','221u'][style];
 return str.replace(/[ABCD]/g,v=>cuff['ABCD'.indexOf(v)])
}
function walkTop(d,style,r=0){
 const side=d>=2, h=cel(),coat=torso(side?3:d,style);
 const drop=Number(r===1||r===2);
 if(side){
  // On passing frames the cuff comes straight down under the shoulder.
  // At contact the nearer arm crosses the jacket, never the face.
  const profile=[
   [5,'.kk. k32k k3Ak k2Bk k2Ck k1Dk pntp psfp .pp.'],
   [1,'.....kk ....k32k ...k3A1k ...k2Bk ..k2Ck .k1Dk pnts. psfp. .pp..'],
   [5,'.kk. k32k k3Ak .k2Bk ..k2Ckk ...k1Dntp ....kpsfp ......pp.'],
   [4,'..kk. .k32k .k3Ak .k2Bk .k2Ck k1Dk. pntp. psfp. .pp..'],
   [5,'.kk. k32k k3A1k .k2Bk .k2Ck ..k1Dk ..pntp ..psfp ...pp.']
  ][r];
  const other=[null,[11,20,13,21],[5,20,3,22],null,null][r];
  if(other)h.past(arm(style,[9,17],other.slice(0,2),other.slice(2),true));
  h.past(coat).stamp(profile[0],16,trim(profile[1],style));
  if(style===2&&r!==1)h.px(7,18,'g');
 }else{
  h.past(coat);
  const front=[
   '..kk. .k31. k3A1. k2B1. k1C0. .kD0. .ntp. .sfp. .pp..',
   '...kk .k310 k3A21 k2B10 .kCD0 ..ptsp ..psfp ...pp.',
   '..kk .k31 k2Ak k1Bk k1Ck pntp .pp.',
   '..kk. .k31. k3A1. k2B1. k1C0. k1D0. pntp. pfsn. .pp..',
   '..kk. .k31. k3A0. k2B0. k1C0. .kD0. .ptsp .ppp.'
  ];
  const rear=[
   front[0],
   '..kk .k31 k3A0 k2B1 k2C1 k1D0 pntp psfp .pp.',
   '..kk ..k1 .k21 .k11 .k10 .k0k ..k.',
   front[3],front[4]
  ];
  for(let j=0;j<2;j++){
   let key=j?[0,2,1,4,3][r]:r;
   let piece=cel().stamp(2,16,trim((d===0?front:rear)[key],style));
   if(style===2&&key!==1)piece.px(4,19,'g');
   if(j)piece.flip();
   h.past(piece);
  }
 }
 return (d===2?h.flip():h).copy(0,drop)
}
module.exports={arm,walkTop};
