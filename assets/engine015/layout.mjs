// GrandAutoLife 015 — authored reference-space layout and simulation.
export const REF={w:1254,h:706,cx:627,cy:370,pixels:16,elevation:40*Math.PI/180};
const C=Math.SQRT1_2,S=Math.sin(REF.elevation);
export function world(px,py){const u=(px-REF.cx)/REF.pixels,v=(py-REF.cy)/REF.pixels;return {x:(u+v/S)*C,z:(-u+v/S)*C};}
export function project(x,z,y=0){return {x:REF.cx+REF.pixels*C*(x-z),y:REF.cy+REF.pixels*(S*C*(x+z)-Math.cos(REF.elevation)*y)};}
export const layout={
 coast:[[ -220,508],[-40,527],[100,552],[260,581],[430,611],[620,642],[790,650],[980,620],[1130,584],[1320,535],[1500,480]],
 roads:[
 {id:'highway',width:5.4,points:[[-85,-50],[150,-10],[237,22],[286,42],[270,67],[275,94],[366,133],[530,174],[712,220],[875,269],[1050,320],[1240,381],[1430,431]]},
 {id:'east-hill',width:4.7,points:[[900,72],[1000,76],[1125,91],[1195,133],[1180,175],[1130,208],[1105,255],[1090,304],[1090,340]]},
 {id:'yard-approach',width:4.7,points:[[823,252],[888,280],[925,321],[897,353],[820,395],[743,454],[680,509],[628,565]]},
 {id:'coastal-loop',width:4.6,points:[[-120,486],[16,492],[130,519],[300,543],[456,568],[623,579],[787,596],[930,594],[994,566],[985,533],[913,497],[815,465],[726,429],[630,396],[560,386]]},
 {id:'market-road',width:4.6,points:[[1430,485],[1250,473],[1120,454],[1030,425],[1000,391],[1030,357],[1050,320]]}
 ],
 yard:[[0,316],[253,407],[522,379],[550,378],[659,349],[692,343],[774,310],[777,233],[616,191],[339,139],[120,143],[-40,206]],
 gate:[[535,377],[657,349]], workshop:{p:[130,242],w:12.4,d:7.8,rotation:0},
 crane:{p:[394,237]},container:{p:[659,264]},rack:{p:[527,248]},car:{p:[405,312]},dog:{p:[182,286]},hero:{p:[325,332]},notice:{p:[1050,475]},
 piles:[{id:'engine',p:[460,340],part:'Двигатель'},{id:'wheels',p:[280,381],part:'Колёса'},{id:'seat',p:[307,308],part:'Сиденье'},{id:'radiator',p:[377,343],part:'Радиатор'},{id:'doors',p:[221,370],part:'Двери'},{id:'hood',p:[573,290],part:'Капот'}],
 trees:[[22,396],[48,455],[166,469],[241,512],[429,474],[476,541],[787,374],[1007,408],[1128,413],[1200,239],[895,173],[340,90],[148,62],[38,125]],
 rocks:[[40,473],[92,486],[194,468],[459,508],[792,548],[1164,480],[1008,125]]
};
export const PARTS=layout.piles.map(p=>p.id);
export const initial=()=>({installed:[],held:null,temperature:25,damage:0});
export function normalize(v){const installed=Array.isArray(v?.installed)?[...new Set(v.installed.filter(x=>PARTS.includes(x)))]:[];return {installed,held:PARTS.includes(v?.held)&&!installed.includes(v.held)?v.held:null,temperature:Number.isFinite(v?.temperature)?Math.max(20,Math.min(150,v.temperature)):25,damage:Number.isFinite(v?.damage)?Math.max(0,Math.min(100,v.damage)):0};}
export function take(s,id){if(!PARTS.includes(id)||s.held||s.installed.includes(id))return false;s.held=id;return true;}
export function install(s){if(!s.held)return false;s.installed.push(s.held);s.held=null;return true;}
export function drivable(s){return ['engine','wheels','seat'].every(p=>s.installed.includes(p))&&s.damage<100;}
export function vehicleStep(v,s,dt,throttle,steer){dt=Math.min(.05,Math.max(0,dt));const power=drivable(s)?Math.max(-1,Math.min(1,throttle)):0;v.speed+=(power*3.1-v.speed*(power? .48:1.75))*dt;v.speed=Math.max(-2.2,Math.min(8.5,v.speed));v.steer+=(Math.max(-.55,Math.min(.55,steer*.55))-v.steer)*Math.min(1,dt*7);v.heading+=v.speed/2.42*Math.tan(v.steer)*dt;v.x+=Math.sin(v.heading)*v.speed*dt;v.z+=Math.cos(v.heading)*v.speed*dt;v.spin+=v.speed*dt/.31;const running=Math.abs(power)>.1;s.temperature=Math.max(25,Math.min(150,s.temperature+dt*(running?(s.installed.includes('radiator')?1.1:13.5):-.8)-(s.installed.includes('radiator')?Math.max(0,s.temperature-84)*dt*.25:0)));if(s.temperature>115)s.damage=Math.min(100,s.damage+dt*(s.temperature-115)*.22);return v;}
export function route(start,end,blocked){const step=.65,min=-45,max=45,N=Math.ceil((max-min)/step)+1,idx=(x,z)=>Math.round((z-min)/step)*N+Math.round((x-min)/step),pt=i=>({x:min+(i%N)*step,z:min+Math.floor(i/N)*step});const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z),clear=(a,b)=>{let n=Math.max(1,Math.ceil(dist(a,b)/.19));for(let i=0;i<=n;i++)if(blocked(a.x+(b.x-a.x)*i/n,a.z+(b.z-a.z)*i/n))return false;return true;};if(!blocked(end.x,end.z)&&clear(start,end))return [end];const near=(p,from)=>{let k=-1,d=Infinity;const i=idx(p.x,p.z);for(let dz=-6;dz<=6;dz++)for(let dx=-6;dx<=6;dx++){let j=i+dz*N+dx;if(j<0||j>=N*N)continue;const q=pt(j),dd=dist(q,p);if(dd<d&&!blocked(q.x,q.z)&&(!from||clear(from,q))){d=dd;k=j;}}return k;};const a=near(start,start),b=near(end);if(a<0||b<0)return [];const g=new Float64Array(N*N).fill(Infinity),prev=new Int32Array(N*N).fill(-1),seen=new Uint8Array(N*N);let open=[a],best=a;g[a]=0;while(open.length){open.sort((i,j)=>g[j]+dist(pt(j),end)-g[i]-dist(pt(i),end));const i=open.pop();if(seen[i])continue;if(dist(pt(i),end)<dist(pt(best),end))best=i;if(i===b){best=i;break;}seen[i]=1;for(const [dx,dz] of [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]){const x=i%N+dx,z=Math.floor(i/N)+dz,j=z*N+x;if(x<0||x>=N||z<0||z>=N||seen[j]||!clear(pt(i),pt(j)))continue;const cost=g[i]+Math.hypot(dx,dz)*step;if(cost<g[j]){g[j]=cost;prev[j]=i;open.push(j);}}}let raw=[];for(let i=best;i>=0;i=prev[i]){raw.push(pt(i));if(i===a)break;}raw.reverse();if(!blocked(end.x,end.z)&&clear(raw.at(-1),end))raw.push(end);let out=[],p=start;while(raw.length){let j=raw.length-1;while(j>0&&!clear(p,raw[j]))j--;if(!clear(p,raw[j]))break;p=raw[j];out.push(p);raw.splice(0,j+1);}return out;}
