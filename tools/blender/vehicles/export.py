"""Run blender -b -P tools/blender/vehicles/export.py. Bake both studio scenes for Godot (-Z forward)."""
import bpy, json, struct
from collections import defaultdict
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parent
PROJECT=ROOT.parents[2]/'GodotProject'
PALETTE={
 'PaintOlive':('78834c',.24,.32),'Garnet':('8a122c',.42,.25),
 'Smoke':('283845',.08,.18),'Clear':('bfd2e3',.05,.14),
 'Bright':('d9d7ce',.52,.22),'Alloy':('85858a',.42,.28),'Dark':('18191e',.05,.51),
 'Rubber':('262529',0,.76),'Hide':('704530',0,.61),'Oxide':('6b3719',0,.8),
 'Lens':('ea1721',.14,.2),'LensWhite':('ecf5ff',.13,.19),'Amber':('ff941b',.18,.25)}
def material(m,classic):
 n=m.name
 if n.startswith('Wine'):return 'Garnet'
 if n.startswith('Olive'):return 'PaintOlive'
 if n.startswith('Smoked'):return 'Smoke'
 if n.startswith('Optics'):return 'Clear'
 if n.startswith(('Ruby','Brake optics')):return 'Lens'
 if n.startswith(('Silver lens','Silvered')):return 'LensWhite'
 if n.startswith(('Gold','Amber')):return 'Amber'
 if n.startswith(('Brightwork','Steel')):return 'Bright'
 if n.startswith(('Forged','Rotors')):return 'Alloy'
 if n.startswith('Patina'):return 'Oxide'
 if n.startswith('Saddle') and classic:return 'Hide'
 if n=='Rubber':return 'Rubber'
 return 'Dark'
def bake(classic):
 bpy.ops.wm.open_mainfile(filepath=str(ROOT/('VAZ-2101.blend' if classic else 'Skyline-R34.blend')))
 groups=defaultdict(lambda:defaultdict(lambda: [dict(),[]]))
 pivots={'FrontBumper':(0,.29,-2.21),'RearBumper':(0,.31,2.25)}
 wheels={'FL':'FrontLeft','FR':'FrontRight','RL':'RearLeft','RR':'RearRight'}
 for obj in bpy.context.scene.objects:
  if obj.type=='CURVE':obj.data.bevel_resolution=0
  if obj.type=='MESH' and len(obj.data.vertices)>130 and obj.name.split('.')[0] not in ['Side glass','Curved windscreen','Crowned roof']:
   # Remove coplanar grid lines before collapsing interior edges. Keep the borders.
   planar=obj.modifiers.new('Planar','DECIMATE')
   planar.decimate_type='DISSOLVE'
   planar.angle_limit=.021
   if len(obj.data.vertices)>700:
    collapse=obj.modifiers.new('Interior','DECIMATE')
    collapse.ratio=.52
  if obj.name.startswith('Tread'):obj.modifiers.clear()
  for mod in obj.modifiers:
   if mod.type=='BEVEL':mod.segments=min(2,mod.segments)
 dg=bpy.context.evaluated_depsgraph_get()
 for obj in bpy.context.scene.objects:
  n=obj.name.split('.')[0]
  if obj.users_collection[0].name=='Studio' or obj.type not in ['MESH','CURVE','FONT']:continue
  if classic and obj.users_collection[0].name.startswith('06') and not n.startswith('Mount'):continue
  if n in ['Cross drill','Sidewall bead','Sidewall ridge','Fluted glass','Pleat','Lug','Red seam','Fastener']:continue
  group='Shell' if classic else 'Coachwork'
  if obj.parent and obj.parent.name.startswith('Wheel_'):
   wheel=obj.parent
   if classic and wheel.name!='Wheel_FL':continue
   group='WheelTemplate' if classic else wheels[wheel.name[-2:]]
   p=wheel.location
   pivots[group]=(p.y,p.z,p.x) if not classic else (0,0,0)
  elif classic:
   if n in ['Door card','Door division','Recess','Pull handle','Lock','Window ledge','Front window','Rear window','Front quarter','Belt trim','Vent bar','Seal','Polished surround','Panel shut','Mirror stem','Wing mirror']:group='Doors'
   if n in ['Seat base','Low backrest']:group='Seats'
  elif n in ['Carbon splitter','Lip end return','Bumper lower edge','Bumper joint','Louvre','Prismatic amber'] or n.startswith(('Brake channel','Charge cooler','N1 •')) or obj.users_collection[0].name.endswith('Plate Front'):group='FrontBumper'
  elif n in ['Rear apron','Diffuser','Reflector','Rear corner return'] or (n=='Strake' and obj.location.x>1):group='RearBumper'
  ev=obj.evaluated_get(dg);mesh=ev.to_mesh()
  if not mesh or not mesh.materials:continue
  M=obj.matrix_world;N=M.to_3x3().inverted_safe().transposed()
  mesh.calc_loop_triangles()
  vs=[M@v.co for v in mesh.vertices]
  normals=mesh.corner_normals
  palette=[material(m,classic) for m in mesh.materials]
  # Give only the lamp optics emissive surfaces. Plates share the silver pigment.
  if n in ('Xenon lens','Reflector lip','Bulb shield','Convex glass'):
   palette=['LensWhite']*len(palette)
  else:
   palette=['Bright' if key=='LensWhite' else key for key in palette]
  for tri in mesh.loop_triangles:
   key=group
   if classic and n in ['Monocoque','Waist rail']:
    x,y,z=sum((vs[i] for i in tri.vertices),Vector())/3
    if -.718<x<.722+max(0,min(.22,(z-.36)*.56)) and z>.31:key='Doors'
   pivot=pivots.get(key,(0,0,0))
   vertices,indices=groups[key][palette[tri.material_index]]
   for li in tri.loops:
    p=vs[mesh.loops[li].vertex_index]
    a=(N@normals[li].vector).normalized()
    x,y,z=p.y,p.z,p.x
    if group=='WheelTemplate':x,y,z=x+.69,y-.304,z+1.255
    v=tuple(round(q,5) for q in (x-pivot[0],y-pivot[1],z-pivot[2],a.y,a.z,a.x))
    indices.append(vertices.setdefault(v,len(vertices)))
  ev.to_mesh_clear()
 out=PROJECT/('locations/scrapyard/salvage_sedan.glb' if classic else 'prologue/skyline.glb')
 write(out,groups,pivots)
