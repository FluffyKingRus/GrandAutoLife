"""Original level 5 business compound, Blender 4.5.11. Uses our existing DCC helpers.
Coordinates x,z on the site and h up; local +z points toward the gameplay camera.
"""
from pathlib import Path
import sys,json
root=Path(sys.argv[sys.argv.index("--")+1]).resolve()
layout=json.loads(Path(sys.argv[sys.argv.index("--")+2]).read_text())
# Reuse tested mesh/UV/bevel helpers only, not the old asset generation.
helper=(root/"tools/assets/build_originals.py").read_text().split("# length, half-width")[0]
exec(compile(helper,"build_originals_helpers","exec"))
reset()
def b(name,x,z,h,w,d,hh,m,bevel_size=.025):
    return box(name,(x,-z,h),(w,d,hh),m,bevel_size)
def v(x,z,h):return (x,-z,h)
def surface(name,triangles,h,m):
    verts=[];faces=[]
    for tri in triangles:
        i=len(verts);verts.extend(v(x,z,h) for x,z in tri);faces.append((i,i+1,i+2))
    return mesh(name,verts,faces,m)
def marker(name,x,z,h):
    o=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(o);o.location=v(x,z,h);return o
paving=mat("Asphalt","777b7a",.95);concrete=mat("Concrete","b7b6ac",.9);white=mat("Parking white","e9e9de");yellow=mat("Safety yellow","efc348")
wall=mat("Cream wall","ded4c0");blue=mat("Service blue","315b7e",.6);red=mat("Tire red","ab5041")
roof=mat("Graphite roofing","465361");dark=mat("Interior steel","333b43");glass=mat("Blue glass","527c96",.28);metal=mat("Galvanized","a8b4bc",.55,.15);rubber=mat("Rubber","30353a");green=mat("Planter","68854f");lamp=mat("Warm lamp","fff2c4")
surface("SitePaving",layout["site"],.025,paving)
surface("Driveway",layout["driveway"],.145,concrete)
# Three individual service bays, clear portals facing +z. Actual openings, no painted rectangles.
before=set(bpy.context.scene.objects)
x0,x1=-6.25,6.25;back=-5.45;front=.04;h=3.7
b("Service foundation",0,(back+front)/2,.095,12.5,5.49,.14,concrete,.025)
b("Rear wall",0,back+.12,h/2,12.5,.24,h,wall)
for x in [x0+.12,x1-.12]:b("Side wall",x,(back+front)/2,h/2,.24,5.49,h,wall)
for x in [-4.12,0,4.12]:
    for q in [x-1.80,x+1.80]:b("Structural jamb",q,front-.15,h/2,.34,.30,h,wall)
    b("Lintel",x,front-.15,3.35,3.26,.30,.70,wall)
    for q in [x-1.61,x+1.61]:
        b("Blue portal side",q,front+.02,1.48,.12,.17,2.95,blue)
        b("Bollard",q,front+.14,.45,.12,.12,.75,yellow,.018)
    b("Portal header",x,front+.02,2.98,3.30,.16,.17,blue)
    b("Raised shutter",x,front-.18,2.75,3.12,.10,.26,metal,.018)
    b("Work floor",x,-2.5,.18,3.04,4.52,.035,concrete,0)
    for q in [x-1.12,x+1.12]:
        b("Lift post",q,-2.35,1.24,.17,.23,2.12,blue)
        b("Lift arm",q+(.27 if q<x else -.27),-2.35,.31,.64,.14,.12,yellow,.018)
    b("Tool bench",x,-4.88,.65,1.32,.45,.91,red)
    b("Work light",x,-.06,3.20,.52,.08,.13,lamp,.015)
# Roof and vertical facade band above all bays.
b("Service roof",0,-2.70,3.84,12.88,5.92,.28,roof,.055)
b("Blue fascia",0,.125,3.63,12.80,.15,.37,blue,.025)
for x in [-5.7,-2.85,0,2.85,5.7]:b("Roof seam",x,-2.7,4.0,.07,5.75,.045,metal,.01)
for x in [-4.6,4.4]:
    b("Roof HVAC",x,-3.95,4.26,.91,.64,.53,metal,.045)
    for j in range(4):b("Vent grille",x,-3.61,4.10+j*.095,.69,.035,.038,dark,.008)
for side in [-1,1]:
    x=side*6.255
    for z in [-3.6,-1.7]:
        b("Side window frame",x,z,2.34,.075,1.08,.90,blue)
        b("Side glass",x+side*.046,z,2.34,.027,.91,.72,glass,.012)
