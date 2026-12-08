shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.39,0.51,0.20,1.0);
uniform vec4 meadow_color : source_color = vec4(0.38,0.52,0.20,1.0);
uniform int surface_kind=0;
uniform vec2 lot_center=vec2(0.0);
uniform vec2 lot_radii=vec2(10.0);
uniform float lot_angle=0.0;
varying vec3 world_pos;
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
}
vec3 grass_color(vec2 p,vec3 base,float broad,float medium,float grain) {
	vec3 c=base*mix(vec3(0.77,0.88,0.73),vec3(1.13,1.10,0.91),broad);
	c*=0.91+0.13*medium+0.09*grain;
	float dry=smoothstep(0.72,0.91,0.72*broad+0.28*medium);
	return mix(c,vec3(0.37,0.33,0.16),dry*0.42);
}
vec3 stone_color(vec3 p,vec3 base,float medium,float grain) {
	vec2 q=vec2(p.x+p.z*0.73,p.y*0.55);
	float warp=noise2(q*0.48);
	float veins=1.0-smoothstep(0.035,0.15,abs(sin(q.x*1.12+warp*2.7)));
	float strata=sin(p.y*1.3+noise2(p.xz*0.35)*1.6);
	vec3 c=base*(0.83+0.19*medium+0.08*grain+0.055*strata);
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
		vec3 soil=col*(0.83+0.22*broad+0.11*medium+0.09*grain);
		float gravel=smoothstep(0.90,0.98,noise2(p*3.3));
		soil=mix(soil,soil*0.73,gravel*0.55);
		col=mix(soil,grass_color(p,meadow_color.rgb,broad,medium,grain),smoothstep(0.70,0.98,organic));
	} else if (surface_kind==2) {
		col=stone_color(world_pos,col,medium,grain);
	} else if (surface_kind==3) {
		float aggregate=noise2(p*17.0);
		float chips=smoothstep(0.83,0.98,noise2(p*6.0));
		col*=0.90+0.11*broad+0.12*aggregate;
		col=mix(col,col*1.27,chips*0.40);
		roughness_value=0.97;
	} else if (surface_kind==4) {
		vec2 tile=p*vec2(1.42,1.82);
		tile.x+=0.5*mod(floor(tile.y),2.0);
		vec2 f=fract(tile);
		float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
		float seam=1.0-smoothstep(0.016,0.065,edge);
		col*=0.89+0.14*hash21(floor(tile))+0.05*grain;
		col=mix(col,col*0.48,seam*0.82);
	} else if (surface_kind==5) {
		float shore=53.0+2.8*sin(p.x*0.045)+1.4*sin(p.x*0.11);
		float dist=shore-p.y;
		vec3 grass=grass_color(p,meadow_color.rgb,broad,medium,grain);
		vec3 rock=stone_color(world_pos,col,medium,grain);
		float exposed=1.0-smoothstep(4.0,7.0,dist+(medium-0.5)*2.0);
		col=mix(grass,rock,exposed);
	} else if (surface_kind==6) {
		float snow=smoothstep(27.0,39.0,world_pos.y+(medium-0.5)*7.0);
		col=mix(col*(0.78+0.28*medium),vec3(0.78,0.84,0.88),snow*0.94);
	}
	ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
	ROUGHNESS=roughness_value;
	SPECULAR=0.10;
}
