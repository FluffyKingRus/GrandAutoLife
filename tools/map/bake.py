"""Blender headless: author actual indexed 3D meshes, planar UVs and GLB; no image planes."""
import bpy, json, sys
from pathlib import Path
args=sys.argv[sys.argv.index("--")+1:]
source,out=map(Path,args)
doc=json.loads(source.read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
colors={'granite':'797468','promenade':'baad93','grass':'acc74a','grass_high':'b0c94c','water':'0595ba','rock_0':'c9995d','rock_1':'d4a36a','rock_2':'bc8b57','sidewalk':'e5bf97','asphalt':'665e5e','curb':'bb9c7d','white':'f4f1e8','yellow':'edc134'}
colors.update({'shore_foam':'b9e8e4','extension_asphalt':'665e5e','extension_shoulder':'b6ad91','extension_mark':'edc134','tunnel_hills':'78954f','tunnel_masonry':'aaa69a','tunnel_lining':'6e716e','tunnel_trim':'cbc8b8','tunnel_dark':'252f30','forest_trunk':'76634a','forest_green_0':'315a39','forest_green_1':'48794a'})
def linear(c): return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def rgba(hexcolor): return tuple(linear(int(hexcolor[i:i+2],16)/255) for i in (0,2,4))+(1.0,)
for name,data in doc['meshes'].items():
    vertices=[]; index={}; faces=[]
    for f in data['faces']:
        row=[]
        for i in f:
            p=tuple(data['vertices'][i])
            if p not in index: index[p]=len(vertices);vertices.append(p)
            row.append(index[p])
        if len(set(row))>=3: faces.append(row)
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.validate(verbose=False);mesh.update()
    assert len(mesh.polygons)>0,name
    if name in ('grass','tunnel_hills'):
        for p in mesh.polygons:p.use_smooth=True
    uv=mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for i in poly.loop_indices:
            p=mesh.vertices[mesh.loops[i].vertex_index].co
            uv.data[i].uv=(p.x*.1,p.y*.1) if abs(poly.normal.z)>.5 else ((p.x if abs(poly.normal.y)>.5 else p.y)*.1,p.z*.1)
    mat=bpy.data.materials.new(name);mat.use_nodes=True;mat.diffuse_color=rgba(colors[name])
    bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=mat.diffuse_color
    bs.inputs['Roughness'].default_value=.92
    mat.use_backface_culling=False
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    print(name,len(mesh.vertices),len(mesh.polygons),flush=True)
out.parent.mkdir(parents=True,exist_ok=True)
assert 'FINISHED' in bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_materials='EXPORT')
assert out.stat().st_size>10000
# Roundtrip the deliverable through Blender's GLTF importer, not just the source mesh.
bpy.ops.wm.read_factory_settings(use_empty=True)
assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=str(out))
names={o.name for o in bpy.context.scene.objects if o.type=='MESH'}
assert set(doc['meshes'])<=names, (set(doc['meshes'])-names)
print("MAP_GLTF_ROUNDTRIP_OK",len(names),out.stat().st_size)
