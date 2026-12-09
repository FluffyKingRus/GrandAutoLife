"""Validate three new business compounds against actual existing road and coast geometry."""
import sys,json,math
from pathlib import Path
from shapely.geometry import Polygon,Point,LineString,box
from shapely.ops import unary_union,nearest_points
from shapely.affinity import rotate,translate
from shapely import constrained_delaunay_triangles
D=json.loads(Path(sys.argv[1]).read_text())
W,H=D['reference_px'];S=D['pixels_per_metre'];SIN=math.sin(math.radians(D['camera_pitch_deg']))
def world(p):return ((p[0]-W/2)/S,(p[1]-H/2)/S/SIN)
def catmull(points):
    out=[]
    for i in range(len(points)-1):
        a,b,c,d=points[max(0,i-1)],points[i],points[i+1],points[min(len(points)-1,i+2)]
        n=max(3,math.ceil(math.dist(b,c)/.55))
        for k in range(n):
            t=k/n
            out.append(tuple(.5*(2*b[j]+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(-a[j]+3*b[j]-3*c[j]+d[j])*t*t*t) for j in (0,1)))
    return out+[points[-1]]
roads=unary_union([LineString(catmull([world(D['nodes'][a]),*[world(p) for p in pts],world(D['nodes'][b])])).buffer(D['lane_width_m'],quad_segs=12) for a,b,_,pts in D['roads']]).buffer(2,quad_segs=12).buffer(-2,quad_segs=12).simplify(.015,preserve_topology=True)
walk=roads.buffer(D['sidewalk_width_m'],quad_segs=12)
coast=sorted([world(p) for p in D['coast'] if -20<=p[0]<=1650 and p[1]>=590])
land=Polygon(coast+[(coast[-1][0],-64),(coast[0][0],-64)])
specs=[('parts_market_lv5',(-68,16),14,10),('recycling_plant_lv5',(10,-25),24,12),('garage_coop_lv5',(-1,15),28,18)]
def tris(g):
    if g.geom_type!='Polygon':return [t for p in g.geoms if p.geom_type=='Polygon' for t in tris(p)]
    return [list(t.exterior.coords)[:-1] for t in constrained_delaunay_triangles(g).geoms if t.area>1e-6]
sites=[];result={}
for name,(x,z),w,d in specs:
    def to_world(p):return translate(rotate(p,-35,origin=(0,0)),xoff=x,yoff=z)
    def to_local(p):return rotate(translate(p,xoff=-x,yoff=-z),35,origin=(0,0))
    rect=box(-w/2,-d/2,w/2,d/2)
    site=to_world(rect)
    assert site.distance(walk)>.12,(name,'road clearance',site.distance(walk))
    assert land.buffer(-1).covers(site),(name,'coast')
    assert all(not site.intersects(p) for p in sites),(name,'site overlap')
    sites.append(site)
    # Choose access from the free front apron for market and recycler; cooperative
    # access uses the left end of its common central aisle or front apron.
    candidates=[(0,d/2)]
    if name=='garage_coop_lv5':candidates=[(-w/2,1.3),(w/2,1.3),(5.0,d/2)]
    if name=='recycling_plant_lv5':candidates=[(6.7,d/2),(9.5,d/2),(w/2,2.4)]
    options=[]
    for local in candidates:
        start=to_world(Point(local))
        end=nearest_points(start,roads)[1]
        line=LineString([start,end])
        if line.length<.05:continue
        # The connector stays outside its own territory except at the mouth.
        if line.intersection(site.buffer(-.15)).length>.12:continue
        strip=line.buffer(1.7 if name=='parts_market_lv5' else 2.0,cap_style=2).difference(roads.buffer(.035)).difference(site)
        if strip.area<.15 or not land.covers(strip):continue
        if any(strip.intersects(p) for p in sites[:-1]):continue
        options.append((line.length,local,strip))
    assert options,(name,'no valid access')
    length,entry,drive=min(options,key=lambda a:a[0])
    result[name]={'origin':[x,z],'yaw':35,'width':w,'depth':d,'site':tris(rect),'driveway':tris(to_local(drive)),'entry':entry,'road_clearance_m':round(site.distance(walk),3),'driveway_length_m':round(length,3),'area_m2':w*d}
    print('DISTRICT_LAYOUT_OK',name,'area',w*d,'clearance',round(site.distance(walk),2),'entry',entry)
Path(sys.argv[2]).write_text(json.dumps(result,indent=2))
