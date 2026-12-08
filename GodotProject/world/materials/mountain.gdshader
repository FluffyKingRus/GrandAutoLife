shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief_map : repeat_enable, filter_linear_mipmap;
uniform vec4 low_color : source_color=vec4(0.35,0.46,0.37,1.0);
uniform vec4 high_color : source_color=vec4(0.39,0.43,0.48,1.0);
uniform float snow_line=37.0;
uniform float haze=0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(wn);
	vec3 w=pow(abs(n),vec3(3.0));
	w/=max(w.x+w.y+w.z,0.0001);
	vec3 stone=texture(rock_map,wp.zy*0.095).rgb*w.x
		+texture(rock_map,wp.xz*0.095).rgb*w.y
		+texture(rock_map,wp.xy*0.095).rgb*w.z;
	float ridges=texture(relief_map,wp.xz*0.029+vec2(wp.y*0.009,0.0)).r;
	float fine=texture(relief_map,wp.xz*0.21+vec2(0.21,0.72)).r;
	float slope=1.0-abs(n.y);
	float height=clamp(wp.y/38.0,0.0,1.0);
	vec3 rock=mix(low_color.rgb,high_color.rgb,clamp(slope*1.5+height*0.55,0.0,1.0));
	rock=mix(rock,stone*vec3(0.71,0.79,0.91),0.28);
	rock*=0.76+0.36*ridges+0.13*fine;
	float snow=smoothstep(snow_line-4.0,snow_line+9.0,wp.y+(ridges-0.5)*15.0-slope*13.0);
	vec3 ice=mix(vec3(0.55,0.67,0.78),vec3(0.94,0.96,0.97),ridges*0.75+0.22);
	ALBEDO=mix(mix(rock,ice,snow),vec3(0.48,0.64,0.76),haze);
	ROUGHNESS=0.94;
	SPECULAR=0.08;
}
