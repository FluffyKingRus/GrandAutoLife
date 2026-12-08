using System;
using System.Collections.Generic;
using UnityEditor;
using UnityEditor.Build;
using UnityEngine;
using UnityEngine.Rendering;

namespace GrandAutoLife.Editor
{
    // Deterministic first environment blockout. All geometry is genuine world-space mesh.
    internal static class CoastalEnvironment
    {
        private static string root;
        private static Transform world;
        private static Material grass, grassLight, sand, rock, asphalt, sidewalk, curb, paint, ocean, foam, hill, cloud;
        private static int meshId;

        internal static void Build(string assetRoot)
        {
            root = assetRoot; meshId = 0;
            world = new GameObject("Zakoldobino | coastal environment").transform;
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = new Color(.57f,.65f,.73f);
            RenderSettings.fog = true;
            RenderSettings.fogColor = new Color(.69f,.83f,.90f);
            RenderSettings.fogMode = FogMode.Linear;
            RenderSettings.fogStartDistance = 100;
            RenderSettings.fogEndDistance = 270;
            var sun = new GameObject("Warm afternoon sun").AddComponent<Light>();
            sun.type = LightType.Directional; sun.intensity = 1.65f;
            sun.color = new Color(1f,.91f,.76f); sun.shadows = LightShadows.Soft;
            sun.transform.rotation = Quaternion.Euler(49,-38,0);
            RenderSettings.sun = sun;
            grass = Mat("Meadow",new Color(.31f,.55f,.19f));
            grassLight = Mat("Sunlit meadow",new Color(.38f,.61f,.22f));
            sand = Mat("Golden coastal sand",new Color(.83f,.70f,.47f));
            rock = Mat("Warm sandstone",new Color(.57f,.42f,.27f));
            asphalt = Mat("Asphalt",new Color(.21f,.23f,.25f),.12f);
            sidewalk = Mat("Sidewalk",new Color(.68f,.65f,.57f));
            curb = Mat("Concrete curb",new Color(.86f,.83f,.73f));
            paint = Mat("Road markings",new Color(.98f,.95f,.83f));
            ocean = Mat("Ocean",new Color(.085f,.49f,.65f),.65f);
            foam = Mat("Surf",new Color(.73f,.94f,.94f));
            hill = Mat("Distant hills",new Color(.32f,.48f,.33f));
            cloud = Mat("Cloud",new Color(.94f,.97f,.99f));
            Ground();
            Sea();
            // The main road is gently curved; a connected loop leaves the future junkyard plot free.
            var main = Curve(new Vector2(-105,16),new Vector2(-65,16),new Vector2(-38,9),
                new Vector2(-16,11),new Vector2(9,18),new Vector2(36,16),
                new Vector2(58,8),new Vector2(83,15),new Vector2(112,29));
            var loop = Curve(new Vector2(-38,9),new Vector2(-37,28),new Vector2(-24,39),
                new Vector2(1,43),new Vector2(26,35),new Vector2(36,16));
            Road("Coastal highway",main,3.8f);
            Road("Village loop",loop,3.1f);
            Junction(new Vector2(-38,9),4.4f);
            Junction(new Vector2(36,16),4.4f);
            Hills();
            Trees(main,loop);
            var waves = new List<Transform>();
            for(int i=0;i<5;i++)
            {
                var shoreline = new List<Vector2>();
                for(int j=0;j<=190;j++)
                {
                    float x=-112+j*1.18f;
                    shoreline.Add(new Vector2(x, Coast(x)-1.4f-i*1.35f));
                }
                waves.Add(Strip("Breaking surf "+i,shoreline,-.24f,.24f,-.41f+i*.006f,foam).transform);
            }
            var clouds = Clouds();
            var cameraObject = new GameObject("Main Camera"); cameraObject.tag = "MainCamera";
            var cam = cameraObject.AddComponent<Camera>(); cam.orthographic = true;
            cam.clearFlags = CameraClearFlags.SolidColor; cam.backgroundColor = new Color(.65f,.82f,.91f);
            cam.nearClipPlane=.1f; cam.farClipPlane=350; cam.orthographicSize=32;
            cameraObject.transform.rotation=Quaternion.Euler(53f,0f,0f);
            cameraObject.AddComponent<AudioListener>();
            cameraObject.AddComponent<CoastalView>().Configure(new Vector3(0,0,9),waves.ToArray(),clouds);
            Debug.Log("GAL_COAST_MESHES="+meshId);
        }

