shader_type sky;
void sky() {
    vec3 dir = EYEDIR;
    vec3 sun = normalize(vec3(.89,.59,-.23));
    float glow = max(0.,dot(dir,sun));
    vec3 horizon = mix(vec3(.97,.82,.63),vec3(1.,.87,.67),glow);
    vec3 result = mix(horizon,vec3(.21,.56,.81),smoothstep(-.045,.39,dir.y));
    result = mix(result,vec3(.12,.34,.64),smoothstep(.35,1.,dir.y));
    vec2 p = dir.xz/max(dir.y+.11,.05);
    float clouds = sin(p.x*2.+sin(p.y*4.))+sin(p.y*3.+sin(p.x*1.7))+sin(p.x*4.8+p.y*5.7+sin(p.x*8.))*.45;
    result = mix(result,vec3(1.,.95,.85),smoothstep(.9,2.4,clouds)*.54*smoothstep(.03,.15,dir.y));
    COLOR = result+vec3(1.,.77,.48)*(.48*pow(glow,18.)+.5*pow(glow,260.)+smoothstep(.9996,.99982,glow));
}
