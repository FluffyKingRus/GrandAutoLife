extends RefCounted
## Nine-slice rims stay crisp independently of the size of the control.
static var skins := {}
const BOLD = preload("res://ui/fonts/DejaVuSansCondensed-Bold.ttf")
const AMBER = Color("#ffca55")
const CREAM = Color("#fff1d7")

# Reassemble the clean strips from either end of the original controls.
# Cache just the small nine-slices, so menus never read textures on every tap.
static func prepare_frames() -> void:
    if skins.has("gold") or DisplayServer.get_name()=="headless":return
    var source:=preload("res://ui/studio/profile.png").get_image()
    if source==null:return
    if source.is_compressed():source.decompress()
    for entry in [["gold",22,860,101,46,621,86,922,48],["key",21,1125,127,36,397,39,438,53],["panel",16,698,150,46,62,29,926,49]]:
        var tex:=Image.create_empty(entry[4]+entry[6]+entry[8],entry[3],false,source.get_format())
        var x:=0
        for i in [4,6,8]:
            var origin:int=entry[1] if i==4 else entry[i-1]
            tex.blit_rect(source,Rect2i(origin,entry[2],entry[i],entry[3]),Vector2i(x,0))
            x+=entry[i]
        tex.resize(tex.get_width()/2,tex.get_height()/2,Image.INTERPOLATE_LANCZOS)
        tex.convert(Image.FORMAT_RGBA8)
        for j in tex.get_height():
            for i in tex.get_width():
                var edge:=Vector2(mini(i,tex.get_width()-i-1),mini(j,tex.get_height()-j-1))
                if (Vector2(12,12)-edge).max(Vector2.ZERO).length()>12.:
                    tex.set_pixel(i,j,Color.TRANSPARENT)
        var box:=StyleBoxTexture.new()
        box.texture=ImageTexture.create_from_image(tex)
        box.set_texture_margin_all(15.)
        box.set_content_margin_all(8.)
        box.content_margin_top=6.
        box.content_margin_bottom=6.
        skins[entry[0]]=box

static func skin(id: String) -> StyleBoxTexture:
    if skins.has(id):return skins[id]
    var tones: Array = {
        "panel":["39332e","221f1e","141313","a48b64","4e4132"],
        "key":["484540","292827","191817","f1dcb6","92663a"],
        "hot":["684924","41311e","2a2016","ffe7a0","e4a032"],
        "gold":["fff1a7","ffc34a","e89717","fff6d2","975506"],
        "down":["c17f24","efa928","ffcd58","dfa338","ffdb8d"],
        "nav":["332e29","221f1b","141313","88755a","655033"]
    }[id]
    var svg := """<svg width="96" height="96" xmlns="http://www.w3.org/2000/svg">
    <defs><linearGradient id="face" x1="0" x2="0" y1="0" y2="1">
    <stop stop-color="#%s"/><stop offset=".23" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient>
    <linearGradient id="rim" x1="0" x2="0" y1="0" y2="1"><stop stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>
    <rect x="1" y="2" width="94" height="94" rx="15" fill="#060504"/>
    <rect x="2" y="2" width="92" height="90" rx="14" fill="url(#face)" stroke="url(#rim)" stroke-width="1.7"/>
    <rect x="5" y="5" width="86" height="84" rx="11" fill="none" stroke="#000000" stroke-opacity=".25"/>
    </svg>""" % tones
    var img := Image.new()
    img.load_svg_from_string(svg)
    var box := StyleBoxTexture.new()
    box.texture=ImageTexture.create_from_image(img)
    box.set_texture_margin_all(17.)
    box.set_content_margin_all(8.)
    box.content_margin_top=6.
    box.content_margin_bottom=6.
    skins[id]=box
    return box

static func apply(t: Theme) -> void:
    prepare_frames()
    t.set_font("font","Button",BOLD)
    t.set_color("font_color","Label",CREAM)
    t.set_color("font_color","Button",CREAM)
    t.set_stylebox("panel","PanelContainer",skin("panel"))
    for kind in ["Button","GoldButton","SheetAction","ActiveTab"]:
        if kind!="Button":t.set_type_variation(kind,"Button")
        var gold: bool=kind=="GoldButton"
        t.set_stylebox("normal",kind,skin("gold" if gold else ("hot" if kind=="ActiveTab" else "key")))
        t.set_stylebox("hover",kind,skin("gold" if gold else "hot"))
        t.set_stylebox("pressed",kind,skin("down"))
        t.set_stylebox("hover_pressed",kind,skin("down"))
        for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
            t.set_color(state,kind,Color("#211609") if gold or state.contains("pressed") else (AMBER if kind=="ActiveTab" else CREAM))

static func amount(n: int) -> String:
    var s:=str(absi(n))
    for k in range(s.length()-3,0,-3):s=s.insert(k," ")
    return ("−" if n<0 else "")+s+" ₽"

static func icon_for(s: String) -> String:
    for item in [["Купить","shop"],["Выкуп","coins"],["Продать","coins"],["Установ","tool"],["Настрой","settings"],["Нанять","person"],["Улучш","up"],["Задани","quest"],["В автосалон","car"],["Продолжить поездку","steer"],["К машине","car"],["Управлять","case"],["Помыть","drop"],["К сборке","tool"],["За руль","steer"]]:
        if s.begins_with(item[0]):return item[1]
    return ""