        private static Material Mat(string name, Color c,float smooth=.05f)
        {
            string path=root+"/"+name+".mat";
            var m=AssetDatabase.LoadAssetAtPath<Material>(path);
            var shader=Shader.Find("Universal Render Pipeline/Lit");
            if(shader==null) throw new BuildFailedException("URP Lit missing");
            if(m==null){m=new Material(shader); AssetDatabase.CreateAsset(m,path);}
            m.shader=shader; m.SetColor("_BaseColor",c);m.SetFloat("_Metallic",0);m.SetFloat("_Smoothness",smooth);
            EditorUtility.SetDirty(m);return m;
        }
        private static float Coast(float x)=>-19+3.1f*Mathf.Sin(x*.044f)+1.4f*Mathf.Sin(x*.097f);
        private static float LandHeight(float x,float z)
        {
            float d=z-Coast(x);
            if(d<0) return Mathf.Lerp(-3.2f,-.55f,Mathf.Clamp01((d+12)/12));
            if(d<5) return Mathf.Lerp(-.55f,0,Mathf.SmoothStep(0,1,d/5));
            if(z<49) return 0;
            float k=Mathf.SmoothStep(0,1,(z-49)/36);
            return k*(4.4f+2.6f*Mathf.Sin(x*.053f+z*.035f)+1.4f*Mathf.Sin(x*.12f));
        }

        private static GameObject MeshObject(string name,List<Vector3> v,List<int>[] tris,Material[] mats)
        {
            if(v.Count==0 || tris.Length!=mats.Length) throw new BuildFailedException("Empty or invalid mesh: "+name);
            var mesh=new Mesh{name=name};
            if(v.Count>65535)mesh.indexFormat=IndexFormat.UInt32;
            mesh.SetVertices(v);mesh.subMeshCount=tris.Length;
            for(int i=0;i<tris.Length;i++)mesh.SetTriangles(tris[i],i);
            var uv=new Vector2[v.Count];for(int i=0;i<v.Count;i++)uv[i]=new Vector2(v[i].x*.1f,v[i].z*.1f);
            mesh.uv=uv;mesh.RecalculateNormals();mesh.RecalculateBounds();
            string path=root+"/Mesh_"+(meshId++).ToString("D3")+".asset";
            var previous=AssetDatabase.LoadAssetAtPath<Mesh>(path);
            if(previous!=null){EditorUtility.CopySerialized(mesh,previous);UnityEngine.Object.DestroyImmediate(mesh);mesh=previous;EditorUtility.SetDirty(mesh);}
            else AssetDatabase.CreateAsset(mesh,path);
            var go=new GameObject(name);go.transform.SetParent(world,false);
            go.AddComponent<MeshFilter>().sharedMesh=mesh;
            go.AddComponent<MeshRenderer>().sharedMaterials=mats;
            return go;
        }

