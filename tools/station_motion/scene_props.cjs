'use strict';
// Shared metal, paper, enamel and wood palette from the daily sprite sheets.
// Draw on the rig's own grid. Even a long prop fits in the four-pixel margin.
const {icons,alloy}=require('./props.cjs');
const drawings={
 parcel:'.rr.rr. .pprpp. kgwyggk kyypggk krrprrk kogpgak kbbbbbk',
 garland:'.xp.vx. fypLyxf vf...vv .ffvff.',
 latch:'..kk. .klmk khhdk kmmkk kgok. .kk..',
 cake:'..p.... .wpwg.. kwlwlwk koeeoak kwxwxwk .bbbbb.',
 armor:'.kkkkkk. khwlllhk kllmmmlk kggkkggk .kk..kk.',
 pendant:'a...a aa.aa .aga. .gyg. .gtg. ..a..',
 oar:'.bg. .bg. .bg. bgyb bgob baab .bb.',
 badge:'..g.. ggygg .gwg. .ogo. .a.a.',
 helmet:'.kkkkk. khhllmk khjccjk kljttjk kdmmmok .kkkkk.',
 poster:'bbbbbbb bypppgb bwwwwwb bwefweb bevvveb bwBwBwb bbbbbbb',
 stim:'.kk. khhk .lk. kwhk kppk krit .kk.',
 teapot:'...g... ..ggg.. hkhwlkk .lccchh .ktttkh .kjjjk.',
 filter:'kkkkk khhlk kttjk klihk kttjk kmmmk kkkkk',
 brush:'...b. ..gb. .bb.. kmmlk ehhee',
 seedling:'...Lv. Lv.ff. .fff.. ...f.. bggggb .baab. .bbbb.',
 bark:'..ba. .bctb bbccb bjtb. bctb. .bb..',
 rod:'...hk ...lk ...mk ..kd. ..kd. ..kd. .kk.. .ga.. kyyk. .aak. .bk.. .bk..',
 drawing:'bbbbbbb bwgwwwb bwwwtwb bwUccwb bwvLLvb beeeeeb bbbbbbb',
 frame:'bbbbbbbb byggggob bgwiicab bgixttab bgvvLfab boaaaabb bbbbbbbb',
 ribbon:'.kk. kxpk kprk kxpk pr.r',
 vials:'kk.kk lh.lh wh.wh cc.px tt.rr kgook .kkk.',
 lamp:'..kk.. .kmkk. kggggk kywwgk kywygk koogok .kkkk.',
 seeds:'.ggg. byyyb bwvwb bwfwb bgegb .bbb.',
 sign:'bbbbbbbb bggyygob bebbebbB bgeeegob baaaaaab bbbbbbbb',
 bottle:'.gg. .kk. .ct. kctk kitk kwgk kgtk kjjk .kk.',
 paper:'bbbbb. bwwweb bwBBwb bwBewb bwBBwb bwwwbb bbbb..',
 basket:'..bbb... .be.bb.. .bpxvvb. bggyyggb byBgooob bagagagb .bbbbbb.',
 print:'bbbbbb bwpwpb bwppwb bppppb bwppwb bbbbbB',
 bolt:'.kkkkkk. kxxuxxUk kxUuxxUk kUuuxUUk .kuuUuuk ..kkkkk.',
 cuff:'kkkkk kwwlk kmlmk kgggk .kkk.',
 coat:'.kk.kk. kwwkhlk kcxkctk kctgtjk kjtgtjk .kjjjk.',
 suit:'.kkkkk. khhklmk klcgctk khtgtjk kltktmk .kk.kk.',
 pattern:'bbbbbbb bwexwwb bwxUxwb bwwxwwb bexexeb bbbbbbb',
 silver:'..g.. .khk. khwlk khllk klmmk .kgk.',
 case:'..kkk... .kmdmk.. kkkkkkkk koBgoBak kgBBaBbk kbBgabdk .kkkkkk.',
 plaque:'kkkkkkk kyyggok kglhlgk kglmlgk koaaook kkkkkkk',
 cocoa:'kkk.kkk kwlkwlk kpojpok krrkrrk .kk.kk.',
 ingot:'..kkkk. .khhhlk khllmdk kmmdkk. kkkk...',
 chest:'.bbbbbb. bgygyyob bgggggob bbbygbbb baagaaab bbbbbbbb',
 orrery:'..g..g. .ggggg. gg..ggg .ggy.gg ggggggg .ggggg. ...g... .baagb.',
 crest:'.ggggg. gygppgg ggwyppg .gppgg. ..ggg.. ...g...',
 shaft:'bk bk gb bk bk bk bk bk bk bk bk bk',
 spear:'..k.. .khk. .khk. khhlk .klk. .kgk. .kak. .kBk. .kbk. .kbk. .kgk. .kbk. .kbk. .kak. .kbk. ..k..',
 plate:'.kkkkk. klhllmk klcjjmk khllmlk .kkkkk.',
 bag:'..kkk.. .kbdmk. kkkkkkk kohwhgk koogook kabbabk kkkkkkk',
 music:'bbbbbb bwyygb .b..b. .kgik. bgyggb bxUUob bbbbbB',
 gauge:'.kkk. khwhk kwptk kltmk .kkk.',
 regulator:'.kkk.. khclkk khtjlk kllmkk .kgk..',
 projector:'.kkk.. khickk kltjmd kmmmgk .kkkk.',
 wrench:'k..k hlhk .lk. .lk. .mk. .dk. .kk.',
 cot:'kkkkkkkk khhllllk kmmhmmmk kllhlhmk kkkkkkkk kd....dk',
 ship:'...b... ..wbg.. .wwbgg. ...b... bggyggb .baaab. ..bbb..',
 towel:'kkkkkk kwhhlk klccck khhhlk klccck khhlmk .m.m.m',
 joint:'.bbb.. .beb.. bbgbbb beegab bbbbbb ..bg.. ..bb..',
 branch:'....Lv. ..f.vf. vL.bbb. .fbb... bb.....',
 chair:'bbbb.. beeb.. b..b.. beeb.. bggggb baaaab b...bb',
 plans:'kkkkkkk kccttjk ktihctk ktihctk ktiiitk kjtttjk kkkkkkk',
 rock:'..kk.. .klmk. khmmdk kmmddk .kkkk.',
 bundle:'..rr... .pprp.. kglphlk khhplmk krrprrk klmrdmk .kkkkk.',
 sword:'..k.. .khk. .khk. .klk. .klk. .klk. .kmk. kgygk ..b.. ..b.. ..g..',
 weapons:'..k..k. .khkklk .klkklk ..b.klk ..bkggg ..b..b. ..b..g.',
 shell:'..kkk. .kxxUk kxwuUk kxUUuk .kuuk. ..kk..',
 pack:'.kkkkk. kggyyok kggooak kbbgbbk kygggok kggooak kkkkkkk',
 flower:'..x.. .wpx. xpyxx .xpx. ..f.v ..ff. ..f..',
 boots:'kk.kk.. kb.kb.. ka.ka.. kyakyaa kkk.kkk',
 earpiece:'.kkk. khclk kltjk .kkmk ...dk ..kk.',
 lure:'..g. .yg. .op. .pk. ..k. kk..',
 hat:'..kkk.. .kygok. .kaaak. kgooook .kkkkk.'
};
const props={...icons,...drawings};
function bounds(name){
 if(!props[name])throw Error('Missing prop '+name);
 const rows=props[name].split(' ');
 return [Math.max(...rows.map(v=>v.length)),rows.length]
}
function draw(c,name,x,y){
 c.stamp(x,y,props[name],alloy)
}
module.exports={props,bounds,draw};
