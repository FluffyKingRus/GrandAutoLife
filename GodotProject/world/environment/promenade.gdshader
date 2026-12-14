shader_type spatial;
render_mode cull_disabled;
uniform sampler2D concrete : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment() {
    vec3 slab = texture(concrete,p/4.5).rgb;
    vec3 grit = texture(gravel,p/3.3).rgb;
    vec2 joint = abs(fract(p/2.5)-.5);
    float wear = 1.-smoothstep(2.,6.,length((p-vec2(18.,43.))*vec2(.45,1.)) + grit.r);
    float seams = smoothstep(.49,.50,max(joint.x,joint.y));
    ALBEDO = mix(slab*vec3(.89,.84,.76)*(1.-.24*seams),grit*vec3(1.17,.82,.51),wear);
    ROUGHNESS = 1.;
}
