const {W,H,P,roster}=require('./pixel.cjs'),{walk,span}=require('./gait.cjs');
function size(c,inner=false,diagonal=false){
 const r=c.rgba,seen=new Uint8Array(W*H),parts=[];
 for(let i=0;i<r.length;i++){
  if(seen[i]||!!r[i]===inner)continue;
  let stack=[i],count=0;seen[i]=1;
  while(stack.length){
   const p=stack.pop();count++;
   let x=p%W;
   const next=[p+W,p-W];
   if(x){next.push(p-1);if(diagonal)next.push(p-W-1,p+W-1)}
   if(x<W-1){next.push(p+1);if(diagonal)next.push(p-W+1,p+W+1)}
   for(const k of next)if(k>=0&&k<r.length&&!seen[k]&&!!r[k]!==inner){seen[k]=1;stack.push(k)}
  }
  parts.push([count,i%W-P,Math.floor(i/W)-P])
 }
 return parts.sort((a,b)=>b[0]-a[0])
}
function review(){
 let n=0,errors={},pins=0,contacts=0;
 function fail(t,a,d,k,why){let group=errors[t]??={};(group[a.id]??=[]).push([d,k,...why].join('/'))}
 for(const a of roster())for(const haul of a.actor==='stu'?[false,true]:[false])for(let d=0;d<4;d++){
  let prev;
  for(let k=0;k<span(a,d)*2;k++){
   let c=walk(a,d,k,haul);n++;
   if(c.pins.length!==(a.bug?2:1))fail('absent support',a,d,k,[]);
   for(const pin of c.pins){
    pins++;
    if(!c.at(pin.x,pin.y))fail('empty toe',a,d,k,[pin.x,pin.y]);
    const other=prev?.pins.find(p=>p.foot===pin.foot);
    if(other){
     contacts++;
     if(pin.x+[0,0,-1,1][d]!==other.x||pin.y+[1,-1,0,0][d]!==other.y)fail('moved toe',a,d,k,[pin.x,pin.y]);
    }
   }
   prev=c;
   let parts=size(c);
   if(parts.length>1)fail('split',a,d,k,parts[1]);
   for(const p of size(c,true).slice(1))if(p[0]===1)fail('hole',a,d,k,p);
   if(!c.rgba.subarray((29+P)*W).some(Boolean))fail('raised',a,d,k,[]);
  }
 }
 for(let [type,rows] of Object.entries(errors)){
  console.log(type,Object.keys(rows).length,Object.keys(rows).join(' '));
  for(const [name,info] of Object.entries(rows).slice(0,4))console.log(name,info.length,info.slice(0,9))
 }
 console.log(n,'gait keys,',pins,'pins',contacts,'contact intervals');if(Object.keys(errors).length)process.exitCode=1;
}
module.exports={size,review};if(require.main===module)review();
