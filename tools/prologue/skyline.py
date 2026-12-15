"""Blender 4.5: original metre-scale R34 mesh based on the approved wine-red turnaround."""
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
materials = {}

def material(name, color, metal=0, rough=.35):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    rgb = tuple((channel / 255) ** 2.2 for channel in bytes.fromhex(color))
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    materials[name] = mat
    return mat

paint = material("Garnet", "99132e", .38, .21)
glass = material("Smoked", "1f2c3b", .36, .12)
rubber = material("Rubber", "18191d", 0, .8)
trim = material("Black", "131419", .2)
rim = material("Forged", "696970", .7, .24)
chrome = material("Chrome", "d3d4d7", .72, .24)
red = material("Lens", "e30719", .25, .16)
amber = material("Amber", "e47317", .28)
gold = material("Caliper", "d49824", .34)
lamp = material("LensWhite", "ede4cb", .1, .12)
parts = []

def piece(verts, faces, mat, bevel=0, smooth=False):
    mesh = bpy.data.meshes.new(mat.name)
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    mesh.validate()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=3, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    uv = mesh.uv_layers.new()
    for face in mesh.polygons:
        face.use_smooth = smooth
        axis = max(range(3), key=lambda k: abs(face.normal[k]))
        for li in face.loop_indices:
            p = mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv = p[(axis+1)%3], p[(axis+2)%3]
    obj = bpy.data.objects.new(mat.name, mesh)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)

def loft(rows, mat, bevel=0, smooth=False):
    n = len(rows[0])
    faces = [list(range(n)), list(range((len(rows)-1)*n,len(rows)*n))]
    for j in range(len(rows)-1):
        for i in range(n):
            a, b = j*n+i, j*n+(i+1)%n
            faces.append([a,b,b+n,a+n])
    piece(sum(rows,[]),faces,mat,bevel,smooth)

def box(center, dims, mat, bevel=.006, angle=0, axis="X"):
    transform = Matrix.Rotation(angle,3,axis)
    loft([[Vector(center)+transform @ Vector((x*dims[0]/2,y*dims[1]/2,z*dims[2]/2))
           for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]] for z in (-1,1)],mat,bevel)

def cylinder(center, radius, length, mat, axis="X", n=32, bevel=.003):
    rot = Matrix.Rotation(math.pi/2,3,"Y" if axis=="X" else "X")
    loft([[Vector(center)+rot @ Vector((radius*math.cos(i*math.tau/n),radius*math.sin(i*math.tau/n),side*length/2))
           for i in range(n)] for side in (-1,1)],mat,bevel,True)

def group(name, origin=(0,0,0)):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    obj.data.transform(Matrix.Translation(-Vector(origin)))
    obj.location = origin
    print(name, len(obj.data.polygons), list(obj.dimensions))
    parts.clear()

# Cross sections along the sill, shoulder and hood. Sculpted openings above both axles.
sections = [(-2.30,.78,.89),(-2.22,.866,.91),(-1.85,.89,.92),(-1.33,.91,.915),
            (-.82,.88,.90),(0,.875,.885),(.84,.876,.86),(1.33,.91,.84),(1.98,.872,.77),(2.28,.789,.73)]
def section(y):
    for (a,w,h),(b,v,g) in zip(sections,sections[1:]):
        if y<=b:
            t=(y-a)/(b-a)
            return w+(v-w)*t,h+(g-h)*t
    return sections[-1][1:]

rows=[]
for y in sorted(set([r[0] for r in sections]+[a+s*.39*math.sin(i*math.pi/28) for a in [-1.33,1.33] for s in [-1,1] for i in range(1,15)]+[-1.73,-.93,.93,1.73])):
    w,h = section(y)
    d = abs(abs(y)-1.33)
    bottom = .336+math.sqrt(max(0,.39**2-d**2)) if d<=.39001 else .166
    side = [(.64,.166),(.642,bottom),(.976*w,bottom),(w,bottom+.018),
            (w,h-.055),(.98*w,h-.018),(.92*w,h),(.72*w,h+.014)]
    rows.append([(x,y,z) for x,z in side]+[(-x,y,z) for x,z in reversed(side)])
loft(rows,paint,smooth=True)
# Glazed cabin and roof.
loft([[(-w,y,z),(-w+.035,y,z+.04),(w-.035,y,z+.04),(w,y,z),(b,y,.85),(-b,y,.85)]
      for y,w,z,b in [(-1.55,.745,.89,.79),(-.78,.626,1.254,.816),(-.55,.617,1.287,.82),(.32,.615,1.29,.82),(.49,.63,1.26,.82),(1.18,.744,.864,.808)]],glass,.009)
