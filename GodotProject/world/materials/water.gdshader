shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D water_map : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 world_xz;
void vertex() {
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p=world_xz;
	float shore=53.0+2.8*sin(p.x*0.045)+1.4*sin(p.x*0.11);
	float d=p.y-shore;
	float shallows=1.0-smoothstep(1.0,29.0,d);
	float t=TIME;
	float swell=sin(p.x*0.19+p.y*0.32+t*0.42);
	float w1=sin(p.x*0.60+p.y*0.83+t*0.52);
	float w2=sin(p.x*1.03-p.y*0.35-t*0.38);
	float crest=0.5+0.5*sin(p.y*1.38+0.64*w1+0.55*w2+t*0.66);
	vec3 deep=vec3(0.035,0.24,0.42);
	vec3 shallow=vec3(0.06,0.54,0.60);
	vec3 c=mix(deep,shallow,shallows);
	vec3 water_art=texture(water_map,p*0.14+vec2(t*0.012,-t*0.008)+vec2(w1,w2)*0.018).rgb;
	float detail=dot(water_art,vec3(0.299,0.587,0.114));
	c=mix(c,water_art*0.68,0.30+0.15*shallows);
	c*=0.91+0.16*detail;
	c*=0.92+0.10*swell+0.08*crest;
	float wave=0.5+0.5*sin(d*1.38+0.66*sin(p.x*0.65)+t*1.25);
	float coast_band=1.0-smoothstep(0.3,9.0,abs(d-0.3));
	float breakup=0.5+0.5*sin(p.x*1.13+sin(p.y*1.7)+t*0.23);
	float foam=smoothstep(0.76,0.97,wave)*coast_band*(0.57+0.43*breakup);
	float glint=smoothstep(0.94,1.0,crest)*smoothstep(0.68,0.97,w2)*0.10;
	ALBEDO=mix(c,vec3(0.82,0.93,0.91),clamp(foam+glint,0.0,1.0));
}
