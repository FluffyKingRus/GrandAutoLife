using UnityEngine;
using UnityEngine.Rendering;

namespace GrandAutoLife
{
    public sealed class Build001Probe : MonoBehaviour
    {
        [SerializeField] private Transform movingObject;
        private Camera view;
        private Vector3 origin;
        private float time;
        private float fps;
        private float refresh;
        private GUIStyle label;
        private GUIStyle button;
        private bool moving = true;

        public void SetMovingObject(Transform target) => movingObject = target;

        private void Awake()
        {
            view = GetComponent<Camera>();
            if (movingObject != null) origin = movingObject.position;
            Application.targetFrameRate = 30;
        }

        private void Start()
        {
            Debug.Log("GAL_BUILD_001_RUNTIME_OK: " + Application.unityVersion);
        }

        private void Update()
        {
            if (moving && movingObject != null)
            {
                time += Time.deltaTime;
                movingObject.position = origin + Vector3.right * (5f + 5f * Mathf.Sin(time * 0.7f - Mathf.PI / 2f));
            }
            // Maintain a readable test scene on both portrait and landscape screens.
            if (view != null) view.orthographicSize = Mathf.Max(10f, 7.5f / Mathf.Max(0.2f, view.aspect));
            refresh += Time.unscaledDeltaTime;
            if (refresh >= 0.5f)
            {
                fps = 1f / Mathf.Max(0.0001f, Time.unscaledDeltaTime);
                refresh = 0f;
            }
        }

        private void OnGUI()
        {
            float s = Mathf.Max(0.6f, Mathf.Min(Screen.width / 540f, Screen.height / 960f));
            if (label == null)
            {
                label = new GUIStyle(GUI.skin.label);
                label.normal.textColor = Color.white;
                button = new GUIStyle(GUI.skin.button);
            }
            label.fontSize = Mathf.RoundToInt(19f * s);
            button.fontSize = label.fontSize;
            float w = Mathf.Min(Screen.width - 24f * s, 450f * s);
            var area = new Rect(12f*s, 12f*s, w, 126f*s);
            GUI.Box(area, "");
            GUI.Label(new Rect(22f*s, 19f*s, w-20f*s, 28f*s), "GrandAutoLife | Unity Build 001", label);
            string rp = GraphicsSettings.currentRenderPipeline != null ? "URP" : "Built-in";
            GUI.Label(new Rect(22f*s, 49f*s, w-20f*s, 28f*s), rp + " | " + Screen.width + "x" + Screen.height + " | FPS " + fps.ToString("0"), label);
            if (GUI.Button(new Rect(22f*s, 84f*s, w-20f*s, 42f*s), moving ? "Pause test motion" : "Resume test motion", button))
                moving = !moving;
        }
    }
}
