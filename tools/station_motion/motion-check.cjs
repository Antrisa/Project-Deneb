'use strict';
const {roster}=require('./pixel.cjs'),{size}=require('./qc.cjs'),{pose}=require('./acts.cjs');
const eyes=require('./eyes.json'),types=process.argv.slice(2);
const results={};let n=0;
const {alloy}=require('./props.cjs'),{rgba}=require('./pixel.cjs');
const white=names=>[...names].map(n=>rgba(alloy[n]));
const effects={idle:white('wy'),drink:white('wh'),cook:white('whgyov'),mix:white('wh'),garden:white('ict'),tend:white('ict'),weld:white('wyig'),bell:white('wy'),beckon:white('wy'),darts:white('wy')};
const faces=new Map();
function log(kind,id,action,key){
 let state=results[kind]??={};
 let group=state[action]??={};
 let val=(group[id]??=[]);val.push(key)
}
function test(a,move,sit,d,k){
 let c;let label=move+(sit?'*':'');
 try {c=pose(a,move,d,k,sit)} catch(e){log('error',a.id,label,d+'.'+k+' '+e.message);return}
 n++;
 let where=d+'.'+k;
 let pieces=size(c),holes=size(c,true);
 const key=a.id+':'+d;
 for(let p of pieces.slice(1)){
  const [area,x,y]=p;
  // Steam, droplets, tossed ingredients, bell notes and sparks only.
  if(area<=(['idle','darts','beckon'].includes(move)?5:2)&&effects[move]?.includes(c.at(x,y)))continue;
  log('part',a.id,label,where+' '+p.join(','));
 }
 for(let [area,x,y] of holes.slice(1))if(area===1)log('gap',a.id,label,where+' '+x+','+y);
 if(d!==1&&move!=='sleep'){
  const raw=a.keys[d][0].Head,[y,...xs]=eyes[a.actor][d>=2?1:0];
  const region=xs.map(x=>d===2?15-x:x);
  const lift=move==='idle'?(k===1||k===3?1:0):0;
  if(!faces.has(key))faces.set(key,[0,1,2,3].map(i=>pose(a,'idle',d,i)));
  if(!faces.get(key).some(head=>region.every(x=>[y-1,y,y+1].every(row=>c.at(x,row)===head.at(x,row)))))log('covered eye',a.id,label,where);
  if((move==='idle'&&k<4)||(move==='eat'&&k===3)){
   const blink=k===2||k===3;
   for(let x of region){
    if(blink&&c.at(x,y+1-lift)!==a.pal.k)log('blink',a.id,label,where+' '+x+','+y);
    if(!blink&&c.at(x,y-lift)!==a.pal[raw[y-raw[0]+1][x]])log('eyes',a.id,label,where+' '+x+','+y)
   }
  }
 }
}
for(let a of roster())for(let act of types.length?types:require('./motions.cjs').activities(a))for(let sit of [false,true])for(let d of [0,1,2,3])for(let k=0;k<6;k++)test(a,act,sit,d,k);
if(process.env.REPORT)require('node:fs').writeFileSync(process.env.REPORT,JSON.stringify(results));
if(Object.keys(results).length)process.exitCode=1;
for(let [kind,errors] of Object.entries(results)){
 console.log(kind,Object.entries(errors).map(([action,by])=>action+':'+Object.keys(by).length).join(' '));
 for(let [name,by] of Object.entries(errors).filter(([n])=>!n.endsWith('*')).slice(0,10)){
  console.log(name,Object.entries(by).slice(0,3).map(([id,c])=>[id,c.length,c.slice(0,2)].join(' ')).join(' / '))
 }
}
console.log(n,'poses checked');
