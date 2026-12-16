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
# Actual enclosed island, irregular open cooperative parcel and existing industrial plot.
specs=[('parts_market_lv5',(-68,16)),('recycling_plant_lv5',(20,-31)),('garage_coop_lv5',(-8,14)),('car_wash_lv5',(-34,29))]
market_hole=next(Polygon(r) for r in roads.interiors if Polygon(r).contains(Point(-68,16)))
market=market_hole.buffer(-1.65,quad_segs=8).simplify(.05,preserve_topology=True)
raw=Polygon([(-32,-12),(12,-4),(22,7),(23,19),(20,28),(16,33),(10,39),(4,43),(-9,43),(-23,42),(-34,36),(-42,14)])
free=raw.difference(walk.buffer(.23)).intersection(land.buffer(-2))
coop=max(free.geoms,key=lambda p:p.area) if free.geom_type=='MultiPolygon' else free
coop=coop.simplify(.07,preserve_topology=True)
plant_raw=Polygon([(2,-51),(32,-52),(40,-48),(41,-24),(39,-8),(1,-8),(-9,-16),(-1,-30)])
plant_free=plant_raw.difference(walk.buffer(.23)).intersection(land.buffer(-1))
plant=max(plant_free.geoms,key=lambda p:p.area) if plant_free.geom_type=='MultiPolygon' else plant_free
plant=plant.simplify(.05,preserve_topology=True)
assert plant.area>1100,plant.area
rail=LineString(catmull([(6,-42),(25,-42),(39,-46),(49,-52),(62,-60),(82,-62),(96,-62),(126,-62)]))
assert rail.buffer(1.65).distance(walk)>2.0
assert rail.intersection(plant).length>20
portal_x,portal_z=96.0,-62.0
portal_dist=rail.project(Point(portal_x,portal_z))
assert rail.length-portal_dist>28

wash_hole=next(Polygon(r) for r in roads.interiors if Polygon(r).contains(Point(-34,29)))
wash=wash_hole.buffer(-1.65,quad_segs=8).simplify(.05,preserve_topology=True)
sites={'parts_market_lv5':market,'garage_coop_lv5':coop,'recycling_plant_lv5':plant,'car_wash_lv5':wash}
def tris(g):
    if g.geom_type!='Polygon':return [t for p in g.geoms if p.geom_type=='Polygon' for t in tris(p)]
    return [list(t.exterior.coords)[:-1] for t in constrained_delaunay_triangles(g).geoms if t.area>1e-6]
