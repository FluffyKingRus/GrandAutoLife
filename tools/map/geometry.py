"""Build meter-space geometry from the manually traced approved reference. No runtime image."""
import json, math, sys
from landscape import build_landscape
from pathlib import Path
from shapely import constrained_delaunay_triangles
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from shapely.geometry.polygon import orient

D=json.loads(Path(sys.argv[1]).read_text()); W,H=D['reference_px']; S=D['pixels_per_metre']; A=math.radians(D['camera_pitch_deg']); SIN=math.sin(A); COS=math.cos(A)
HALF=D['lane_width_m']; SIDE=D['sidewalk_width_m']; meshes={}
def world(p,height=0): return ((p[0]-W/2)/S,(p[1]-H/2+height*S*COS)/(S*SIN))
def screen(p,height=0): return (p[0]*S+W/2,p[1]*S*SIN+H/2-height*S*COS)
def catmull(points):
    out=[]
    for i in range(len(points)-1):
        a,b,c,d=points[max(0,i-1)],points[i],points[i+1],points[min(len(points)-1,i+2)]
        n=max(3,math.ceil(math.dist(b,c)/0.55))
        for k in range(n):
            t=k/n
            out.append(tuple(.5*((2*b[j])+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(-a[j]+3*b[j]-3*c[j]+d[j])*t*t*t) for j in (0,1)))
    return out+[points[-1]]
def mesh(name): return meshes.setdefault(name,{'vertices':[],'faces':[]})
def face(name,points):
    m=mesh(name); n=len(m['vertices']); m['vertices'].extend([[round(c,5) for c in p] for p in points]); m['faces'].append(list(range(n,n+len(points))))
def polys(g):
    if g.geom_type=='Polygon': yield g
    elif hasattr(g,'geoms'):
        for p in g.geoms: yield from polys(p)
def flat(name,g,h):
    for poly in polys(g):
        if poly.area<1e-7: continue
        for tri in constrained_delaunay_triangles(poly).geoms:
            p=list(orient(tri,sign=1).exterior.coords)[:-1]
            face(name,[(x,-z,h) for x,z in reversed(p)])
def cliff(name,poly,top,bottom):
    ring=list(orient(poly,sign=1).exterior.coords)
    center=poly.centroid
    for i,(p,q) in enumerate(zip(ring,ring[1:])):
        def base(v):
            dx,dz=v[0]-center.x,v[1]-center.y; n=math.hypot(dx,dz) or 1
            return v[0]+dx/n*.6,v[1]+dz/n*.6
        bp,bq=base(p),base(q)
        mid=((p[0]+q[0])/2,(p[1]+q[1])/2)
        m=((bp[0]+bq[0])/2,(bp[1]+bq[1])/2)
        color=f'{name}_{i%3}'
        face(color,[(mid[0],-mid[1],top),(m[0],-m[1],bottom+0.35),(bp[0],-bp[1],bottom),(p[0],-p[1],top)])
        face(color,[(q[0],-q[1],top),(bq[0],-bq[1],bottom),(m[0],-m[1],bottom+0.35),(mid[0],-mid[1],top)])
node={k:world(v) for k,v in D['nodes'].items()}; paths=[]; degree={k:0 for k in node}
for a,b,kind,pts in D['roads']:
    line=LineString(catmull([node[a],*[world(p) for p in pts],node[b]])); paths.append((a,b,kind,line)); degree[a]+=1;degree[b]+=1
road=unary_union([l.buffer(HALF,quad_segs=12) for _,_,_,l in paths]).buffer(2.0,quad_segs=12).buffer(-2.0,quad_segs=12).simplify(.015,preserve_topology=True)
walk=road.buffer(SIDE,quad_segs=12)
land,environment_report,extension_strip=build_landscape(D,world,catmull,face,flat,road,walk)
assert road.geom_type=='Polygon', 'road network disconnected'
# Round the mouth of the beach road into the existing bend and open the curb.
beach_entry=LineString(catmull([(-91,23),(-99,23),(-103,24),(-105,27),(-105,29)])).buffer(3.2,cap_style=2)
extension_strip=extension_strip.union(beach_entry)
flat('sidewalk',walk.difference(road.union(extension_strip)),.13)
flat('asphalt',road.union(beach_entry),.06)
for p in polys(road):
    for ring in [p.exterior,*p.interiors]:
        for (x,z),(xx,zz) in zip(ring.coords,list(ring.coords)[1:]):
            part=LineString([(x,z),(xx,zz)]).difference(extension_strip.buffer(.018))
            for seg in (part.geoms if hasattr(part,'geoms') else [part]):
                if seg.geom_type!='LineString' or seg.length<.001:continue
                for a,b in zip(seg.coords,list(seg.coords)[1:]):
                    face('curb',[(a[0],-a[1],.06),(b[0],-b[1],.06),(b[0],-b[1],.13),(a[0],-a[1],.13)])
