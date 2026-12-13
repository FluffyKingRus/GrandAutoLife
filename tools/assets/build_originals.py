"""Original GAL 005 assets. Blender 4.5 LTS, meters, +Y forward, Z up.
Authored from the eight approved concept sheets; no external geometry or textures.
"""
import bpy,bmesh,math,sys,json
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,sqrt
root=Path(sys.argv[sys.argv.index("--")+1]).resolve()
out=root/"GodotProject/world/assets"
src=root/"art/source"
out.mkdir(parents=True,exist_ok=True);src.mkdir(parents=True,exist_ok=True)
fleet="--fleet" in sys.argv
if fleet:
    out=out/"fleet"
    out.mkdir(exist_ok=True)
report={}
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system='METRIC'
def mat(name,h,rough=.65,metal=0):
    m=bpy.data.materials.get(name)
    if m:return m
    m=bpy.data.materials.new(name);m.use_nodes=True
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    c=[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c]
    m.diffuse_color=(*c,1)
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*c,1)
    bs.inputs["Roughness"].default_value=rough;bs.inputs["Metallic"].default_value=metal
    return m
def mesh(name,v,f,m,ids=None):
    data=bpy.data.meshes.new(name);data.from_pydata(v,[],f);data.update()
    o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o)
    for a in m if isinstance(m,list) else [m]:data.materials.append(a)
    if ids:
        for p,i in zip(data.polygons,ids):p.material_index=i
    bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(data);bm.free()
    return o
def active(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def bevel(o,amount,segments=2):
    if amount<=0:return o
    active(o)
    m=o.modifiers.new("Edge highlights","BEVEL");m.width=amount;m.segments=segments;m.limit_method='ANGLE';m.angle_limit=.4
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o
def box(name,loc,dim,m,b=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(m);return bevel(o,b)
def cylinder(name,loc,r,depth,m,axis='z',n=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=depth,location=loc)
    o=bpy.context.object;o.name=name
    if axis=='x':o.rotation_euler.y=pi/2
    if axis=='y':o.rotation_euler.x=pi/2
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    o.data.materials.append(m);return o
def cut(o,c):
    active(o);m=o.modifiers.new("Actual opening","BOOLEAN");m.operation='DIFFERENCE';m.solver='EXACT';m.object=c
    bpy.ops.object.modifier_apply(modifier=m.name);bpy.data.objects.remove(c,do_unlink=True)
def loft(name,rings,material):
    n=len(rings[0]);v=sum(rings,[]);f=[tuple(reversed(range(n)))]
    for i in range(len(rings)-1):
        for j in range(n):f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    f.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    return mesh(name,v,f,material)
def panel(name,pts,material,frame=None,scale=.86):
    # Coplanar inset panel with a genuine border mesh and glass center.
    a=Vector(sum((Vector(p) for p in pts),Vector())/len(pts))
    inner=[tuple(a+(Vector(p)-a)*scale) for p in pts]
    if frame:
        mesh(name+"_Frame",pts+inner,[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],frame)
    return mesh(name,inner if frame else pts,[(0,1,2,3)],material)
def beam(name,a,b,width,m):
    a,b=Vector(a),Vector(b);d=b-a
    o=box(name,(a+b)/2,(width,width,d.length),m,min(width*.2,.02))
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def join(name,objects):
    active(objects[0])
    for o in objects:o.select_set(True)
    bpy.ops.object.join();o=bpy.context.object;o.name=name
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    return o
def uv(o):
    active(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.025)
    bpy.ops.object.mode_set(mode='OBJECT')
def clean_meshes():
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH':continue
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges));bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
        o.data.update();uv(o)
        assert not o.data.validate(verbose=False),o.name
        assert all(p.area>1e-8 for p in o.data.polygons),o.name
