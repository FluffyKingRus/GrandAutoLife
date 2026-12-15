shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform bool plaza;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
    vec2 p = plaza ? local.xz : vec2(local.x+local.z,local.y);
    p /= plaza ? vec2(.64,.42) : vec2(.33,.145);
    p.x+=.5*mod(floor(p.y),2.);
    vec2 offset=abs(fract(p)-.5);
    float seam=max(offset.x,offset.y);
    vec2 cell=floor(p);
    float choice=fract(sin(dot(cell,vec2(17.13,71.5)))*331.6);
    float blur=min(.5,fwidth(p.x)+fwidth(p.y));
    vec3 surface=tint*(.85+.29*choice);
    vec3 grout=plaza?tint*.55:mix(tint,vec3(.57),.35);
    ALBEDO=mix(surface,grout,smoothstep(.454-blur*.3,.485+blur*.3,seam)*(1.-blur));
    ROUGHNESS=.89;
}