        private static void Quad(List<int> t,int a,int b,int c,int d){t.Add(a);t.Add(b);t.Add(c);t.Add(a);t.Add(c);t.Add(d);}
        private static void Ground()
        {
            const int nx=121,nz=86;
            var v=new List<Vector3>(nx*nz);
            var t=new[]{new List<int>(),new List<int>(),new List<int>(),new List<int>()};
            for(int z=0;z<nz;z++)for(int x=0;x<nx;x++)
            {
                float px=-120+2*x,pz=-40+2*z;v.Add(new Vector3(px,LandHeight(px,pz),pz));
            }
            for(int z=0;z<nz-1;z++)for(int x=0;x<nx-1;x++)
            {
                int a=z*nx+x;float px=-119+2*x,pz=-39+2*z;
                float d=pz-Coast(px);int m=d<0?2:d<3.2f?2:pz>63?3:(Mathf.PerlinNoise(px*.045f+7,pz*.045f+2)>.60f?1:0);
                Quad(t[m],a,a+nx,a+nx+1,a+1);
            }
            MeshObject("Continuous coastal terrain",v,t,new[]{grass,grassLight,sand,rock});
        }
        private static void Sea()
        {
            var v=new List<Vector3>{new Vector3(-240,-.46f,-240),new Vector3(-240,-.46f,160),new Vector3(240,-.46f,160),new Vector3(240,-.46f,-240)};
            var t=new List<int>();Quad(t,0,1,2,3);
            var go=MeshObject("Ocean extending beyond viewport",v,new[]{t},new[]{ocean});
            go.GetComponent<MeshRenderer>().shadowCastingMode=ShadowCastingMode.Off;
        }
        private static List<Vector2> Curve(params Vector2[] p)
        {
            var result=new List<Vector2>();
            for(int i=0;i<p.Length-1;i++)
            {
                Vector2 a=p[Mathf.Max(0,i-1)],b=p[i],c=p[i+1],d=p[Mathf.Min(p.Length-1,i+2)];
                int n=Mathf.Max(4,Mathf.CeilToInt(Vector2.Distance(b,c)*2));
                for(int j=0;j<n;j++)
                {
                    float t=(float)j/n,t2=t*t,t3=t2*t;
                    result.Add(.5f*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t2+(-a+3*b-3*c+d)*t3));
                }
            }
            result.Add(p[p.Length-1]);return result;
        }
        private static Vector2 Side(List<Vector2> p,int i)
        {
            Vector2 tangent=(p[Mathf.Min(p.Count-1,i+1)]-p[Mathf.Max(0,i-1)]).normalized;
            return new Vector2(-tangent.y,tangent.x);
        }
        private static GameObject Strip(string name,List<Vector2> p,float left,float right,float height,Material mat)
        {
            var v=new List<Vector3>(p.Count*2);var t=new List<int>();
            for(int i=0;i<p.Count;i++)
            {
                Vector2 n=Side(p,i),a=p[i]+n*left,b=p[i]+n*right;
                v.Add(new Vector3(a.x,height,a.y));v.Add(new Vector3(b.x,height,b.y));
                if(i>0){int k=(i-1)*2;Quad(t,k,k+1,k+3,k+2);}
            }
            // In XZ with left<right and left normal (-dz,dx), above winding points up.
            return MeshObject(name,v,new[]{t},new[]{mat});
        }
        private static void Road(string name,List<Vector2> p,float half)
        {
            Strip(name+" | pavement",p,-half,half,.045f,asphalt);
            foreach(float sign in new[]{-1f,1f})
            {
                float a=sign*half,b=sign*(half+.18f),c=sign*(half+1.4f);
                Strip(name+" | curb "+sign,p,Mathf.Min(a,b),Mathf.Max(a,b),.16f,curb);
                Strip(name+" | sidewalk "+sign,p,Mathf.Min(b,c),Mathf.Max(b,c),.14f,sidewalk);
                float e=sign*(half-.24f);
                Strip(name+" | edge stripe "+sign,p,e-.045f,e+.045f,.058f,paint);
            }
            var v=new List<Vector3>();var t=new List<int>();
            float distance=0,next=2;
            for(int i=1;i<p.Count;i++)
            {
                float length=Vector2.Distance(p[i-1],p[i]);if(length<.0001f)continue;
                while(next<=distance+length)
                {
                    Vector2 center=Vector2.Lerp(p[i-1],p[i],(next-distance)/length);
                    // Leave the two junctions clear of center dashes.
                    if(Vector2.Distance(center,new Vector2(-38,9))>5.5f&&Vector2.Distance(center,new Vector2(36,16))>5.5f)
                    {
                        Vector2 f=(p[i]-p[i-1]).normalized,n=new Vector2(-f.y,f.x);
                        int k=v.Count;
                        foreach(var q in new[]{center-f*1.05f-n*.075f,center-f*1.05f+n*.075f,center+f*1.05f+n*.075f,center+f*1.05f-n*.075f})
                            v.Add(new Vector3(q.x,.061f,q.y));
                        Quad(t,k,k+1,k+2,k+3);
                    }
                    next+=5.2f;
                }
                distance+=length;
            }
            MeshObject(name+" | dashed center",v,new[]{t},new[]{paint});
        }
        private static void Junction(Vector2 p,float radius)
        {
            var v=new List<Vector3>{new Vector3(p.x,.175f,p.y)};var t=new List<int>();
            for(int i=0;i<48;i++){float a=i*Mathf.PI*2/48;v.Add(new Vector3(p.x+radius*Mathf.Cos(a),.175f,p.y+radius*Mathf.Sin(a)));}
            for(int i=0;i<48;i++){t.Add(0);t.Add(1+(i+1)%48);t.Add(1+i);}
            MeshObject("Preliminary junction",v,new[]{t},new[]{asphalt});
        }
        private static void Hills()
        {
            // Smooth mesh ridges, no cone primitives or skybox backdrop.
            var rng=new System.Random(2402);
            for(int band=0;band<3;band++)
            {
                var v=new List<Vector3>();var t=new List<int>();
                const int nx=79,nz=19;
                float ridgeZ=76+band*30,amp=15+band*9;
                for(int z=0;z<nz;z++)for(int x=0;x<nx;x++)
                {
                    float px=-156+x*4,rel=(z-9)/9f;
                    float peak=(.62f+.19f*Mathf.Sin(px*.038f+band)+.13f*Mathf.Sin(px*.09f-band));
                    float h=amp*peak*Mathf.Exp(-rel*rel*3.5f)+Mathf.PerlinNoise(px*.045f+8,z*.15f+band)*2;
                    v.Add(new Vector3(px,h-1,ridgeZ+rel*29));
                }
                for(int z=0;z<nz-1;z++)for(int x=0;x<nx-1;x++){int a=z*nx+x;Quad(t,a,a+nx,a+nx+1,a+1);}
                MeshObject("Mountain ridge "+band,v,new[]{t},new[]{band==0?hill:rock});
            }
        }
        private static float DistanceTo(Vector2 p,List<Vector2> road)
        {
            float best=float.MaxValue;foreach(var q in road)best=Mathf.Min(best,(q-p).sqrMagnitude);return Mathf.Sqrt(best);
        }
        private static void Trees(List<Vector2> main,List<Vector2> loop)
        {
            const string dir="Assets/ThirdParty/Nature/quaternius-nature/FBX (Unity)/";
            var prefabs=new List<GameObject>();
            foreach(string name in new[]{"CommonTree_1","CommonTree_3","Pine_2","Pine_4"})
            {
                var model=AssetDatabase.LoadAssetAtPath<GameObject>(dir+name+".fbx");
                if(model!=null)prefabs.Add(model);
            }
            if(prefabs.Count==0){Debug.LogWarning("GAL_NATURE_MODELS_NOT_FOUND");return;}
            var bark=Mat("Tree bark",new Color(.36f,.25f,.15f));
            var leaf=Mat("Tree leaves",new Color(.19f,.44f,.13f));
            var rng=new System.Random(8202);int placed=0;
            for(int k=0;k<220&&placed<36;k++)
            {
                float x=(float)(rng.NextDouble()*174-87),z=(float)(rng.NextDouble()*54-5);
                var p=new Vector2(x,z);
                if(z-Coast(x)<8||DistanceTo(p,main)<7||DistanceTo(p,loop)<7)continue;
                // Reserve the left plot for the future junkyard and the central loop for gameplay.
                if(x>-56&&x<-18&&z>13&&z<34)continue;
                if(x>-32&&x<29&&z>18&&z<42)continue;
                var go=UnityEngine.Object.Instantiate(prefabs[placed%prefabs.Count],world);
                go.name="Coastal tree "+placed;
                var renderers=go.GetComponentsInChildren<Renderer>();
                if(renderers.Length==0){UnityEngine.Object.DestroyImmediate(go);continue;}
                Bounds bounds=renderers[0].bounds;
                foreach(var r in renderers)bounds.Encapsulate(r.bounds);
                if(bounds.size.y<.001f){UnityEngine.Object.DestroyImmediate(go);continue;}
                float scale=(3.4f+(float)rng.NextDouble()*2.2f)/bounds.size.y;
                go.transform.localScale*=scale;
                go.transform.rotation=Quaternion.Euler(0,(float)rng.NextDouble()*360,0);
                bounds=renderers[0].bounds;foreach(var r in renderers)bounds.Encapsulate(r.bounds);
                go.transform.position+=new Vector3(x-bounds.center.x,LandHeight(x,z)-bounds.min.y,z-bounds.center.z);
                // Replace incompatible imported shaders only, retain good URP materials and textures.
                foreach(var r in renderers)
                {
                    var ms=r.sharedMaterials;
                    for(int i=0;i<ms.Length;i++)
                    {
                        var m=ms[i];
                        if(m==null||m.shader==null||!m.shader.name.StartsWith("Universal Render Pipeline"))
                        {
                            string n=m==null?"":m.name.ToLowerInvariant();
                            ms[i]=(n.Contains("bark")||n.Contains("trunk")||n.Contains("wood"))?bark:leaf;
                        }
                    }
                    r.sharedMaterials=ms;
                }
                placed++;
            }
            Debug.Log("GAL_COAST_TREES="+placed);
        }
        private static Transform[] Clouds()
        {
            var groups=new Transform[4];
            for(int i=0;i<groups.Length;i++)
            {
                var g=new GameObject("Drifting cloud "+i);g.transform.SetParent(world,false);
                g.transform.position=new Vector3(-70+i*43,24+i%2*4,65+i%2*17);groups[i]=g.transform;
                for(int j=0;j<5;j++)
                {
                    var puff=GameObject.CreatePrimitive(PrimitiveType.Sphere);puff.name="Cloud volume";
                    puff.transform.SetParent(g.transform,false);
                    puff.transform.localPosition=new Vector3((j-2)*3.1f,Mathf.Sin(j*1.1f)*.8f,Mathf.Cos(j)*1.5f);
                    puff.transform.localScale=new Vector3(6.7f,2.1f+(j%3)*.65f,4.2f);
                    puff.GetComponent<MeshRenderer>().sharedMaterial=cloud;
                    puff.GetComponent<MeshRenderer>().shadowCastingMode=ShadowCastingMode.Off;
                    UnityEngine.Object.DestroyImmediate(puff.GetComponent<Collider>());
                }
            }
            return groups;
        }
    }
}
