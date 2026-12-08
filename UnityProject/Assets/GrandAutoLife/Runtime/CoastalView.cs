using UnityEngine;

namespace GrandAutoLife
{
    [RequireComponent(typeof(Camera))]
    public sealed class CoastalView : MonoBehaviour
    {
        [SerializeField] private Vector3 home;
        [SerializeField] private Transform[] waves;
        [SerializeField] private Transform[] clouds;
        private Vector3 focus;
        private Vector3[] waveOrigins, cloudOrigins;
        private Camera view;
        private float zoom=1, fps, elapsed;
        private int frames;
        private bool dragging;
        private Vector2 last;
        private GUIStyle label, button;
        public void Configure(Vector3 target,Transform[] surf,Transform[] sky)
        { home=target; waves=surf; clouds=sky; }
        private void Awake()
        {
            view=GetComponent<Camera>();focus=home;
            waveOrigins=Positions(waves);cloudOrigins=Positions(clouds);
            Application.targetFrameRate=30;
            PlaceCamera();
        }
        private static Vector3[] Positions(Transform[] items)
        {
            var result=new Vector3[items==null?0:items.Length];
            for(int i=0;i<result.Length;i++)if(items[i]!=null)result[i]=items[i].position;
            return result;
        }
        private void Start(){Debug.Log("GAL_BUILD_002_RUNTIME_OK");}
        private void PlaceCamera()
        {
            float aspect=Mathf.Max(.25f,view.aspect);
            view.orthographicSize=Mathf.Max(25f,23f/aspect)*zoom;
            transform.position=focus-transform.forward*95;
        }
        private void Pan(Vector2 delta)
        {
            float units=2*view.orthographicSize/Mathf.Max(1,Screen.height);
            focus-=new Vector3(delta.x*units,0,delta.y*units/Mathf.Sin(53*Mathf.Deg2Rad));
            focus.x=Mathf.Clamp(focus.x,-42,42);focus.z=Mathf.Clamp(focus.z,-6,38);
        }
        private void Update()
        {
            // Legacy Input is used by this project; ignore IMGUI toolbar area.
            if(Input.touchCount>=2)
            {
                var a=Input.GetTouch(0);var b=Input.GetTouch(1);
                float before=((a.position-a.deltaPosition)-(b.position-b.deltaPosition)).magnitude;
                float now=(a.position-b.position).magnitude;
                if(before>8&&now>8)zoom=Mathf.Clamp(zoom*before/now,.55f,1.35f);
                dragging=false;
            }
            else if(Input.touchCount==1)
            {
                var t=Input.GetTouch(0);
                if(t.phase==TouchPhase.Began)dragging=t.position.y<Screen.height-ToolbarHeight();
                else if(t.phase==TouchPhase.Moved&&dragging)Pan(t.deltaPosition);
                else if(t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled)dragging=false;
            }
            else
            {
                Vector2 p=Input.mousePosition;
                if(Input.GetMouseButtonDown(0)){dragging=p.y<Screen.height-ToolbarHeight();last=p;}
                if(Input.GetMouseButton(0)&&dragging){Pan(p-last);last=p;}
                if(Input.GetMouseButtonUp(0))dragging=false;
                float scroll=Input.mouseScrollDelta.y;
                if(Mathf.Abs(scroll)>.01f)zoom=Mathf.Clamp(zoom*Mathf.Exp(-scroll*.1f),.55f,1.35f);
            }
            PlaceCamera();
            float t0=Time.time;
            for(int i=0;i<waveOrigins.Length;i++)if(waves[i]!=null)
                waves[i].position=waveOrigins[i]+Vector3.forward*(.6f*Mathf.Sin(t0*.82f-i*.7f));
            for(int i=0;i<cloudOrigins.Length;i++)if(clouds[i]!=null)
                clouds[i].position=cloudOrigins[i]+Vector3.right*(4*Mathf.Sin(t0*.045f+i));
            elapsed+=Time.unscaledDeltaTime;frames++;
            if(elapsed>=.6f){fps=frames/elapsed;elapsed=0;frames=0;}
        }
        private float UiScale()=>Mathf.Clamp(Mathf.Min(Screen.width/540f,Screen.height/960f),.5f,3f);
        private float ToolbarHeight()=>102*UiScale();
        private void OnGUI()
        {
            float s=UiScale(),w=Mathf.Min(Screen.width-20*s,480*s);
            if(label==null){label=new GUIStyle(GUI.skin.label);label.normal.textColor=Color.white;button=new GUIStyle(GUI.skin.button);}
            label.fontSize=Mathf.RoundToInt(17*s);button.fontSize=label.fontSize;
            GUI.Box(new Rect(10*s,10*s,w,82*s),"");
            GUI.Label(new Rect(20*s,15*s,w-20*s,25*s),"GrandAutoLife | Zakoldobino | 002",label);
            GUI.Label(new Rect(20*s,43*s,w-140*s,28*s),"URP | FPS "+fps.ToString("0"),label);
            if(GUI.Button(new Rect(10*s+w-112*s,43*s,100*s,38*s),"Center",button)){focus=home;zoom=1;PlaceCamera();}
        }
    }
}
