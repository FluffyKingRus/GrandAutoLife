import * as T from 'three';
import {mergeGeometries} from '../world3d/vendor/three/examples/jsm/utils/BufferGeometryUtils.js';
import {REF,layout,world,project,onRoad,inside,buildPads} from './layout.mjs';
const $=id=>document.getElementById(id),root=$('viewport'),renderer=new T.WebGLRenderer({antialias:true,powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(2,devicePixelRatio||1));renderer.setClearColor(0x82bdcf);renderer.outputColorSpace=T.SRGBColorSpace;root.appendChild(renderer.domElement);
const scene=new T.Scene(),camera=new T.OrthographicCamera(-1,1,1,-1,.1,500),focus=new T.Vector3(),offset=new T.Vector3(85,85*Math.SQRT2*Math.tan(REF.elevation),85);
const groups={land:new T.Group(),roads:new T.Group(),markings:new T.Group(),guides:new T.Group()};Object.values(groups).forEach(g=>scene.add(g));
const material=(c)=>new T.MeshBasicMaterial({color:c,side:T.DoubleSide});
const palette={water:material(0x6aacc2),cliff:material(0xa18e71),land:material(0xb7bf8e),road:material(0x62676b),walk:material(0xe4d6bc),yard:material(0xd0b994),pad:material(0xbac797),paint:material(0xf5f2e5),yellow:material(0xf2cc70),guide:material(0x61d9ed),fence:material(0x70604b),gate:material(0x44a16c)};
const wp=p=>{const q=world(...p);return new T.Vector3(q.x,0,q.z);};
function path(p,pts){pts.forEach((v,i)=>{const a=world(...v);i?p.lineTo(a.x,-a.z):p.moveTo(a.x,-a.z);});p.closePath();return p;}
function polygon(parent,outer,holes,mat,y){const shape=path(new T.Shape(),outer);for(const h of holes||[])shape.holes.push(path(new T.Path(),h));const geo=new T.ShapeGeometry(shape);geo.rotateX(-Math.PI/2);const mesh=new T.Mesh(geo,mat);mesh.position.y=y;parent.add(mesh);return mesh;}
function area(poly){return poly.reduce((a,p,i)=>{const q=poly[(i+1)%poly.length];return a+p[0]*q[1]-q[0]*p[1]},0)/2;}
// Offset the traced outline in world space, using miter joins. This creates a separate sidewalk mesh.
function offsetPolygon(poly,amount){const p=poly.map(wp),sign=Math.sign(area(p.map(v=>[v.x,v.z])));return p.map((v,i)=>{const a=p[(i+p.length-1)%p.length],b=p[(i+1)%p.length],d1=v.clone().sub(a).normalize(),d2=b.clone().sub(v).normalize(),n1=new T.Vector3(sign*d1.z,0,-sign*d1.x),n2=new T.Vector3(sign*d2.z,0,-sign*d2.x),n=n1.clone().add(n2).normalize(),dot=n.dot(n1),len=amount/Math.max(.35,dot);const q=v.clone().addScaledVector(n,len),r=project(q.x,q.z);return [r.x,r.y]});}
polygon(groups.land,[[-1000,-1000],[2600,-1000],[2600,1700],[-1000,1700]],[],palette.water,-3);
const land=[[-800,-1000],[2400,-1000],[2400,480],...layout.coast.slice().reverse(),[-800,660]];
polygon(groups.land,land,[],palette.land,0);
for(let i=1;i<layout.coast.length;i++){const a=wp(layout.coast[i-1]),b=wp(layout.coast[i]),g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute([a.x,0,a.z,b.x,0,b.z,b.x,-3,b.z,a.x,0,a.z,b.x,-3,b.z,a.x,-3,a.z],3));groups.land.add(new T.Mesh(g,palette.cliff));}
polygon(groups.land,layout.yard.polygon,[],palette.yard,.015);
for(const s of layout.surfaces)polygon(groups.roads,offsetPolygon(s.outer,.60),s.holes.map(h=>offsetPolygon(h,-.60)),palette.walk,.03);
for(const s of layout.surfaces)polygon(groups.roads,s.outer,s.holes,palette.road,.055);
function segment(parent,a,b,width,mat,y){const p=wp(a),q=wp(b),len=p.distanceTo(q);if(len<.001)return;const n=new T.Vector3(-(q.z-p.z)/len,0,(q.x-p.x)/len).multiplyScalar(width/2),A=p.clone().add(n),B=p.clone().sub(n),C=q.clone().add(n),D=q.clone().sub(n),g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute([A.x,y,A.z,B.x,y,B.z,C.x,y,C.z,B.x,y,B.z,D.x,y,D.z,C.x,y,C.z],3));parent.add(new T.Mesh(g,mat));}
function polyline(parent,pts,width,mat,y){for(let i=1;i<pts.length;i++)segment(parent,pts[i-1],pts[i],width,mat,y);}
const nodes={};for(const r of layout.roads){for(const [id,p] of [[r.from,r.points[0]],[r.to,r.points.at(-1)]])if(id)nodes[id]=p;}
for(const r of layout.roads){
 const points=r.points.map(wp),curve=new T.CatmullRomCurve3(points,false,'centripetal'),length=curve.getLength(),mark=r.id==='highway'?palette.yellow:palette.paint;
 for(let d=.7;d<length-.7;d+=2.6){let a=curve.getPointAt(d/length),b=curve.getPointAt(Math.min(1,(d+1.15)/length)),p=project(a.x,a.z),q=project(b.x,b.z);const mid=[(p.x+q.x)/2,(p.y+q.y)/2];if(!onRoad([p.x,p.y])||!onRoad([q.x,q.y])||!onRoad(mid))continue;if(Object.entries(nodes).some(([k,n])=>!k.includes('exit')&&Math.hypot(n[0]-mid[0],n[1]-mid[1])<24))continue;segment(groups.markings,[p.x,p.y],[q.x,q.y],.11,mark,.075);}
 polyline(groups.guides,r.points,.09,palette.guide,.10);
}
for(const cross of layout.crossings){const a=cross.angle*Math.PI/180,u=[Math.cos(a),Math.sin(a)],v=[-u[1],u[0]],p=cross.p;for(let i=-3;i<=3;i++){const k=i*cross.width/7,A=[p[0]+u[0]*k,p[1]+u[1]*k],B=[A[0]+v[0]*13,A[1]+v[1]*13];if(onRoad(A)&&onRoad(B))segment(groups.markings,A,B,.23,palette.paint,.08);}}
const Y=layout.yard;for(let i=0;i<Y.polygon.length;i++){const a=Y.polygon[i],b=Y.polygon[(i+1)%Y.polygon.length];if(i===Y.gateEdge){segment(groups.guides,Y.gate[1],b,.17,palette.fence,.10);segment(groups.guides,Y.gate[0],Y.gate[1],.20,palette.gate,.11);}else segment(groups.guides,a,b,.17,palette.fence,.10);}
groups.guides.visible=false;
let aspect=1,span=REF.h/REF.pixels,scale=1;
function cam(){camera.left=-span*aspect/2;camera.right=span*aspect/2;camera.top=span/2;camera.bottom=-span/2;camera.position.copy(focus).add(offset);camera.lookAt(focus);camera.updateProjectionMatrix();camera.updateMatrixWorld();$('zoom').textContent=Math.round(scale*100)+'%';renderer.render(scene,camera);}
function home(){scale=1;focus.set(0,0,0);span=Math.max(REF.h/REF.pixels,REF.w/REF.pixels/aspect);cam();}
function resize(){aspect=Math.max(1,root.clientWidth)/Math.max(1,root.clientHeight);renderer.setSize(root.clientWidth,root.clientHeight,false);home();}window.addEventListener('resize',resize);
const ray=new T.Raycaster(),ndc=new T.Vector2(),plane=new T.Plane(new T.Vector3(0,1,0),0);
function ground(x,y){const r=root.getBoundingClientRect();ndc.set((x-r.left)/r.width*2-1,-(y-r.top)/r.height*2+1);ray.setFromCamera(ndc,camera);return ray.ray.intersectPlane(plane,new T.Vector3());}
function zoom(f,x=root.clientWidth/2,y=root.clientHeight/2){let a=ground(x,y),newSpan=T.MathUtils.clamp(span/f,5,170);scale*=span/newSpan;span=newSpan;cam();let b=ground(x,y);if(a&&b){focus.add(a.sub(b));cam();}}
$('plus').onclick=()=>zoom(1.3);$('minus').onclick=()=>zoom(1/1.3);$('zoom').onclick=home;$('guides').onclick=()=>{groups.guides.visible=!groups.guides.visible;$('guides').setAttribute('aria-pressed',groups.guides.visible);cam();};
const c=renderer.domElement,pointers=new Map();let pin=null,lastTap=0,lastPoint=null,oneZoom=false;
function metric(){const [a,b]=pointers.values();return a&&b?{x:(a.x+b.x)/2,y:(a.y+b.y)/2,d:Math.max(5,Math.hypot(a.x-b.x,a.y-b.y))}:null;}
c.addEventListener('pointerdown',e=>{e.preventDefault();const now=performance.now();oneZoom=pointers.size===0&&now-lastTap<320&&lastPoint&&Math.hypot(e.clientX-lastPoint.x,e.clientY-lastPoint.y)<34;pointers.set(e.pointerId,{x:e.clientX,y:e.clientY,sx:e.clientX,sy:e.clientY});c.setPointerCapture(e.pointerId);pin=metric();});
c.addEventListener('pointermove',e=>{let p=pointers.get(e.pointerId);if(!p)return;e.preventDefault();const old={...p};p.x=e.clientX;p.y=e.clientY;if(pointers.size>1){let n=metric();if(pin&&n)zoom(n.d/pin.d,n.x,n.y);pin=n;return;}if(oneZoom){zoom(Math.exp((p.y-old.y)*.009),p.sx,p.sy);return;}let a=ground(old.x,old.y),b=ground(p.x,p.y);if(a&&b){focus.add(a.sub(b));cam();}});
function up(e){const p=pointers.get(e.pointerId);if(!p)return;if(e.type==='pointerup'&&pointers.size===1&&Math.hypot(p.x-p.sx,p.y-p.sy)<8&&!oneZoom){lastTap=performance.now();lastPoint={x:p.x,y:p.y};}else lastTap=0;pointers.delete(e.pointerId);pin=metric();oneZoom=false;}
for(const e of ['pointerup','pointercancel','lostpointercapture'])c.addEventListener(e,up);
c.addEventListener('wheel',e=>{e.preventDefault();zoom(Math.exp(-e.deltaY*.0015),e.clientX,e.clientY);},{passive:false});
document.addEventListener('contextmenu',e=>e.preventDefault());resize();
window.__GAL016={ready:true,layout,project,world,get snapshot(){return {roads:layout.roads.length,surfaces:layout.surfaces.length,islands:buildPads.length,triangles:renderer.info.render.triangles,span,aspect,scale,guides:groups.guides.visible}}};
$('loading').hidden=true;
