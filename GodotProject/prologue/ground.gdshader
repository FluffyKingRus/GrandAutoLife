shader_type spatial;
render_mode cull_back;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash_corner(vec2 v) {
    vec3 q = fract(vec3(v.xyx) * vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}

float noise_at(vec2 p) {
    vec2 i = floor(p);
    vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
    vec4 n = vec4(hash_corner(i), hash_corner(i+vec2(1.,0.)),
                  hash_corner(i+vec2(0.,1.)), hash_corner(i+vec2(1.,1.)));
    return mix(mix(n.x,n.y,f.x), mix(n.z,n.w,f.x),f.y);
}

float rut(float lateral, float offset) {
    return 1.0-smoothstep(.15,.55,abs(abs(lateral)-offset));
}

void fragment() {
    vec2 p = world.xz;
    float fine = noise_at(p*24.);
    float grain = noise_at(p*2.7);
    float field = noise_at(p*.083);
    float border = field*.6+grain*.25+fine*.15;
    float coast = p.x-54.0-6.0*sin(p.y*.026);
    float beach = smoothstep(-30.,-17.,coast+border*8.);
    float lane = p.x + 0.63*sin(p.y*.081)+.21*sin(p.y*.24);
    float spur = abs(p.y+123.+p.x*1.03)-1.4*sin(p.x*.25);
    float offroad = min(abs(lane),mix(12.,spur,smoothstep(-1.,4.,p.x)));
    float road = (1.-smoothstep(2.65,4.1,offroad+(border-.5)*2.1))*(1.-smoothstep(17.,39.,p.x));
    road *= 1.-smoothstep(405.,421.,-p.y);
    float tracks = max(rut(lane,.89),rut(spur,1.05)*smoothstep(0.,4.,p.x));
    vec3 meadow = mix(vec3(.44,.397,.09),vec3(.855,.663,.26),field+.11*grain);
    float stripes = .5+.5*sin(p.x*3.1+p.y*.41+sin(p.y*.19));
    meadow *= .85+.14*stripes;
    vec3 sand = mix(vec3(.69,.46,.27),vec3(.823,.668,.452), smoothstep(.08,.85,world.y));
    sand += .025*sin(coast*5.+grain+sin(p.y*1.8))+.035*field;
    vec3 base = mix(meadow,sand,beach);
    vec3 earth = mix(vec3(.68,.46,.25),vec3(.91,.70,.46),border);
    earth *= 1.-.19*tracks-.062*noise_at(vec2(p.x*17.,p.y*.48));
    base = mix(base,earth,road);
    ALBEDO = base*(.80+.15*fine+.145*grain);
    ROUGHNESS = mix(.94,.38,beach*(1.-smoothstep(.0,.32,world.y)));
    SPECULAR = .27;
}
