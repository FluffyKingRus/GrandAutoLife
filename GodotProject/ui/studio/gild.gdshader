shader_type canvas_item;
void fragment(){
    vec4 c=texture(TEXTURE,UV);
    float m=smoothstep(.15,.55,c.r);
    COLOR=vec4(mix(c.rgb,c.rgb*vec3(1.3,.86,.37),m),c.a);
}
