"""GrandAutoLife mainland 006. Deterministic authored terrain, forest and portals.
Coordinates in metres: x east, z toward sea, h up. Blender receives x,-z,h.
"""
import math, random, bisect
from shapely.geometry import Polygon, Point, LineString
from shapely.ops import unary_union
from math import sin,cos,pi,exp,sqrt
def build_landscape(D,world,catmull,face,flat,road,walk):
    # Preserve the approved waterfront between the two former island edges.
    original=sorted([world(p) for p in D["coast"] if -20<=p[0]<=1650 and p[1]>=590])
    assert len(original)>30
    left,right=original[0],original[-1]
    extent=2000.
    # Along the outer map the coastline bends gently to approximately screen-horizontal.
    def outer(x,anchor):
        dx=x-anchor[0]
        return anchor[1]-.52*dx+5*sin(dx/34)+12*sin(dx/113)
    raw=[(float(x),outer(x,left)) for x in range(-2000,-int(abs(left[0])),20) if x<left[0]]
    raw+=original
    raw += [(float(x),outer(x,right)) for x in range(120,2001,20) if x>right[0]]
    if raw[-1][0]!=extent:raw.append((extent,outer(extent,right)))
    raw.sort()
    # Variable resolution: 3.5 m around the town, coarser beyond.
    xs=sorted(set([p[0] for p in raw]+[float(x) for x in range(-180,181,4)]+[float(x) for x in range(-92,-59)]+[-2000.,2000.]))
    rx=[p[0] for p in raw]
    def shore(x):
        i=max(0,min(len(raw)-2,bisect.bisect_right(rx,x)-1))
        a,b=raw[i:i+2]
        return a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0])
    # The western beach occupies 138 m. Blend back into the cliff beyond its ends.
    def beach(x):
        t=max(0.,min(1.,(x+244)/24,(-61-x)/24))
        return t*t*(3-2*t)
    original_shore=shore
    def shore(x):
        weight=beach(x)
        return original_shore(x)*(1-weight)+(77+2*sin(x*.13)+sin(x*.3))*weight
    xs=sorted(set(xs+list(range(-248,-71,2))))
    coastline=[(x,shore(x)) for x in xs]
    depth=3300.
    land=Polygon(coastline+[(extent,shore(extent)-depth),(-extent,shore(-extent)-depth)]).buffer(0)
    assert land.buffer(.001).covers(walk), "Original roads outside mainland"
    # Two explicitly authored exits. Their first point is exactly an existing road endpoint.
    exits=[
        ("west", [world(D["nodes"]["west_end"]),(-64,-60.6),(-55,-66),(-49,-76),(-46,-91),(-45,-109),(-45,-125)],(-45,-109)),
        ("north",[world(D["nodes"]["spur_end"]),(-20,-49),(-25,-55),(-28,-65),(-27,-78),(-25,-99),(-25,-115)],(-25,-99))]
    routes=[];approaches=[]
    for name,points,portal in exits:
        line=LineString(catmull(points))
        s=line.project(Point(portal))
        approaches.append(LineString([line.interpolate(i).coords[0] for i in [*range(0,math.ceil(s+12)),s+12]]))
        routes.append((name,line,s))
    corridor=unary_union(approaches)
    # Continuous non-periodic mountain ridges, lower foothills by town. The city is flat.
    # Smooth masks preserve the existing road and building heights.
    def smooth(a,b,x):
        t=max(0.,min(1.,(x-a)/(b-a)));return t*t*(3-2*t)
    peaks=[(-145,-154,64,80,74),(-45,-220,83,100,92),(93,-153,54,78,68),
           (203,-255,105,108,116),(-260,-290,132,105,116),
           (-390,-470,161,172,140),(-80,-520,157,150,155),
           (236,-580,174,167,155),(445,-380,129,160,120)]
    def height(x,z):
        outside=max(abs(x)-111.,-64.-z,0.)
        gate=smooth(0.,38.,outside)
        coastmask=smooth(8.,42.,shore(x)-z)
        if -244<x<-61 and z>0:
            # Descend from the town road to the dry shelf, then the wet tide line.
            drop=5.7*smooth(29.,55.,z)+1.55*(1-smooth(0.,10.,shore(x)-z))
            return -drop*beach(x)*(1-smooth(-86.,-78.,x)*(1-smooth(42.,56.,z)))
        if z>-65 and 95<x<133:return 0.
        if gate==0 or coastmask==0:return 0.
        ridge=max(a*exp(-((x-cx)/sx)**2-((z-cz)/sz)**2) for cx,cz,a,sx,sz in peaks)
        noise=(sin(x*.034+sin(z*.023)*1.5)*cos(z*.026)+.43*sin(x*.081-z*.053)+.20*cos(x*.17+z*.13))/1.63
        far=smooth(130.,500.,outside)
        h=gate*coastmask*max(0.,ridge*(.90+.23*noise)+8*(.5+.5*noise)+far*(35+18*sin(x*.009+z*.008)))
        if z>-145 and abs(x)<125:
            h*=smooth(10.,23.,Point(x,z).distance(corridor))
        # Cut ridges into the mesh itself. Keep road approaches and low hills smooth.
        ridge_detail=abs(sin(x*.119+z*.051+sin(z*.093)))+.45*abs(cos(z*.19-x*.081))
        h += smooth(12,65,h)*(ridge_detail-.8)*13
        if -244<x<-61: h *= smooth(0.,25.,-z)
        return h
    ds=[0.,2.,4.,8.,12.]+[float(x) for x in range(16,261,4)]+[float(x) for x in range(272,601,12)]+[float(x) for x in range(624,3300,36)]+[depth]
    ds=sorted(set(ds+list(range(0,61,2))))
    grid=[]
    for x,z0 in coastline:
        grid.append([(x,-(z0-d),height(x,z0-d)) for d in ds])
    for i in range(len(xs)-1):
        for j in range(len(ds)-1):
            a,b,c,d=grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1]
            face("grass",[a,b,c]);face("grass",[a,c,d])
    # Sample actual triangulated ground for tree placement; no floating trees.
    def ground(x,z):
        i=max(0,min(len(xs)-2,bisect.bisect_right(xs,x)-1));t=(x-xs[i])/(xs[i+1]-xs[i])
        d=shore(x)-z;j=max(0,min(len(ds)-2,bisect.bisect_right(ds,d)-1));u=max(0.,min(1.,(d-ds[j])/(ds[j+1]-ds[j])))
        a,b,c,e=grid[i][j][2],grid[i+1][j][2],grid[i+1][j+1][2],grid[i][j+1][2]
        return a+(b-a)*t+(c-b)*u if t>=u else a+(e-a)*u+(c-e)*t
    # Irregular tapered outcrops anchored below the actual triangle surface.
    stone_rng=random.Random(9040)
    for _ in range(1450):
        x=stone_rng.uniform(-280,285)
        z=stone_rng.uniform(-350,-66)
        y=ground(x,z)
        if y<3 or Point(x,z).distance(corridor)<17:continue
        if stone_rng.random()>.055+.82*smooth(15,76,y):continue
        size=stone_rng.uniform(.6,1.7)*(1+5*smooth(16,78,y))
        rings=[]
        phase=stone_rng.random()*pi
        for radius,level in [(1.2,-1.8),(1,.15),(.64,.89),(.18,1.4)]:
            ring=[]
            for j in range(6):
                angle=phase+pi*j/3
                r=radius*size*stone_rng.uniform(.8,1.16)
                ring.append((x+cos(angle)*r+level*size*.24,-z+sin(angle)*r*.72,y+size*(level+stone_rng.uniform(-.17,.17))))
            rings.append(ring)
        for lower,upper in zip(rings,rings[1:]):
            for j in range(6):
                face("granite",[lower[j-1],lower[j],upper[j],upper[j-1]])
        face("granite",rings[-1])
    # Only the genuine coastline has cliffs. Irregular layered rock, no island sides.
    for i,((x,z),(xx,zz)) in enumerate(zip(coastline,coastline[1:])):
        def p(x,z,k):
            off=[0.,.47+.18*sin(x*.7),1.32+.35*sin(x*.41),2.42+.44*cos(x*.33)][k]
            h=[0.,-1.6+.4*sin(x*.67),-4.1+.5*cos(x*.29),-7.35][k]
            return (x,-(z+off),h*(1-beach(x))-7.25*beach(x)-k*.12*beach(x))
        for k in range(3):
            a,b,c,d=p(x,z,k),p(xx,zz,k),p(xx,zz,k+1),p(x,z,k+1)
            face("rock_"+str((i+k)%3),[a,b,c]);face("rock_"+str((i+k+1)%3),[a,c,d])
        # foam hugs the base of the cliff, not a huge white outline.
        a=2.58+.42*cos(x*.33);b=2.58+.42*cos(xx*.33)
        a*=1-beach(x);b*=1-beach(xx)
        w=.42+.35*(.5+.5*sin(x*.71))
        ww=.42+.35*(.5+.5*sin(xx*.71))
        face("shore_foam",[(x,-(z+a),-7.08),(x,-(z+a+w),-7.08),(xx,-(zz+b+ww),-7.08),(xx,-(zz+b),-7.08)])
    water=Polygon(coastline+[(extent,2200),(-extent,2200)]).buffer(0)
    flat("water",water,-7.15)
    extension_strip=unary_union([line.buffer(3.5,quad_segs=8) for _,line,_ in routes])
    # Decorative extension roads never enter the traffic graph. No duplicate original surfaces.
    for name,line,s in routes:
        strip=line.buffer(3.5,quad_segs=8)
        shoulder=strip.buffer(1.0,quad_segs=8).difference(strip).difference(walk)
        flat("extension_asphalt",strip.difference(road),.06)
        flat("extension_shoulder",shoulder,.035)
        for i in range(3,math.floor(line.length),4):
            seg=LineString([line.interpolate(i),line.interpolate(min(i+2.2,line.length))]).buffer(.085,cap_style=2).difference(road)
            flat("extension_mark",seg,.075)
        # Masonry portal with a genuine arched opening, a deep inner lining and dark end.
        pos=line.interpolate(s);end=line.interpolate(s+1.0)
        vx,vz=end.x-pos.x,end.y-pos.y;n=math.hypot(vx,vz);vx/=n;vz/=n
        rx_,rz_=-vz,vx
        def v(x,h,d=0.):
            return (pos.x+rx_*x+vx*d,-(pos.y+rz_*x+vz*d),h)
        N=16;inner=[(-3.85,0.),(-3.85,2.8)]+[(3.85*cos(pi-pi*i/N),2.8+3.0*sin(pi-pi*i/N)) for i in range(1,N+1)]+[(3.85,0.)]
        outer=[(-5.1,0.),(-5.1,2.8)]+[(5.1*cos(pi-pi*i/N),2.8+4.0*sin(pi-pi*i/N)) for i in range(1,N+1)]+[(5.1,0.)]
        for i in range(len(inner)-1):
            a,b=inner[i:i+2];c,d=outer[i:i+2]
            face("tunnel_masonry",[v(*a),v(*b),v(*d),v(*c)])
            face("tunnel_masonry",[v(*c),v(*d),v(*d,1.5),v(*c,1.5)])
            face("tunnel_lining",[v(*a),v(*b),v(*b,10.),v(*a,10.)])
            # Contrasting narrow bevel edging follows the arch.
            k=.20;aa=(a[0]*(1+k/3.85),a[1]+k if a[1]>2.7 else a[1]);bb=(b[0]*(1+k/3.85),b[1]+k if b[1]>2.7 else b[1])
            face("tunnel_trim",[v(*a,-.04),v(*b,-.04),v(*bb,-.04),v(*aa,-.04)])
        face("tunnel_dark",[v(*p,10.05) for p in inner])
        # Smooth compact tunnel mound, without the intersecting broad side skirts.
        # Each edge tapers to the actual base surface; the portal aperture is retained.
        cap=[]
        sections=[(.035,0.),(1.5,0.09),(3.,.22),(5.,.45),(8.,.70),(11.,.94),(14.,1.),(18.,.85),(22.,.50),(27.,.18),(32.,0.)]
        width=8.5
        xs_cap=sorted(set([-width,-7.5,-6.5,-5.1,5.1,6.5,7.5,width]+[5.1*cos(pi*i/16) for i in range(17)]+[i*.5 for i in range(-16,17)]))
        for d,blend in sections:
            row=[]
            for x in xs_cap:
                wp=v(x,0.,d);base=ground(wp[0],-wp[1])
                a=abs(x)
                front_h=2.8+4.0*sqrt(max(0.,1.-(a/5.1)**2)) if a<=5.1 else 2.8*(1.-smooth(5.1,width,a))
                side=1.-smooth(4.1,width,a)
                # First 11m cover the tunnel lining; rear fades into the original mountain.
                h=front_h*(1.-smooth(11.,32.,d))+8.5*blend*side
                y=base+max(0.,h-base)*side if a>5.1 else max(base,h)
                if d>=32. or a>=width:y=base
                row.append(v(x,y,d))
            cap.append(row)
        for j in range(len(cap)-1):
            for i in range(len(xs_cap)-1):
                a,b,c,d=cap[j][i],cap[j][i+1],cap[j+1][i+1],cap[j+1][i]
                # Omit wholly buried triangles, avoiding coplanar surface flicker.
                if all(p[2]<=ground(p[0],-p[1])+.015 for p in (a,b,c,d)):continue
                face("tunnel_hills",[a,b,c]);face("tunnel_hills",[a,c,d])
        # Flared retaining walls alongside road approach.
        for side in (-1,1):
            pts=[v(side*4.85,0,-.2),v(side*5.6,0,-6.5),v(side*5.6,1.15,-6.5),v(side*4.85,3.8,-.2)]
            face("tunnel_masonry",pts)
            face("tunnel_trim",[pts[2],pts[3],v(side*5.1,3.8,-.2),v(side*5.85,1.15,-6.5)])
    # Verify the actual triangulated ground never intrudes into the approach roads.
    max_ground=0.
    clearance_samples=0
    for name,line,s in routes:
        for i in range(math.floor(s+10)):
            a=line.interpolate(i); b=line.interpolate(min(i+.3,line.length))
            dx,dz=b.x-a.x,b.y-a.y
            n=max(.0001,math.hypot(dx,dz))
            for offset in (-3.15,0.,3.15):
                h=ground(a.x-dz/n*offset,a.y+dx/n*offset)
                max_ground=max(max_ground,h)
                clearance_samples+=1
    assert max_ground<.055, ("Terrain enters roadway",max_ground)
    # Shore boulders: asymmetrical rock rings with partially submerged bases.
    rock_rng=random.Random(608)
    for x in range(-150,151,7):
        if rock_rng.random()>.70 or -251<x<-55:continue
        z=shore(x)+rock_rng.uniform(2.4,5.8)
        x+=rock_rng.uniform(-2.2,2.2)
        r=rock_rng.uniform(.8,2.2);h=rock_rng.uniform(1.2,3.8);a=rock_rng.uniform(0,2*pi)
        rings=[]
        for radius,y in [(r*.83,-7.65),(r,-7.0),(r*.64,-7.+h*.78),(r*.18,-7.+h)]:
            rings.append([(x+cos(a+2*pi*i/6)*radius*(1+rock_rng.uniform(-.17,.17)),-z+sin(a+2*pi*i/6)*radius*(1+rock_rng.uniform(-.17,.17)),y) for i in range(6)])
        for k in range(3):
            for i in range(6):
                a,b,c,d=rings[k][i],rings[k][(i+1)%6],rings[k+1][(i+1)%6],rings[k+1][i]
                face("rock_"+str((i+k)%3),[a,b,c]);face("rock_"+str((i+k+1)%3),[a,c,d])
        face("rock_1",rings[-1])
    rng=random.Random(606)
    trees=0
    def tree(x,z,h,s,variant,far):
        # Tapered trunk, irregular layered foliage rings, independent shapes per tree.
        n=5 if far else 7
        a=rng.uniform(0,2*pi)
        def ring(r,y,jitter=0.):
            return [(x+cos(a+2*pi*i/n)*r*(1+rng.uniform(-jitter,jitter)),-z+sin(a+2*pi*i/n)*r*(1+rng.uniform(-jitter,jitter)),h+y) for i in range(n)]
        def sides(key,A,B):
            for i in range(n):face(key,[A[i],A[(i+1)%n],B[(i+1)%n],B[i]])
        A=ring(s*.07,-.24);B=ring(s*.036,s*.64);sides("forest_trunk",A,B)
        if variant==0:
            # Spruce: narrow upper crown with irregular drooping skirt.
            for level in range(3 if not far else 2):
                y=s*(.17+.20*level);r=s*(.26-.052*level)
                A=ring(r*.68,y,.12);B=ring(r,y+s*.09,.18);C=ring(r*.12,y+s*.48,.12)
                key="forest_green_"+str(level%2)
                sides(key,A,B);sides(key,B,C)
                face(key,C)
        else:
            # Broad-leaf pine/birch silhouette: rounded, asymmetric lobes.
            A=ring(s*.12,s*.30,.16);B=ring(s*.30,s*.53,.18);C=ring(s*.25,s*.77,.20);E=ring(s*.05,s*.98,.12)
            sides("forest_green_0",A,B);sides("forest_green_1",B,C);sides("forest_green_1",C,E);face("forest_green_1",E)
    for spacing,bounds,prob in [(7,(-280,285,-340,-72),.63),(24,(-660,665,-760,-170),.32)]:
        x0,x1,z0,z1=bounds
        for ix in range(x0,x1,spacing):
            for iz in range(z0,z1,spacing):
                x=ix+rng.uniform(-spacing*.32,spacing*.32);z=iz+rng.uniform(-spacing*.32,spacing*.32)
                if spacing==24 and -290<x<295 and z>-350:continue
                if abs(x)<113 and z>-72:continue
                if shore(x)-z<18 or Point(x,z).distance(corridor)<11:continue
                h=ground(x,z)
                if h>108 or h<.8:continue
                cluster=.47+.35*sin(x*.055+z*.022)+.25*cos(z*.061-x*.019)
                if rng.random()>prob*cluster:continue
                tree(x,z,h-.05,rng.uniform(4.0,8.0) if spacing==7 else rng.uniform(6.,10.),rng.randrange(2),spacing==24);trees+=1
    assert trees>200,trees
    # Clip the promenade to the actual sidewalks and trace the coastline.
    shore_edge=[(x,shore(x)-.85) for x in xs if -25<=x<=40]
    plaza=Polygon([(-25,33),(40,33),*reversed(shore_edge)]).difference(walk)
    flat("promenade",plaza,.105)
    return land,{"approach_clearance_samples":clearance_samples,"max_ground_on_approach_m":round(max_ground,5),"terrain_seed":606,"terrain_x_extent_m":[-extent,extent],"terrain_depth_m":depth,"forest_instances":trees,"exits":[{"name":n,"length_m":round(l.length,1),"portal_m":[round(l.interpolate(s).x,2),round(l.interpolate(s).y,2)]} for n,l,s in routes]},extension_strip
