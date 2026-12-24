'use strict';
const {cel}=require('./ink.cjs');
const {legs}=require('./legs.cjs');
// Hats fold the crown under the brim. The lower half of each hairstyle still shows.
const caps=[
 [`
  .........
  ......kkk
  .....kFFGk
  ...kkkGCckkk
  ..kLLrrrLrrRk
  ..kLrrrLrrrRk
  .kLrrrLrrrRrRk
  .krrrLrrrRrrRk
  .kFGGGFGGGFGGk
  .kCCCGCCCCCCck
  ..kkk....kkkk`],
 [`
  .........
  .........
  ....kkkkkkkk
  ...kGyyGyGGgk
  ...kyGyGGyGgk
  ..kGyGGyGyGggk
  ..krLrrrrRrrRk
  .kgGGyGGGyGgggk
  kGGyGGGyyGGGGggk
  .kzzzzzzzzzzzzk`,`
  .........
  .........
  ....kkkkkkkk
  ...kGyyGyGGgk
  ...kyGyGGyGgk
  ..kGyGGyGyGggk
  ..krLrrrrRrrRk
  .kgGGyGGGyGgggk
  kGGyGGGyyGGGGggk
  .kzzzzzzzzzzzzk`,`
  .........
  .........
  .....kkkkkk
  ....kyGyGygk
  ...kGyGGyGGgk
  ..kGyGGyGyyGgk
  ..kLrrrrrRrrRk
  .kgGyGGyGGGyggk
  kGGGyyGGyGGGGggk
  .kzzzzzzzzzzzzk`],
 [`
  ........
  .......kk
  ....kkkGgkkk
  ...kYyyGgyygk
  ..kYyygGgygygk
  ..kyyggGgygggk
  .kygggggggggzzk
  .kYyyyyyyyggggk
  .kzzzzzzzzzzzzk
  ..kk........kk`],
 [`
  ........
  ......kkkk
  ....kkHuuHkk
  ...kHBBuuBEHk
  ..kEBVVEHVVBEk
  ..kHBVBDDBVEEk
  .kEHBBHXXHBBBEk
  .kBVEHHuuHHBVBk
  .kZVDkDDDDkDVZk
  .kBBk......kBBk
  .kHuk......kuHk
  ..kEk......kEk
  ..kBk......kBk
  ...k........k`,`
  ........
  ......kkkk
  ....kkHuuHkk
  ...kHBBuuBEHk
  ..kEBVVEHVVBEk
  ..kHBVBDDBVEEk
  .kEHBBBBBBBBBEk
  .kBVEHuuuHHBVBk
  .kZVDDDDDDDDVZk
  .kBBk......kBBk
  .kHuk......kuHk
  ..kEk......kEk
  ..kBk......kBk
  ...k........k`,`
  ........
  ......kkkk
  ....kkHuuHkk
  ...kHBBuuBEHk
  ..kEBVVEHVVBEk
  ..kHBVBDDBVEEk
  .kEHBBHHHBuuXHk
  .kBVEHuuHBBuHBk
  .kZVDDBBDDDDZZk
  .kBBEBBHk...kk
  .kHuEXuBk
  ..kBHBVk
  ..kkBBk
  ....kk`]
];
function gear(d,index,r=0,rest=false){
 let e=cel();
 if(index>=6)return legs(d,0,r,index-5,true);
 if(index<4)e.stamp(0,0,caps[index][Math.min(2,d)]||caps[index][0]);
 if(index===4){
  if(d===0)e.stamp(1,8,'..kDDDDDDDDk.. kBEHuuXXuuuHBk .kBk......kBk. .kJ........Jk. ..k........k');
  if(d===1)e.stamp(1,8,'....kkkkkk.... kBBVVVVVVVVBBk .kDDDDBBDDDDk .kJ........Jk ..k........k');
  if(d>=2)e.stamp(2,8,'...kkkDDDDDDk kBVBEHuuXXuuBk .kDkEBk....kJk ....kJ......k .....k');
 }
 if(index===5){
  if(d===0)e.stamp(4,15,'kLrrrLrk kRLLrrRk .kRrrRrk ...kkLrk .....rrk .....Rrk .....kk');
  else if(d===1)e.stamp(4,14,'kLrrrLrk kRLLrrRk krRrrRk krLkk. kRr. krRk kRk');
  else e.stamp(4,14,'..kLrrrRk .kRrrLrrk krrkRRRk kRrk. rRk Rrk Rk');
 }
 if(d===2)e.flip();
 return e.copy(0,Number(r===1||r===2))
}
function wornHair(h,d,look,r=0){
 const p=h.copy();
 if(look.hat!=null){
  if(look.hat<4)p.box(0,0,16,8+Number(r===1||r===2),'.');
  p.past(gear(d,look.hat,r))
 }
 if(look.scarf)return gear(d,5,r).past(p);
 return p
}
module.exports={gear,wornHair};
