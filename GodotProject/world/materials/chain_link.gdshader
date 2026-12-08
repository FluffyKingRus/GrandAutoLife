shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
void fragment() {
	vec2 p=UV*vec2(12.0,9.0);
	float a=abs(fract(p.x+p.y)-0.5);
	float b=abs(fract(p.x-p.y)-0.5);
	float wire=1.0-smoothstep(0.035,0.095,min(a,b));
	if (wire<0.44) { discard; }
	ALBEDO=mix(vec3(0.23,0.20,0.17),vec3(0.45,0.38,0.29),wire);
	ROUGHNESS=0.95;
	SPECULAR=0.15;
}
