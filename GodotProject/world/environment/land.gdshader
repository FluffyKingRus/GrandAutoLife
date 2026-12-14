shader_type spatial;
render_mode cull_disabled;
uniform vec4 meadow : source_color = vec4(0.29,0.40,0.13,1.0);
uniform vec4 pasture : source_color = vec4(0.20,0.32,0.13,1.0);
uniform vec4 upland : source_color = vec4(0.15,0.25,0.19,1.0);
uniform vec4 stone : source_color = vec4(0.35,0.36,0.32,1.0);
uniform vec4 snow : source_color = vec4(0.64,0.69,0.67,1.0);
uniform sampler2D meadow_tile : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap;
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
    vec2 warped = p + vec2(noise2(p*.13),noise2(p*.18+8.))*1.7;
    vec3 blades = mix(texture(meadow_tile,warped/7.,-.55).rgb,
        texture(meadow_tile,vec2(warped.y,-warped.x)/13.,-.4).rgb,.36);
    vec3 grains = texture(gravel,p/5.,-.55).rgb;
    float hills = smoothstep(4.,32.,height);
    col = blades * mix(vec3(.73,.82,.78),vec3(.48,.62,.56),hills) * (.84+.28*field);
    float exposed = smoothstep(15.,52.,height+field*9.) * (.36+.64*smoothstep(.04,.31,slope));
    vec3 rock = grains * vec3(.5,.53,.58) * (.75+.4*field);
    col = mix(col,rock,max(exposed,smoothstep(42.,80.,height)));
    if (world_p.y<.03 && p.x < -61. && p.y>26.) {
        float depth = -world_p.y;
        vec3 sand = mix(vec3(.52,.38,.215),vec3(.28,.195,.112),smoothstep(5.45,7.15,depth+field*.25));
        sand *= .78 + grains.r*.55 + field*.12;
        vec3 dirt = grains*vec3(1.1,.88,.62);
        col = mix(col,mix(dirt,sand,smoothstep(3.,5.6,depth+field*.4)),smoothstep(.2,2.1,depth+field*.5));
        float lane = abs(p.x+105.+1.8*sin((p.y-29.)*.122));
        float edge = 3.2 + smoothstep(38.,55.,p.y)*(field-.5);
        float road = smoothstep(26.,27.5,p.y)*(1.-smoothstep(edge-.12,edge+.12,lane))*(1.-smoothstep(45.,56.,p.y));
        col = mix(col,texture(asphalt,p/6.).rgb*.63,road);
    }
    col=mix(col,snow.rgb,smoothstep(126.0,164.0,height)*(1.0-smoothstep(0.42,0.8,slope)));
    ALBEDO=col; ROUGHNESS=1.0; SPECULAR=0.0;
}
