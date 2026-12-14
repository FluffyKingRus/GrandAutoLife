shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 deep : source_color = vec4(0.06,0.39,0.57,1.0);
uniform vec4 light : source_color = vec4(0.10,0.62,0.70,1.0);
uniform sampler2D wavelets : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=world_p.xz;
    float a=sin(p.x*.095+p.y*.14+TIME*.48);
    float b=sin(p.x*.19-p.y*.09-TIME*.37);
    float c=sin(p.x*.33+p.y*.29+sin(p.y*.085)*1.8+TIME*.6);
    float ripple=smoothstep(.72,1.0,(a+b*.55+c*.3)/1.85);
    float swell=.38+.14*sin(p.x*.03+p.y*.047)+.12*sin(p.x*.065-p.y*.021);
    vec2 drift = vec2(TIME*0.012,-TIME*0.009);
    vec2 waves = texture(wavelets,p/13.0+drift).rg;
    float counter = texture(wavelets,vec2(-p.y,p.x)/19.0-drift*0.55).g;
    vec3 water = mix(deep.rgb,light.rgb,clamp(swell+ripple*.35+(waves.r-.35)*.85,0.0,1.0));
    vec3 surface = mix(water,vec3(.65,.86,.83),smoothstep(.28,.82,waves.g+counter*.23)*.61);
    float horizon=1.-smoothstep(.0,.31,abs(dot(normalize(CAMERA_POSITION_WORLD-world_p),vec3(0.,1.,0.))));
    vec3 reflection=mix(vec3(.18,.31,.45),vec3(.86,.56,.38),smoothstep(.35,.76,waves.r+counter*.2));
    ALBEDO=mix(surface,reflection,.12+.68*horizon);
}
