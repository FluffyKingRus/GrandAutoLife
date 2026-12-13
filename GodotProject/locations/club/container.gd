extends Control
## Painted metal doors slide away from the prize. The saved result precedes the animation.
const SEDAN := preload("res://locations/scrapyard/art/sedan_full.webp")
var opening := 0.0:
    set(value):
        opening = value
        queue_redraw()
var number := 1
var quality := 0

func _ready() -> void:
    clip_contents = true
    mouse_filter = MOUSE_FILTER_IGNORE

func _rect(x: float,y: float,w: float,h: float,color: String) -> void:
    draw_rect(Rect2(x,y,w,h),Color(color))

func _draw() -> void:
    _rect(0,0,584,238,"101f29")
    for i in 12:_rect(0,130+i*9,584,9,["344550","30414a"][i%2])
    if quality>0:
        var tint := Color("#bfa383") if quality<50 else Color.WHITE
        draw_texture_rect(SEDAN,Rect2(64,6,456,210),false,tint)
    for side in [-1,1]:
        var x: float = 292+(292*opening if side==1 else -292-292*opening)
        _rect(x,0,292,238,"773321")
        _rect(x+5,6,282,225,"b84d2d")
        for i in 8:
            var rib: float = x+12+34*i
            _rect(rib,12,23,214,"913e27")
            _rect(rib,12,4,214,"ea7b45")
        for offset in [39,247]:
            _rect(x+offset-2,0,13,238,"532c26")
            _rect(x+offset,0,8,238,"8d9ea0")
            _rect(x+offset,0,3,238,"e0ebdc")
            for y in [22,121,207]:_rect(x+offset-4,y,16,10,"495c60")
        if side<0:
            _rect(x+68,68,158,94,"182f3c")
            draw_string(ThemeDB.fallback_font,Vector2(x+69,136),"№ %02d" % number,HORIZONTAL_ALIGNMENT_CENTER,156,48,Color("#ffe3a2"))
        else:
            for i in 4:
                _rect(x+90,73+i*20,112,11,"672b20")
                _rect(x+90,73+i*20,112,4,"ef975a")
    for y in [0,227]:
        _rect(0,y,584,11,"0c1419")
        for i in 19:_rect(6+31*i,y,15,11,"f4bb48")