service=join("ServiceBuilding",[o for o in bpy.context.scene.objects if o not in before and o.type=="MESH"])
# The sign and entrances are stable named anchors for gameplay.
for i,x in enumerate([-4.12,0,4.12],1):marker("ServiceBay"+str(i),x,.32,0)
marker("ServiceSign",0,.23,3.64)
# Separate tire workshop at level >=3. Open bay, reception, tire rack.
before=set(bpy.context.scene.objects)
x0,x1=7.26,11.94;back,front=1.48,5.51;cx=9.6;h=3.0
b("Tire foundation",cx,(back+front)/2,.095,4.68,4.03,.14,concrete)
b("Tire back",cx,back+.11,h/2,4.68,.22,h,wall)
for x in [x0+.11,x1-.11]:b("Tire side",x,(back+front)/2,h/2,.22,4.03,h,wall)
b("Tire office",x0+.72,front-.11,h/2,1.22,.22,h,wall)
b("Office glass",x0+.72,front+.015,1.64,.85,.045,1.08,glass,.012)
b("Tire jamb",x1-.18,front-.11,h/2,.32,.22,h,wall)
bay=10.22
b("Tire lintel",bay,front-.11,2.72,2.83,.24,.56,wall)
for x in [8.78,11.64]:b("Red frame",x,front+.025,1.25,.13,.14,2.52,red)
b("Red header",bay,front+.025,2.52,2.99,.14,.15,red)
b("Tire raised shutter",bay,front-.15,2.34,2.71,.10,.28,metal)
b("Tire roof",cx,3.50,3.13,4.98,4.34,.26,roof,.05)
b("Tire fascia",cx,5.63,2.91,4.98,.12,.30,red)
b("Tire bench",10.55,1.91,.68,1.25,.49,1.0,red)
for i in range(3):
    cylinder("Stacked tire",v(11.45,3.0,.32+i*.20),.31,.19,rubber,'z',12)
b("Tire machine",9.25,2.48,.77,.44,.53,1.20,blue)
tire=join("TireShop",[o for o in bpy.context.scene.objects if o not in before and o.type=="MESH"])
marker("TireBay",bay,5.74,0)
marker("TireSign",cx,5.71,2.91)
# Clockwise in the gameplay view: local +Z front becomes -X (shared parking).
# Rotate around the building center, carrying the sign and entrance anchors with it.
from mathutils import Matrix
pivot=Vector(v(9.6,3.5,0))
turn=Matrix.Translation(pivot) @ Matrix.Rotation(-pi/2,4,'Z') @ Matrix.Translation(-pivot)
bpy.context.view_layer.update()
tire.matrix_world=turn @ tire.matrix_world
# Set anchor coordinates explicitly rather than relying on a newly-created empty's cached matrix.
for name,x,z,h in (("TireBay",bay,5.74,0),("TireSign",cx,5.71,2.91)):
    o=bpy.data.objects[name]
    o.location=v(9.6-(z-3.5),3.5+(x-9.6),h)
    o.rotation_euler.z=-pi/2
bpy.context.view_layer.update()
active(tire)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
# Four standard spaces, 2.45 x 4.5m. 5.2m clear maneuvering aisle.
before=set(bpy.context.scene.objects)
for i in range(5):b("Parking divider",-5.3+i*2.45,7.55,.044,.075,4.50,.018,white,0)
b("Parking rear line",-.4,9.79,.044,9.8,.075,.018,white,0)
for i in range(4):
    x=-4.075+i*2.45
    b("Wheel stop",x,9.45,.12,1.45,.18,.15,concrete,.022)
    marker("Parking"+str(i+1),x,7.55,0)
# Pedestrian path adjacent to bays and planters away from circulation.
b("Pedestrian strip",-7.35,-1.00,.055,1.0,5.0,.085,concrete,.015)
for x,z in [(-8.1,-.9),(-6.65,4.55)]:
    b("Planter rim",x,z,.22,.85,1.25,.40,concrete,.035)
    b("Planter foliage",x,z,.46,.74,1.08,.30,green,.07)
for x,z in [(-6.1,7.1),(5.1,8.35)]:
    cylinder("Lamp pole",v(x,z,1.65),.075,3.2,dark,'z',10)
    b("Lamp arm",x,z,3.30,.65,.14,.12,dark,.018)
    b("Lamp lens",x,z,3.23,.56,.11,.08,lamp,.014)
join("ParkingAndYard",[o for o in bpy.context.scene.objects if o not in before and o.type=="MESH"])
bpy.context.view_layer.update()
# Asset is one compound with named independent children for future level variants.
# Keep origin at site reference (0,0,0); no third-party inputs.
export("island_lv5",{"kind":"business_island","level":5,"service_bays":3,"tire_shop_from_level":3,"parking_spaces":4,"site_area_m2":layout["area_m2"],"origin_world":[-45,0,-7],"yaw":35,"collision":"two building footprint proxies; driveways decorative for now"})
(out/"island_lv5_manifest.json").write_text(json.dumps(report["island_lv5"],indent=2))
# Roundtrip the entire exported compound in Blender.
bpy.ops.wm.read_factory_settings(use_empty=True)
assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=str(out/"island_lv5.glb"))
for name in ["ServiceBuilding","TireShop","SitePaving","Driveway","ParkingAndYard","ServiceBay1","ServiceBay2","ServiceBay3","TireBay","Parking1","Parking2","Parking3","Parking4"]:
    assert bpy.data.objects.get(name) is not None,name
print("ISLAND_BLENDER_OK")
