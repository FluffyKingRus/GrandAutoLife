shader_type canvas_item;
uniform vec2 cell;
void fragment(){
    vec2 p=UV*vec2(2.,3.)-cell;
    float x=abs(p.x-.5);
    float top=.236+smoothstep(.15,.43,x)*.24;
    float alpha=smoothstep(top-.115,top+.085,p.y)*(1.-smoothstep(.81,.985,p.y))*(1.-smoothstep(.405,.50,x));
    COLOR.a*=alpha;
}
