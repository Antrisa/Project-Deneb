'use strict';
const {cel}=require('./ink.cjs');
// Five poses are stored at rest, then the two contacts and two passes.
// Each list follows a thigh from the waist to its ankle, one row at a time.
const side=[
 [[8,8,8,8,8,8,8],[6,6,6,6,6,6,6]],
 // A stride opens both legs from the hip. The front heel lands with its toe up
 // and the back toe pushes off. Between strides the feet meet in the stand.
 [[7,8,9,9,10,10,10],[5,5,4,3,3,2,1]],
 [[5,5,4,3,3,2,1],[7,8,9,9,10,10,10]],
 [[8,8,8,8,8,8,8],[6,6,6,6,6,6,6]],
 [[8,8,8,8,8,8,8],[6,6,6,6,6,6,6]],
 [[8,9,9,10,10,10,10],[6,6,6,6,5,5,4]],
 [[8,9,10,11,11,10,10],[6,7,7,6,5,4,4]],
 [[8,9,10,10,10,9,8],[6,6,7,7,6,6,6]],
 // Running: a longer reach with the back foot off the ground. Its passes are
 // the walking stand, so rows 10 and 11 read rows 3 and 4.
 [[7,9,10,10,11,11,11],[5,5,4,3,1]],
 [[5,5,4,3,1],[7,9,10,10,11,11,11]]
];
const colors=[
 ['b','a','q','j'],['b','a','j','y'],['D','V','J','u'],['D','B','E','H'],['b','z','g','Y']
];
function boot(view,far,step,worn){
 let c=colors[worn],q=cel();
 let rows=view===0?'021 121 000':view===1?'011 121 000':step==='toe'?'021 00120 ..000':step==='heel'?'02100 02120 0000':far?'021. 0121 0000':'021. 01210 00000';
 rows=rows.replaceAll('-','0');
 if(worn>0)rows=(worn===1?'232':worn===2?'132':worn===3?'231':'323')+rows.slice(3);
 return rows.replace(/[0123]/g,n=>c[far&&n>1?+n-1:+n])
}
function legs(d,style,r,worn=0,bootsOnly=false){
 if(r>=10)r-=7;
 const face=d<2?d:3, h=cel(),stride=r===1||r===2||r===8||r===9;
 const chunk=(track,far,mirror,action,side)=>{
  const p=cel();
  if(!bootsOnly){
   for(let i=0;i<track.length;i++){
    const x=track[i],y=22+i;
    let stitch=far?'k65k':i===0?'k56k':i<4?'k87k':'k76k';
    if(style===1&&i>0&&i<4)stitch=far?'k65k':['','k88k','k97k','k66k'][i];
    if(style===4&&i>=3)stitch=far?'ptnp':'psnp';
    if(style===5)stitch=i<4?'k87k':'kV5k';
    if(style===6)stitch=far?'k65k':i===4?'kE7k':i===5?'k65k':'k87k';
    if(style===7)stitch=far?'k65k':i===2?'kg7k':i===3?'k67k':'k87k';
    if(style===8)stitch=far?'k55k':i<=2?'k76k':i===4?'ku6k':'k65k';
    if(style===9&&i>=5)stitch=far?'k76k':'k98k';
    if(style===2&&i<4)stitch=far?'k75k':'k97k';
    if(style===3)stitch=far?'k55k':'k76k';
    p.stamp(x,y,stitch);
   }
  }
  const x=track.at(-1),y=21+track.length;
  if(side){
   if(r>=8&&action==='kick'){
    const [rim,shade,base,shine]=colors[worn],toe=far?shade:base;
    p.stamp(x,y,[rim+(worn?shine:toe)+rim,rim+shade+toe+rim,'.'+rim+toe+rim,'..'+rim+rim]);
   }else p.stamp(x,y,boot(face,far,action,worn));
  }else{
   // The foot that carries a stride is planted flat under its own hip.
   const planted=stride&&!far;
   if(!bootsOnly&&!planted){
    for(let j=25;j<=y;j++){
     const edge=track[j-22]+3;
     p.px(edge,j,'.');if(j<y)p.px(edge-1,j,'k');
    }
   }
   const [rim,shade,base,shine]=colors[worn];
   const lead=far?shade:base,cap=worn?shine:lead;
   if(r>=8&&far){
    const rows=d===0?[rim+lead+shade+rim,rim+base+shade+rim,'.'+rim+rim+rim]:['.'+rim+rim+rim,rim+shade+base+rim,rim+rim+rim+rim];
    p.stamp(x-1,y,rows);
   }else if(planted)p.stamp(x,y,[rim+lead+cap+rim,rim+shade+lead+rim,rim+rim+rim+rim]);
   else p.stamp(x-1,y,[
    '.'+rim+cap+rim,
    (far?'.':rim)+lead+shade+rim,
    (action==='kick'?'.':rim)+rim+rim+rim
   ])
  }
  if(mirror)p.flip();
  h.past(p)
 };
 if(face===3){
  let [near,far]=side[r];
  chunk(far,true,false,r===1?'toe':r===8?'kick':r===2||r===9?'heel':'stand',true);
  chunk(near,false,false,r===2?'toe':r===9?'kick':r===1||r===8?'heel':'stand',true);
 }else{
  // A walking contact lifts the free foot one pixel. The pass has both feet down.
  let foot=r===1||r===8?1:0;
  for(let j=0;j<2;j++){
   let raised=(r===1||r===2||r>=8)&&j!==foot;
   let n=raised?6:7;
   let xs=Array(n).fill(4);
   if(r>=8){
    if(raised)xs.length=5;
   }else if(r>=5){
    if(r!==7)xs=xs.map((x,i)=>i>=3?x-1:x);
    if(r===7)xs[3]=3;
   }

   chunk(xs,raised,!!j,raised?'kick':'stand',false);
  }
 }
 if(!bootsOnly){
  if(face===3)h.stamp(5,21,'kkkkkk k6766k .k76k');
  else h.stamp(4,21,'kkkkkkkk k676667k .778877.');
  if(face<2&&style===1&&r<5)h.stamp(4,23,'k877778k k966669k k67kk76k');
  if(face<2&&style===2&&r<5)h.stamp(4,23,'k778877k k876678k k86kk68k');
  if(style===5)h.stamp(face===3?4:3,22,face===3?'..k778k. .k87876k k878776k k676665k .kkkkkk':'..k7887k.. .k878787k. k87878787k k67676766k .kkkkkkkk');
 }
 return d===2?h.flip():h
}
module.exports={legs};
