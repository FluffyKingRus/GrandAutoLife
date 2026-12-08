shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.55,0.68,0.31,1.0);
uniform int surface_kind = 0;
varying vec3 world_pos;
float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),
		mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),f.x),f.y);
}
void vertex() {
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p=world_pos.xz;
	float broad=noise2(p*0.12);
	float medium=noise2(p*0.65);
	float grain=noise2(p*7.0);
	vec3 col=base_color.rgb;
	if (surface_kind==0) {
		col=mix(col*vec3(0.74,0.84,0.66),col*vec3(1.20,1.11,0.84),broad);
		col*=0.90+0.19*medium+0.06*grain;
		float dry=smoothstep(0.77,0.94,broad+0.12*medium);
		col=mix(col,vec3(0.63,0.49,0.24),dry*0.32);
	} else if (surface_kind==1) {
		col*=0.80+0.28*broad+0.10*medium+0.06*grain;
	} else if (surface_kind==2) {
		float strata=sin(world_pos.y*2.7+noise2(p*0.45)*3.0);
		col*=0.80+0.20*broad+0.09*strata+0.09*medium;
	} else if (surface_kind==3) {
		col*=0.88+0.14*broad+0.09*grain;
	} else {
		vec2 tile=p*vec2(1.4,1.8);
		tile.x+=0.5*mod(floor(tile.y),2.0);
		vec2 f=fract(tile);
		float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
		float seam=1.0-smoothstep(0.015,0.055,edge);
		col*=0.91+0.12*hash21(floor(tile));
		col=mix(col,col*0.66,seam*0.75);
	}
	ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
	ROUGHNESS=0.93;
}
