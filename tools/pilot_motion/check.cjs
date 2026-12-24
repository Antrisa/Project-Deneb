'use strict';
const {cel}=require('./ink.cjs');
const {runningTop}=require('./run.cjs');
const {walkTop}=require('./arms.cjs');
const {face,hair}=require('./head.cjs');
const {legs}=require('./legs.cjs');
const {gear,wornHair}=require('./gear.cjs');
const {action,offset,grips}=require('./action.cjs');
const {extra}=require('./rest.cjs');
function raster(c){
 const out=new Uint16Array(32);
 for(let y=0;y<32;y++)for(let x=0;x<16;x++)if(c.at(x,y)!=='.')out[y]|=1<<x;
 return out
}
const bits=new Uint16Array(32),seen=new Uint16Array(32);
function solid(a,b,c,d){
 seen.fill(0);let i=0;
 for(;i<32;i++)bits[i]=a[i]|b[i]|c[i]|d[i];
 let y=0;while(y<32&&!bits[y])y++;
 if(y===32)return -1;
 let reach=seen[y]=bits[y]&-bits[y];
 for(let step=0;step<4;step++){
  for(let j=0;j<32;j++){
   const row=step%2?31-j:j,want=bits[row];
   if(!want){reach=0;continue}
   let value=(reach|(reach<<1)|(reach>>1)|seen[row])&want;
   if(value!==want&&value!==0)for(;;){
    let next=(value|(value<<1)|(value>>1))&want;
    if(next===value)break;
    value=next
   }
   reach=seen[row]=value
  }
  let all=true;
  for(let j=0;j<32;j++)if(seen[j]!==bits[j]){all=false;break}
  if(all)return 0
 }
 for(let j=0;j<32;j++)if(seen[j]!==bits[j])return j+1;
}
let failures={},checked=0;
function fail(tag,who){
 let item=failures[tag]??={n:0,first:who};
 item.n++
}
function inspect(){
 for(let d=0;d<4;d++)for(let i=0;i<29;i++){
  let walk=i<5,run=i>=25,r=walk?i:run?i-24:i-5;
  let [x,y]=r<5?[0,Number([1,2].includes(r))]:offset(r,d);
  let step=r<5?r:0;
  let stance=run?r+7:r<5?r:r===12?7:[7,10,11].includes(r)?6:[5,6,9,14,15,16].includes(r)?5:0;
  let base=face(d).copy(x,y),head=raster(base),hairstyles=[];
  for(let hairId=0;hairId<14;hairId++)for(let hat of [null,0,1,2,3,4,5]){
   let h=wornHair(hair(d,hairId,step),d,{hat:hat===5?null:hat,scarf:hat===5},0).copy(x,y);
   let record=[hairId,d,hat,i];
   if(d!==1)for(let u of (d===0?[5,6,9,10]:d===2?[4,5]:[10,11]))for(let v of [11,12]){
    if(h.at(u+x,v+y)!=='.')fail('covered eye '+[hairId,d,hat],record)
   }
   hairstyles.push([hairId,hat,raster(h)])
  }
  let pants=[],tops=[];
  for(let j=0;j<10;j++){
   let leg=legs(d,j,stance);
   if(leg.p.slice(30*16,31*16).every(c=>c==='.'))fail('airborne',[d,i,j]);
   pants.push(raster(leg));
   let item=run?{body:runningTop(d,j,r)}:walk?{body:walkTop(d,j,r)}:action(d,j,r);
   if(d!==1){
    const visible=base.copy().past(item.body);
    for(let u of (d===0?[5,6,9,10]:d===2?[4,5]:[10,11]))for(let v of [11,12]){
     if(visible.at(u+x,v+y)!==base.at(u+x,v+y))fail('sleeve over eye '+[d,i],[d,i,j])
    }
   }
   if(!walk&&r>=5&&d!==1&&r!==13){
    let [gx,gy]=grips[r-5][Math.min(d,2)];
    if(d===2)gx=15-gx;
    if(!'pntsf'.includes(item.mask.at(gx,gy)))fail('missing grip '+[d,r],[d,r,j])
   }
   tops.push(raster(item.body))
  }
  for(let [hairId,hat,h] of hairstyles)
   for(let t=0;t<10;t++)for(let l=0;l<10;l++){
    let row=solid(head,h,tops[t],pants[l]);checked++;
    if(row)fail('split '+[d,i,row],[d,i,row,hairId,hat,t,l])
   }
 }
}
inspect();
console.log('Combinations:',checked,'problem types:',Object.keys(failures).length);
console.log(Object.entries(failures).slice(0,20).map(([tag,v])=>tag+' x'+v.n+' first '+v.first).join('\n'));
if(Object.keys(failures).length)process.exitCode=1;
