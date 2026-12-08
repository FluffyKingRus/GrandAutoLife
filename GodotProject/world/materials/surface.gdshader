shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.39,0.51,0.20,1.0);
uniform vec4 meadow_color : source_color = vec4(0.38,0.52,0.20,1.0);
uniform int surface_kind=0;
uniform vec2 lot_center=vec2(0.0);
uniform vec2 lot_radii=vec2(10.0);
uniform float lot_angle=0.0;
uniform sampler2D grass_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D paving_map : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
varying vec3 world_normal;
float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*0.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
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
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
// Reference-derived samples, blended with broad procedural variation.
vec3 grass_sample(vec2 p) {
	vec3 a=texture(grass_map,p*0.46).rgb;
	vec3 b=texture(grass_map,vec2(p.y,-p.x)*0.27+vec2(0.37,0.12)).rgb;
	return mix(a,b,0.37);
}
vec3 rock_sample(vec3 p) {
	vec3 weights=pow(abs(normalize(world_normal)),vec3(3.0));
	weights/=max(weights.x+weights.y+weights.z,0.0001);
	return texture(stone_map,p.zy*0.31).rgb*weights.x
		+texture(stone_map,p.xz*0.31).rgb*weights.y
		+texture(stone_map,p.xy*0.31).rgb*weights.z;
}
vec3 grass_color(vec2 p,vec3 base,float broad,float medium,float grain) {
	vec3 c=mix(base,grass_sample(p)*vec3(0.98,1.02,0.84),0.48);
	c*=mix(vec3(0.86,0.93,0.82),vec3(1.07,1.05,0.97),broad);
	c*=0.91+0.13*medium+0.09*grain;
	float dry=smoothstep(0.72,0.91,0.72*broad+0.28*medium);
	return mix(c,vec3(0.37,0.33,0.16),dry*0.42);
}
vec3 stone_color(vec3 p,vec3 base,float medium,float grain) {
	vec2 q=vec2(p.x+p.z*0.73,p.y*0.55);
	float warp=noise2(q*0.48);
	float veins=1.0-smoothstep(0.035,0.15,abs(sin(q.x*1.12+warp*2.7)));
	float strata=sin(p.y*1.3+noise2(p.xz*0.35)*1.6);
	vec3 c=mix(base,rock_sample(p)*1.12,0.55)*(0.89+0.13*medium+0.05*grain+0.025*strata);
	return mix(c,c*0.67,veins*0.42);
}
void fragment() {
	vec2 p=world_pos.xz;
	float broad=noise2(p*0.085);
	float medium=noise2(p*0.67);
	float grain=noise2(p*9.0);
	vec3 col=base_color.rgb;
	float roughness_value=0.94;
	if (surface_kind==0) {
		col=grass_color(p,col,broad,medium,grain);
	} else if (surface_kind==1) {
		vec2 d=p-lot_center;
		float ca=cos(lot_angle);
		float sa=sin(lot_angle);
		vec2 uv=vec2(ca*d.x+sa*d.y,-sa*d.x+ca*d.y)/lot_radii;
		float edge=pow(pow(abs(uv.x),3.1)+pow(abs(uv.y),3.1),1.0/3.1);
		float organic=edge+(medium-0.5)*0.12+(broad-0.5)*0.08;
		vec3 earth=mix(texture(dirt_map,p*0.24).rgb,texture(dirt_map,vec2(p.y,-p.x)*0.14+vec2(0.11,0.63)).rgb,0.35);
		vec3 soil=mix(col,earth*0.83,0.74)*(0.90+0.13*broad+0.07*medium+0.05*grain);
		float gravel=smoothstep(0.90,0.98,noise2(p*3.3));
		soil=mix(soil,soil*0.73,gravel*0.55);
		col=mix(soil,grass_color(p,meadow_color.rgb,broad,medium,grain),smoothstep(0.70,0.98,organic));
	} else if (surface_kind==2) {
		col=stone_color(world_pos,col,medium,grain);
	} else if (surface_kind==3) {
		float aggregate=noise2(p*17.0);
		float chips=smoothstep(0.83,0.98,noise2(p*6.0));
		col=mix(col,texture(asphalt_map,p*0.85).rgb*1.10,0.55);
		col*=0.94+0.07*broad+0.07*aggregate;
		col=mix(col,col*1.27,chips*0.40);
		roughness_value=0.97;
	} else if (surface_kind==4) {
		vec2 tile=p*vec2(1.42,1.82);
		tile.x+=0.5*mod(floor(tile.y),2.0);
		vec2 f=fract(tile);
		float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
		float seam=1.0-smoothstep(0.016,0.065,edge);
		col=mix(col,texture(paving_map,p*1.35).rgb*1.02,0.52);
		col*=0.94+0.10*hash21(floor(tile))+0.04*grain;
		col=mix(col,col*0.48,seam*0.82);
	} else if (surface_kind==5) {
		float shore=53.0+2.8*sin(p.x*0.045)+1.4*sin(p.x*0.11);
		float dist=shore-p.y;
		vec3 grass=grass_color(p,meadow_color.rgb,broad,medium,grain);
		vec3 rock=stone_color(world_pos,col,medium,grain);
		float exposed=1.0-smoothstep(4.0,7.0,dist+(medium-0.5)*2.0);
		col=mix(grass,rock,exposed);
	} else if (surface_kind==7) {
		col=mix(col,texture(paving_map,p*1.6).rgb*0.83,0.64)*(0.93+0.08*medium);
	} else if (surface_kind==6) {
		float snow=smoothstep(27.0,39.0,world_pos.y+(medium-0.5)*7.0);
		col=mix(col*(0.78+0.28*medium),vec3(0.78,0.84,0.88),snow*0.94);
	}
	ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
	ROUGHNESS=roughness_value;
	SPECULAR=0.10;
}
