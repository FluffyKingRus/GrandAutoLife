"""Compare reproducible glTF geometry, not floating-point JSON serialization."""
import base64, json, math, struct, sys
from pathlib import Path
a,b=[json.loads(Path(p).read_text()) for p in sys.argv[1:]]
def check(x,y,path=""):
    if isinstance(x,bool) or isinstance(y,bool):
        assert x is y,path
    elif isinstance(x,(int,float)) and isinstance(y,(int,float)):
        assert math.isclose(x,y,rel_tol=1e-7,abs_tol=1e-7),(path,x,y)
    elif isinstance(x,dict) and isinstance(y,dict):
        assert x.keys()==y.keys(),path
        for k in x: check(x[k],y[k],path+"/"+k)
    elif isinstance(x,list) and isinstance(y,list):
        assert len(x)==len(y),path
        for i,(p,q) in enumerate(zip(x,y)): check(p,q,path+"/"+str(i))
    else: assert x==y,(path,x,y)
def binary(d):
    return base64.b64decode(d["buffers"][0].pop("uri").split(",",1)[1],validate=True)
raw_a,raw_b=binary(a),binary(b)
check(a,b)
assert len(raw_a)==len(raw_b)==a["buffers"][0]["byteLength"]
for acc in a["accessors"]:
    v=a["bufferViews"][acc["bufferView"]]
    start=v.get("byteOffset",0)+acc.get("byteOffset",0)
    count=acc["count"]*{"SCALAR":1,"VEC2":2,"VEC3":3}[acc["type"]]
    typ=acc["componentType"]
    if typ==5126:
        aa=struct.unpack_from("<"+"f"*count,raw_a,start)
        bb=struct.unpack_from("<"+"f"*count,raw_b,start)
        assert all(math.isclose(x,y,rel_tol=1e-6,abs_tol=1e-6) for x,y in zip(aa,bb)),acc
    elif typ==5123:
        assert raw_a[start:start+count*2]==raw_b[start:start+count*2],acc
    else: raise ValueError(typ)
print("GARAGE_GEOMETRY_MATCH",len(a["meshes"]),"meshes")