result={}
for name,(x,z) in specs:
    yaw=0 if name=='recycling_plant_lv5' else 35
    def to_world(p):return translate(rotate(p,-yaw,origin=(0,0)),xoff=x,yoff=z)
    def to_local(p):return rotate(translate(p,xoff=-x,yoff=-z),yaw,origin=(0,0))
    site=sites[name]
    assert site.geom_type=='Polygon' and site.distance(walk)>.07,(name,'road clearance',site.distance(walk))
    assert land.buffer(-1).covers(site),(name,'coast')
    assert all(not site.intersects(p) for key,p in sites.items() if key!=name),(name,'site overlap')
    loc=to_local(site)
    # Road-adjacent pedestrian entrances connect to sidewalks, never across asphalt.
    if name=='parts_market_lv5':
        assert market.area/market_hole.buffer(-1.5).area>.97
        # several access points distributed along the outline
        entries=[];access=[]
        for anchor in [(-18,-1),(15,5),(0,15)]:
            p=nearest_points(Point(anchor),loc.boundary)[1]
            pw=to_world(p);end=nearest_points(pw,walk.boundary)[1]
            line=LineString([pw,end])
            strip=line.buffer(1.05,cap_style=2).difference(site).difference(roads.buffer(.08))
            if strip.area>.01:access.append(strip);entries.append([p.x,p.y])
        assert entries
        drive=unary_union(access);entry=entries[0]
    elif name=='car_wash_lv5':
        # Fit three 3.15m-wide, 6m-deep open drive-through bays and a slim equipment room.
        # All three bays have separate approaches from both sides, across sidewalk only.
        candidates=[]
        minx,minz,maxx,maxz=loc.bounds
        for angle in range(0,180,10):
            for ix in range(math.ceil(minx),math.floor(maxx)+1):
                for iz in range(math.ceil(minz),math.floor(maxz)+1):
                    def place(g):return translate(rotate(g,angle,origin=(0,0)),xoff=ix,yoff=iz)
                    env=place(box(-4.95,-3.22,7.35,3.22))
                    if not loc.buffer(-.10).covers(env):continue
                    corridors=[];ends=[]
                    for side in [-1,1]:
                        p=place(Point(0,side*3.2))
                        far=place(Point(0,side*50))
                        line=LineString([p,far])
                        end=nearest_points(p,line.intersection(loc.boundary))[1]
                        # Stop at asphalt, preserving sidewalk crossing and free frontage.
                        we=to_world(end);wp=to_world(p);ray=LineString([wp,to_world(far)])
                        hit=ray.intersection(roads.boundary)
                        if hit.is_empty:break
                        road_end=nearest_points(we,hit)[1]
                        segment=LineString([wp,road_end])
                        if segment.length>24:break
                        strip=segment.buffer(4.8,cap_style=2).difference(roads.buffer(.04)).difference(site)
                        if strip.is_empty or not land.covers(strip) or any(strip.intersects(q) for k,q in sites.items() if k!=name):break
                        corridors.append(strip);ends.append([end.x,end.y])
                    if len(corridors)==2:
                        score=sum(g.area for g in corridors)+.15*math.hypot(ix,iz)
                        candidates.append((score,ix,iz,angle,corridors,ends))
        assert candidates,('car wash fit',loc.area,loc.bounds)
        # Reserve two drying stalls outside the full-width drive-through corridor.
        # Prefer an orientation different from the old 10-degree local alignment.
        solutions=[]
        for score,ix,iz,angle,corridors,entries in candidates:
            aligned=rotate(translate(loc,xoff=-ix,yoff=-iz),-angle,origin=(0,0))
            free=aligned.buffer(-.18).difference(box(-4.95,-50,4.95,50)).difference(box(4.95,-3.3,7.5,3.3))
            if free.is_empty:continue
            spots=[]
            for a in (0,90):
                for xx in range(math.ceil(free.bounds[0]),math.floor(free.bounds[2])+1):
                    for zz in range(math.ceil(free.bounds[1]),math.floor(free.bounds[3])+1):
                        rect=translate(rotate(box(-1.3,-2.55,1.3,2.55),a,origin=(0,0)),xoff=xx,yoff=zz)
                        if free.covers(rect):spots.append((xx,zz,a,rect))
            for i,s in enumerate(spots):
                for t in spots[i+1:]:
                    if s[3].distance(t[3])<.10:continue
                    # Keep stalls near each other and favor a direct, visibly rotated approach.
                    penalty=.09*min(abs(angle-50),180-abs(angle-50))+.03*math.hypot(s[0]-t[0],s[1]-t[1])
                    solutions.append((score+penalty,ix,iz,angle,corridors,entries,[list(s[:3]),list(t[:3])]))
        assert solutions,('wash drying parking fit',loc.area)
        _,ix,iz,angle,corridors,entries,drying=min(solutions,key=lambda x:x[0])
        entry=entries[0];drive=unary_union(corridors)
        wash_plan={'center':[ix,iz],'angle':angle,'drying':drying}
        print('WASH_DRIVE_AND_DRYING_OK',wash_plan)
    else:
        candidates=[(11.0,23),(14.0,23),(8.0,23)] if name=='recycling_plant_lv5' else [(-14,-9),(-10,1),(-12,10),(-23,16)]
        opts=[]
        for target in candidates:
            p=nearest_points(Point(target),loc.boundary)[1]
            start=to_world(p);end=nearest_points(start,roads)[1]
            line=LineString([start,end])
            if line.intersection(site.buffer(-.15)).length>.12:continue
            strip=line.buffer(2.8 if name=='recycling_plant_lv5' else 1.9,cap_style=2).difference(roads.buffer(.035)).difference(site)
            if strip.area<.15 or not land.covers(strip):continue
            if any(strip.intersects(q) for key,q in sites.items() if key!=name):continue
            opts.append((line.length,[p.x,p.y],strip))
        assert opts,(name,'no valid access')
        _,entry,drive=min(opts,key=lambda a:a[0]);entries=[entry]
    # Each structure envelope is selected against the real, nonrectangular site.
    rows=[]
    if name=='parts_market_lv5':
        # Fixed 12 x 8 m enclosed hall, with clear front pedestrian apron.
        assert loc.buffer(-.10).covers(box(-6.3,-4.3,6.3,6.1)), 'market building footprint'
        rows=[]
        # Preserve a 1.35m pedestrian aisle between the hall and open canvas stalls.
        occupied=box(-7.65,-5.7,7.65,7.45)
        for side in (-1,1):
            candidates=[]
            for x in range(math.ceil(loc.bounds[0]),math.floor(loc.bounds[2])+1):
                if x*side<9:continue
                for z in range(math.ceil(loc.bounds[1]),math.floor(loc.bounds[3])+1):
                    env=box(x-1.45,z-1.35,x+1.45,z+1.35)
                    if loc.buffer(-.25).covers(env) and env.distance(occupied)>.15:
                        candidates.append((abs(z-.5)+.2*abs(x),x,z,env))
            chosen=[]
            for _,x,z,env in sorted(candidates,key=lambda v:v[:3]):
                if any(env.distance(e)<1.05 for e in chosen):continue
                rows.append([x,z]);chosen.append(env)
                if len(chosen)==2:break
            assert chosen,('market tent side',side,loc.bounds)
        assert len(rows)>=3,('market tent count',rows)

    elif name=='garage_coop_lv5':
        for row,zz,xs in [(1,-12,[-12,-8,-4,0,4,8]),(2,-3,[-8,-4,0,4,8,12,16])]:
            for xx in xs:
                env=box(xx-1.95,zz-2.45,xx+1.95,zz+2.50)
                if loc.buffer(-.04).covers(env):rows.append([row,xx,zz])
        assert len(rows)>=12,len(rows)
        assert loc.contains(Point(-13,15)) and loc.contains(Point(8,19))
    result[name]={'origin':[x,z],'yaw':yaw,'width':loc.bounds[2]-loc.bounds[0],'depth':loc.bounds[3]-loc.bounds[1],
        'outline':list(loc.exterior.coords),'site':tris(loc),'driveway':tris(to_local(drive)),'entry':entry,'entries':entries,'rows':rows,
        'road_clearance_m':round(site.distance(walk),3),'area_m2':round(site.area,2)}
    if name=='car_wash_lv5':
        result[name]['wash_plan']=wash_plan
    if name=='recycling_plant_lv5':
        opening=Point(entry).buffer(3.55).union(to_local(rail.buffer(2.1)))
        boundary=loc.buffer(-.38).boundary.difference(opening)
        segments=[]
        for part in (boundary.geoms if hasattr(boundary,'geoms') else [boundary]):
            if part.geom_type=='LineString':
                segments.extend([[list(a),list(b)] for a,b in zip(part.coords,list(part.coords)[1:]) if math.dist(a,b)>.08])
        result[name]['fence']=segments
        result[name]['rail_on_site_m']=round(rail.intersection(plant).length,2)
    if name=='garage_coop_lv5':
        result[name]['meeting']=tris(loc.intersection(box(-60,8,60,60)).buffer(-.18))
    print('DISTRICT_LAYOUT_OK',name,'area',round(site.area,2),'road clearance',round(site.distance(walk),2),'units',len(rows))
# Rail continues through the fenced plant and into a dedicated tunnel.
assert all(rail.buffer(1.65).distance(p)>1.0 for key,p in sites.items() if key!='recycling_plant_lv5')
distances=[i*.60 for i in range(math.floor(rail.length/.60)+1)]+[rail.length]
points=[list(rail.interpolate(d).coords[0]) for d in distances]
result['railway']={'points':points,'length':rail.length,'ballast':tris(rail.buffer(1.48,cap_style=2)),'portal':[portal_x,portal_z],'portal_distance':portal_dist}
print('RAIL_LAYOUT_OK',round(rail.length,2),'m clearance',round(rail.distance(walk),2))
if len(sys.argv)>4:Path(sys.argv[4]).write_text(json.dumps(result["recycling_plant_lv5"]["fence"])+"\n")
Path(sys.argv[2]).write_text(json.dumps(result,indent=2))
Path(sys.argv[3]).write_text(json.dumps({'points':points,'length':rail.length,'portal_distance':portal_dist},separators=(',',':'))+'\n')
