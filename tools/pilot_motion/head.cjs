'use strict';
const {cel}=require('./ink.cjs');
// Eyes sit on rows 11 and 12. Keep those pixels clear across every fringe and pose.
function face(d,lids='open'){
 const h=cel();
 if(d===1)return h.stamp(3,6,`
  ...kkkk
  .knttttnk
  knttttttnk
  kntsssstnk
  kntsssstnk
  knttttttnk
  knttttttnk
  .pnttttnp
  ..pnntnp
  ...pttp
  ...pnnp`);
 if(d===0){
  h.stamp(2,5,`
   ....kkkk
   ..knttttnk
   ..ntsssstn
   .pnssffsstp
   .ptssffsstp
   .ptppssppnp
   pnsWIssIWsnp
   pttweffewttp
   .pntfffftnp
   ..pntsstnp
   ....pntp
   ....pttp
   ....pppp`);
 }else{
  h.stamp(4,5,`
   ...kkkk
   .knttttnk
   .ntsssstn
   kntssffstp
   kntssffstp
   knttssppsp
   kntstsWIfp
   .pntffwefp
   ..pnffftfp
   ...pntssnp
   ..pnttnpp
   ..pttp
   ..pppp`);
 }
 const eyes=d===0?[5,9]:[10];
 for(const x of eyes){
  const rev=x===9;
  if(['blink','smile','gulp'].includes(lids))h.stamp(x,10,lids==='blink'?'ss ff ii':'ss ii ff');
  else if(lids==='half')h.stamp(x,10,rev?'ss ii ow':'ss ii wo');
  else if(lids==='up')h.stamp(x,10,rev?'iW ow ff':'Wi wo ff');
  else if(lids==='down')h.stamp(x,10,rev?'ss pW iw':'ss Wp wi');
 }
 if(d===0&&lids==='chew')h.stamp(5,13,'sffffs .tnnt');
 if(d===0&&lids==='bite')h.stamp(6,13,'fiif sRRs');
 if(d===0&&lids==='gulp')h.stamp(4,13,'.tfffft ..tsst');
 return d===2?h.flip():h
}
// The cut has a separate crown, fringe and nape in each view.
const cuts=[
 // Tousled crop
 [`
 ....kk.k
 ...klhkmkkk
 ..kmlhhllmlk
 .klhhhhlllhmk
 .kh+hlmllhhmk
 khlhlmllmlhlmk
 khlmlhmltmmldk
 klmlmdmtsttmdk
 kmmd..n...tmmk
 .kmt......tmk
 .kdn......ndk
 ..k........k`,`
 ....kk.k
 ...klhklkk
 ..kmlhhhllkk
 .klhhhhlllhmk
 .kh+hllmlhhmk
 kllhlmllmllmmk
 klmlmmlmmmlmmk
 kmlmmdmmmdmmdk
 kmdmmdmmdmmdmk
 .kdmdmdmmdmdk
 .kmddmdmddmmk
 ..kdmdmmdmdk
 ...kkddddkk
 .....kkkk`,`
 .....kk.k
 ....klhklkk
 ...kmlhhhllk
 ..klhhhhllhmk
 .klh++hlmhlhmk
 .kllhlmlmllmlk
 kmlmmmdmmlddmk
 kmlmmdmdmtt.dk
 .kmmdmdm....k
 .kmmddnt
 ..kddm
 ..kmdpn
 ...kpkp`],
 null,
 // Low ponytail
 [`
 ....kkkkkk
 ...kllhhllk
 ..klhhhhllmk
 .klh++hlmllmk
 .khhllmddmlmk
 klhllmdttdmlmk
 kllmmdt..tdlmk
 klmmdt....tmmk
 kmln.......dmk
 .kmt......tmk
 .kmt......tmk
 .kmd......dmk
 ..kd......dk
 ..k........k`,`
 ....kkkkkk
 ...kllhhllk
 ..klhhhhllmk
 .klh++hlmllmk
 .khhllllhhlmk
 klhllmllmllmmk
 kllmmmlmmmllmk
 klmmmmdmmlmmmk
 kmmdmmmdmmdmdk
 .kmmmdldmdmdk
 ..kmdmlmmdmk
 ...kdmlmmdk
 ....kgyygk
 ....kmlhmk
 ....klhlmk
 ....klmmdk
 ....kmmmdk
 ....kmdmdk
 ...kmdddk
 ....kkdk
 ......k`,`
 .....kkkkk
 ...kkllhllkk
 ..klhhhhllhmk
 ..kh++hlmllmk
 .klhlllmmllmmk
 .klhlmmlmmmmlk
 .klmmmlmmdtdmk
 .kmmlmmdn...dk
 .kmmmmdd....k
 .kmdmdmd
 ..kmdmd
 .kgykdk
 kllmkk
 klhmk
 klmmk
 kmmdk
 kmmdk
 kmmdk
 kmdk
 .kk`]
];
const more=require('./cuts.cjs');
cuts[1]=more.part;
cuts.push(more.bob,more.loose,more.braids,more.buzz,more.hawk,more.coils,more.waves,more.pony(true),more.pony(false),more.quiff,more.shag);
function hair(d,index,frame=0){
 let v=d<2?d:2, h=cel();
 const cut=cuts[index],rows=cut[v].trim().split(/\s+/);
 h.stamp(1,2,rows);
 if(index===2&&frame>0){
  if(v===1&&(frame===1||frame===2)) {
   let end=h.copy();
   h.box(3,17,9,6,'.').past(end,frame===1?1:-1,0,(x,y)=>y>=17)
  }
  if(v===2&&(frame===1||frame===2)){
   let end=h.copy();
   h.box(0,17,6,6,'.').past(end,-1,0,(x,y)=>y>=17&&x<=5);
  }
 }
 return d===2?h.flip():h
}
module.exports={face,hair,cuts};
