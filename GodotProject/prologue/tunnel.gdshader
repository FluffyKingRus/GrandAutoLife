shader_type canvas_item;
render_mode unshaded;
uniform float elapsed;
uniform float ratio;

float field(float a, float z) {
    return sin(a*5.+z*1.6)+.52*cos(11.*a-z*3.1)+.26*sin(23.*a+z*4.4)+.14*sin(47.*a-z*9.);
}

void fragment() {
    float t = elapsed;
    vec2 p = (UV-vec2(.5,.32))*vec2(ratio,1.);
    float a = atan(p.y,p.x);
    float r = length(p);
    float z = log(max(.002,r))-.38*t;
    float turn = a+z*.31;
    float f = field(turn,z);
    float clouds = .5+.5*sin(z*9.+f*2.7+sin(11.*turn-z));
    float glow = 1.-smoothstep(.0,.5,r);
    vec3 col = mix(vec3(.017,.031,.072),vec3(.18,.37,.52),glow);
    col += (.13*clouds+.04*f)*vec3(.55,.78,1.)*glow;
    float corona = .065+.004*f+.022*smoothstep(2.,16.,t);
    float radius = max(.001,r-corona);
    col += vec3(1.,.73,.41)*.45*exp(-radius*10.);
    col += vec3(1.,.94,.76)*.58*exp(-radius*40.);
    col += vec3(.24,.18,.10)*pow(abs(cos(a*18.+.4*sin(27.*a)+t*.16)),10.)*glow;
    float ray = floor((a+3.15)*63.);
    float seed = fract(sin(ray*33.3)*343.73);
    float trace = fract(z*.58+seed*11.);
    col += vec3(.91,.85,.66)*smoothstep(.968,1.,trace)*smoothstep(.7,1.,seed)*glow;
    col *= 1.-.84*smoothstep(.57,.84,UV.y);
    COLOR = vec4(mix(col,vec3(1.),smoothstep(15.7,17.4,t)),1.);
}
