import {readFileSync,writeFileSync} from "node:fs";
function buildRoutes(D){
 const [W,H]=D.reference_px,S=D.pixels_per_metre,si=Math.sin(D.camera_pitch_deg*Math.PI/180),world=p=>[(p[0]-W/2)/S,(p[1]-H/2)/(S*si)];
 const plus=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]),mul=(a,k)=>a.map(v=>v*k),dist=(a,b)=>Math.hypot(...sub(a,b)),unit=a=>mul(a,1/(Math.hypot(...a)||1)),mix=(a,b,t)=>plus(mul(a,1-t),mul(b,t));
 function catmull(points){const out=[];for(let i=0;i<points.length-1;i++){let a=points[Math.max(0,i-1)],b=points[i],c=points[i+1],d=points[Math.min(points.length-1,i+2)],n=Math.max(3,Math.ceil(dist(b,c)/.55));for(let k=0;k<n;k++){let t=k/n;out.push(b.map((v,j)=>.5*(2*v+(-a[j]+c[j])*t+(2*a[j]-5*v+4*c[j]-d[j])*t*t+(-a[j]+3*v-3*c[j]+d[j])*t*t*t)))} }return out.concat([points.at(-1)])}
 const roads=D.roads.map(([a,b,k,ps])=>({a,b,p:catmull([world(D.nodes[a]),...ps.map(world),world(D.nodes[b])])}));
 function lengths(p){let c=[0];for(let i=1;i<p.length;i++)c.push(c.at(-1)+dist(p[i],p[i-1]));return c}
 function sample(p,c,s){s=Math.max(0,Math.min(c.at(-1),s));let i=1;while(i<c.length-1&&c[i]<s)i++;return mix(p[i-1],p[i],(s-c[i-1])/(c[i]-c[i-1]||1))}
 const routes=[{name:"west",nodes:["west_a","west_mid","west_bottom","west_cross","west_b"],cars:5,speed:7.5},{name:"east",nodes:["east_entry","east_lower_left","east_lower_join","east_right","east_upper_right","east_top","east_upper_left"],cars:7,speed:8}];
 const segments=roads.flatMap(r=>r.p.slice(1).map((b,i)=>[r.p[i],b]));
 function near(p){let min=Infinity;for(let [a,b] of segments){let ab=sub(b,a),ap=sub(p,a),t=Math.max(0,Math.min(1,(ap[0]*ab[0]+ap[1]*ab[1])/(ab[0]**2+ab[1]**2||1)));min=Math.min(min,dist(p,plus(a,mul(ab,t))))}return min}
 let report=[];
 for(let route of routes){
  const edges=route.nodes.map((a,i)=>{let b=route.nodes[(i+1)%route.nodes.length],r=roads.find(x=>x.a===a&&x.b===b)||roads.find(x=>x.a===b&&x.b===a);if(!r)throw Error(a+" "+b);let p=r.a===a?r.p:r.p.slice().reverse(),c=lengths(p);return {p,c,len:c.at(-1)}});
  let center=[];
  for(let i=0;i<edges.length;i++){
    let e=edges[i],n=edges[(i+1)%edges.length],trim=Math.min(3.1,e.len/4),nt=Math.min(3.1,n.len/4);
    let start=sample(e.p,e.c,trim),end=sample(e.p,e.c,e.len-trim);
    center.push(start);for(let s=trim+.35;s<e.len-trim;s+=.35)center.push(sample(e.p,e.c,s));center.push(end);
    let next=sample(n.p,n.c,nt),vertex=e.p.at(-1);
    for(let j=1;j<=15;j++){let t=j/16;center.push(plus(plus(mul(end,(1-t)**2),mul(vertex,2*t*(1-t))),mul(next,t*t)))}
  }
  let lane=center.map((p,i)=>{let dir=unit(sub(center[(i+1)%center.length],center[(i+center.length-1)%center.length]));return plus(p,mul([-dir[1],dir[0]],1.65))});
  for(let iter=0;iter<2;iter++)lane=lane.map((p,i)=>plus(mul(p,.5),plus(mul(lane[(i+1)%lane.length],.25),mul(lane[(i+lane.length-1)%lane.length],.25))));
  const c=lengths(lane.concat([lane[0]]));let full=lane.concat([lane[0]]),len=c.at(-1),N=Math.ceil(len/.4),points=[];for(let i=0;i<N;i++)points.push(sample(full,c,len*i/N)); 
  let worst=0,centerWorst=0;for(let i=0;i<points.length;i++){let p=points[i],dir=unit(sub(points[(i+2)%N],points[(i+N-2)%N])),side=[-dir[1],dir[0]];centerWorst=Math.max(centerWorst,near(p));for(let f of [-2.1,0,2.1])for(let s of [-.9,.9])worst=Math.max(worst,near(plus(p,plus(mul(dir,f),mul(side,s)))))}
  if(worst>D.lane_width_m-.3)throw Error("Vehicle footprint outside road");
  report.push({name:route.name,len,points:N,centerWorst,worst,spacing:len/route.cars});
  route.points=points.map(p=>p.map(x=>Math.round(x*10000)/10000));
 }
 return {version:1,lane_offset_m:1.65,car_length_m:4.2,car_width_m:1.8,routes,report};
}
const d=JSON.parse(readFileSync(process.argv[2]||"GodotProject/world/layout.json","utf8"));const out=buildRoutes(d);writeFileSync(process.argv[3]||"GodotProject/world/traffic/routes.json",JSON.stringify(out));console.log(JSON.stringify(out.report));
