import assert from 'node:assert/strict';
import {layout,world,project,onRoad,inside,buildPads} from './layout.mjs';
const sample=(a,b,t)=>a.map((v,k)=>v+(b[k]-v)*t);
for(const r of layout.roads){for(let i=1;i<r.points.length;i++){for(let j=0;j<=40;j++){let p=sample(r.points[i-1],r.points[i],j/40),w=world(...p),q=project(w.x,w.z);assert(Math.hypot(q.x-p[0],q.y-p[1])<1e-8);assert(onRoad(p),r.id+' leaves asphalt: '+p);}}}
for(const p of buildPads){assert(p.polygon.every(x=>inside(x,layout.surfaces[2].outer)));let q=p.polygon.reduce((s,v)=>[s[0]+v[0]/p.polygon.length,s[1]+v[1]/p.polygon.length],[0,0]);assert(!onRoad(q),p.id+' paved over');}
const y=layout.yard.polygon;for(let i=0;i<y.length;i++)for(let j=0;j<=40;j++)assert(!onRoad(sample(y[i],y[(i+1)%y.length],j/40)),'Fence intersects road');
console.log('Build 016: projection, road centerlines, three islands and fence clearance PASS');