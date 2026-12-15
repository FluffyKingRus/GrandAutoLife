shader_type canvas_item;
render_mode unshaded;
uniform float aspect=0.5625;
void fragment(){
    // Preserve the logo. Extra height belongs to the foreground road.
    float h = (1.0 / TEXTURE_PIXEL_SIZE.x) * TEXTURE_PIXEL_SIZE.y / max(aspect,0.01);
    float y = UV.y*h;
    if(h>1.0 && y>0.54) y=0.54+(y-0.54)*0.46/(h-0.54);
    COLOR = texture(TEXTURE,vec2(UV.x,y))*vec4(1.,1.,1.,COLOR.a);
}
