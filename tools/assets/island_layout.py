"""Derive the service island footprint from the existing asphalt and sidewalk union.
No changes to the road network. Layout is in local metres, +z toward camera.
"""
import json,math,sys
from pathlib import Path
from shapely import constrained_delaunay_triangles
from shapely.geometry import Polygon,Point,LineString,box
from shapely.ops import unary_union
D=json.loads(Path(sys.argv[1]).read_text())
A=math.radians(35);c,s=math.cos(A),math.sin(A)
def local(p):
    x=(p[0]-824)/8+45;z=(p[1]-464)/(8*math.sin(math.radians(55)))+7
    return (c*x-s*z,s*x+c*z)
def catmull(points):
    out=[]
    for i in range(len(points)-1):
        a,b,c,d=points[max(0,i-1)],points[i],points[i+1],points[min(len(points)-1,i+2)]
        n=max(3,math.ceil(math.dist(b,c)/.55))
        for k in range(n):
            t=k/n
            out.append(tuple(.5*(2*b[j]+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(-a[j]+3*b[j]-3*c[j]+d[j])*t*t*t) for j in (0,1)))
    return out+[points[-1]]
roads=unary_union([LineString(catmull([local(D['nodes'][a]),*[local(p) for p in pts],local(D['nodes'][b])])).buffer(3.5,quad_segs=12) for a,b,_,pts in D['roads']]).buffer(2,quad_segs=12).buffer(-2,quad_segs=12).simplify(.015,preserve_topology=True)
holes=[Polygon(r) for r in roads.interiors]
site=next(p for p in holes if p.contains(Point(0,0))).buffer(-1.65,quad_segs=8).simplify(.07,preserve_topology=True)
assert site.geom_type=='Polygon' and site.area>200
# Bounding envelopes include trim, roof overhangs, bollards and aprons.
service=box(-6.48,-5.70,6.48,.30)
tire=box(7.10,1.30,12.10,5.70)
parking=box(-5.3,5.3,4.5,9.8)
for name,p in [('service',service),('tire',tire),('parking',parking),('pedestrian',box(-7.85,-3.5,-6.85,1.5)),('planter1',box(-8.525,-1.525,-7.675,-.275)),('planter2',box(-7.075,3.925,-6.225,5.175)),('light1',box(-6.45,7,-5.75,7.2)),('light2',box(4.75,8.25,5.45,8.45))]:
    assert site.buffer(.015).covers(p),(name,p.difference(site).area)
assert not service.intersects(tire)
# A single 4.5m driveway crosses the existing sidewalk without entering the road.
drive=box(4.7,6.0,9.2,19).intersection(next(p for p in holes if p.contains(Point(0,0))).buffer(-.18)).difference(site)
assert drive.area>3 and drive.distance(roads)>.10
def triangles(g):
    return [list(t.exterior.coords)[:-1] for t in constrained_delaunay_triangles(g).geoms if t.area>1e-7]
doc={'origin':[-45,-7],'yaw':35,'area_m2':round(site.area,2),'parking_spaces':4,'site':triangles(site),'driveway':triangles(drive),'outline':list(site.exterior.coords),'service_bounds':list(service.bounds),'tire_bounds':list(tire.bounds)}
Path(sys.argv[2]).write_text(json.dumps(doc))
print('ISLAND_LAYOUT_OK',doc['area_m2'],'m2; 4 spaces; driveway',round(drive.area,2),'m2')
