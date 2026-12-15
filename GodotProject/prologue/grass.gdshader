shader_type spatial;
render_mode cull_disabled;
uniform vec3 tire;
uniform vec3 previous_tire;
varying float height;
varying float warmth;

void vertex() {
    vec3 root = MODEL_MATRIX[3].xyz;
    float wind = sin(root.x*.87+root.z*.43+TIME*2.9);
    warmth = fract(sin(dot(root.xz,vec2(4.22,8.7)))*1228.3);
    height = VERTEX.y;
    VERTEX.x += height*height*(wind*.22+.15);
    float near = min(distance(tire.xz,root.xz),distance(previous_tire.xz,root.xz));
    VERTEX.y *= mix(.13,1.,smoothstep(.85,1.58,near));
}

void fragment() {
    NORMAL = normalize((VIEW_MATRIX*vec4(.15,1.,.04,0.)).xyz);
    ALBEDO = mix(vec3(.29,.26,.055),mix(vec3(.88,.7,.25),vec3(1.,.87,.56),warmth),height);
    ROUGHNESS = .92;
}
