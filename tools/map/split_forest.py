"""Run once on the fresh map.glb from bake.py. Preserve distant forest batches."""
import json, struct, sys
from pathlib import Path
import numpy as np

path = Path(sys.argv[1])
raw = path.read_bytes()
end = 20 + struct.unpack_from('<I', raw, 12)[0]
doc = json.loads(raw[20:end])
blob = bytearray(raw[end+8:])
assert not any(n.get('name','').startswith('RoadTree') for n in doc['nodes'])

def read(i):
    a = doc['accessors'][i]
    v = doc['bufferViews'][a['bufferView']]
    assert 'byteStride' not in v
    dim = {'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]
    dtype = {5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
    return np.frombuffer(blob,dtype,dim*a['count'],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dim).copy()

def add(array, old):
    data = array.tobytes()
    view = len(doc['bufferViews'])
    doc['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data)))
    blob.extend(data+b'\0'*(-len(data)%4))
    a = doc['accessors'][old].copy()
    a.update(bufferView=view,count=len(array),byteOffset=0)
    if 'min' in a:
        a.update(min=array.min(axis=0).tolist(),max=array.max(axis=0).tolist())
    doc['accessors'].append(a)
    return len(doc['accessors'])-1

def primitive(name):
    node = next(n for n in doc['nodes'] if n['name']==name)
    return doc['meshes'][node['mesh']]['primitives'][0]

# Each trunk consists of two regular rings. Use welded connected components
# rather than relying on Blender's vertex order or unshared flat normals.
p = primitive('forest_trunk')
verts = read(p['attributes']['POSITION'])
unique, inv = np.unique(verts,axis=0,return_inverse=True)
sets = [{i} for i in range(len(unique))]
for tri in inv.reshape(-1)[read(p['indices']).reshape(-1,3)]:
    group = set.union(*(sets[i] for i in tri))
    for i in group:
        sets[i] = group
centers = []
for i,g in enumerate(sets):
    if i!=min(g):continue
    ring=unique[list(g)]
    base=ring[ring[:,1]==ring[:,1].min()].mean(axis=0)
    assert len(g) in (10,14)
    centers.append(base)
centers=np.array(centers)
near=np.flatnonzero((centers[:,0]>-229)&(centers[:,0]<149)&(centers[:,2]>-144))
trees={i:[] for i in near}
for name in ['forest_trunk','forest_green_0','forest_green_1']:
    p=primitive(name)
    attrs={k:read(a) for k,a in p['attributes'].items()}
    faces=read(p['indices']).reshape(-1,3)
    mid=attrs['POSITION'][faces].mean(axis=1)
    ids=np.full(len(mid),-1)
    # Trees are spaced on a jittered 7 m grid. Keep whole triangles.
    for j in np.flatnonzero((mid[:,0]>-232)&(mid[:,0]<152)&(mid[:,2]>-147)):
        ids[j]=np.argmin(((centers[:,[0,2]]-mid[j,[0,2]])**2).sum(axis=1))
    for i in near:
        vertices,idx=np.unique(faces[ids==i],return_inverse=True)
        if not len(vertices):continue
        part={}
        for k,a in attrs.items():
            local=a[vertices]
            if k=='POSITION':local-=centers[i]
            part[k]=add(local,p['attributes'][k])
        trees[i].append(dict(attributes=part,indices=add(idx.astype(faces.dtype).reshape(-1,1),p['indices']),material=p['material']))
    far=faces[~np.isin(ids,near)].reshape(-1,1)
    a=doc['accessors'][p['indices']]
    start=doc['bufferViews'][a['bufferView']]['byteOffset']+a.get('byteOffset',0)
    blob[start:start+far.nbytes]=far.tobytes()
    a['count']=len(far)
for i,parts in trees.items():
    assert len(parts)==3
    name='RoadTree'+str(i)
    doc['scenes'][0]['nodes'].append(len(doc['nodes']))
    doc['nodes'].append(dict(name=name,mesh=len(doc['meshes']),translation=centers[i].tolist()))
    doc['meshes'].append(dict(name=name,primitives=parts))
doc['buffers'][0]['byteLength']=len(blob)
meta=json.dumps(doc,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(blob),len(meta),b'JSON')+meta+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
print(len(trees),'interactive trees of',len(centers))
