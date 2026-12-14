shader_type spatial;
render_mode cull_disabled;
uniform vec4 meadow : source_color = vec4(0.29,0.40,0.13,1.0);
uniform vec4 pasture : source_color = vec4(0.20,0.32,0.13,1.0);
uniform vec4 upland : source_color = vec4(0.15,0.25,0.19,1.0);
uniform vec4 stone : source_color = vec4(0.35,0.36,0.32,1.0);
uniform vec4 snow : source_color = vec4(0.64,0.69,0.67,1.0);
uniform sampler2D meadow_tile : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
varying vec3 world_n;
float hash2(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y);
}
void vertex() {
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec2 p=world_p.xz;
    float height=max(world_p.y,0.0);
    float slope=1.0-abs(normalize(world_n).y);
    float field=noise2(p*0.055)*0.72+noise2(p*0.23)*0.20+noise2(p*0.95)*0.08;
    vec3 col=mix(meadow.rgb,pasture.rgb,smoothstep(0.13,0.88,field)*0.65);
    vec3 blades = texture(meadow_tile,p/5.6).rgb;
    vec3 patches = texture(meadow_tile,vec2(-p.y,p.x)/20.5).rgb;
    vec3 grass = mix(blades,patches,.52) * mix(vec3(.74,.73,.76),vec3(1.05,.96,.99),field);
    col = mix(col,grass,0.78);
    float hills = smoothstep(0.5,9.0,height);
    col = mix(col, upland.rgb * (0.7 + field * 0.9), hills * 0.85);
    float strata = noise2(vec2(p.x*0.35+p.y*0.22,height*1.1+field*3.0));
    vec3 rock = mix(stone.rgb,vec3(.21,.16,.12),strata*.55) * (.73+.66*field);
    float exposed = smoothstep(.045,.28,slope+field*.11) + smoothstep(18.,65.,height)*.74;
    col = mix(col,rock,hills*min(1.,exposed));
    col=mix(col,snow.rgb,smoothstep(126.0,164.0,height)*(1.0-smoothstep(0.42,0.8,slope)));
    ALBEDO=col; ROUGHNESS=1.0; SPECULAR=0.0;
}