def export(name,meta):
    clean_meshes()
    objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for o in objects:o.data.calc_loop_triangles()
    tri=sum(len(o.data.loop_triangles) for o in objects)
    coords=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
    lo=[min(v[i] for v in coords) for i in range(3)];hi=[max(v[i] for v in coords) for i in range(3)]
    assert tri>150 and tri<12000,(name,tri)
    assert lo[2]>=-.03,(name,lo)
    if meta["kind"]=="vehicle":
        assert hi[0]-lo[0]<=1.80 and hi[1]-lo[1]<=4.20,(name,lo,hi)
    if not fleet:bpy.ops.wm.save_as_mainfile(filepath=str(src/(name+".blend")),compress=True)
    p=out/(name+".glb")
    assert 'FINISHED' in bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',export_apply=True,export_yup=True)
    report[name]={**meta,"triangles":tri,"bounds_blender":[lo,hi],"bytes":p.stat().st_size,"provenance":"Original Blender geometry from approved GAL concept sheets; no imported third-party resources"}
    print("ASSET_OK",name,tri,p.stat().st_size)
# length, half-width, wheel radius, wheelbase half, belt, cabin height, rear roof reach,
# front rake, body paint, two-door, open roof; each profile is independently specified.
specs={
"sedan":(4.10,.81,.30,1.24,.88,1.47,.66,.48,"279fc9",False,False),
"hatchback":(3.76,.79,.30,1.12,.87,1.51,1.30,.53,"d74c42",False,False),
"convertible":(3.84,.80,.30,1.18,.81,1.29,.50,.40,"b83f4a",True,True),
"crossover":(4.04,.83,.33,1.22,1.00,1.66,1.25,.60,"e48c36",False,False),
"offroad":(4.10,.82,.35,1.22,1.13,1.83,1.47,.74,"bb793b",False,False),
"sportcoupe":(4.12,.84,.30,1.25,.79,1.30,.48,.30,"963e54",True,False)}
def car(name,s):
    reset();L,W,R,A,B,H,rear,front,color,two,open_top=s
    paint=mat("Paint",color,.36,.15);trim=mat("Graphite","303a43",.73);rubber=mat("Rubber","222932",.94)
    glass=mat("Glass","426b86",.26,.08);glasslight=mat("Glass highlight","6c9eb2",.31)
    chrome=mat("Alloy","a8b2b9",.38,.55);light=mat("Headlights","fff0bf",.32);red=mat("Tail lamps","ca3438",.4)
    cabin=mat("Interior","c3aa82",.9);roofmat=mat("Roof","d7d1bd",.5) if name in ("offroad","crossover") else paint
    floor=.27 if name in ("offroad","crossover") else .20
    # Longitudinal section loft with shoulder, rocker crease, sculpted nose and deck.
    half=L/2; end=half-.065
    sections=[(-end,.84,.78),(-end+.13,.97,.94),(-A-.20,1.0,1.0),(-A+.10,1.0,1.0),(-.48,.97,.99),(.38,.97,1.0),(A-.13,1.0,.95),(A+.18,.99,.90),(end-.13,.93,.84),(end,.77,.71)]
    if name=="offroad":sections=[(-end,.94,.96),(-end+.12,.99,1),(-A,1,1),(-.45,.98,1),(.48,.98,1),(A,1,.98),(end-.12,.99,.94),(end,.93,.90)]
    rings=[]
    for y,k,t in sections:
        w=W*k;top=B*t
        rings.append([(-w*.76,y,floor),(w*.76,y,floor),(w*.96,y,floor+.10),(w,y,top-.19),(w*.92,y,top-.055),(w*.70,y,top),(-w*.70,y,top),(-w*.92,y,top-.055),(-w,y,top-.19),(-w*.96,y,floor+.10)])
    body=loft("Sculpted_body",rings,paint)
    for x in [-1,1]:
        for y in [-A,A]:
            cutter=cylinder("Arch_tool",(x*(W-.11),y,R),R+.068,.58,trim,'x',20)
            cut(body,cutter)
    if open_top:
        cutter=box("Cockpit_tool",(0,-.22,B+.20),(W*1.52,1.42,.90),trim,.14)
        cut(body,cutter)
    bevel(body,.018)
    # Continuous arch trim: actual annular strip follows the wheel opening.
    for sign in [-1,1]:
        for y in [-A,A]:
            verts=[]
            for j in range(13):
                angle=pi*j/12
                for rad in [R+.065,R+.117 if name in ("offroad","crossover","hatchback") else R+.091]:
                    verts.append((sign*(W*.982),y+cos(angle)*rad,R+sin(angle)*rad))
            mesh("Arch_trim",verts,[(j*2,j*2+1,j*2+3,j*2+2) for j in range(12)],trim)
    # Cabin: front and rear rakes, window openings indicated with actual inset panel faces.
    yf=front;yr=-rear;bottomfront=min(end-.38,yf+.54);bottomrear=max(-end+.12,yr-(.47 if name in ("sedan","sportcoupe") else .16))
    bw=W*.88;tw=W*(.68 if name=="sportcoupe" else .76)
    basez=B-.025;roofz=H-.055
    if not open_top:
        # Distinct roof side shapes and roof crown, separate window faces + pillars.
        stations=[(bottomrear,basez,bw),(yr,roofz-.035,tw),(yr+.14,roofz,tw*.98),(yf-.14,roofz,tw*.98),(yf,roofz-.035,tw),(bottomfront,basez,bw)]
        # Upper surface and end glass are constructed with explicit strips, not a glass box.
        roofrings=[[( -w,y,z),(w,y,z)] for y,z,w in stations]
        for j in range(5):
            a,b=roofrings[j],roofrings[j+1]
            if j in (0,4):panel("Rear_glass" if j==0 else "Windshield",[a[0],a[1],b[1],b[0]],glass,paint,.91)
            else:mesh("Roof_skin",[a[0],a[1],b[1],b[0]],[(0,1,2,3)],roofmat)
        for side in [-1,1]:
            sidepoints=[(side*(w+.006),y,z) for y,z,w in stations]
            # side window polygon trapezoid subdivided to create distinct A/B/C pillars
            def interpolate(t):
                return Vector(sidepoints[1]).lerp(Vector(sidepoints[4]),t)
            bounds=[0,.58,1] if two else ([0,.35,.68,1] if name=="offroad" else [0,.48,1])
            for i,(l,h) in enumerate(zip(bounds,bounds[1:])):
                top0=interpolate(l);top1=interpolate(h)
                bot0=Vector(sidepoints[0]).lerp(Vector(sidepoints[5]),l);bot1=Vector(sidepoints[0]).lerp(Vector(sidepoints[5]),h)
                # Outward offset keeps the glazing clear of body surface.
                panel("Side_window_%d"%i,[tuple(bot0),tuple(bot1),tuple(top1),tuple(top0)],glass,paint,.83 if two else .86)
            beam("Roof_rail",sidepoints[1],sidepoints[4],.045,roofmat)
    else:
        # Open roadster: recessed dark cockpit, two seats, freestanding raked windshield.
        box("Cockpit_floor",(0,-.22,.47),(W*1.42,1.33,.12),trim,.06)
        for x in [-.32,.32]:
            box("Seat_cushion",(x,-.08,.61),(.49,.48,.17),cabin,.09)
            seat=box("Seat_back",(x,-.40,.89),(.47,.16,.50),cabin,.08);seat.rotation_euler.x=-.17
            box("Headrest",(x,-.47,1.17),(.29,.16,.16),cabin,.06)
        panel("Roadster_windshield",[(-bw,bottomfront,basez),(bw,bottomfront,basez),(tw,front,H),(-tw,front,H)],glass,paint,.89)
        box("Folded_roof_cover",(0,-1.03,B+.035),(W*1.52,.32,.11),trim,.04)
    # Front/rear fascia sculpted separately with recessed grille, headlamps and accent strips.
    for sign in [-1,1]:
        y=sign*(end+.012);z=B*(.72 if sign==1 else .78)
        box("Bumper",(0,y-sign*.055,floor+.12),(W*1.70,.15,.19),trim,.055)
        box("Grille" if sign==1 else "Plate_recess",(0,y,z-.07),(W*1.02,.04,.17),trim,.035)
        for side in [-1,1]:
            x=side*W*.65
            if name=="convertible" and sign==1:
                cylinder("Round_headlight",(x,y,z+.08),.14,.055,light,'y',12)
            else:
                pts=[(x-side*.23,y,z+.02),(x+side*.16,y-sign*.055,z+.08),(x+side*.16,y-sign*.055,z+.22),(x-side*.23,y,z+.16)]
                panel("Headlamp" if sign==1 else "Tail_lamp",pts,light if sign==1 else red,trim,.84)
            box("Lower_reflector",(x,y,floor+.18),(.20,.045,.075),light if sign==1 else red,.015)
    for side in [-1,1]:
        x=side*(W+.008)
        # narrow door seams and handles on the shoulder plane; no baked image.
        for yy in ([.12] if two else [.25,-.61]):
            box("Handle",(x,yy,B-.14),(.032,.16,.045),trim,.013)
        for yy in ([.94,-.76] if two else [.91,.02,-.88]):
            beam("Door_shut_line",(side*W*.98,yy,floor+.13),(side*W*.97,yy+.045,B-.075),.012,trim)
        box("Mirror_stalk",(side*(W-.018),bottomfront-.17,B+.035),(.11,.085,.075),trim,.02)
        box("Mirror",(side*(W+.003),bottomfront-.16,B+.10),(.10,.22,.115),paint,.042)
        if name in ("crossover","offroad"):
            beam("Roof_rack",(side*tw*.78,yr+.14,H+.028),(side*tw*.78,yf-.1,H+.028),.045,trim)
    if name=="e34":
        for x in [-.58,-.35,.35,.58]:
            cylinder("Twin_lamp",(x,end+.052,B*.85),.097,.04,light,'y',16)
        for x in [-.11,.11]:box("Split_grille",(x,end+.055,B*.72),(.18,.04,.17),trim,0)
    if name in ("sportcoupe","fourteen"):
        box("Integrated_spoiler",(0,-end+.20,B+.10),(W*1.55,.20,.075),paint,.025)
    # Static body parts merged by material into one mesh; wheels retain independent pivot.
    static=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    if fleet:
        doors=[o for o in static if o.name.startswith(("Side_window","Door_shut","Handle","Mirror"))]
        for side in [-1,1]:
            box("Inner_panel",(side*(W-.015),0,B*.70),(.028,1.52,B*.50),trim,.025)
            doors.append(box("Outer_panel",(side*(W+.006),0,B*.70),(.025,1.54,B*.51),paint,.025))
        join("Doors",doors)
        static=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="Doors"]
    join("Body",static)
    for side,lr in [(-1,"L"),(1,"R")]:
        for y,fr in [(A,"F"),(-A,"R")]:
            x=side*(W-.13)
            pivot=bpy.data.objects.new("Wheel_"+fr+lr,None);bpy.context.collection.objects.link(pivot);pivot.location=(x,y,R)
            # tyre is a multi-ring profile, not a solid cylinder; rim and five spoke hubs.
            rings=[]
            for xx,rad in [(-.115,R*.78),(-.105,R*.92),(-.068,R),(.068,R),(.105,R*.92),(.115,R*.78)]:
                rings.append([(xx,cos(2*pi*j/16)*rad,sin(2*pi*j/16)*rad) for j in range(16)])
            wheel=loft("Tyre_"+fr+lr,rings,rubber);wheel.parent=pivot
            rim=cylinder("Rim_"+fr+lr,(side*.117,0,0),R*.66,.019,chrome,'x',16);rim.parent=pivot
            disk=cylinder("Hub_dark",(side*.13,0,0),R*.48,.012,trim,'x',16);disk.parent=pivot
            for j in range(5):
                a=j*2*pi/5
                sp=beam("Spoke",(side*.14,0,0),(side*.14,cos(a)*R*.55,sin(a)*R*.55),.042,chrome);sp.parent=pivot
            hub=cylinder("Hub",(side*.15,0,0),R*.16,.024,chrome,'x',12);hub.parent=pivot
    bpy.context.view_layer.update()
    export(name,{"kind":"vehicle","length":L,"wheel_radius":R,"wheelbase":2*A})
