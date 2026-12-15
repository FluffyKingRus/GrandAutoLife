shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec3 world;

void vertex() {
    VERTEX.y += .045*sin(VERTEX.x*1.35+VERTEX.z*.4+TIME*2.0)+.034*sin(VERTEX.z*.75-TIME*1.2);
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
    vec2 p = world.xz;
    float t = TIME*1.67;
    float d = p.x-54.-6.*sin(p.y*.026);
    d = mix(52.,d,smoothstep(5.,40.,p.x)*smoothstep(-660.,-480.,p.y)*(1.-smoothstep(120.,210.,p.y)));
    float wave = sin(2.2*p.y+sin(p.x*3.+t)+t)+sin(p.x*4.+p.y*6.-t)+sin(p.x*6.2-p.y*1.6+t);
    float glitter = pow(max(0.,wave*.333),8.)+pow(max(0.,sin(wave*3.+p.y*19.-t)*sin(p.x*11.+t)),14.);
    float foam = 1.-smoothstep(.15,.55,abs(d-1.6-1.3*sin(t*.58+p.y*.27)-.26*wave));
    foam += (1.-smoothstep(.04,.19,abs(sin(d*1.3+t+.19*wave))))*(1.-smoothstep(1.,6.,d))*.44;
    vec3 water = mix(vec3(.32,.85,.77),vec3(.07,.38,.48),smoothstep(.0,28.,d));
    water = mix(water,vec3(.75,.79,.78),smoothstep(45.,310.,distance(world,CAMERA_POSITION_WORLD)));
    glitter *= 1.-smoothstep(27.,81.,d);
    ALBEDO = water+vec3(.035*wave)+vec3(1.,.98,.87)*(glitter*.66+foam*.79);
    ALPHA = clamp(.31+smoothstep(-.5,15.,d)*.69+glitter+foam,.16,1.);
}
