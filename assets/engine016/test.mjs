import assert from 'node:assert/strict';
import {REF,layout,world,project,onRoad,inside,buildPads} from './layout.mjs';
let n=0,err=0;for(const road of layout.roads){for(let i=1;i<road.points.length;i++){const a=road.points[i-1],b=road.points[i],steps=Math.ceil(Math.hypot(a[0]-b[0],a[1]-b[1])/2);for(let j=0;j<=steps;j++){const p=a.map((v,k)=>v+(b[k]-v)*j/steps);assert(onRoad(p),road.id+' outside '+p);const w=world(...p),q=project(w.x,w.z);err=Math.max(err,Math.hypot(q.x-p[0],q.y-p[1]));n++;}}}assert(err<1e-8);
let fenceN=0;for(let i=0;i<layout.yard.polygon.length;i++){const a=layout.yard.polygon[i],b=layout.yard.polygon[(i+1)%layout.yard.polygon.length];for(let j=0;j<=40;j++){const p=a.map((v,k)=>v+(b[k]-v)*j/40);assert(!onRoad(p),'fence on asphalt '+p);fenceN++;}}
assert.equal(layout.roads.length,8);assert.equal(buildPads.length,3);for(const h of buildPads){const center=h.polygon.reduce((s,p)=>[s[0]+p[0]/h.polygon.length,s[1]+p[1]/h.polygon.length],[0,0]);assert(!onRoad(center),'island center paved');}
assert(onRoad([780,261])&&onRoad([1175,350])&&onRoad([1331,386]));
console.log('016 geometry PASS',JSON.stringify({reference:[REF.w,REF.h],roadSamples:n,fenceSamples:fenceN,projectionError:err,islands:buildPads.length}));