def building(name,double):
    reset()
    wall=mat("Warm render","dfd3bc");base=mat("Plinth","697682");accent=mat("Accent","2e6188" if double else "b54e3f",.52)
    band=mat("Stripe","b94b3e" if double else "2c6484")
    dark=mat("Steel","3f505c",.62,.15);glass=mat("Glazing","507e99",.32);shutter=mat("Shutter","b4bfc6",.58,.2)
    roof=mat("Roof","344b62" if double else "555b62",.8);concrete=mat("Concrete","999b97");yellow=mat("Safety","e8ba42")
    warm=mat("Lamp","ffedb3",.32);rubber=mat("Tyres","30343b");metal=mat("Aluminium","8f9ca5",.55,.2)
    w=11.6 if double else 8.6;d=6.9 if double else 6.0;h=4.05 if double else 3.75
    left=-w/2;right=w/2;front=d/2;back=-d/2;office=3.0 if double else 2.85
    box("Foundation",(0,0,.085),(w+.28,d+.38,.17),concrete,.045)
    # Entire enclosed structure made as walls with actual bay and reception openings.
    box("Back_wall",(0,back+.12,h/2),(w,.24,h),wall,.035)
    for x in [left+.12,right-.12]:
        box("Side_wall",(x,0,h/2),(.24,d,h),wall,.035)
    box("Office_front",(left+office/2,front-.12,h/2),(office,.24,h),wall,.025)
    # reception window and entrance recess cut through its wall.
    officewall=bpy.context.object
    cut(officewall,box("Window_tool",(left+.83,front-.12,1.63),(1.22,.7,1.28),dark,0))
    cut(officewall,box("Door_tool",(left+2.10,front-.12,1.16),(.88,.7,2.00),dark,0))
    for cx,cz,ww,hh in [(left+.83,1.63,1.22,1.28),(left+2.10,1.16,.88,2.00)]:
        box("Reception_glass",(cx,front-.10,cz),(ww-.10,.045,hh-.10),glass,.012)
        for dx in [-ww/2,ww/2]:box("Frame",(cx+dx,front+.012,cz),(.095,.12,hh+.09),accent,.012)
        for dz in [-hh/2,hh/2]:box("Frame",(cx,front+.012,cz+dz),(ww,.12,.095),accent,.012)
    box("Door_handle",(left+2.38,front+.06,1.10),(.055,.085,.20),metal,.012)
    bay_start=left+office;count=2 if double else 1;bay_width=(right-bay_start-.4-(count-1)*.32)/count
    for i in range(count):
        x0=bay_start+.20+i*(bay_width+.32);x1=x0+bay_width;cx=(x0+x1)/2;bh=2.83 if double else 2.70
        for x in [x0-.10,x1+.10]:box("Bay_column",(x,front-.12,h/2),(.22,.26,h),wall,.02)
        box("Lintel",(cx,front-.12,(h+bh)/2),(bay_width,.26,h-bh),wall,.025)
        for x in [x0,x1]:box("Portal_frame",(x,front+.04,bh/2),(.15,.16,bh),accent,.025)
        box("Portal_header",(cx,front+.04,bh),(bay_width+.15,.16,.18),accent,.025)
        # Closed sectional garage doors on the service, open bay on the tire workshop.
        if double:
            for j in range(7):
                box("Sectional_door",(cx,front-.12,.24+j*.37),(bay_width-.17,.095,.35),shutter,.012)
            for k in [-1,0,1]:box("Door_glass",(cx+k*bay_width*.23,front-.065,1.73),(bay_width*.19,.035,.28),glass,.012)
        else:
            box("Raised_shutter",(cx,front-.10,bh-.22),(bay_width-.18,.10,.46),shutter,.02)
            for x in [cx-.88,cx+.88]:
                box("Lift_column",(x,.26,1.22),(.19,.27,2.30),accent,.025)
                box("Lift_arm",(x+(.30 if x<cx else -.30),.22,.30),(.70,.17,.13),yellow,.018)
            box("Tool_chest",(cx+.85,back+.65,.64),(.8,.52,.94),band,.035)
        box("Light_housing",(cx,front+.12,bh+.42),(.54,.18,.22),dark,.035)
        box("Light_lens",(cx,front+.225,bh+.42),(.44,.035,.13),warm,.014)
        for x in [x0-.12,x1+.12]:cylinder("Bollard",(x,front+.28,.51),.085,.84,yellow,'z',12)
    # Sloped roof is a purpose-built solid wedge with a raised coloured fascia.
    zf=h+.14;zb=h-.12
    verts=[(left-.20,back-.22,zb-.16),(right+.20,back-.22,zb-.16),(right+.20,front+.22,zf-.16),(left-.20,front+.22,zf-.16),
           (left-.20,back-.22,zb),(right+.20,back-.22,zb),(right+.20,front+.22,zf),(left-.20,front+.22,zf)]
    mesh("Roof_slab",verts,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],[accent,roof],[0,1,0,0,0,0])
    for x in [left-.19,right+.19]:
        beam("Rake_fascia",(x,back-.22,zb),(x,front+.22,zf),.13,accent)
    box("Front_fascia",(0,front+.22,zf-.015),(w+.42,.16,.21),accent,.025)
    box("Accent_band",(0,front+.015,h-.48),(w,.07,.17),band,.012)
    for x in [left+.012,right-.012]:
        box("Side_plinth",(x,0,.49),(.06,d,.60),base,.012)
        box("Side_band",(x,0,h-.48),(.06,d,.17),band,.012)
        for y in [-1.25,1.0]:
            box("Side_window_frame",(x+(-.06 if x<0 else .06),y,1.95),(.10,1.28,.97),accent,.02)
            box("Side_glass",(x+(-.12 if x<0 else .12),y,1.95),(.035,1.08,.77),glass,.012)
    # Office awning custom wedge plus brace. Roof details and rainwater pipes.
    aw=box("Reception_awning",(left+office/2,front+.42,2.87),(office+.15,1.02,.16),accent if double else yellow,.055);aw.rotation_euler.x=-.12
    for x in [left+.25,left+office-.20]:beam("Awning_brace",(x,front+.07,2.60),(x,front+.82,2.86),.085,dark)
    hvx=left+1.5
    box("HVAC",(hvx,-.85,h+.34),(1.08,.76,.62),metal,.055)
    for j in range(5):box("Vent_louver",(hvx,-.45,h+.14+j*.085),(.82,.05,.043),dark,.009)
    cylinder("Roof_vent",(right-1.6,-.9,h+.21),.18,.42,metal,'z',12)
    cylinder("Vent_cap",(right-1.6,-.9,h+.46),.28,.14,metal,'z',12)
    for x in [left+.09,right-.09]:beam("Drainpipe",(x,back-.10,h-.12),(x,back-.10,.35),.105,metal)
    if double:
        # Raised skylight has sloped glazing.
        p=[(-.9,-.85,h+.03),(.9,-.85,h+.03),(.72,.18,h+.46),(-.72,.18,h+.46)]
        panel("Roof_skylight",p,glass,accent,.91)
    else:
        for j in range(3):
            cylinder("Tire_stack",(right-.40,front+.06,.24+j*.20),.34,.19,rubber,'z',16)
        # rack visible through open bay, real tire-ring silhouettes.
        for x in [right-.92,right-.25]:
            for z in [.65,1.35]:
                cylinder("Rack_tire",(x,back+.55,z),.31,.24,rubber,'x',16)
        for x in [right-1.2,right-.05]:box("Rack_post",(x,back+.56,.95),(.10,.12,1.72),yellow,.012)
    join("Building_shell",[o for o in bpy.context.scene.objects if o.type=="MESH"])
    bpy.context.view_layer.update()
    export(name,{"kind":"building","footprint":[w,d],"collision":"simple box; visual doors not yet interactable"})
if fleet:
    specs.update({
        "nine":(3.96,.79,.30,1.22,.91,1.43,1.12,.54,"448e68",False,False),
        "fourteen":(4.09,.81,.30,1.24,.90,1.40,.99,.42,"abb4bc",False,False),
        "niva":(3.73,.83,.35,1.09,1.04,1.68,1.32,.69,"79824d",True,False),
        "priora":(4.14,.82,.30,1.24,.92,1.43,.68,.39,"323747",False,False),
        "e34":(4.10,.81,.30,1.24,.88,1.40,.73,.40,"374c71",False,False)})
for name,s in specs.items():car(name,s)
if fleet:sys.exit(0)
building("auto_service",True);building("tire_shop",False)
(out/"manifest.json").write_text(json.dumps(report,indent=2))
print("ORIGINAL_ASSETS_OK",len(report))
