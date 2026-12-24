'use strict';
const {cel}=require('./ink.cjs');
const coats=[];
coats[2]=[
 `kGFnnFGk
  k3FGGF3k
  k32cc23k
  k21FC12k
  k21GC12k
  k21cc12k
  k10yg01k
  k10bb01k
  .k....k`,
 `kGGGGGGk
  kccGGcck
  k233332k
  k2yGGy2k
  k21gg12k
  k222222k
  k111111k
  k00bb00k
  .k....k`,
 `.kGGGck
  kGGccFk
  k3332ck
  k2322Gk
  k2211Ck
  k2121ck
  k1100gk
  k10bbbk
  .kk..k`];
coats[4]=[
 `k10nn01k
  k332232k
  k222222k
  kCGGGGCk
  k322223k
  k122221k
  k133331k
  k111111k
  .kkkkkk`,
 `k011110k
  k232232k
  k222222k
  kCGGGGCk
  k233332k
  k122221k
  k133331k
  k111111k
  .kkkkkk`,
 `.k0110k
  k33222k
  k22222k
  kCGGGCk
  k23332k
  k12221k
  k13332k
  k11111k
  .kkkkk`];
// Coats hang from row 16 and the hem closes on row 23, the same belt line as
// the station residents. Rows 24 to 30 are leg and boot. A seated coat rides
// one row higher so that the lap stays in view.
const collar=16,hem=23;
function torso(d,style,top=collar){
 let rows=coats[style][Math.min(d,2)].trim().split(/\s+/);
 if(style===6)rows=rows.filter((_,i)=>i!==4);
 else rows=rows.slice(0,hem-collar+1);
 const h=cel().stamp(d<2?4:5,top,rows.join(' '));
 return d===2?h.flip():h
}
module.exports={torso,coats,collar};

// Front, back, east. The west view uses the same cut with the visible sleeve swapped.
coats[0]=[
 'kk1nn1kk k312213k k332222k k23222uk k222222k k122221k k112211k kbaagabk',
 'kk1111kk k322223k k332233k k222222k k222222k k122221k k112211k kbaaabbk',
 '.kk1n1k k32223k k33222k k22222k k22222k k12221k k11221k kbaagbk'
];
coats[1]=[
 'k01nn10k k3vCCv3k k31CF13k k2gCCg2k k11CC11k k21cc12k k1bgyb1k k10bb01k .k....k',
 'k011110k k333333k k3g11g3k k223322k k2g11g2k k110011k k1bgab1k k10bb01k .k....k',
 '.k01n1k k3323Ck k3221Fk k2121Ck k2121Ck k2121ck k1bgybk k100bbk .k..k'
];
coats[3]=[
 'k21nn12k k32G123k k32g122k k201132k k121121k k12bY21k kbbagbbk kgabbagk',
 'k21gg12k k321123k k32gg23k k2aaaa2k k122221k k211112k kbaggaak k1baab1k',
 '.k21n1k k32223k k32gg1k k2aa12k k12222k k21111k kbaagbk k1baabk'
];
coats[5]=[
 'k31nn13k k122221k k2G33G2k k2G22G2k k221122k k213321k k132231k k211112k .k0000k',
 'k333333k k232232k k133331k k012210k k200002k k221122k k132231k k211112k .k0000k',
 'k33221k k33312k k2322Gk k1122Gk k01222k k22221k k13332k k21111k .k000k'
];
coats[6]=[
 'kGFnnFGk kCGFGGCk k23vv32k k13CC31k k12cc21k k12cc21k kbbygbbk k13bb31k k22bb22k k21..12k k10..01k kk....kk',
 'kGFFFFGk kCCGGCck k233332k k122221k k221122k k12gg21k kbbygbbk k122221k k221122k k21kk12k k10..01k kk....kk',
 'kCGFFGk kGCCGGk k2332vk k2222Ck k1122ck k1221ck kbbbybk k12221k k22312k k212k1k k110.kk kk'
];
coats[7]=[
 'k0VnnV0k kH2VV2Hk k322223k k123X21k k012210k k2E11E2k kV0Gy0Vk k10VV01k',
 'kVV00VVk kH3223Hk k2uuuu2k kV1XX1Vk k0VuuV0k k2E11E2k kV0110Vk k10VV01k',
 '.kVVV0k kH3223k k2u222k kV1X21k k0V210k k211E2k kV01G0k k10VV1k'
];
coats[8]=[
 'k21nn12k k3FGG13k k23C122k k1b21b1k k12C121k k222122k k12C121k kbbygabk',
 'k221122k k333333k k211112k k232232k k222222k k122221k k212212k kbbaabbk',
 '.k11n1k k33332k k22112k k21221k k12222k k22122k k11221k kbbygbk'
];
coats[9]=[
 'kV1nn1Vk kV2uu2Vk k320023k k021120k k02XX20k k01JJ10k k2VuuV2k kVVDDVVk',
 'kV1uu1Vk kV2112Vk k32XX23k k02uu20k k02JJ20k k01uu10k k2V11V2k kVVDDVVk',
 '.k1uu1k kV2112k k32XX2k k02uu2k k02JJ2k k01uu1k k2V112k kVVDDVk'
];