def write(path,groups,pivots):
 data=bytearray()
 j=dict(asset={'version':'2.0','generator':'Grand Auto Life • Blender'},scene=0,scenes=[{'nodes':list(range(len(groups)))}],nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[])
 for name,(color,metal,rough) in PALETTE.items():
  c=[(x/255)**2.2 for x in bytes.fromhex(color)]+[{'Smoke':.49,'Clear':.12}.get(name,1.)]
  m=dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=c,metallicFactor=metal,roughnessFactor=rough))
  if c[3]<1:m['alphaMode']='BLEND'
  j['materials'].append(m)
 def acc(arr,idx=False):
  while len(data)%4:data.append(0)
  start=len(data)
  if idx:
   short=max(arr)<65536
   data.extend(struct.pack('<'+str(len(arr))+('H' if short else 'I'),*arr))
   a=dict(componentType=5123 if short else 5125,type='SCALAR')
  else:
   data.extend(b''.join(struct.pack('<3f',*p) for p in arr))
   a=dict(componentType=5126,type='VEC3',min=list(map(min,zip(*arr))),max=list(map(max,zip(*arr))))
  j['accessors'].append(dict(a,count=len(arr),bufferView=len(j['bufferViews'])))
  j['bufferViews'].append(dict(buffer=0,byteOffset=start,byteLength=len(data)-start))
  return len(j['accessors'])-1
 for name,materials in groups.items():
  prim=[]
  for m,(vs,ids) in materials.items():
   prim.append(dict(attributes=dict(POSITION=acc([v[:3] for v in vs]),NORMAL=acc([v[3:] for v in vs])),indices=acc(ids,True),material=list(PALETTE).index(m)))
  j['nodes'].append(dict(name=name,mesh=len(j['meshes']),translation=pivots.get(name,(0,0,0))))
  j['meshes'].append(dict(name=name,primitives=prim))
  print(name,sum(len(i)//3 for _,i in materials.values()),'triangles')
 while len(data)%4:data.append(0)
 j['buffers']=[dict(byteLength=len(data))]
 desc=json.dumps(j,separators=(',',':')).encode()
 desc+=b' '*(-len(desc)%4)
 path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(desc)+len(data),len(desc),0x4e4f534a)+desc+struct.pack('<II',len(data),0x004e4942)+data)
for classic in (True,False):bake(classic)
