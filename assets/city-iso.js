/* GrandAutoLife 012: axonometric world, one coordinate system. */
(function(){
'use strict';
const A=.8660254,B=.5,OX=1500,OY=180;
const project=(x,y,z=0)=>({x:OX+(x-y)*A,y:OY+(x+y)*B-z});
function unproject(x,y){const a=(x-OX)/A,b=(y-OY)/B;return{x:(a+b)/2,y:(b-a)/2};}
function shade(c,k){return [16,8,0].reduce((r,s)=>r|(Math.max(0,Math.min(255,Math.round(((c>>s)&255)*k)))<<s),0);}
function pathfind(start,end,blocked,W,H){
 const cell=24,nx=Math.ceil(W/cell),ny=Math.ceil(H/cell),id=(x,y)=>y*nx+x,p=(x,y)=>({x:Math.min(W-14,x*cell+12),y:Math.min(H-14,y*cell+12)});
 const free=(x,y)=>x>=0&&y>=0&&x<nx&&y<ny&&!blocked(p(x,y).x,p(x,y).y);
 const near=(q,reachable=false)=>{const a=Math.max(0,Math.min(nx-1,Math.floor(q.x/cell))),b=Math.max(0,Math.min(ny-1,Math.floor(q.y/cell)));for(let r=0;r<=12;r++){let best=null,d=Infinity;for(let y=b-r;y<=b+r;y++)for(let x=a-r;x<=a+r;x++){if(Math.max(Math.abs(x-a),Math.abs(y-b))!==r||!free(x,y))continue;const v=p(x,y);if(reachable&&!clear(q,v))continue;const l=Math.hypot(v.x-q.x,v.y-q.y);if(l<d){best={x,y};d=l;}}if(best)return best;}return null;};
 const clear=(a,b)=>{const n=Math.max(1,Math.ceil(Math.hypot(b.x-a.x,b.y-a.y)/4));for(let i=1;i<=n;i++)if(blocked(a.x+(b.x-a.x)*i/n,a.y+(b.y-a.y)*i/n))return false;return true;};
 if(clear(start,end))return [end];
 const s=near(start,true),t=near(end);if(!s||!t)return[];const first=id(s.x,s.y),goal=id(t.x,t.y),cost=new Float64Array(nx*ny).fill(Infinity),prev=new Int32Array(nx*ny).fill(-1),closed=new Uint8Array(nx*ny),heap=[];
 const push=v=>{let i=heap.length;heap.push(v);while(i){const j=(i-1)>>1;if(heap[j].f<=v.f)break;heap[i]=heap[j];i=j;}heap[i]=v;};
 const pop=()=>{const r=heap[0],v=heap.pop();if(heap.length){let i=0;while(i*2+1<heap.length){let j=i*2+1;if(j+1<heap.length&&heap[j+1].f<heap[j].f)j++;if(heap[j].f>=v.f)break;heap[i]=heap[j];i=j;}heap[i]=v;}return r;};
 cost[first]=0;push({i:first,f:0});
 while(heap.length){const v=pop(),i=v.i;if(closed[i])continue;closed[i]=1;if(i===goal)break;const x=i%nx,y=Math.floor(i/nx);for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]){const xx=x+dx,yy=y+dy;if(!free(xx,yy)||(dx&&dy&&(!free(x+dx,y)||!free(x,y+dy)))||!clear(p(x,y),p(xx,yy)))continue;const j=id(xx,yy),c=cost[i]+Math.hypot(dx,dy);if(c>=cost[j])continue;cost[j]=c;prev[j]=i;push({i:j,f:c+Math.hypot(xx-t.x,yy-t.y)});}}
 if(!closed[goal])return[];const path=[];for(let i=goal;i!==first&&i>=0;i=prev[i])path.push(p(i%nx,Math.floor(i/nx)));path.push(p(s.x,s.y));path.reverse();if(!blocked(end.x,end.y))path.push(end);
 const out=[];let last=start,i=0;while(i<path.length){let j=path.length-1;while(j>i&&!clear(last,path[j]))j--;if(!clear(last,path[j]))return out;out.push(path[j]);last=path[j];i=j+1;}return out;
}
window.GALIso={project,unproject,pathfind,create(Phaser,api){
const {W,H,START,NPC,WRECK,getState,getPack,getArt,getZoom,setZoom,save,modal,keyboard,objective,onInteract,onReady,onTick}=api;
return class IsoCity extends Phaser.Scene{
 constructor(){super('City');this.solids=[];this.routes=[];this.frameBounds=new Map();this.direction=4;this.walk=0;this.lastSave=0;this.path=[];this.pointers=new Map();this.pinch=null;this.ignoreTap=false;this.dragging=false;this.following=true;this.cameraCenter=null;this.waitTime=0;this.carFrames=new Map();this.frameClock=0;this.visualTick=0;}
 preload(){const pack=getPack();if(!pack)return;for(const e of getArt().entries){const url=pack.urls.get(e.path);if(!url)continue;if(e.sheet)this.load.spritesheet(e.key,url,{frameWidth:128,frameHeight:160});else this.load.image(e.key,url);}}
 face(g,pts,color,alpha=1){g.fillStyle(color,alpha).fillPoints(pts.map(p=>project(...p)),true);}
 line(g,pts,color,w=1,alpha=1){g.lineStyle(w,color,alpha);g.beginPath();pts.forEach((v,i)=>{const p=project(...v);if(i)g.lineTo(p.x,p.y);else g.moveTo(p.x,p.y);});g.strokePath();}
 ground(g,x,y,w,d,c,alpha=1,z=0){this.face(g,[[x,y,z],[x+w,y,z],[x+w,y+d,z],[x,y+d,z]],c,alpha);}
 block(x,y,w,d){if(w>0&&d>0)this.solids.push({x,y,w,d});}
 blocked(x,y){const r=11;return x<r||y<r||x>W-r||y>H-r||this.solids.some(b=>x+r>b.x&&x-r<b.x+b.w&&y+r>b.y&&y-r<b.y+b.d);}
 segmentFree(ax,ay,bx,by,traffic=false){const n=Math.max(1,Math.ceil(Math.hypot(bx-ax,by-ay)/3));for(let i=1;i<=n;i++){const x=ax+(bx-ax)*i/n,y=ay+(by-ay)*i/n;if(this.blocked(x,y)||(traffic&&this.trafficBlocked(x,y)))return false;}return true;}
 carContains(p,x,y,variant=0,margin=10){const dx=x-p.x,dy=y-p.y,c=Math.cos(p.a),s=Math.sin(p.a),u=dx*c+dy*s,v=-dx*s+dy*c;return Math.abs(u)<(variant===5?34:variant===1?29:31)+margin&&Math.abs(v)<(variant===1||variant===4?15:13)+margin;}
 trafficBlocked(x,y){return this.routes.some(r=>r.cars.some(c=>this.carContains(c.pos||this.routePoint(r,c.s),x,y,c.variant)));}

 depth(x,y){return x+y;}
 box(g,x,y,w,d,h,c,roof=c,z=0){const q=(a,b,k)=>[a,b,z+k],top=[q(x,y,h),q(x+w,y,h),q(x+w,y+d,h),q(x,y+d,h)];this.face(g,[q(x,y+d,0),q(x+w,y+d,0),top[2],top[3]],shade(c,.84));this.face(g,[q(x+w,y,0),q(x+w,y+d,0),top[2],top[1]],shade(c,.66));this.face(g,top,roof);this.line(g,[top[3],top[2],top[1]],shade(roof,1.21),1);}
 build(x,y,w,d,h,kind){
  const g=this.add.graphics().setDepth(this.depth(x+w,y+d)),walls={home:0xc2aa91,garage:0x9b8270,service:0xac8870,shop:0xbba282,gas:0xc1b39e,warehouse:0x8e8d80,market:0x9c8976,dealership:0x9aaba8},c=walls[kind]||walls.home,roof=kind==='home'?0x777a72:0x696b64;
  this.ground(this.terrain,x-5,y-5,w+10,d+10,0x504b3f,.55);this.ground(this.terrain,x+3,y+4,w+7,d+8,0x211c17,.23);this.box(g,x-2,y-2,w+4,d+4,3,0x817767,0xa69881);this.box(g,x,y,w,d,h,c,roof,0);for(let z=9;z<h-5;z+=9){this.line(g,[[x,y+d+.1,z],[x+w,y+d+.1,z]],shade(c,.74),.55,.38);this.line(g,[[x+w+.1,y,z],[x+w+.1,y+d,z]],shade(c,.55),.55,.35);}this.box(g,x-2,y-2,w+4,d+4,3,shade(c,.8),shade(roof,1.13),h);
  for(let i=10;i<w-3;i+=18)this.line(g,[[x+i,y+4,h+3],[x+i,y+d-4,h+3]],shade(roof,.82),.8,.85);this.box(g,x+w*.63,y+d*.23,12,12,13,0x8e7560,0x665c53,h+3);if(w>120)this.box(g,x+18,y+15,22,17,5,0x82877e,0x9d9f90,h+3);
  const win=(xx,yy,zz,ww,hh,side)=>{const q=(u,v)=>side?[xx+.3,yy+u,zz+v]:[xx+u,yy+.3,zz+v];this.face(g,[q(0,0),q(ww,0),q(ww,hh),q(0,hh)],0x4c4941);this.face(g,[q(2,2),q(ww-2,2),q(ww-2,hh-2),q(2,hh-2)],Math.floor(xx+yy+zz)%4===0?0xcaa46e:0x798c8b);this.line(g,[q(ww*.5,2),q(ww*.5,hh-2)],0x4a524e,1);};
  if(kind==='home'){for(let z=20;z<h-16;z+=26){for(let xx=x+10;xx<x+w-20;xx+=28)win(xx,y+d,z,18,16,false);for(let yy=y+9;yy<y+d-18;yy+=27)win(x+w,yy,z,16,16,true);}this.box(g,x+w*.44,y+d,23,10,3,0x9d9281,0xc0b29d);this.block(x+w*.44,y+d,23,10);this.face(g,[[x+w*.44,y+d+.4,3],[x+w*.44+19,y+d+.4,3],[x+w*.44+19,y+d+.4,25],[x+w*.44,y+d+.4,25]],0x62584a);}
  else if(['garage','warehouse','service'].includes(kind)){for(let xx=x+10;xx<x+w-30;xx+=45){this.face(g,[[xx,y+d+.3,0],[xx+35,y+d+.3,0],[xx+35,y+d+.3,29],[xx,y+d+.3,29]],kind==='garage'?0x52636a:0x514b44);for(let z=5;z<29;z+=5)this.line(g,[[xx,y+d+.4,z],[xx+35,y+d+.4,z]],0x9a8b76,.7);}}
  else for(let xx=x+8;xx<x+w-20;xx+=30)win(xx,y+d,6,23,28,false);
  const names={garage:'ГАРАЖИ',service:'СТО',shop:'МАГАЗИН',gas:'АЗС',warehouse:'СКЛАД',market:'АВТОРЫНОК',dealership:'АВТОСАЛОН'};
  if(names[kind]){this.face(g,[[x+5,y+d+.5,h-10],[x+w-5,y+d+.5,h-10],[x+w-5,y+d+.5,h-23],[x+5,y+d+.5,h-23]],0x6f4939);const p=project(x+w*.5,y+d+.8,h-16);this.add.text(p.x,p.y,names[kind],{fontFamily:'Arial',fontSize:'10px',fontStyle:'bold',color:'#f9e3be'}).setOrigin(.5).setRotation(Math.atan2(B,A)).setDepth(this.depth(x+w,y+d)+.1);}
  this.facadeArt(x,y,w,d,h,kind);
  if(kind==='gas'){const cy=y+d+35,cx=x+8;for(const dx of [0,w-16])this.box(g,cx+dx,cy,5,5,38,0xc0ad8e,0x92816d);this.box(g,cx-7,cy-13,w+4,39,5,0xb0845f,0x8c5340,38);for(const dx of [24,62]){this.box(g,cx+dx,cy,10,9,21,0x9d4432,0xd1b490);this.face(g,[[cx+dx+2,cy+9.2,12],[cx+dx+8,cy+9.2,12],[cx+dx+8,cy+9.2,18],[cx+dx+2,cy+9.2,18]],0x313d3d);}this.block(cx,cy,w-8,8);}this.block(x,y,w,d);
 }
 faceImage(ctx,im,src,p0,p1,p2,alpha=1){const [sx,sy,sw,sh]=src;ctx.save();ctx.globalAlpha=alpha;ctx.setTransform((p1.x-p0.x)/sw,(p1.y-p0.y)/sw,(p2.x-p0.x)/sh,(p2.y-p0.y)/sh,p0.x,p0.y);ctx.drawImage(im,sx,sy,sw,sh,0,0,sw,sh);ctx.restore();}
 facadeArt(x,y,w,d,h,kind){
  const names={home:'apartment',garage:'garage-row',service:'repair-shop',shop:'kiosk',gas:'guardhouse',warehouse:'warehouse',market:'car-market',dealership:'dealership'},key='city-'+names[kind];if(!this.textures.exists(key)||!this.textures.createCanvas)return;
  // Sample facade materials only. The roof and ground footprint remain real projected geometry.
  try{const im=this.textures.get(key).getSourceImage(),id='gal-face-011-'+kind+'-'+x+'-'+y,pts=[project(x,y+d,h-5),project(x+w,y+d,h-5),project(x,y+d,2),project(x+w,y,h-5),project(x+w,y,2),project(x+w,y+d,2)],minX=Math.floor(Math.min(...pts.map(p=>p.x)))-2,minY=Math.floor(Math.min(...pts.map(p=>p.y)))-2,maxX=Math.ceil(Math.max(...pts.map(p=>p.x)))+2,maxY=Math.ceil(Math.max(...pts.map(p=>p.y)))+2;
  if(this.textures.exists(id))this.textures.remove(id);const t=this.textures.createCanvas(id,maxX-minX,maxY-minY);if(!t)return;const ctx=t.getContext(),p=i=>({x:pts[i].x-minX,y:pts[i].y-minY});
  const b=this.boundsFor(key,'__BASE'),bw=b.r-b.l,bh=b.b-b.t;
  const crop={home:[.25,.32,.61,.53],garage:[.13,.28,.76,.53],service:[.16,.33,.68,.48],shop:[.20,.34,.65,.49],gas:[.18,.37,.64,.48],warehouse:[.17,.37,.65,.46],market:[.22,.35,.58,.47],dealership:[.18,.29,.69,.52]}[kind],src=[b.l+bw*crop[0],b.t+bh*crop[1],bw*crop[2],bh*crop[3]];
  this.faceImage(ctx,im,src,p(0),p(1),p(2),.84);const side=[src[0]+src[2]*.74,src[1],src[2]*.22,src[3]];this.faceImage(ctx,im,side,p(3),p(1),p(4),.58);t.refresh();this.add.image(minX,minY,id).setOrigin(0).setDepth(this.depth(x+w,y+d)+.02);
  }catch(e){console.warn('Facade material',key,e.message);}
 }
 tree(x,y,s=1){const g=this.add.graphics().setDepth(this.depth(x,y)),p=project(x,y);this.ground(this.terrain,x-5,y-4,38*s,25*s,0x292c1f,.19);g.lineStyle(4*s,0x63503a).lineBetween(p.x,p.y,p.x,p.y-31*s);for(const [dx,dy,r,c] of [[-8,-32,16,0x817044],[10,-33,17,0x947d42],[0,-44,17,0xb19850],[-11,-43,12,0xb49b55],[8,-50,12,0xb9a05c]])g.fillStyle(c).fillCircle(p.x+dx*s,p.y+dy*s,r*s);this.block(x-9*s,y-9*s,18*s,18*s);}
 fence(x,y,w,d,gate){const seg=(ax,ay,bx,by)=>{const g=this.add.graphics().setDepth(Math.max(ax+ay,bx+by));this.face(g,[[ax,ay,0],[bx,by,0],[bx,by,16],[ax,ay,16]],0x6e746c);this.line(g,[[ax,ay,16],[bx,by,16]],0xa99e85,1.3);let len=Math.hypot(bx-ax,by-ay);for(let t=0;t<=len;t+=20){const k=t/len,xx=ax+(bx-ax)*k,yy=ay+(by-ay)*k;this.line(g,[[xx,yy,0],[xx,yy,20]],0x635748,2);}};seg(x,y,x+w,y);seg(x,y,x,y+d);seg(x+w,y,x+w,y+d);seg(x,y+d,gate-45,y+d);seg(gate+45,y+d,x+w,y+d);this.block(x,y,w,5);this.block(x,y,5,d);this.block(x+w-5,y,5,d);this.block(x,y+d-5,gate-45-x,5);this.block(gate+45,y+d-5,x+w-gate-45,5);}
 lamp(x,y){const g=this.add.graphics().setDepth(this.depth(x,y));this.line(g,[[x,y,0],[x,y,43],[x+12,y,43]],0x4b4d43,2.4);const p=project(x+12,y,42);g.fillStyle(0xd9c298).fillEllipse(p.x,p.y,9,4);this.block(x-4,y-4,8,8);}
 drawMap(){
  const g=this.terrain=this.add.graphics().setDepth(-100);this.ground(g,0,0,W,H,0x827d61);
  const xs=[595,1665],ys=[497,1245];
  for(const [x,y,w,d] of [[24,25,490,386],[675,25,480,386],[1175,25,405,386],[1745,25,280,386],[24,585,490,565],[675,585,905,565],[1745,585,280,565],[24,1330,490,285],[675,1330,905,285],[1745,1330,280,285]]){this.ground(g,x,y,w,d,0x9c9076);this.ground(g,x+7,y+7,w-14,d-14,0x999176);}
  for(const y of ys)this.ground(g,0,y-81,W,162,0xb5ab96);for(const x of xs)this.ground(g,x-76,0,152,H,0xb5ab96);for(const y of ys)this.ground(g,0,y-63,W,126,0x57534d);for(const x of xs)this.ground(g,x-57,0,114,H,0x57534d);
  let seed=127;const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296;};
  for(let i=0;i<12000;i++){const x=rnd()*W,y=rnd()*H,is=ys.some(c=>Math.abs(y-c)<63)||xs.some(c=>Math.abs(x-c)<57);this.ground(g,x,y,1+rnd()*3,1+rnd()*2,is?(rnd()>.5?0x8b8070:0x363633):(rnd()>.5?0xc1b093:0x5d5c44),is?.19:.14);}
  for(const y of ys){for(let x=0;x<W;x+=48)if(!xs.some(c=>Math.abs(x-c)<90))this.ground(g,x,y-1,25,2,0xd3c6a9);for(let x=0;x<W;x+=24)if(!xs.some(c=>Math.abs(x-c)<79))for(const yy of [y-80,y+64])this.line(g,[[x,yy,0],[x,yy+15,0]],0x88816f,.8);for(const [a,b] of [[0,538],[653,1608],[1723,W]])for(const yy of [y-58,y+58])this.line(g,[[a,yy,0],[b,yy,0]],0xbcb096,1);}
  for(const x of xs){for(let y=0;y<H;y+=48)if(!ys.some(c=>Math.abs(y-c)<90))this.ground(g,x-1,y,2,25,0xd3c6a9);for(let y=0;y<H;y+=24)if(!ys.some(c=>Math.abs(y-c)<84))for(const xx of [x-75,x+58])this.line(g,[[xx,y,0],[xx+16,y,0]],0x88816f,.8);}
  for(const x of xs)for(const y of ys)for(let i=0;i<7;i++){this.ground(g,x-49+i*15,y-89,8,24,0xdad1bb);this.ground(g,x-49+i*15,y+65,8,24,0xdad1bb);this.ground(g,x-83,y-49+i*15,24,8,0xdad1bb);this.ground(g,x+59,y-49+i*15,24,8,0xdad1bb);}
  for(const [x,y,w,d] of [[36,47,438,360],[54,608,225,172],[728,610,322,175],[1140,620,410,178],[1160,931,382,204],[710,860,345,260],[1155,69,385,175],[705,1360,460,225]]){this.ground(g,x,y,w,d,0x716b5b);for(let i=10;i<w-10;i+=45)this.ground(g,x+i,y+8,1.5,35,0xc2b295);}
  this.ground(g,198,365,90,69,0x827c6b);this.fence(36,47,438,353,244);
  for(const b of [[65,75,180,85,49,'warehouse'],[710,70,160,100,98,'home'],[925,70,135,95,84,'home'],[77,660,190,92,42,'market'],[755,660,185,95,48,'service'],[380,715,62,52,36,'shop'],[950,210,115,74,37,'gas'],[1190,100,275,115,64,'dealership'],[1210,680,265,90,52,'warehouse'],[1210,1000,285,87,42,'garage'],[90,865,120,75,90,'home'],[300,865,120,75,76,'home'],[90,1035,170,75,92,'home'],[750,865,150,82,110,'home'],[950,1015,130,76,88,'home'],[1790,210,130,95,42,'gas'],[1820,950,85,60,37,'shop'],[1780,1360,140,80,83,'home'],[800,1410,220,95,52,'service'],[1250,1410,250,95,47,'market']])this.build(...b);
  for(const [x,y] of [[105,242],[213,282],[350,236],[340,330],[119,350]]){const c=this.add.graphics().setDepth(this.depth(x,y)+20),sprite=this.add.image(0,0,'__WHITE').setVisible(false);this.paintCar({g:c,sprite,variant:0,color:0x8c634b,wreck:true},x,y,0);this.block(x-33,y-16,66,32);if(x===WRECK.x&&y===WRECK.y){this.questWreck={c,sprite,solid:this.solids[this.solids.length-1]};if(getState().owned){c.setVisible(false);sprite.setVisible(false);this.solids.pop();}}}
  for(const [x,y] of [[920,277],[1000,330],[1078,397],[696,383],[21,624],[351,680],[425,761],[1015,691],[1080,745],[705,725],[504,176],[490,340],[309,35],[1200,345],[1480,365],[1510,590],[1150,600],[1510,895],[1160,900],[1785,385],[2000,380],[1800,850],[1990,1100],[720,1130],[1050,920],[460,965],[65,1115],[220,1150],[80,1360],[480,1360],[1850,1555],[1950,1500],[1170,1400],[1530,1385],[710,1575],[1100,1595]])this.tree(x,y,.75+rnd()*.4);
  for(const y of [416,580,1164,1328])for(let x=180;x<W;x+=250)if(!xs.some(c=>Math.abs(x-c)<90))this.lamp(x,y);
  const key='gal-iso-ground-009';if(this.textures.exists(key))this.textures.remove(key);g.generateTexture(key,3400,2100);g.destroy();const material=this.textureGround(key)||key;this.terrain=null;this.add.image(0,0,material).setOrigin(0).setDepth(-100);
 }
 textureGround(key){
  // Apply cropped original texture as material in world coordinates, not screen-facing decals.
  try{const old=this.textures.get(key).getSourceImage();const id=key+'-material';if(this.textures.exists(id))this.textures.remove(id);const t=this.textures.createCanvas(id,3400,2100);if(!t)return key;const ctx=t.getContext();ctx.drawImage(old,0,0);
  const pattern=k=>{if(!this.textures.exists(k))return null;const im=this.textures.get(k).getSourceImage(),c=document.createElement('canvas');c.width=c.height=64;const g=c.getContext('2d');const side=Math.min(im.width,im.height)*.48;g.drawImage(im,(im.width-side)/2,(im.height-side)/2,side,side,0,0,64,64);return ctx.createPattern(c,'repeat');};
  ctx.save();ctx.setTransform(A,B,-A,B,OX,OY);const paint=(k,rects,alpha)=>{const p=pattern(k);if(!p)return;ctx.fillStyle=p;ctx.globalAlpha=alpha;ctx.globalCompositeOperation='soft-light';for(const [x,y,w,d] of rects)ctx.fillRect(x,y,w,d);};
  paint('surface-asphalt',[[0,434,W,126],[0,1182,W,126],[538,0,114,434],[538,560,114,622],[538,1308,114,H-1308],[1608,0,114,434],[1608,560,114,622],[1608,1308,114,H-1308]],.62);
  paint('surface-paving',[[0,416,W,18],[0,560,W,18],[0,1164,W,18],[0,1308,W,18]],.23);
  paint('surface-gravel',[[36,47,438,350]],.3);ctx.restore();t.refresh();return id;}catch(e){console.warn('Optional ground material:',e.message);return key;}
 }
 avatar(){try{const key='player-sheet';if(!this.textures.exists(key))return;const t=this.textures.get(key),f=t.get(20),b=this.boundsFor(key,20),im=t.getSourceImage(f.sourceIndex),canvas=document.createElement('canvas');canvas.width=canvas.height=96;const ctx=canvas.getContext('2d'),side=Math.min(b.r-b.l,(b.b-b.t)*.4),x=(b.l+b.r-side)/2;ctx.drawImage(im,f.cutX+x,f.cutY+b.t,side,side,0,0,96,96);const el=document.getElementById('avatar');el.style.backgroundImage='url('+canvas.toDataURL('image/png')+')';el.style.backgroundSize='cover';el.querySelector('svg').style.visibility='hidden';}catch(e){}}
 car(g,x,y,a,color,wreck=false,variant=0){
  g.clear();const co=Math.cos(a),si=Math.sin(a),q=(u,v,z)=>[x+u*co-v*si,y+u*si+v*co,z],face=(pts,c,alpha=1)=>this.face(g,pts.map(p=>q(...p)),c,alpha);
  const len=variant===1?29:variant===5?34:31,wide=variant===1||variant===4?15:13,high=variant===1||variant===4?34:28;
  face([[-len,-wide,0],[len,-wide,0],[len+4,wide+4,0],[-len+4,wide+4,0]],0x29251f,.28);
  const solid=(u0,u1,v0,v1,z0,z1,c,top)=>{const sides=[{p:[[u0,v0,z0],[u1,v0,z0],[u1,v0,z1],[u0,v0,z1]],k:.76},{p:[[u1,v0,z0],[u1,v1,z0],[u1,v1,z1],[u1,v0,z1]],k:.67},{p:[[u1,v1,z0],[u0,v1,z0],[u0,v1,z1],[u1,v1,z1]],k:.85},{p:[[u0,v1,z0],[u0,v0,z0],[u0,v0,z1],[u0,v1,z1]],k:.72}];sides.sort((a,b)=>a.p.reduce((s,p)=>s+q(...p)[0]+q(...p)[1],0)-b.p.reduce((s,p)=>s+q(...p)[0]+q(...p)[1],0));for(const s of sides)face(s.p,shade(c,s.k));face([[u0,v0,z1],[u1,v0,z1],[u1,v1,z1],[u0,v1,z1]],top);};
  for(const u of [-20,20])for(const v of [-wide,wide]){const p=project(...q(u,v,4));g.fillStyle(0x282b2a).fillEllipse(p.x,p.y,10,11);g.fillStyle(0x7f827d).fillEllipse(p.x,p.y,4,5);}
  solid(-len,len,-wide,wide,4,15,color,shade(color,1.13));solid(variant===0?-20:-12,16,-wide+3,wide-3,15,high,0x52666b,shade(color,1.05));
  face([[len,-10,8],[len,-5,8],[len,-5,12],[len,-10,12]],0xe9dfb8);face([[len,5,8],[len,10,8],[len,10,12],[len,5,12]],0xe9dfb8);
  face([[-len,-10,8],[-len,-6,8],[-len,-6,12],[-len,-10,12]],0xb64c3c);face([[-len,6,8],[-len,10,8],[-len,10,12],[-len,6,12]],0xb64c3c);
  if(wreck)for(const [u,v] of [[-24,-5],[22,7],[-8,10]])face([[u,v,15.2],[u+5,v,15.2],[u+6,v+3,15.2],[u,v+4,15.2]],0x6e4a36);
 }
 vehicleFrame(variant,a,wreck){
  const model=['ru-hatchback','ru-offroad','de-sport-sedan','jp-sport-coupe','cn-crossover','us-muscle'][variant],base=wreck?'wreck-wreck':'car-'+model,topKey=base+'-top',sideKey=base+(wreck?'-side-left':'-side');if(!this.textures.exists(topKey)||!this.textures.exists(sideKey)||!this.textures.createCanvas)return null;
  const step=Math.round(a/(Math.PI/16)),n=(step%32+32)%32,id='gal-car-012-'+(wreck?'wreck':model)+'-'+n;this.carFrames.set(id,++this.frameClock);if(this.textures.exists(id))return id;
  try{const t=this.textures.createCanvas(id,480,396);if(!t)return null;const ctx=t.getContext(),top=this.textures.get(topKey).getSourceImage(),side=this.textures.get(sideKey).getSourceImage(),tb=this.boundsFor(topKey,'__BASE'),sb=this.boundsFor(sideKey,'__BASE'),a=n*Math.PI/16,co=Math.cos(a),si=Math.sin(a),l=variant===5?34:variant===1?29:31,v=variant===1||variant===4?15:13,h=variant===1||variant===4?33:27;
  const q=(u,w,z)=>{const xx=u*co-w*si,yy=u*si+w*co;return{x:240+(xx-yy)*A*4.8,y:270+((xx+yy)*B-z)*4.8};};
  const poly=(ps,col)=>{ctx.beginPath();ps.forEach((p,i)=>i?ctx.lineTo(p.x,p.y):ctx.moveTo(p.x,p.y));ctx.closePath();ctx.fillStyle=col;ctx.fill();};
  poly([q(-l,-v,0),q(l,-v,0),q(l+3,v+4,0),q(-l+3,v+4,0)],'rgba(25,23,20,.36)');
  // The actual side view is placed on the camera-facing vertical plane, then the actual top is projected.
  ctx.imageSmoothingEnabled=true;ctx.imageSmoothingQuality='high';const near=co-si>=0?v:-v,sideSrc=[sb.l,sb.t,sb.r-sb.l,sb.b-sb.t];this.faceImage(ctx,side,sideSrc,q(l,near,h),q(-l,near,h),q(l,near,0));
  const frontNear=co+si>=0?l:-l,paint=wreck?'#805139':['#456d91','#687047','#393b42','#a42f26','#c5c6c1','#674584'][variant],front=frontNear>0;
  // Shaped bumper inside the silhouette: no oversized rectangular front plane.
  const end=(u,z)=>q(frontNear-Math.sign(frontNear)*1.5,u,z);
  poly([end(-v+2,5),end(v-2,5),end(v,8),end(v-1,13),end(-v+1,13),end(-v,8)],paint);
  poly([end(-v+2,5),end(v-2,5),end(v-2,7),end(-v+2,7)],'#292b2a');
  if(front){poly([end(-v*.45,8),end(v*.45,8),end(v*.45,12),end(-v*.45,12)],'#252b2c');for(const u of [-v+2,v-7])poly([end(u,10),end(u+5,10),end(u+5,13),end(u,13)],'#ddd8b9');}
  else for(const u of [-v+2,v-7])poly([end(u,9),end(u+5,9),end(u+5,13),end(u,13)],'#a62c28');
  let topIm=top,src=[tb.l,tb.t,tb.r-tb.l,tb.b-tb.t];if(src[3]>src[2]){const cv=document.createElement('canvas');cv.width=src[3];cv.height=src[2];const cx=cv.getContext('2d');cx.translate(0,cv.height);cx.rotate(-Math.PI/2);cx.drawImage(top,...src,0,0,src[2],src[3]);topIm=cv;src=[0,0,cv.width,cv.height];}
  this.faceImage(ctx,topIm,src,q(l,-v,16),q(-l,-v,16),q(l,v,16));t.refresh();return id;}catch(e){return null;}
 }
 paintCar(c,x,y,a){const frame=this.vehicleFrame(c.variant,a,c.wreck);if(frame&&c.sprite){const p=project(x,y);c.g.setVisible(false);c.sprite.setVisible(true).setTexture(frame).setOrigin(.5,270/396).setScale(1/4.8).setPosition(p.x,p.y).setDepth(this.depth(x,y)+18);c.frameKey=frame;}else{c.sprite?.setVisible(false);c.g.setVisible(true).setDepth(this.depth(x,y)+18);this.car(c.g,x,y,a,c.color,!!c.wreck,c.variant);}
  if(c.wreck)return;this.vehicleDetails(c,x,y,a,!!frame);
 }
 vehicleDetails(c,x,y,a,textured){
  if(!c.detail){c.detail=this.add.graphics();c.plateText=this.add.text(0,0,c.plate||'',{fontFamily:'Arial',fontSize:'32px',fontStyle:'bold',color:'#151515',padding:{x:0,y:0}}).setOrigin(.5);}
  const g=c.detail,depth=this.depth(x,y)+18.2;g.clear().setDepth(depth);c.plateText.setDepth(depth+.01);
  const aDraw=textured?Math.round(a/(Math.PI/16))*Math.PI/16:a,co=Math.cos(aDraw),si=Math.sin(aDraw),v=c.variant===1||c.variant===4?15:13,l=c.variant===5?34:c.variant===1?29:31;
  const q=(u,w,z)=>[x+u*co-w*si,y+u*si+w*co,z],p=(u,w,z)=>project(...q(u,w,z));
  const front=co+si>=0,near=co-si>=0?v:-v,spin=c.spin||0,steer=c.steer||0;
  // The wheel is a projected circular plane: tire, rim and rotating spokes. Steer only the front axle.
  if(Math.abs(co-si)>.12){for(const axle of [-l*.61,l*.61]){const radius=c.variant===1||c.variant===4?7:6.1,zc=radius+.4,ang=axle>0?steer:0;const wheel=(t,r)=>q(axle+Math.cos(t)*r*Math.cos(ang),near+.5*Math.sign(near)+Math.cos(t)*r*Math.sin(ang),zc+Math.sin(t)*r);
   const disk=(r,col)=>this.face(g,Array.from({length:24},(_,j)=>wheel(j*Math.PI/12,r)),col);
   disk(radius,0x242729);disk(radius*.70,0x55595c);disk(radius*.57,0xa0a5a5);disk(radius*.47,0x363b3e);
   for(let j=0;j<5;j++){const t=spin+j*2*Math.PI/5;this.line(g,[wheel(t,radius*.14),wheel(t,radius*.52)],0xb6b8b8,.85);}
   disk(radius*.13,0xa4a8a8);
  }}
  // License plate: nominal 520 × 112 mm relative to vehicle dimensions, projected on the actual bumper.
  const visible=Math.abs(co+si)>.22&&!!c.plate;const faceU=(front?1:-1)*(l-.8),z=front?9.1:10.1,half=4,hh=.88;
  c.plateText.setVisible(visible);if(!visible)return;
  this.face(g,[q(faceU,-half,z-hh),q(faceU,half,z-hh),q(faceU,half,z+hh),q(faceU,-half,z+hh)],0xecece4);
  const p0=p(faceU,-half,z),p1=p(faceU,half,z),pc=p(faceU,0,z),width=Math.hypot(p1.x-p0.x,p1.y-p0.y);let angle=Math.atan2(p1.y-p0.y,p1.x-p0.x);if(angle>Math.PI/2)angle-=Math.PI;if(angle< -Math.PI/2)angle+=Math.PI;
  c.plateText.setPosition(pc.x,pc.y).setRotation(angle).setScale(Math.min(width*.91/Math.max(1,c.plateText.width),1.25/Math.max(1,c.plateText.height))).setVisible(true);
 }
 trimVehicleFrames(){if(this.carFrames.size<=46)return;const used=new Set(this.routes.flatMap(r=>r.cars.map(c=>c.frameKey)));for(const k of this.carFrames.keys())if(k.includes('-wreck-'))used.add(k);const order=[...this.carFrames].sort((a,b)=>a[1]-b[1]);for(const [k] of order){if(this.carFrames.size<=46)break;if(used.has(k))continue;this.textures.remove(k);this.carFrames.delete(k);}}
 roundedRoute(x0,y0,x1,y1,r,reverse){const p=[],arc=(cx,cy,a0)=>{for(let i=0;i<=12;i++){const a=a0+Math.PI/2*i/12;p.push({x:cx+r*Math.cos(a),y:cy+r*Math.sin(a)});}};arc(x1-r,y0+r,-Math.PI/2);arc(x1-r,y1-r,0);arc(x0+r,y1-r,Math.PI/2);arc(x0+r,y0+r,Math.PI);if(reverse)p.reverse();p.push({...p[0]});const segments=[];let total=0;for(let i=0;i<p.length-1;i++){const a=p[i],b=p[i+1],len=Math.hypot(b.x-a.x,b.y-a.y);if(len<.001)continue;segments.push({a,b,len,start:total});total+=len;}return{segments,total,cars:[]};}
 routePoint(r,s){s=((s%r.total)+r.total)%r.total;const q=r.segments.find(v=>s<v.start+v.len)||r.segments[r.segments.length-1],t=(s-q.start)/q.len;return{x:q.a.x+(q.b.x-q.a.x)*t,y:q.a.y+(q.b.y-q.a.y)*t,a:Math.atan2(q.b.y-q.a.y,q.b.x-q.a.x)};}
 createTraffic(){const colors=[0x3c6c93,0x777b54,0x434751,0x9a3e36,0xd1d0c8,0x80558d];this.routes=[this.roundedRoute(622,524,1638,1218,23,false),this.roundedRoute(568,470,1692,1272,23,true)];for(let k=0;k<2;k++){const r=this.routes[k];for(let i=0;i<7;i++){let s=r.total*(i+(k?.45:0))/7,p=this.routePoint(r,s);const g=this.add.graphics().setDepth(this.depth(p.x,p.y)+18),variant=(i+k*2)%6,color=colors[variant];this.car(g,p.x,p.y,p.a,color,false,variant);if(this.carContains(p,getState().x,getState().y,variant,15)){s=(s+95)%r.total;p=this.routePoint(r,s);this.car(g,p.x,p.y,p.a,color,false,variant);g.setDepth(this.depth(p.x,p.y)+18);}const car={s,g,color,variant,pos:p,spin:0,steer:0,plate:'А'+String(101+k*7+i).padStart(3,'0')+'МР 124',sprite:this.add.image(0,0,'__WHITE').setVisible(false),speed:70,cruise:66+(i%3)*7};this.paintCar(car,p.x,p.y,p.a);r.cars.push(car);}}}
 updateTraffic(dt){const state=getState();for(const r of this.routes){const old=r.cars.map(c=>c.s);for(let i=0;i<r.cars.length;i++){const c=r.cars[i],gap=(old[(i+1)%old.length]-old[i]+r.total)%r.total||r.total,look=Math.max(8,c.speed*.55),ahead=this.routePoint(r,c.s+look),stop=this.carContains(ahead,state.x,state.y,c.variant,16),desired=stop?0:Math.min(c.cruise,Math.max(0,(gap-91)*1.3));c.speed+=Math.max(-110*dt,Math.min(45*dt,desired-c.speed));let step=Math.min(Math.max(0,c.speed)*dt,Math.max(0,gap-82));const next=this.routePoint(r,c.s+step);if(this.carContains(next,state.x,state.y,c.variant,11)){step=0;c.speed=0;}c.s=(c.s+step)%r.total;const last=c.pos,p=c.pos=this.routePoint(r,c.s),aheadTurn=this.routePoint(r,c.s+18),da=Math.atan2(Math.sin(aheadTurn.a-p.a),Math.cos(aheadTurn.a-p.a));c.spin=((c.spin||0)+step/6.1)%(Math.PI*2);c.steer=(c.steer||0)+(Math.max(-.55,Math.min(.55,da*1.15))-(c.steer||0))*Math.min(1,dt*9);this.paintCar(c,p.x,p.y,p.a);}}}
 boundsFor(key,frame){const k=key+':'+frame;if(this.frameBounds.has(k))return this.frameBounds.get(k);const t=this.textures.get(key),f=t.get(frame),im=t.getSourceImage(f.sourceIndex);let b={l:0,t:0,r:f.cutWidth,b:f.cutHeight,w:f.cutWidth,h:f.cutHeight};try{const c=document.createElement('canvas');c.width=f.cutWidth;c.height=f.cutHeight;const g=c.getContext('2d',{willReadFrequently:true});g.drawImage(im,f.cutX,f.cutY,f.cutWidth,f.cutHeight,0,0,c.width,c.height);const data=g.getImageData(0,0,c.width,c.height).data;let l=c.width,r=0,t=c.height,d=0;for(let y=0;y<c.height;y++)for(let x=0;x<c.width;x++)if(data[(y*c.width+x)*4+3]>100){l=Math.min(l,x);r=Math.max(r,x+1);t=Math.min(t,y);d=Math.max(d,y+1);}if(r>l&&d>t)b={l,t,r,b:d,w:c.width,h:c.height};}catch(e){}this.frameBounds.set(k,b);return b;}
 fitPerson(s,key,f,h){const b=this.boundsFor(key,f);s.setOrigin((b.l+b.r)/2/b.w,b.b/b.h).setScale(h/Math.max(1,b.b-b.t));return s;}
 person(key,x,y,h,frame){const p=project(x,y),c=this.add.container(p.x,p.y).setDepth(this.depth(x,y));const g=this.add.graphics();g.fillStyle(0x29251f,.28).fillEllipse(3,1,20,8);c.add(g);let sprite=null;if(this.textures.exists(key)){sprite=this.add.sprite(0,0,key,frame);this.fitPerson(sprite,key,frame,h);c.add(sprite);}else{g.fillStyle(0x453e37).fillRoundedRect(-6,-19,12,19,3);g.fillStyle(0xa85e43).fillRoundedRect(-8,-33,16,17,4);g.fillStyle(0xd3aa84).fillCircle(0,-37,7);}return {c,sprite};}
 placePlayer(){const s=getState(),p=project(s.x,s.y);this.player.setPosition(p.x,p.y).setDepth(this.depth(s.x,s.y));}
 create(){this.drawMap();this.createTraffic();const s=getState();if(this.blocked(s.x,s.y)){s.x=START.x;s.y=START.y;}const hero=this.person('player-sheet',s.x,s.y,42,20);this.player=hero.c;this.hero=hero.sprite;this.avatar();this.person('grandma-sheet',NPC.x,NPC.y,34,20);this.block(NPC.x-6,NPC.y-6,12,12);
 for(const [id,x,y,h] of [['mechanic',840,632,42],['dealer',185,616,42],['racer',1010,590,40],['police',477,598,45],['businessman',1030,390,43],['street-racer',395,630,41]]){this.person('npc-'+id,x,y,h,'__BASE');this.block(x-6,y-6,12,12);}
 if(this.blocked(s.x,s.y)||this.trafficBlocked(s.x,s.y)){s.x=START.x;s.y=START.y;this.placePlayer();}
 const np=project(NPC.x,NPC.y,49);this.add.text(np.x,np.y,'Старушка',{fontFamily:'Arial',fontSize:'11px',color:'#fff',backgroundColor:'#30312d',padding:{x:4,y:3}}).setOrigin(.5).setDepth(10000);this.goalRing=this.add.graphics().setDepth(9999);this.marker=this.add.text(0,0,'!',{fontFamily:'Arial',fontSize:'20px',fontStyle:'bold',color:'#30251a',backgroundColor:'#ffbf69',padding:{x:7,y:2}}).setOrigin(.5).setDepth(10001);
 const p=project(s.x,s.y),c=this.cameras.main;c.centerOn(p.x,p.y);this.applyZoom();this.focusPlayer();this.scale.on('resize',()=>this.applyZoom());this.bindInput();onReady(this);}
 cameraButton(){const b=document.getElementById('focusPlayer');if(b){b.classList.toggle('camera-follow',this.following);b.setAttribute('aria-pressed',String(this.following));b.title=this.following?'Камера следует за героем':'Вернуться к герою';}}
 focusGoal(){const g=objective();if(!g)return;this.detachCamera();const p=project(g.x,g.y);this.cameraCenter={x:p.x,y:p.y-30};this.setCameraCenter();}
 focusPlayer(){const c=this.cameras.main,p=project(getState().x,getState().y);this.following=true;this.cameraCenter=null;c.centerOn(p.x,p.y);c.startFollow(this.player,true,.12,.12);this.cameraButton();}
 detachCamera(){if(!this.following)return;const c=this.cameras.main;this.cameraCenter={x:c.scrollX+c.width/2,y:c.scrollY+c.height/2};if(!Number.isFinite(this.cameraCenter.x)||!Number.isFinite(this.cameraCenter.y))this.cameraCenter=project(getState().x,getState().y);c.stopFollow();this.following=false;this.cameraButton();}
 panCamera(dx,dy){this.detachCamera();const c=this.cameras.main,z=c.zoom||1,p=this.cameraCenter;p.x-=dx/z;p.y-=dy/z;this.setCameraCenter();}
 setCameraCenter(){if(this.following||!this.cameraCenter)return;const c=this.cameras.main,z=c.zoom||1,hx=c.width/z/2,hy=c.height/z/2,p=this.cameraCenter;const clamp=(v,h,n)=>h*2>=n?n/2:Math.max(h,Math.min(n-h,v));p.x=clamp(p.x,hx,3400);p.y=clamp(p.y,hy,2100);c.centerOn(p.x,p.y);}
 applyZoom(){const c=this.cameras.main,base=Math.min(1.7,(c.width>c.height?c.height/330:c.width/285)),z=Math.max(.16,Math.min(14,base*getZoom()));c.setZoom(z);const px=Math.max(0,(c.width/z-3400)/2),py=Math.max(0,(c.height/z-2100)/2);c.setBounds(-px,-py,3400+2*px,2100+2*py);this.setCameraCenter();document.getElementById('zoomReset').textContent=Math.round(z/base*100)+'%';}
 clearMove(){this.path=[];this.pointers.clear();this.pinch=null;this.ignoreTap=false;this.dragging=false;}
 moveTo(x,y){const s=getState(),end={x:Math.max(14,Math.min(W-14,x)),y:Math.max(14,Math.min(H-14,y))};this.waitTime=0;this.path=pathfind(s,end,(a,b)=>this.blocked(a,b),W,H);return this.path.length>0;}
 bindInput(){const canvas=this.game.canvas;canvas.style.touchAction='none';const point=e=>{const r=canvas.getBoundingClientRect();return{x:(e.clientX-r.left)*this.scale.width/r.width,y:(e.clientY-r.top)*this.scale.height/r.height};};
 const dist=()=>{const [a,b]=this.pointers.values();return a&&b?Math.hypot(a.x-b.x,a.y-b.y):0;};
 const down=e=>{if(modal()||(e.pointerType==='mouse'&&e.button!==0))return;e.preventDefault();const p=point(e);if(!this.pointers.size){this.dragging=false;this.ignoreTap=false;}this.pointers.set(e.pointerId,{...p,sx:p.x,sy:p.y});try{canvas.setPointerCapture(e.pointerId);}catch(_){}if(this.pointers.size>=2){this.pinch={d:Math.max(8,dist()),z:getZoom()};this.ignoreTap=true;this.dragging=false;this.path=[];}};
 const move=e=>{const p=this.pointers.get(e.pointerId);if(!p)return;e.preventDefault();const q=point(e),dx=q.x-p.x,dy=q.y-p.y;Object.assign(p,q);
 if(this.pinch&&this.pointers.size>=2){setZoom(this.pinch.z*dist()/this.pinch.d);return;}
 if(this.ignoreTap&&!this.dragging)return;
 if(this.pointers.size===1){if(!this.dragging&&Math.hypot(q.x-p.sx,q.y-p.sy)>9){this.dragging=true;this.ignoreTap=true;this.path=[];keyboard.clear();this.panCamera(q.x-p.sx,q.y-p.sy);}else if(this.dragging)this.panCamera(dx,dy);}};
 const up=e=>{const p=this.pointers.get(e.pointerId);if(!p)return;e.preventDefault();const q=point(e),tap=!this.ignoreTap&&!this.pinch&&!this.dragging&&this.pointers.size===1&&Math.hypot(q.x-p.sx,q.y-p.sy)<=9;this.pointers.delete(e.pointerId);if(!this.pointers.size){this.pinch=null;this.ignoreTap=false;this.dragging=false;}if(!tap||modal())return;const w=this.cameras.main.getWorldPoint(q.x,q.y),goal=objective(),gp=project(goal.x,goal.y),s=getState();if(!s.owned&&(Math.hypot(w.x-gp.x,w.y-(gp.y-15))<33||Math.hypot(w.x-gp.x,w.y-(gp.y-(s.quest&&!s.found?42:65)))<23)){if(Math.hypot(s.x-goal.x,s.y-goal.y)<=62)onInteract();else this.moveTo(goal.x,goal.y+35);return;}const v=unproject(w.x,w.y);this.moveTo(v.x,v.y);};
 const cancel=e=>{this.pointers.delete(e.pointerId);if(!this.pointers.size){this.pinch=null;this.ignoreTap=false;this.dragging=false;}};const wheel=e=>{e.preventDefault();if(!modal())setZoom(getZoom()*Math.exp(-e.deltaY*.0012));};const handlers={pointerdown:down,pointermove:move,pointerup:up,pointercancel:cancel,lostpointercapture:cancel,wheel};for(const [k,v] of Object.entries(handlers))canvas.addEventListener(k,v,{passive:false});this.events.once('shutdown',()=>{for(const [k,v] of Object.entries(handlers))canvas.removeEventListener(k,v);});}
 update(_time,delta){if(!this.player)return;const s=getState(),dt=Math.min(.05,delta/1000),ox=s.x,oy=s.y;
 if(!modal()&&!this.pinch&&!this.dragging){let sx=Number(keyboard.has('right'))-Number(keyboard.has('left')),sy=Number(keyboard.has('down'))-Number(keyboard.has('up')),dx=0,dy=0;if(sx||sy){this.path=[];dx=(sx/A+sy/B)/2;dy=(sy/B-sx/A)/2;const n=Math.hypot(dx,dy);dx=dx/n*100;dy=dy/n*100;}else if(this.path.length){const p=this.path[0];dx=p.x-s.x;dy=p.y-s.y;if(Math.hypot(dx,dy)<.6){this.path.shift();dx=dy=0;}}
 const n=Math.hypot(dx,dy);if(n){const step=Math.min(142*dt,n),nx=s.x+dx/n*step,ny=s.y+dy/n*step;if(this.segmentFree(s.x,s.y,nx,ny,true)){s.x=nx;s.y=ny;this.waitTime=0;}else if(sx||sy){if(this.segmentFree(s.x,s.y,nx,s.y,true))s.x=nx;if(this.segmentFree(s.x,s.y,s.x,ny,true))s.y=ny;}else if(this.path.length){const goal=this.path[this.path.length-1];if(!this.segmentFree(s.x,s.y,nx,ny,false)){this.moveTo(goal.x,goal.y);}else{this.waitTime+=dt;if(this.waitTime>.45){this.waitTime=0;const alt=pathfind(s,goal,(a,b)=>this.blocked(a,b)||this.trafficBlocked(a,b),W,H);if(alt.length&&Math.hypot(alt[alt.length-1].x-goal.x,alt[alt.length-1].y-goal.y)<2)this.path=alt;}}}}}
 if(!modal())this.updateTraffic(dt);if(++this.visualTick%60===0)this.trimVehicleFrames();
 this.placePlayer();const mx=s.x-ox,my=s.y-oy,moving=Math.hypot(mx,my)>.01;if(moving){this.walk+=dt*8;const vx=(mx-my)*A,vy=(mx+my)*B;this.direction=(Math.round(Math.atan2(vx,-vy)/(Math.PI/4))+8)%8;}if(this.hero){const frame=this.direction*5+(moving?1+Math.floor(this.walk)%4:0);if(String(this.hero.frame.name)!==String(frame)){this.hero.setFrame(frame);this.fitPerson(this.hero,'player-sheet',frame,42);}}
 if(s.owned&&this.questWreck){const w=this.questWreck;w.c.setVisible(false);w.sprite.setVisible(false);this.solids=this.solids.filter(v=>v!==w.solid);this.questWreck=null;}const goal=objective(),p=project(goal.x,goal.y,s.quest&&!s.found?42:65),active=!s.owned;this.marker.setPosition(p.x,p.y).setVisible(active);this.goalRing.clear();if(active){const q=project(goal.x,goal.y),pulse=.5+.5*Math.sin(_time/240);this.goalRing.fillStyle(0xffbf69,.09+pulse*.10).fillEllipse(q.x,q.y,75,43);this.goalRing.lineStyle(2,0xffcb71,.65+pulse*.35).strokeEllipse(q.x,q.y,75,43);}const cam=this.cameras.main,z=cam.zoom||1,gx=(p.x-cam.scrollX-cam.width/2)*z+cam.width/2,gy=(p.y-cam.scrollY-cam.height/2)*z+cam.height/2;onTick({x:gx,y:gy,width:cam.width,height:cam.height});this.lastSave+=dt;if(this.lastSave>2){this.lastSave=0;save();}}
};
}};
})();