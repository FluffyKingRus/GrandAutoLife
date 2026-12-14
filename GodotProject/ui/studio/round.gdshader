shader_type canvas_item;
void fragment(){
    vec2 p=UV*vec2(992.,1586.)-vec2(112.,1080.);
    COLOR.a*=1.-smoothstep(32.,34.,length(p));
}
