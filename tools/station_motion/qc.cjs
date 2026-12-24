const {W,H,P,roster}=require('./pixel.cjs'),{BEATS,walk}=require('./gait.cjs');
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
 let n=0,errors={};
 function fail(t,a,d,k,why){let group=errors[t]??={};(group[a.id]??=[]).push([d,k,...why].join('/'))}
 for(const a of roster())for(const haul of a.actor==='stu'?[false,true]:[false])for(let d=0;d<4;d++){
  for(let k=0;k<BEATS.length;k++){
   let c=walk(a,d,k,haul);n++;
   let parts=size(c);
   if(parts.length>1)fail('split',a,d,k,parts[1]);
   for(const p of size(c,true).slice(1))if(p[0]===1)fail('hole',a,d,k,p);
   // Row 30 is the ground line. A planted foot reaches it and never passes it.
   if(!c.rgba.subarray((30+P)*W,(31+P)*W).some(Boolean))fail('raised',a,d,k,[]);
   if(c.rgba.subarray((31+P)*W).some(Boolean))fail('below ground',a,d,k,[]);
  }
 }
 for(let [type,rows] of Object.entries(errors)){
  console.log(type,Object.keys(rows).length,Object.keys(rows).join(' '));
  for(const [name,info] of Object.entries(rows).slice(0,4))console.log(name,info.length,info.slice(0,9))
 }
 console.log(n,'gait keys');if(Object.keys(errors).length)process.exitCode=1;
}
module.exports={size,review};if(require.main===module)review();