clear=unary_union([Point(node[k]).buffer(5.5) for k,v in degree.items() if v>=3])
for a,b,kind,line in paths:
    for dist in range(1,math.floor(line.length),4):
        d0=float(dist);d1=min(d0+2.2,line.length)
        if d1-d0<.8:continue
        pts=[line.interpolate(d0+(d1-d0)*i/4) for i in range(5)]
        seg=LineString(pts).buffer(.085,cap_style=2).difference(clear).intersection(road.buffer(-.15))
        flat('yellow' if kind=='main' else 'white',seg,.075)
# Zebra bars always run parallel to traffic, with their row spanning the road.
# At ambiguous junctions select the intended approach explicitly, then snap to its centreline.
crosswalk_edges=[("west_a","west_mid"),("west_b","west_cross"),("spur_junction","spur_end"),("west_mid","west_cross"),("west_bottom","west_cross"),("west_mid","west_bottom"),("east_entry","east_center"),("east_entry","east_upper_left"),("east_upper_left","east_upper_mid"),("east_top","east_upper_mid"),("east_upper_mid","east_upper_right"),("east_upper_mid","east_center"),("east_center","east_inner_top"),("east_lower_left","east_lower_mid"),("east_lower_mid","east_inner_top"),("east_lower_right","east_lower_join")]
assert len(crosswalk_edges)==len(D['crosswalks'])
crosswalk_report=[]
for (px,py,_),edge in zip(D['crosswalks'],crosswalk_edges):
    line=next(l for a,b,_,l in paths if (a,b)==edge or (b,a)==edge)
    d=line.project(Point(world((px,py))))
    # Move crossings away from the actual junction centre if the reference marker was on it.
    d=max(4.7,min(line.length-4.7,d)) if line.length>=9.4 else line.length*.5
    p=line.interpolate(d);a=line.interpolate(max(0,d-.5));b=line.interpolate(min(line.length,d+.5))
    ux,uz=b.x-a.x,b.y-a.y;n=math.hypot(ux,uz);ux/=n;uz/=n;vx,vz=-uz,ux
    x,z=p.x,p.y
    coverage=0
    for j in range(-4,5):
        off=j*.69
        corners=[(x+ux*a+vx*(off+b),z+uz*a+vz*(off+b)) for a,b in [(-1,-.20),(1,-.20),(1,.20),(-1,.20)]]
        stripe=Polygon(corners).intersection(road.buffer(-.12))
        coverage+=stripe.area
        flat('white',stripe,.08)
    assert coverage>5.0,(edge,coverage)
    crosswalk_report.append({"road":"/".join(edge),"center":[round(x,3),round(z,3)],"angle_deg":round(math.degrees(math.atan2(uz,ux)),2),"paint_area":round(coverage,2)})
# Two yield marking bands from the reference.
for cx,cy,angle in [(545,514,-48),(485,580,132)]:
    theta=math.radians(angle); ux,uz=math.cos(theta),math.sin(theta)/SIN; norm=math.hypot(ux,uz);ux/=norm;uz/=norm;vx,vz=-uz,ux
    x,z=world((cx,cy))
    for j in [-1,0,1]:
        off=j*1.7
        tri=Polygon([(x+ux*a+vx*(off+b),z+uz*a+vz*(off+b)) for a,b in [(0.8,0),(-0.55,-0.65),(-0.55,0.65)]])
        outline=tri.difference(tri.buffer(-.13)).intersection(road.buffer(-.15))
        flat('white',outline,.085)
# Measure the road profile in world metres away from other road segments.
widths=[]
for index,(a,b,kind,line) in enumerate(paths):
    others=unary_union([l for i,(_,_,_,l) in enumerate(paths) if i!=index])
    for distance in range(8,math.floor(line.length)-7,3):
        p=line.interpolate(distance)
        if p.distance(others)>10 and p.distance(clear)>2:
            widths.append(p.distance(road.boundary)*2)
assert len(widths)>25 and max(abs(w-2*HALF) for w in widths)<.18, (min(widths),max(widths))
plots={k:list(world(p)) for k,p in D['reserved_plots']}; assert all(land.contains(Point(p)) and not walk.contains(Point(p)) for p in plots.values()),'reserved plot intersects road'
graph={k:set() for k in node}
for a,b,_,l in paths:graph[a].add(b);graph[b].add(a)
def visit(start,blocked=None):
    seen={start}; stack=[start]
    while stack:
        a=stack.pop()
        for b in graph[a]:
            if b not in seen and frozenset((a,b))!=blocked:seen.add(b);stack.append(b)
    return seen
assert len(visit('west_end'))==len(node)
assert 'east_entry' not in visit('west_end',frozenset(('gate','east_entry')))
report={'lane_width_m':HALF,'road_width_m':HALF*2,'sidewalk_width_m':SIDE,'width_samples':len(widths),'sampled_width_range_m':[round(min(widths),3),round(max(widths),3)],'road_segments':len(paths),'junctions':sum(v>=3 for v in degree.values()),'road_area_m2':round(road.area,1),'plots':plots,'camera_pitch_deg':D['camera_pitch_deg'],'mesh_triangles':{k:sum(len(f)-2 for f in m['faces']) for k,m in meshes.items()}}
report['environment']=environment_report
report['crosswalks']=crosswalk_report
Path(sys.argv[2]).write_text(json.dumps({'meshes':meshes,'report':report},separators=(',',':')));print(json.dumps(report,indent=2))
