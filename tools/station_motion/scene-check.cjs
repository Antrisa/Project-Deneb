'use strict';
// node tools/station_motion/scene-check.cjs
const {roster,W,P,rgba}=require('./pixel.cjs'),{size}=require('./qc.cjs');
const {pose}=require('./acts.cjs'),{walk}=require('./gait.cjs');
const {catalog}=require('./scene_catalog.cjs'),{scenePose}=require('./scene_poses.cjs');
const {alloy}=require('./props.cjs'),eyes=require('./eyes.json');
const errors={},counts={looks:0,keys:0,walk:0};
function issue(name,a,recipe,d,k,detail=''){
 const id=[a.id,recipe,d,k,detail].join(' ');
 (errors[name]??=[]).push(id)
}
for(const a of roster()){
 if(a.actor.startsWith('guest_'))continue;
 counts.looks++;
 const {cues,carry}=catalog(a);
 const run=new Set(carry.map(n=>cues[n]));
 for(let d=0;d<4;d++){
  const heads=[0,1,2,3].map(i=>pose(a,'idle',d,i));
  const [eye,...xs]=eyes[a.actor][Number(d>=2)];
  const region=xs.map(x=>d===2?15-x:x);
  for(const recipe of new Set(Object.values(cues))){
   for(const mode of run.has(recipe)?[0,1,2]:[0,1]){
    const moving=mode===2;
    for(let k=0;k<(moving?4:6);k++){
     let c=scenePose(a,recipe,d,k,mode===1,moving);
     counts.keys++;
     if(moving){
      counts.walk++;
      if(!c.rgba.subarray((30+P)*W,(31+P)*W).some(Boolean)||c.rgba.subarray((31+P)*W).some(Boolean))
       issue('feet',a,recipe,d,k)
     }
     for(const [area,x,y] of size(c).slice(1)){
      const ink=c.at(x,y);
      if(area<=2&&/(teapot|mug|cocoa)/.test(recipe)&&[rgba(alloy.h),rgba(alloy.w)].includes(ink))continue;
      if(area<=2&&/^(wet|surface|hat|lift hat)/.test(recipe)&&[alloy.i,alloy.c,alloy.t].map(rgba).includes(ink))continue;
      issue('split',a,recipe,d,k,[area,x,y])
     }
     for(const [area,x,y] of size(c,true).slice(1))if(area===1)issue('hole',a,recipe,d,k,[x,y]);
     if(a.actor==='zaas'&&/^(wet|surface|hat|lift hat)/.test(recipe)){
      const brim=c.rgba.subarray(P*W,(10+P)*W).includes(a.pal.m);
      if(brim!==(recipe==='hat'&&k>=3))issue('lost hat',a,recipe,d,k)
     }
     if(d===1)continue;
     const ref=moving?[walk(a,d,k)]:heads;
     if(!ref.some(head=>region.every(x=>[eye-1,eye,eye+1].every(y=>c.at(x,y)===head.at(x,y)))))
      issue('eyes',a,recipe,d,k)
    }
   }
  }
 }
}
if(process.env.REPORT)require('node:fs').writeFileSync(process.env.REPORT,JSON.stringify(errors));
console.log(counts);
for(const [rule,problems] of Object.entries(errors)){
 console.error(rule,problems.length,problems.slice(0,4),[...new Set(problems.map(p=>p.split(' ')[1]))].join(' '));
 process.exitCode=1
}
