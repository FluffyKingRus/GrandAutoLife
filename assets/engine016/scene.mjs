import * as T from 'three';
import {REF,layout,world,project,onRoad,inside,buildPads} from './layout.mjs';
const $=id=>document.getElementById(id),root=$('viewport'),scene=new T.Scene();
scene.background=new T.Color(0x86c3d5);
const renderer=new T.WebGLRenderer({antialias:true,powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(2,window.devicePixelRatio||1));renderer.outputColorSpace=T.SRGBColorSpace;root.appendChild(renderer.domElement);
const camera=new T.OrthographicCamera(-1,1,1,-1,.1,350),focus=new T.Vector3(),offset=new T.Vector3(65,65*Math.SQRT2*Math.tan(REF.elevation),65),ray=new T.Raycaster(),ndc=new T.Vector2(),plane=new T.Plane(new T.Vector3(0,1,0),0);
const material=(color)=>new T.MeshBasicMaterial({color,side:T.DoubleSide});
const grass=material(0xa6b778),water=material(0x61acc4),soil=material(0xdac29a),asphalt=material(0x65696b),paving=material(0xe4d6bb),paint=material(0xf6eac9),yellow=material(0xeac35c),fenceColor=material(0x8e6550),plotColor=material(0xbed39a);
const groups={terrain:new T.Group(),roads:new T.Group(),curbs:new T.Group(),markings:new T.Group(),yards:new T.Group(),axes:new T.Group()};Object.values(groups).forEach(g=>scene.add(g));
function xy(p){const v=world(...p);return new T.Vector2(v.x,-v.z)}
function ring(p){const s=new T.Path();p.forEach((v,i)=>{let q=xy(v);i?s.lineTo(q.x,q.y):s.moveTo(q.x,q.y)});s.closePath();return s;}
function shape(outer,holes=[],mat,y,parent){let s=new T.Shape();outer.forEach((v,i)=>{let q=xy(v);i?s.lineTo(q.x,q.y):s.moveTo(q.x,q.y)});s.closePath();holes.forEach(h=>s.holes.push(ring(h)));const g=new T.ShapeGeometry(s);g.rotateX(-Math.PI/2);const mesh=new T.Mesh(g,mat);mesh.position.y=y;parent.add(mesh);return mesh;}
shape([[-800,-1000],[2400,-1000],[2400,1900],[-800,1900]],[],water,-.08,groups.terrain);
shape([[-800,-1000],[2400,-1000],[2400,570],...layout.coast.slice().reverse(),[-800,658]],[],grass,0,groups.terrain);
shape(layout.yard.polygon,[],soil,.012,groups.yards);
for(const p of buildPads)shape(p.polygon,[],plotColor,.012,groups.terrain);
for(const [i,s] of layout.surfaces.entries())shape(s.outer,s.holes,asphalt,.035+i*.0004,groups.roads);
// Sample polygon boundaries for exposed sidewalk bands. Internal boundaries
// at connected junctions are suppressed by the asphalt union predicate.
const interp=(a,b,t)=>a.map((v,k)=>v+(b[k]-v)*t);
function edgeBand(poly,width){for(let i=0;i<poly.length;i++){let a=poly[i],b=poly[(i+1)%poly.length],dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy);if(l<.001)continue;let n=[-dy/l,dx/l],count=Math.max(1,Math.ceil(l/3));for(let j=0;j<count;j++){let p=interp(a,b,j/count),q=interp(a,b,(j+1)/count),m=interp(p,q,.5),sign=0;for(let s of [-1,1]){let probe=[m[0]+n[0]*2*s,m[1]+n[1]*2*s];if(!onRoad(probe)&&onRoad([m[0]-n[0]*2*s,m[1]-n[1]*2*s]))sign=s;}if(!sign)continue;let v=n.map(x=>x*width*sign),o=[m[0]+v[0],m[1]+v[1]];if(onRoad(o))continue;shape([p,q,[q[0]+v[0],q[1]+v[1]],[p[0]+v[0],p[1]+v[1]]],[],paving,.025,groups.curbs);}}}
for(const s of layout.surfaces){edgeBand(s.outer,9);s.holes.forEach(h=>edgeBand(h,9));}
function stripe(a,b,width,mat,parent,y=.055){let dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy);if(l<.01)return;let n=[-dy/l*width/2,dx/l*width/2];shape([[a[0]+n[0],a[1]+n[1]],[b[0]+n[0],b[1]+n[1]],[b[0]-n[0],b[1]-n[1]],[a[0]-n[0],a[1]-n[1]]],[],mat,y,parent);}
const junctions=[[780,261],[1175,350],[1331,386],[548,459],[974,550],[756,720]];
for(const r of layout.roads){let distance=0;for(let i=1;i<r.points.length;i++){let a=r.points[i-1],b=r.points[i],l=Math.hypot(b[0]-a[0],b[1]-a[1]);stripe(a,b,1.8,material(0x40b8d5),groups.axes,.085);for(let d=Math.ceil(distance/26)*26;d<distance+l;d+=26){let p=interp(a,b,(d-distance)/l),q=interp(a,b,Math.min(1,(d-distance+12)/l));if(!junctions.some(j=>Math.hypot(j[0]-p[0],j[1]-p[1])<35))stripe(p,q,2,r.id==='highway'?yellow:paint,groups.markings);}distance+=l;}}
for(const c of layout.crossings){const t=c.angle*Math.PI/180,n=[Math.cos(t),Math.sin(t)],v=[-n[1],n[0]];for(let i=-c.width/2+5;i<c.width/2;i+=9){let p=[c.p[0]+n[0]*i,c.p[1]+n[1]*i],a=[p[0]-v[0]*9,p[1]-v[1]*9],b=[p[0]+v[0]*9,p[1]+v[1]*9];if(onRoad(a)&&onRoad(b))stripe(a,b,4.2,paint,groups.markings,.059);}}
const y=layout.yard;for(let i=0;i<y.polygon.length;i++){const a=y.polygon[i],b=y.polygon[(i+1)%y.polygon.length];if(i===y.gateEdge){stripe(y.gate[1],b,3.8,fenceColor,groups.yards,.072);}else stripe(a,b,3.8,fenceColor,groups.yards,.072);}
const gateMid=interp(y.gate[0],y.gate[1],.5);shape([y.gate[0],y.gate[1],[y.gate[1][0]+11,y.gate[1][1]+25],[y.gate[0][0]+11,y.gate[0][1]+25]],[],soil,.021,groups.yards);
groups.axes.visible=false;
let span=REF.h/REF.pixels,aspect=1,dirty=true;
function cam(){camera.left=-span*aspect/2;camera.right=span*aspect/2;camera.top=span/2;camera.bottom=-span/2;camera.position.copy(focus).add(offset);camera.lookAt(focus);camera.updateProjectionMatrix();camera.updateMatrixWorld();$('zoom').textContent=Math.round(REF.h/REF.pixels/span*100)+'%';dirty=true;}
function home(){focus.set(0,0,0);span=Math.max(REF.h/REF.pixels,REF.w/REF.pixels/aspect)*1.025;cam();}
function resize(){aspect=Math.max(1,root.clientWidth)/Math.max(1,root.clientHeight);renderer.setSize(root.clientWidth,root.clientHeight,false);home();}window.addEventListener('resize',resize);
function ground(x,y){const r=root.getBoundingClientRect();ndc.set((x-r.left)/r.width*2-1,-(y-r.top)/r.height*2+1);ray.setFromCamera(ndc,camera);return ray.ray.intersectPlane(plane,new T.Vector3());}
function zoom(f,x=root.clientWidth/2,y=root.clientHeight/2){let a=ground(x,y);span=T.MathUtils.clamp(span/f,7,180);cam();let b=ground(x,y);if(a&&b){focus.add(a.sub(b));cam();}}
$('plus').onclick=()=>zoom(1.35);$('minus').onclick=()=>zoom(1/1.35);$('zoom').onclick=home;$('axes').onclick=()=>{groups.axes.visible=!groups.axes.visible;$('axes').classList.toggle('active',groups.axes.visible);dirty=true;};
$('yard').onclick=()=>{const p=world(305,377);focus.set(p.x,0,p.z);span=Math.max(23,30/aspect);cam();};
const ptr=new Map(),canvas=renderer.domElement;let pinch=null,lastTap=0,lastPoint=null,doubleDrag=false,dragged=false;
function metric(){const [a,b]=ptr.values();return a&&b?{x:(a.x+b.x)/2,y:(a.y+b.y)/2,d:Math.max(4,Math.hypot(a.x-b.x,a.y-b.y))}:null;}
canvas.addEventListener('pointerdown',e=>{if(e.button>0)return;e.preventDefault();if(!ptr.size){dragged=false;doubleDrag=performance.now()-lastTap<320&&lastPoint&&Math.hypot(e.clientX-lastPoint.x,e.clientY-lastPoint.y)<36;}ptr.set(e.pointerId,{x:e.clientX,y:e.clientY,sx:e.clientX,sy:e.clientY});canvas.setPointerCapture(e.pointerId);pinch=metric();if(pinch){doubleDrag=false;dragged=true;}});
canvas.addEventListener('pointermove',e=>{let p=ptr.get(e.pointerId);if(!p)return;let old={...p};p.x=e.clientX;p.y=e.clientY;if(ptr.size>1){let n=metric();if(n&&pinch)zoom(n.d/pinch.d,n.x,n.y);pinch=n;return;}if(doubleDrag){zoom(Math.exp((p.y-old.y)*.009),p.sx,p.sy);dragged=true;return;}if(dragged||Math.hypot(p.x-p.sx,p.y-p.sy)>5){let a=ground(old.x,old.y),b=ground(p.x,p.y);if(a&&b){focus.add(a.sub(b));cam();}dragged=true;}});
function release(e){let p=ptr.get(e.pointerId);if(!p)return;if(!dragged&&!doubleDrag&&ptr.size===1){lastTap=performance.now();lastPoint={x:p.x,y:p.y};}else lastTap=0;ptr.delete(e.pointerId);pinch=metric();doubleDrag=false;}
for(let k of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(k,release);
canvas.addEventListener('wheel',e=>{e.preventDefault();zoom(Math.exp(-e.deltaY*.0015),e.clientX,e.clientY);},{passive:false});
root.addEventListener('contextmenu',e=>e.preventDefault());document.addEventListener('selectstart',e=>e.preventDefault());
resize();function loop(){requestAnimationFrame(loop);if(dirty){renderer.render(scene,camera);dirty=false;}}requestAnimationFrame(loop);
window.__GAL016={ready:true,layout,project,world,onRoad,home,get snapshot(){return {roads:layout.roads.length,surfaces:layout.surfaces.length,islands:buildPads.length,span,aspect,axes:groups.axes.visible,triangles:renderer.info.render.triangles}}};
