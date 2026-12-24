'use strict';
// Small props use a shared outline, cool metals and warm, directional light.
const alloy={k:'#281d35',d:'#464060',m:'#716587',l:'#a49fbc',h:'#d6e3ec',w:'#fff7d6',
 b:'#603141',a:'#a65139',o:'#e38040',g:'#ffb855',y:'#ffe890',p:'#ef5260',r:'#932442',
 j:'#205269',t:'#358599',c:'#69dace',i:'#b6fff0',f:'#33705d',v:'#7bbe5e',L:'#d7ec8a',
 u:'#3b315b',U:'#865eaa',x:'#df9dce',B:'#b58566',e:'#f2c89b',s:'#ffd39f'};
const icons={
 mug:'kkkkk. khhlkk khllmk klmlkk .kkk..',
 cup:'kkkkk. kwggkk koggdk kgoakk .kkk..',
 glass:'kkk kwh kct ktt .k. kkk',
 bowl:'..p.gg.. .vywogp. khwwllmk .ktcttk. ..kjjk..',
 tray:'kwwgppvwwk .khhhllmk. ..kdddmk..',
 bun:'.aaa.. awgyga agggga bvrrvb .oooo. .bbbb.',
 book:'bBBbBBb bwBeBwb beBeBeb bwwbweb boabaab bbbbbbb',
 slate:'.kkkkkk. khlllmdk kljccijk kljtttjk kljcctjk kdmmmggk .kkkkkk.',
 rocket:'...k... ..kwk.. ..khk.. ..kck.. .kpppk. .khlhk. .rkgkr.',
 package:'kkkkkkkk kawgggok kooyyoak kbaggaak kooggoak kkaaaakk',
 ledger:'kkkkkk. kbgggbk kwwwewk kBeBewk kwwwewk kBBeBek .bbbbk.',
 envelope:'.bbbbb. bwwwwwb bwBwewb beBeBeb .bbbbb.',
 map:'aa..ab. awbaewb aegeiwb aewtffb awccweb abweeba ..bb..a',
 board:'kkggkk khwwlk klttlk khjjlk khwwlk kdggdk .kkkk.',
 lens:'.kkkk. klhhmk khicck khcttk .kkkj. ...jk. ....jk',
 goggles:'.kk.kk. kchkhck kttkttk .kk.kk.',
 hammer:'kkkkk. khhhmk kmlmdk .kbkk. ..a... ..a... ..k...',
 spanner:'k..k klhk .lk. .mk. kd..',
 bell:'..y.. .kbk. kyggk kgook kdddk',
 suitcase:'.kkkk.. .k..k.. kkkkkkk kggooak koggaok koggoak kbosabk kkkkkkk .k...k.',
 can:'.kk... k..kk. ktctkk ktttj. kjjjk.',
 leaf:'...Lv. .f.vf. Lvff.. .ffLvv ..f.ff',
 blossom:'.xp. pyyx xyp. .f..',
 pot:'kkkkkk kyggak kbooak .baab.',
 ray:'.kkkk. kllhlk kcttdk kkjkk. .dk...',
 shield:'.kkk. kglhg kgmtg kgggg .kgk. ..k..',
 spool:'kkkkk kygok kxuxk kxxuk kygok kkkkk',
 slim:'.kk. khhk kclk kdek krpk klhk .kk.',
 crate:'kkkkkkk kgBBBak koogaak kgaagog koaggak kgoaagk kkkkkkk',
 cloth:'hhwwhl llhhhm .mlml.',
 gem:'.icc. icwct chict .ctt. ..j..',
 ball:'.rrr. rpyrk ryyok kporr .kkk.',
 twinkle:'.w. wyw .w.',
 bread:'..bbbbb.. .byggyob. bgygoygob .aaaaaab.',
 pawn:'.ww. .wl. .hh. khhk',
 potpan:'..g..vp. kgwoyyyk kllmmmdk .kddmdk.',
 fish:'...hh..j .kccctjt gciwcctj .jttttjt ...jj..j',
};
function icon(c,name,x,y,custom={}){
 let def=icons[name];
 if(!def)throw Error(name);
 return c.stamp(x,y,def,{...alloy,...custom})
}
function spark(c,x,y,bright=false){
 if(bright)icon(c,'twinkle',x-1,y-1);
 else c.dot(x,y,alloy.y)
}
function steam(c,x,y,k){
 const q=k%3;
 c.dot(x+q%2,y-q,alloy.h).dot(x+1-q%2,y-q-1,alloy.w);
 if(k===2||k===5)c.dot(x-1,y-4,alloy.h)
}
module.exports={alloy,icon,spark,steam,icons};