box((0,-.135,1.331),(1.252,1.165,.047),paint,.021)
for s in [-1,1]:
    box((s*.65,-1.144,1.105),(.155,.857,.053),paint,.018,.44)
    box((s*.695,.805,1.10),(.042,.86,.036),paint,.01,-.54)
    box((s*.718,-.375,1.084),(.042,.075,.49),trim,.009,-s*.44,"Y")
    box((s*.831,.04,.899),(.048,2.1,.036),paint)
    box((s*.882,-.38,.784),(.018,.19,.04),trim)
    box((s*.897,-.38,.79),(.016,.145,.024),paint)
    box((s*.895,.746,.954),(.242,.145,.114),paint,.046)
    box((s*.915,.677,.96),(.166,.012,.075),chrome)
    box((s*.85,0,.165),(.131,1.83,.106),paint,.02)
    box((s*.87,0,.112),(.121,1.85,.027),trim)
    box((s*.88,-.566,.52),(.01,.012,.617),trim)
    box((s*.91,1.821,.664),(.013,.083,.045),amber)
    # Headlight assemblies, cooling ducts and bumper
    box((s*.549,2.27,.609),(.489,.077,.179),trim,.03)
    for i in range(3):
        cylinder((s*(.395+.144*i),2.313,.613),.065,.024,chrome,"Y")
        cylinder((s*(.395+.144*i),2.328,.613),.043,.014,lamp,"Y")
    box((s*.64,2.285,.31),(.26,.061,.161),trim,.02)
    box((s*.672,2.296,.448),(.128,.035,.057),lamp)
    # R34 quad rear lights
    for x,r in [(.61,.124),(.351,.098)]:
        for i,(scale,mat) in enumerate([(1.11,trim),(1,red),(.76,red),(.53,amber if x<.5 else paint),(.37,red)]):
            cylinder((s*x,-2.301-i*.008,.688),r*scale,.028,mat,"Y")
    box((s*.607,-2.30,.347),(.198,.04,.063),red)
    box((s*.68,-2.01,1.028),(.077,.257,.26),paint,.021,-.2)
box((0,-2.033,1.165),(1.526,.22,.059),trim,.018,.077)
for s in [-1,1]:
    box((s*.747,-2.033,1.182),(.062,.3,.135),paint,.028,.095)
# Visible during the rollover: chassis, tank, axles, silencer and pipework.
box((0,0,.165),(1.33,4.35,.067),rubber,.027)
for sign in [-1,1]:
    box((sign*.559,0,.123),(.072,3.98,.067),rim,.01)
    for axle in [-1.33,1.33]:
        cylinder((sign*.39,axle,.232),.10,.78,trim,n=12)
        box((sign*.446,axle,.136),(.566,.148,.085),rim,.02,sign*.41,"Z")
for i in range(-4,5):
    box((0,i*.254,.124),(.943,.047,.034),trim)
box((0,1.428,.121),(.799,.882,.053),rim,.015)
box((0,-1.272,.13),(.65,.591,.085),trim,.025)
cylinder((-.29,.256,.10),.043,3.24,chrome,"Y",12)
box((-.45,-1.68,.112),(.331,.646,.095),rim,.044)
box((-.56,-1.946,.14),(.115,.498,.089),chrome,.03)
group("Coachwork")
box((0,-2.315,.396),(.468,.048,.161),trim,.014)
box((0,-2.341,.396),(.397,.012,.11),rubber)
box((0,-2.32,.835),(.378,.019,.02),red)
box((0,-2.298,.213),(1.42,.09,.118),trim,.025)
for i in [-2,-1,0,1,2]:
    box((i*.19,-2.313,.178),(.025,.16,.098),rubber)
cylinder((-.566,-2.33,.204),.086,.16,chrome,"Y")
cylinder((-.566,-2.415,.204),.073,.012,trim,"Y")
box((0,-2.262,.31),(1.655,.141,.205),paint,.042)
box((.22,-2.322,.601),(.067,.016,.045),chrome)
box((.22,-2.331,.58),(.048,.014,.028),red)
group("RearBumper",(0,-2.262,.31))
box((0,2.289,.615),(.546,.05,.162),trim,.016)
box((0,2.293,.318),(.91,.047,.235),trim,.018)
for i in range(8):
    box((0,2.32,.232+.022*i),(.78,.013,.008),rim,0)
box((0,2.18,.136),(1.71,.332,.064),trim,.024)
box((0,2.218,.29),(1.634,.142,.27),paint,.039)
group("FrontBumper",(0,2.218,.29))
for s in [-1,1]:
    for y in [-1.33,1.33]:
        x=s*.775
        cylinder((x,y,.335),.335,.247,rubber,n=48,bevel=.027)
        for offset,r,mat in [(.122,.252,rim),(.127,.226,trim),(.132,.194,chrome),(.137,.171,rim),(.147,.061,trim)]:
            cylinder((x+s*offset,y,.335),r,.013,mat)
        box((x+s*.143,y-.149,.335),(.015,.043,.134),gold)
        for i in range(6):
            a=i*math.tau/6
            box((x+s*.152,y+.137*math.cos(a),.335+.137*math.sin(a)),(.027,.199,.043),rim,.009,a)
        cylinder((x+s*.173,y,.335),.039,.016,chrome,n=12)
        group(("Front" if y>0 else "Rear")+("Left" if s<0 else "Right"),(x,y,.335))
target = Path(__file__).resolve().parents[2]/"GodotProject/prologue/skyline.glb"
bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",export_cameras=False,export_lights=False)
