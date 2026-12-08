shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dirt_map : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p=(UV-vec2(0.5))*vec2(25.6,16.0);
	vec3 c=mix(vec3(0.72,0.52,0.31),texture(dirt_map,UV*vec2(7.0,4.0)).rgb,0.43);
	float radius=length((p-vec2(-2.2,-0.3))*vec2(0.67,1.0));
	float tracks=1.0-smoothstep(0.06,0.23,min(abs(radius-3.1),abs(radius-4.1)));
	float lane=abs(p.y-0.34*sin(p.x*0.48));
	float access=(1.0-smoothstep(0.10,0.24,min(abs(lane-0.83),abs(lane-1.92))))*smoothstep(-2.0,7.0,p.x);
	float breakup=0.55+0.45*sin(p.x*13.0+p.y*7.0);
	c=mix(c,c*0.67,clamp(max(tracks,access)*breakup,0.0,0.75));
	ALBEDO=c;
	ROUGHNESS=0.98;
	SPECULAR=0.06;
}
