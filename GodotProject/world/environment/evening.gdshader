shader_type sky;
uniform sampler2D hills:source_color,filter_linear,repeat_disable;
void sky(){
    float heading=atan(EYEDIR.x,-EYEDIR.z)/TAU;
    float u=1.-abs(fract(heading*3.+.25)*2.-1.);
    float v=.99-asin(clamp(EYEDIR.y,-1.,1.))*1.62;
    vec3 sky_color=texture(hills,vec2(u,clamp(v,0.,1.))).rgb;
    COLOR=mix(sky_color,vec3(.09,.13,.21),smoothstep(.76,1.56,EYEDIR.y));
}
