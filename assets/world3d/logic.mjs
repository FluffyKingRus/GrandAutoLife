export const LIMITS={minX:-9.2,maxX:9.2,minZ:-6.5,maxZ:6.5};
export const PILES={tire:{x:-5.2,z:-1.3,r:1.55},rim:{x:4.7,z:-2.2,r:1.38},assembly:{x:0,z:-4.8,r:.62}};
export const OBSTACLES=[PILES.tire,PILES.rim,PILES.assembly,{x:6.25,z:2.7,w:2.9,d:5.1},{x:-6.8,z:3.3,r:1.15},{x:-7.9,z:-5,r:1.1},{x:7.8,z:-5,r:1.1},{x:-8,z:.5,r:.65}];
export const initialState=()=>({version:1,held:null,installed:{tire:false,rim:false}});
export function normalizeState(v){if(v?.version!==1)return initialState();const installed={tire:v.installed?.tire===true,rim:v.installed?.rim===true};return{version:1,held:['tire','rim'].includes(v.held)&&!installed[v.held]?v.held:null,installed};}
export function collect(state,part){if(!['tire','rim'].includes(part)||state.held||state.installed[part])return false;state.held=part;return true;}
export function install(state){if(!state.held||state.installed[state.held])return false;state.installed[state.held]=true;state.held=null;return true;}
export function complete(s){return s.installed.tire&&s.installed.rim;}
export function dist(a,b){return Math.hypot(a.x-b.x,a.z-b.z);}
export function blocked(x,z,r=.29){const l=LIMITS;if(x<l.minX+r||x>l.maxX-r||z<l.minZ+r||z>l.maxZ-r)return true;return OBSTACLES.some(o=>o.r!==undefined?Math.hypot(x-o.x,z-o.z)<o.r+r:Math.abs(x-o.x)<o.w/2+r&&Math.abs(z-o.z)<o.d/2+r);}
export function segment(a,b,check=blocked){const n=Math.max(1,Math.ceil(dist(a,b)/.12));for(let i=0;i<=n;i++){const t=i/n;if(check(a.x+(b.x-a.x)*t,a.z+(b.z-a.z)*t))return false;}return true;}
const STEP=.4, NX=47,NZ=33;
const point=i=>({x:LIMITS.minX+(i%NX)*STEP,z:LIMITS.minZ+Math.floor(i/NX)*STEP});
const free=(p)=>!blocked(p.x,p.z);
function nearest(p,reachable=false){let best=-1,d=Infinity;for(let i=0;i<NX*NZ;i++){let q=point(i),v=dist(p,q);if(v<d&&free(q)&&(!reachable||segment(p,q))){d=v;best=i;}}return best;}
export function route(start,end){if(!free(start))return [];if(free(end)&&segment(start,end))return [end];const a=nearest(start,true),b=nearest(end);if(a<0||b<0)return [];const g=new Float64Array(NX*NZ).fill(Infinity),prev=new Int32Array(NX*NZ).fill(-1),closed=new Uint8Array(NX*NZ);let open=[a];g[a]=0;while(open.length){open.sort((i,j)=>(g[j]+dist(point(j),point(b)))-(g[i]+dist(point(i),point(b))));const i=open.pop();if(closed[i])continue;if(i===b)break;closed[i]=1;const x=i%NX,z=Math.floor(i/NX);for(const [dx,dz] of [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]){const nx=x+dx,nz=z+dz;if(nx<0||nx>=NX||nz<0||nz>=NZ)continue;const j=nz*NX+nx;if(closed[j]||!segment(point(i),point(j)))continue;const cost=g[i]+Math.hypot(dx,dz)*STEP;if(cost<g[j]){g[j]=cost;prev[j]=i;open.push(j);}}}
if(b!==a&&prev[b]<0)return [];const raw=[];for(let i=b;i>=0;i=prev[i]){raw.push(point(i));if(i===a)break;}raw.reverse();if(free(end)&&segment(raw[raw.length-1],end))raw.push(end);const smooth=[];let pos=start,i=0;while(i<raw.length){let j=raw.length-1;while(j>i&&!segment(pos,raw[j]))j--;if(!segment(pos,raw[j]))return [];smooth.push(raw[j]);pos=raw[j];i=j+1;}return smooth;}
export function approach(start,name){const t=PILES[name];if(!t)return null;const options=[];for(let i=0;i<20;i++){const a=i*Math.PI/10,q={x:t.x+(t.r+.48)*Math.cos(a),z:t.z+(t.r+.48)*Math.sin(a)};if(!free(q))continue;options.push(q);}options.sort((a,b)=>dist(start,a)-dist(start,b));for(const q of options){const path=route(start,q);if(path.length&&dist(path[path.length-1],q)<.05)return{goal:q,path};}return null;}
