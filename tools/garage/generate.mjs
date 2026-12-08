import {writeFileSync} from "node:fs";
function makeGarage(){
 const mats={yard:"#82776e",wall:"#d1c6b7",roof:"#737e89",fence:"#92999d",post:"#b0b4b4",gate:"#c9bfb1",header:"#a85c4c",floor:"#8b8178",drive:"#aaa29a"};
 const nodes=[],meshes=[],accessors=[],bufferViews=[],bytes=[],materials=[];
 const matIndices={};
 const lin=x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4;
 for(const [k,h] of Object.entries(mats)){matIndices[k]=materials.length;materials.push({name:k,pbrMetallicRoughness:{baseColorFactor:[1,3,5].map(i=>lin(parseInt(h.slice(i,i+2),16)/255)).concat(1),metallicFactor:0,roughnessFactor:.94}})}
 const add=(arr,type,target)=>{while(bytes.length%4)bytes.push(0);let off=bytes.length;let ab=new ArrayBuffer(arr.length*(type===5123?2:4)),d=new DataView(ab);for(let i=0;i<arr.length;i++){if(type===5123)d.setUint16(i*2,arr[i],true);else d.setFloat32(i*4,arr[i],true)}for(const b of new Uint8Array(ab))bytes.push(b);bufferViews.push({buffer:0,byteOffset:off,byteLength:ab.byteLength,target});return bufferViews.length-1};
 const sub=(a,b)=>a.map((v,i)=>v-b[i]);const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
 function part(name,mat,v,faces){
  const center=[0,1,2].map(j=>v.reduce((s,p)=>s+p[j],0)/v.length),pos=[],norm=[],uv=[],idx=[];
  for(let f of faces){let pts=f.map(i=>v[i]);let n=cross(sub(pts[1],pts[0]),sub(pts[2],pts[0]));let fc=[0,1,2].map(j=>pts.reduce((s,p)=>s+p[j],0)/pts.length);if(dot(n,sub(fc,center))<0){pts.reverse();n=n.map(x=>-x)}let len=Math.hypot(...n);if(len<1e-8)throw Error(name+" degenerate");n=n.map(x=>x/len);let start=pos.length/3;for(const p of pts){pos.push(...sub(p,center));norm.push(...n);uv.push(Math.abs(n[0])>.7?p[2]*.25:p[0]*.25,Math.abs(n[1])>.7?p[2]*.25:p[1]*.25)}for(let i=1;i<pts.length-1;i++)idx.push(start,start+i,start+i+1)}
  const acc=(arr,type,shape,count,target,extra={})=>{accessors.push({bufferView:add(arr,type,target),componentType:type,count,type:shape,...extra});return accessors.length-1};
  const bounds=[0,1,2].map(j=>pos.filter((_,i)=>i%3===j));
  let p=acc(pos,5126,"VEC3",pos.length/3,34962,{min:bounds.map(a=>Math.min(...a)),max:bounds.map(a=>Math.max(...a))});let n=acc(norm,5126,"VEC3",norm.length/3,34962),t=acc(uv,5126,"VEC2",uv.length/2,34962),i=acc(idx,5123,"SCALAR",idx.length,34963);
  meshes.push({name,primitives:[{attributes:{POSITION:p,NORMAL:n,TEXCOORD_0:t},indices:i,material:matIndices[mat]}]});nodes.push({name,mesh:meshes.length-1,translation:center});
 }
 function box(name,mat,x0,y0,z0,x1,y1,z1){part(name,mat,[[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0],[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]],[[0,1,2,3],[4,7,6,5],[0,4,5,1],[3,2,6,7],[0,3,7,4],[1,5,6,2]])}
 function prism(name,mat,outline,z0,z1){let v=[...outline.map(([x,y])=>[x,y,z0]),...outline.map(([x,y])=>[x,y,z1])],n=outline.length;part(name,mat,v,[[...outline.keys()],[...outline.keys()].map(i=>i+n).reverse(),...outline.map((_,i)=>[i,(i+1)%n,(i+1)%n+n,i+n])])}
 box("Yard","yard",-12.9,0,-20.9,12.9,.045,-.02);
 // Rectangular garage: real open bay, not a dark rectangle.
 let l=-12.0,rr=.1,b=-20.0,f=-12.4,h=3.65,th=.32,dl=-8.0,dr=-2.8,dh=2.95,mid=(l+rr)/2;
 box("Garage_Floor","floor",l,.045,b,rr,.085,f);
 box("Garage_Left","wall",l,.085,b,l+th,h,f);
 box("Garage_Right","wall",rr-th,.085,b,rr,h,f);
 box("Garage_Back","wall",l+th,.085,b,rr-th,h,b+th);
 box("Garage_Front_Left","wall",l+th,.085,f-th,dl,h,f);
 box("Garage_Front_Right","wall",dr,.085,f-th,rr-th,h,f);
 box("Garage_Lintel","wall",dl,dh,f-th,dr,h,f);
 prism("Garage_Gable_Front","wall",[[l,h],[rr,h],[mid,5.25]],f-th,f);
 prism("Garage_Gable_Back","wall",[[l,h],[rr,h],[mid,5.25]],b,b+th);
 prism("Roof_Left","roof",[[l-.42,h-.09],[mid,5.29],[mid,5.51],[l-.42,h+.13]],b-.36,f+.42);
 prism("Roof_Right","roof",[[mid,5.29],[rr+.42,h-.09],[rr+.42,h+.13],[mid,5.51]],b-.36,f+.42);
 box("Chimney_Base","post",-9.9,4.31,-18.3,-8.7,4.85,-17.1);
 box("Chimney","wall",-9.68,4.75,-18.08,-8.92,6.65,-17.32);
 // Fencing. Entrance opening 5.5 m, off-center to the right.
 function fence(prefix,a,b,n,axis,fixed){
  let span=(b-a)/n;for(let i=0;i<n;i++){let p=a+i*span+.11,q=a+(i+1)*span-.11;
   if(axis==="x")box(prefix+"_Panel_"+i,"fence",p,.05,fixed-.075,q,2.0,fixed+.075);
   else box(prefix+"_Panel_"+i,"fence",fixed-.075,.05,p,fixed+.075,2.0,q);
  }
  for(let i=0;i<=n;i++){let p=a+i*span;if(axis==="x")box(prefix+"_Post_"+i,"post",p-.12,.04,fixed-.12,p+.12,2.2,fixed+.12);else box(prefix+"_Post_"+i,"post",fixed-.12,.04,p-.12,fixed+.12,2.2,p+.12)}
 }
 fence("Back",-13,13,10,"x",-21);fence("Left",-21,0,7,"z",-13);fence("Right",-21,0,7,"z",13);
 const g0=2.75,g1=8.25;
 fence("FrontL",-13,g0-.38,6,"x",0);fence("FrontR",g1+.38,13,2,"x",0);
 box("Gate_Left","gate",g0-.72,.04,-.36,g0,3.55,.36);box("Gate_Right","gate",g1,.04,-.36,g1+.72,3.55,.36);
 box("Gate_Left_Cap","wall",g0-.84,3.55,-.48,g0+.12,3.73,.48);box("Gate_Right_Cap","wall",g1-.12,3.55,-.48,g1+.84,3.73,.48);
 box("Gate_Header","header",g0,2.99,-.22,g1,3.55,.22);
 // Driveway joins the EXISTING street; no duplicate road or curb segment.
 part("Driveway","drive",[[g0,.01,0],[g1,.01,0],[g1,.01,3],[g0,.01,3],[g0,.14,0],[g1,.14,0],[g1,.075,3],[g0,.075,3]],[[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]]);
 while(bytes.length%4)bytes.push(0);
 const chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";let encoded="";for(let i=0;i<bytes.length;i+=3){let x=(bytes[i]<<16)|((bytes[i+1]||0)<<8)|(bytes[i+2]||0);encoded+=chars[(x>>18)&63]+chars[(x>>12)&63]+(i+1<bytes.length?chars[(x>>6)&63]:"=")+(i+2<bytes.length?chars[x&63]:"=")}
 return {asset:{version:"2.0",generator:"GrandAutoLife editable blockout geometry v1"},scene:0,scenes:[{name:"GarageBlockout",nodes:nodes.map((_,i)=>i)}],nodes,meshes,materials,accessors,bufferViews,buffers:[{byteLength:bytes.length,uri:"data:application/octet-stream;base64,"+encoded}]};
}
writeFileSync(process.argv[2] || "GodotProject/world/garage/garage.gltf",JSON.stringify(makeGarage()));
