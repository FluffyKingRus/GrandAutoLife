"""Build 009: offline authored meshes; Blender is the asset editor, Godot the runtime.
Coordinates: metres, Blender +Z up, +Y north (Godot -Z). No old yard code.
"""
import argparse, json, math, random, sys, struct
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector, Matrix
from math import sin, cos, pi, sqrt

parser=argparse.ArgumentParser()
parser.add_argument("--repo", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
a=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
repo=a.repo.resolve()
out=a.output.resolve()
runtime=out/"runtime"
review=out/"review"
runtime.mkdir(parents=True,exist_ok=True)
review.mkdir(parents=True,exist_ok=True)
rng=random.Random(82619)
manifest=[]

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system="METRIC"

def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj

def material(name,rgb,rough=.84,metal=0.0,image=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=(*rgb,1)
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*rgb,1)
    bs.inputs["Roughness"].default_value=rough
    bs.inputs["Metallic"].default_value=metal
    if image is not None:
        node=m.node_tree.nodes.new("ShaderNodeTexImage")
        node.image=image
        m.node_tree.links.new(node.outputs["Color"],bs.inputs["Base Color"])
    return m

def tex(name,base,secondary,kind,size=512):
    # Baked colour, exported with GLB. Macro rust/paint and fine grain, not lights.
    gen=np.random.default_rng(sum(ord(c) for c in name)+801)
    u,v=np.meshgrid(np.linspace(0,1,size,endpoint=False),np.linspace(0,1,size,endpoint=False))
    coarse=(np.sin(2*pi*(3*u+2*v)+1.4*np.sin(2*pi*4*v))+
            np.cos(2*pi*(7*u-5*v)+.8*np.sin(2*pi*3*u))+
            .5*np.sin(2*pi*(19*u+11*v)))/5+.5
    grain=gen.random((size,size))
    if kind=="soil":
        x=(u-.5)*25.6
        y=(v-.5)*16
        d=np.sqrt(((x+2.2)*.69)**2+(y-.5)**2)
        ruts=np.exp(-((d-3.1)/.13)**2)+np.exp(-((d-4.1)/.13)**2)
        approach=(np.exp(-((y-.85-.4*np.sin(x*.45))/.14)**2)+
                  np.exp(-((y+1.15-.4*np.sin(x*.45))/.14)**2))*np.clip((x+1)/7,0,1)
        mask=np.clip((coarse-.42)*.6+(ruts+approach)*.65,0,1)
    elif kind=="wood":
        mask=np.clip(.45+.35*np.sin(2*pi*(19*v+.27*np.sin(2*pi*u)))+.18*(grain-.5),0,1)
    else:
        mask=np.clip((coarse-.40)*2.1+(grain-.5)*.24,0,1)
    col=np.asarray(base)[None,None,:]*(1-mask[...,None])+np.asarray(secondary)[None,None,:]*mask[...,None]
    col=np.clip(col*(.94+.12*grain[...,None]),0,1)
    rgba=np.concatenate([col,np.ones((size,size,1))],axis=2).astype(np.float32)
    image=bpy.data.images.new(name,width=size,height=size,alpha=True)
    image.colorspace_settings.name="sRGB"
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw=str(review/(name+".png"))
    image.file_format="PNG"
    image.save()
    image.pack()
    return image

def mesh(name,verts,faces,mat,uv=False):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(mat)
    if uv:
        layer=data.uv_layers.new(name="UVMap")
        for poly in data.polygons:
            for j,idx in enumerate(poly.loop_indices):
                layer.data[idx].uv=((0,0),(1,0),(1,1),(0,1))[j%4]
    return ob

def bevel(obj,width=.045,segments=2):
    if width<=0: return obj
    activate(obj)
    mod=obj.modifiers.new("Rounded manufactured edges","BEVEL")
    mod.width=width
    mod.segments=segments
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def block(name,p,dim,mat,r=.035,angle=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    ob=bpy.context.object
    ob.name=name
    ob.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.rotation_euler.z=angle
    ob.data.materials.append(mat)
    return bevel(ob,r)

def tube(name,p,q,r,mat,sides=8):
    d=Vector(q)-Vector(p)
    if d.length<1e-6: return
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=r,depth=d.length,location=(Vector(p)+Vector(q))/2)
    ob=bpy.context.object
    ob.name=name
    ob.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    ob.data.materials.append(mat)
    return ob

def beam(name,p,q,w,depth,mat):
    d=Vector(q)-Vector(p)
    ob=block(name,(Vector(p)+Vector(q))/2,(w,depth,d.length),mat,.012)
    ob.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    return ob

def joined(name,fn,origin):
    before=set(bpy.context.scene.objects)
    fn()
    objects=[o for o in bpy.context.scene.objects if o not in before and o.type=="MESH"]
    assert objects,name
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects: o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.context.scene.cursor.location=origin
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    obj.name=name
    return obj

def export(name,objects,source):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects: ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    target=runtime/(name+".glb")
    result=bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",
            use_selection=True,export_yup=True,export_animations=False)
    assert "FINISHED" in result and target.stat().st_size>1000,name
    with target.open("rb") as f:
        magic,version,length=struct.unpack("<4sII",f.read(12))
        n,typ=struct.unpack("<I4s",f.read(8))
        doc=json.loads(f.read(n))
    assert magic==b"glTF" and version==2 and length==target.stat().st_size
    assert doc.get("meshes") and doc.get("materials"),name
    assert all("uri" not in item for item in doc.get("buffers",[])),name
    assert all("uri" not in item for item in doc.get("images",[])),name
    triangles=sum(doc["accessors"][p["indices"]]["count"]//3 if "indices" in p else doc["accessors"][p["attributes"]["POSITION"]]["count"]//3 for m in doc["meshes"] for p in m["primitives"] if p.get("mode",4)==4)
    assert 20<triangles<180000,(name,triangles)
    assert target.stat().st_size<20*1024*1024,(name,target.stat().st_size)
    manifest.append(dict(name=name,source=source,triangles=triangles,bytes=target.stat().st_size,
                         meshes=len(doc["meshes"]),textures=len(doc.get("images",[])),status="technical_export_passed_visual_review_pending"))
    print("GAL_GLB_OK",name,triangles,target.stat().st_size,flush=True)

def preview(name,center,extent):
    scene=bpy.context.scene
    world=bpy.data.worlds.new("Review sky")
    scene.world=world
    world.use_nodes=True
    bg=world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value=(.65,.78,.95,1)
    bg.inputs[1].default_value=.55
    bpy.ops.object.light_add(type="SUN",location=(10,-14,22))
    sun=bpy.context.object
    sun.data.energy=2.3
    sun.data.angle=.13
    sun.rotation_euler=(Vector(center)-sun.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.object.camera_add(location=Vector(center)+Vector((extent*.33,-extent*.75,extent*.72)))
    cam=bpy.context.object
    cam.rotation_euler=(Vector(center)-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type="ORTHO"
    cam.data.ortho_scale=extent
    scene.camera=cam
    scene.render.engine="CYCLES"
    scene.cycles.device="CPU"
    scene.cycles.samples=16
    scene.cycles.use_denoising=True
    scene.render.resolution_x=960
    scene.render.resolution_y=720
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.film_transparent=True
    scene.render.filepath=str(review/(name+".png"))
    bpy.ops.wm.save_as_mainfile(filepath=str(review/(name+".blend")))
    bpy.ops.render.render(write_still=True)

def nature():
    root=repo/"AssetLibrary/ThirdParty/Nature/quaternius-nature"
    specs=[("tree_a","CommonTree_1",5.2,True),("tree_b","CommonTree_2",4.8,True),
           ("shrub","Bush_Common",1.0,False),("shrub_flowers","Bush_Common_Flowers",1.0,False),
           ("rock_a","Rock_Medium_1",1.0,False),("rock_b","Rock_Medium_2",1.0,False)]
    for name,src,height,grounded in specs:
        reset()
        f=root/"FBX"/(src+".fbx")
        assert f.is_file(),f
        bpy.ops.import_scene.fbx(filepath=str(f),use_image_search=True)
        objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
        assert objects,name
        # Resolve external FBX textures from the immutable source library.
        for image in list(bpy.data.images):
            if image.source!="FILE" or image.packed_file: continue
            basename=Path(image.filepath.replace(chr(92),"/")).name
            candidate=root/"Textures"/basename
            if not candidate.is_file():
                matches=[x for x in (root/"Textures").iterdir() if x.name.lower()==basename.lower()]
                if matches: candidate=matches[0]
            if candidate.is_file():
                image.filepath=str(candidate)
                image.reload()
            if image.has_data:
                # Downscale only our imported copy for mobile; original CC0 files are untouched.
                w,h=image.size
                if max(w,h)>1024:
                    ratio=1024/max(w,h)
                    image.scale(max(1,round(w*ratio)),max(1,round(h*ratio)))
                image.pack()
        bpy.context.view_layer.update()
        points=[o.matrix_world@Vector(v) for o in objects for v in o.bound_box]
        lo=Vector(tuple(min(v[i] for v in points) for i in range(3)))
        hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
        dim=hi-lo
        assert min(dim)>0.0001,(name,tuple(dim))
        center=(lo+hi)/2
        if grounded: center.z=lo.z
        factor=height/dim.z if grounded else 1/max(dim)
        norm=Matrix.Scale(factor,4)@Matrix.Translation(-center)
        for o in objects:
            mw=o.matrix_world.copy()
            o.parent=None
            o.matrix_world=norm@mw
        bpy.context.view_layer.update()
        export(name,objects,"Quaternius Stylized Nature MegaKit CC0 / FBX/"+src+".fbx")
        # Save individual editable source plus a material render of each imported asset.
        preview(name,(0,0,height*.45 if grounded else 0),height*1.65 if grounded else 1.65)

def yard():
    reset()
    # Palette follows the supplied original image: warm sand, rusty orange,
    # weathered blue and red steel, brown timber, charcoal rubber.
    rust=material("Weathered orange steel",(.49,.19,.075),.82,.15,tex("rust_baked",(.66,.34,.15),(.25,.095,.044),"metal"))
    blue=material("Faded marine blue",(.12,.29,.45),.77,.2,tex("blue_baked",(.23,.48,.68),(.42,.23,.11),"metal"))
    red=material("Faded vermilion",(.55,.17,.08),.8,.2,tex("red_baked",(.79,.32,.17),(.35,.15,.07),"metal"))
    wood=material("Old pallet timber",(.45,.28,.12),.92,0,tex("wood_baked",(.65,.46,.25),(.33,.20,.09),"wood"))
    dirt=material("Compacted sand and tyre ruts",(.61,.43,.24),.98,0,tex("yard_soil_baked",(.83,.64,.41),(.45,.29,.13),"soil",1024))
    steel=material("Oxidized steel",(.24,.24,.23),.83,.24)
    rubber=material("Tire rubber",(.045,.044,.040),.96)
    rim=material("Dusty rims",(.24,.23,.21),.84,.16)
    primer=material("Dark exposed chassis",(.13,.11,.09),.87,.15)
    pale=material("Concrete",(.58,.51,.39),.92)
    yellow=material("Road yellow",(.92,.56,.045),.76)
    black=material("Warning black",(.035,.033,.027),.87)
    water=material("Rain puddle",(.22,.48,.62),.26,.1)
    # Ground UVs span the full yard; baked ruts are part of the colour map.
    ground=mesh("Compacted ground",[(-12.8,-8,.034),(12.8,-8,.034),(12.8,8,.034),(-12.8,8,.034)],[(0,1,2,3)],dirt,True)

    def fence_section(p,q,solid,index):
        p,q=Vector(p),Vector(q)
        d=q-p
        length=d.length
        f=d.normalized()
        angle=math.atan2(f.y,f.x)
        n=Vector((-f.y,f.x,0))
        mid=(p+q)/2
        if solid:
            mat=rust if index%3 else blue
            block("Weathered panel",mid+Vector((0,0,.98)),(length-.06,.055,1.82),mat,.014,angle)
            for k in range(1,12):
                at=p+f*length*k/12
                block("Pressed corrugation",at+Vector((0,0,.98))+n*.045,(.045,.055,1.81),mat,.008,angle)
        else:
            # Actual crossed mesh wires, cut at panel bounds, not a flat opaque slab.
            step=.24
            for sl in [-1,1]:
                for j in range(-9,math.ceil(length/step)+10):
                    x0=j*step
                    x1=x0+sl*1.78
                    t0,t1=0.,1.
                    if abs(x1-x0)>1e-8:
                        ts=sorted([(0-x0)/(x1-x0),(length-x0)/(x1-x0)])
                        t0=max(t0,ts[0]); t1=min(t1,ts[1])
                    if t1<=t0: continue
                    v0=p+f*(x0+(x1-x0)*t0)+Vector((0,0,.11+1.78*t0))
                    v1=p+f*(x0+(x1-x0)*t1)+Vector((0,0,.11+1.78*t1))
                    tube("Chain wire",v0,v1,.012,steel,4)
        for h in [.11,1.94]:
            tube("Fence rail",p+Vector((0,0,h)),q+Vector((0,0,h)),.034,steel)
        tube("Rust post",p,p+Vector((0,0,2.1)),.065,rust)
        block("Post foot",p+Vector((0,0,.055)),(.25,.25,.11),pale,.018)

    def fence_line(label,start,end,count):
        start,end=Vector(start),Vector(end)
        def parts():
            for i in range(count):
                p=start.lerp(end,i/count); q=start.lerp(end,(i+1)/count)
                fence_section(p,q,i%3==0,i)
            tube("Terminal post",end,end+Vector((0,0,2.1)),.07,rust)
        joined(label,parts,start)
    fence_line("Fence_back",(-12.8,8,0),(12.8,8,0),9)
    fence_line("Fence_left",(-12.8,-8,0),(-12.8,8,0),6)
    fence_line("Fence_front",(-12.8,-8,0),(12.8,-8,0),9)
    fence_line("Fence_gate_north",(12.8,2.7,0),(12.8,8,0),2)
    fence_line("Fence_gate_south",(12.8,-8,0),(12.8,-3.0,0),2)

    def container(name,p,mat):
        p=Vector(p)
        def parts():
            block("Corrugated hull",p+Vector((0,0,1.30)),(5.85,2.38,2.60),mat,.055)
            for side in [-1,1]:
                for i in range(20):
                    x=-2.73+i*.285
                    block("Pressed rib",p+Vector((x,side*1.22,1.30)),(.09,.105,2.34),mat,.018)
                for z in [.14,2.48]:
                    block("Frame rail",p+Vector((0,side*1.23,z)),(5.96,.14,.15),steel,.025)
                for x in [-2.91,2.91]:
                    block("Corner pillar",p+Vector((x,side*1.23,1.30)),(.15,.16,2.60),mat,.025)
            for i in range(20):
                block("Roof rib",p+Vector((-2.73+i*.285,0,2.62)),(.10,2.21,.075),mat,.018)
            for y in [-.60,.60]:
                block("Door panel",p+Vector((2.955,y,1.30)),(.09,1.08,2.34),mat,.035)
                for offset in [-.35,.35]:
                    tube("Door lock rod",p+Vector((3.025,y+offset,.23)),p+Vector((3.025,y+offset,2.39)),.031,steel,10)
                    for z in [.38,2.22]:
                        block("Lock keeper",p+Vector((3.025,y+offset,z)),(.10,.12,.12),steel,.012)
                block("Door handle",p+Vector((3.08,y+.13,1.14)),(.09,.36,.065),steel,.015)
            for y in [-1.12,1.12]:
                for z in [.09,2.51]:
                    block("Corner casting",p+Vector((2.96,y,z)),(.18,.18,.18),steel,.025)
        joined(name,parts,p)
    container("Blue_container",(-.2,5.7,.035),blue)
    container("Red_container",(6.3,5.7,.035),red)

    def tire(name,p,tilt=0):
        # Revolved tread and sidewall profile with real inner opening; alternating
        # shoulder grooves are in geometry, not painted circles.
        rings=[(.235,-.105),(.30,-.126),(.40,-.11),(.438,-.07),(.445,0),
               (.438,.07),(.40,.11),(.30,.126),(.235,.105),(.225,0)]
        vs=[]; fs=[]; n=48
        for ri,(r,z) in enumerate(rings):
            for j in range(n):
                theta=2*pi*j/n
                cut=.013 if ri in (3,4,5) and (j+ri)%4==0 else 0
                vs.append(((r-cut)*cos(theta),(r-cut)*sin(theta),z))
        for k in range(len(rings)):
            for j in range(n):
                q=(j+1)%n; r=(k+1)%len(rings)
                fs.append((k*n+j,k*n+q,r*n+q,r*n+j))
        ob=mesh(name,vs,fs,rubber)
        ob.location=p
        ob.rotation_euler.x=tilt
        for face in ob.data.polygons: face.use_smooth=True
        return ob
    specs=[(-10.7,5.8,3),(-8.6,6.1,2),(-6.6,5.8,3),(-5.4,3.3,2),
           (-5.9,1.7,1),(-5.1,-5.3,3),(-3.4,-6.1,2),(8.7,-6.0,2),
           (10.3,-5.7,3),(10.3,5.4,1),(-11.0,-6.4,2)]
    index=0
    for x,y,count in specs:
        for i in range(count):
            index+=1
            tire(f"Tire_{index:02}",(x+.035*sin(i*2),y+.025*cos(i*3),.15+i*.245),.03*sin(i))

    def shell(name,p,angle,variant):
        # Panel surfaces, actual wheel cutouts and open window frames, constructed
        # as a single named independent shell with separate surface materials.
        p=Vector(p)
        def parts():
            v=[]; f=[]
            n=42
            for side in [-1,1]:
                start=len(v)
                for i in range(n+1):
                    y=-2.02+4.04*i/n
                    d=min(abs(y-1.25),abs(y+1.25))
                    bottom=.25+sqrt(max(0,.45**2-d*d)) if d<.45 else .25
                    top=.86-.10*(abs(y)/2.05)**5
                    width=.82-.08*(abs(y)/2.05)**7
                    v.extend([(side*(width-.04),y,bottom),(side*(width+.035),y,(bottom+top)*.5),
                              (side*(width-.045),y,top)])
                for i in range(n):
                    for row in [0,1]:
                        k=start+i*3+row
                        f.append((k,k+3,k+4,k+1) if side>0 else (k,k+1,k+4,k+3))
            ob=mesh("Shaped fenders and door skins",v,f,rust,True)
            activate(ob)
            mod=ob.modifiers.new("Sheet metal thickness","SOLIDIFY");mod.thickness=.035
            bpy.ops.object.modifier_apply(modifier=mod.name)
            bevel(ob,.022,2)
            # Roof has a shaped crown with rounded eaves and no window glass.
            vv=[]; ff=[]
            for y,w,h in [(-.82,.60,1.57),(-.58,.65,1.70),(-.1,.66,1.76),(.35,.61,1.67),(.52,.56,1.56)]:
                for x in [-1,-.55,0,.55,1]:
                    vv.append((x*w,y,h-.08*abs(x)**2))
            for i in range(4):
                for j in range(4):
                    k=i*5+j;ff.append((k,k+1,k+6,k+5))
            roof=mesh("Curved roof sheet",vv,ff,rust,True)
            activate(roof)
            mod=roof.modifiers.new("Roof thickness","SOLIDIFY");mod.thickness=.055
            bpy.ops.object.modifier_apply(modifier=mod.name)
            bevel(roof,.025,2)
            for s in [-1,1]:
                for y0,y1,z in [(-1.18,-.82,1.49),(-.15,-.12,1.66),(1.04,.52,1.49)]:
                    beam("Window pillar",(s*.75,y0,.87),(s*.60,y1,z),.115,.115,rust)
                beam("Roof sill",(s*.60,-.81,1.49),(s*.56,.52,1.49),.105,.10,rust)
                beam("Belt line",(s*.77,-1.15,.88),(s*.77,1.02,.88),.12,.10,rust)
                beam("Chassis rail",(s*.47,-1.8,.36),(s*.47,1.8,.36),.13,.14,primer)
                block("Front fender lip",(s*.68,-1.53,.81),(.25,.89,.09),rust,.035)
                block("Rear quarter",(s*.68,1.50,.79),(.24,.90,.11),rust,.035)
            block("Floor pan",(0,.05,.31),(1.47,3.59,.13),primer,.04)
            block("Rear deck",(0,1.63,.79),(1.42,.70,.13),rust,.055)
            block("Rear fascia",(0,1.97,.59),(1.50,.13,.39),rust,.06)
            block("Front lower valance",(0,-1.99,.48),(1.48,.13,.27),rust,.055)
            for x in [-.54,.54]:
                block("Empty headlamp recess",(x,-2.06,.68),(.28,.11,.19),primer,.025)
                block("Rear lamp",(x,2.05,.69),(.22,.065,.13),red,.018)
                block("Engine bay longitudinal rail",(x,-1.33,.40),(.13,1.04,.15),steel,.018)
            block("Engine bay crossmember",(0,-1.68,.42),(1.26,.14,.15),steel,.025)
            if variant: block("Bent bumper",(0,2.10,.40),(1.55,.16,.13),steel,.035,-.035)
        obj=joined(name,parts,(0,0,0))
        obj.location=p
        obj.rotation_euler.z=angle
    shell("Shell_A",(-9.0,2.3,.04),.48,False)
    shell("Shell_B",(-8.8,-4.2,.04),-.35,True)

    def barrel(name,p,mat):
        p=Vector(p)
        def parts():
            tube("Drum",p+Vector((0,0,.05)),p+Vector((0,0,.87)),.30,mat,24)
            for z in [.09,.34,.60,.83]:
                bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=6,location=p+Vector((0,0,z)),major_radius=.30,minor_radius=.025)
                bpy.context.object.data.materials.append(steel)
            tube("Lid",p+Vector((0,0,.86)),p+Vector((0,0,.89)),.286,steel,24)
            tube("Bung",p+Vector((.12,0,.89)),p+Vector((.12,0,.915)),.047,steel,12)
        joined(name,parts,p)
    for i in range(3): barrel(f"Barrel_{i+1}",(1.4+i*.85,3.7,.04),red if i%2==0 else blue)
    def pallet(name,p):
        p=Vector(p)
        def parts():
            for y in [-.41,0,.41]:
                block("Runner",p+Vector((0,y,.09)),(1.24,.13,.16),wood,.015)
            for i in range(5):
                block("Slat",p+Vector((-.49+i*.245,0,.23)),(.19,1.01,.10),wood,.013)
        joined(name,parts,p)
    for i in range(3): pallet(f"Pallet_{i+1}",(7.6,3,.04+i*.28))
    pallet("Pallet_4",(9.2,2.8,.04))

    def barrier(name,p):
        p=Vector(p)
        def parts():
            block("Concrete plinth",p+Vector((0,0,.18)),(.55,1.75,.36),pale,.08)
            block("Warning panel",p+Vector((0,0,.66)),(.15,1.72,.54),yellow,.035)
            # Slanted stripes as thin raised quads on the road-facing surface.
            for k in range(4):
                y=-.69+k*.39
                x=.079
                mesh("Black stripe",[(p.x+x,p.y+y-.08,p.z+.40),(p.x+x,p.y+y+.08,p.z+.40),
                    (p.x+x,p.y+y+.23,p.z+.92),(p.x+x,p.y+y+.07,p.z+.92)],[(0,1,2,3)],black)
        joined(name,parts,p)
    barrier("Gate_barrier_1",(12.15,4.3,.035))
    barrier("Gate_barrier_2",(12.15,-4.6,.035))
    # Irregular small puddle, clear central aisle.
    v=[(-.8,-1.7,.042)]
    for j in range(48):
        t=2*pi*j/48; r=1+.14*sin(t*5)+.07*cos(t*9)
        v.append((-.8+1.45*r*cos(t),-1.7+.91*r*sin(t),.042))
    mesh("Rain puddle",v,[(0,j+1,(j+1)%48+1) for j in range(48)],water)
    # Export all yard meshes only. No camera, no gameplay placeholders, no old objects.
    objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    assert sum(o.name.startswith("Shell_") for o in objects)==2
    assert sum(o.name.startswith("Tire_") for o in objects)==24
    export("junkyard_level01",objects,"Original GrandAutoLife Blender source, reference composition 2026-12-08")
    preview("junkyard_level01",(0,0,.7),34)

nature()
yard()
assert len(manifest)==7
(out/"manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
print("GAL_BLENDER_ASSETS_OK count=7",flush=True)
