"""Extract only requested geometry from user's local trial ZIP. No external download."""
from pathlib import Path
import sys, zipfile, struct, json, hashlib
root=Path(__file__).resolve().parents[2]
src=Path(sys.argv[1]) if len(sys.argv)>1 else root/"GAL_local_mesh_trial.zip"
dst=root/"GodotProject/world/reference_local"
names=[
"Buildings/Car_Service.glb","Buildings/TireService_MainBuilding.glb",
"Buildings/Mafia_DecoBuilding_01.glb","Buildings/Mafia_DecoBuilding_02.glb",
"Vegetation/Mafia_Tree_01_Bark.glb","Vegetation/Mafia_Tree_01_Leaves.glb",
"Vegetation/Mafia_Tree_02_Bark.glb","Vegetation/Mafia_Tree_02_Leaves.glb",
"Vegetation/square_bush.glb","Vehicles/Car_Mercedes.glb","Vehicles/Car_cadillac.glb",
"Vehicles/Car_electro_white.glb","Roads/Mafia_Road.glb"]
def unpack(b):
    magic,ver,total,n,t=struct.unpack_from("<5I",b)
    assert magic==0x46546c67 and ver==2 and total==len(b) and t==0x4e4f534a
    d=json.loads(b[20:20+n])
    size,tag=struct.unpack_from("<2I",b,20+n)
    assert tag==0x004e4942
    return d,b[28+n:28+n+size]
def read(d,b,i):
    a=d["accessors"][i]; v=d["bufferViews"][a["bufferView"]]
    n={"SCALAR":1,"VEC2":2,"VEC3":3}[a["type"]]
    f={5125:"I",5123:"H",5126:"f"}[a["componentType"]]
    stride=v.get("byteStride",n*struct.calcsize(f))
    o=v.get("byteOffset",0)+a.get("byteOffset",0)
    return [struct.unpack_from("<"+f*n,b,o+j*stride) for j in range(a["count"])]
def road_piece(blob):
    d,b=unpack(blob);p=d["meshes"][0]["primitives"][0]
    v=read(d,b,p["attributes"]["POSITION"]);uv=read(d,b,p["attributes"]["TEXCOORD_0"]);normal=read(d,b,p["attributes"]["NORMAL"]);ix=[x[0] for x in read(d,b,p["indices"])]
    chosen=[]
    for i in range(0,len(ix),3):
        tri=ix[i:i+3]
        if all(34.26<=v[j][0]<=36.50 and 27.44<=v[j][2]<=45.96 for j in tri):chosen+=tri
    assert len(chosen)==6, len(chosen)
    used=list(dict.fromkeys(chosen));coords=[v[i] for i in used]
    xmin,xmax=min(x[0] for x in coords),max(x[0] for x in coords)
    zmin,zmax=min(x[2] for x in coords),max(x[2] for x in coords)
    # Rotate 90 degrees about Y, center and fit exactly within current 7m x 22m street.
    pos=[((z-(zmin+zmax)/2)*22/(zmax-zmin),0.,-(x-(xmin+xmax)/2)*7/(xmax-xmin)) for x,y,z in coords]
    # The source surface is horizontal. Rotate normals by the same yaw.
    norms=[(normal[i][2],normal[i][1],-normal[i][0]) for i in used]
    tex=[uv[i] for i in used];inds=[used.index(i) for i in chosen]
    data=bytearray();views=[];access=[]
    for seq,fmt,typ,shape,target in [(pos,"f",5126,"VEC3",34962),(norms,"f",5126,"VEC3",34962),(tex,"f",5126,"VEC2",34962),([(x,) for x in inds],"I",5125,"SCALAR",34963)]:
        while len(data)%4:data.append(0)
        start=len(data)
        for row in seq:data+=struct.pack("<"+fmt*len(row),*row)
        views.append(dict(buffer=0,byteOffset=start,byteLength=len(data)-start,target=target))
        a=dict(bufferView=len(views)-1,componentType=typ,count=len(seq),type=shape)
        if shape=="VEC3" and len(access)==0:a.update(min=[min(x[j] for x in seq) for j in range(3)],max=[max(x[j] for x in seq) for j in range(3)])
        access.append(a)
    out={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2},"indices":3,"material":0}]}],"materials":[{"pbrMetallicRoughness":{"baseColorFactor":[.35,.35,.35,1],"roughnessFactor":1,"metallicFactor":0}}],"buffers":[{"byteLength":len(data)}],"bufferViews":views,"accessors":access}
    j=json.dumps(out,separators=(",",":")).encode()
    j+=b" "*((-len(j))%4);data+=b"\0"*((-len(data))%4)
    return struct.pack("<5I",0x46546c67,2,28+len(j)+len(data),len(j),0x4e4f534a)+j+struct.pack("<2I",len(data),0x004e4942)+data
with zipfile.ZipFile(src) as z:
    for name in names:
        b=z.read("GAL_local_mesh_trial/"+name);d,_=unpack(b)
        assert not d.get("images") and not d.get("textures"),name
        p=dst/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
    (dst/"Roads/straight_test.glb").write_bytes(road_piece((dst/"Roads/Mafia_Road.glb").read_bytes()))
    (dst/"manifest.json").write_bytes(z.read("GAL_local_mesh_trial/manifest.json"))
print("REFERENCE_LOCAL_READY",len(names),"source meshes + straight road slice",hashlib.sha256(src.read_bytes()).hexdigest())
