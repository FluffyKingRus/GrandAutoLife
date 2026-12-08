shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 world_xz;
void vertex() {
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p=world_xz;
	float shore=53.0+2.8*sin(p.x*0.045)+1.4*sin(p.x*0.11);
	float d=p.y-shore;
	float shallows=1.0-smoothstep(0.0,25.0,d);
	vec3 deep=vec3(0.045,0.31,0.52);
	vec3 shallow=vec3(0.08,0.70,0.74);
	float w1=sin(p.x*0.65+p.y*0.90+TIME*0.65);
	float w2=sin(p.x*1.08-p.y*0.38-TIME*0.45);
	float ripples=0.5+0.5*sin(p.y*1.6+w1+w2+TIME*0.85);
	vec3 color=mix(deep,shallow,shallows);
	color*=0.88+0.15*ripples+0.06*w1;
	float wave=0.5+0.5*sin(d*1.65+0.8*sin(p.x*0.7)+TIME*1.8);
	float foam=smoothstep(0.82,0.99,wave)*(1.0-smoothstep(0.5,8.5,abs(d-1.6)));
	float broken=smoothstep(-0.2,0.5,sin(p.x*1.3+sin(p.y*2.0)+TIME*0.3));
	foam*=0.55+0.45*broken;
	float sparkle=smoothstep(0.96,1.0,ripples)*smoothstep(0.55,0.95,w2)*0.20;
	ALBEDO=mix(color,vec3(0.88,0.98,0.95),clamp(foam+sparkle,0.0,1.0));
}
