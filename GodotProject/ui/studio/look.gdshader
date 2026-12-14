shader_type canvas_item;
uniform int hair;
uniform int outfit;
void fragment(){
    vec2 p=UV*vec2(992.,1585.);
    vec3 c=texture(TEXTURE,UV).rgb;
    // The info column is drawn with live player data. Continue the garage wall behind it.
    float limit=382.-62.*smoothstep(410.,445.,p.y)+42.*smoothstep(530.,564.,p.y);
    float mask=(1.-smoothstep(limit,limit+90.,p.x))*smoothstep(134.,197.,p.y)*(1.-smoothstep(629.,700.,p.y));
    vec3 wall=texture(TEXTURE,vec2(p.x*.69,103.+p.y*.12)/vec2(992.,1585.)).rgb;
    c=mix(c,wall*.52+vec3(.025,.013,.005),mask);
    float h=length((p-vec2(722,163))/vec2(98,69));
    if(h<1. && p.y<180.+(p.x-733.)*(p.x-733.)*.005 && c.r<.52){
        if(hair==1)c*=vec3(.5,.63,.74);
        if(hair==2)c=c*1.35+vec3(.19,.13,.06);
        if(hair==3)c*=vec3(1.8,1.1,.76);
    }
    if(p.x>480. && p.y>342. && c.b>c.r && c.b<.64){
        if(outfit==0)c*=vec3(1.2,1.08,.75);
        if(outfit==2)c*=vec3(1.92,.8,.58);
        if(outfit==3)c*=vec3(.88,.81,.72);
    }
    COLOR=vec4(c,1.);
}
