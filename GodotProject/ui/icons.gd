extends RefCounted
const Palette=preload("res://ui/theme.gd")
const LIGHT=Palette.LIGHT
const ICONS={
 "phone":"<rect x='6' y='2' width='12' height='20' rx='2' transform='rotate(12 12 12)'/><path d='M9 18h2'/>",
 "exit":"<path d='M2 14v-4l2-5h10l2 5M3 10h13l2 2M2 15h7M3 15v2M5 12h2M11 17h11m-4-4 4 4-4 4'/>",
 "arrows":"<path d='M1 12l5-5v3.5h5v3H6V17zm22 0-5-5v3.5h-5v3h5V17z' fill='#ffcc52' stroke='none'/>",
 "left_drive":"<path d='M2 12l9-8v6h11v4H11v6z' fill='#ffbc30' stroke='none'/>",
 "right_drive":"<path d='M22 12l-9-8v6H2v4h11v6z' fill='#ffbc30' stroke='none'/>",
 "lamp":"<path d='M12 5Q22 4 22 12T12 19ZM2 6h7M1 10h8M1 14h8M2 18h7'/>",
 "steer":"<circle cx='12' cy='12' r='10'/><circle cx='12' cy='12' r='2'/><path d='M2 10q10 -4 20 0M3 11q8 1 8 11m10-11q-8 1-8 11'/>",
 "city":"<path d='M2 21h20M4 20V9h5m0 11V3h7v17m0-9h4v9M12 7h1m-1 4h1m-1 4h1'/>",
 "shield":"<path d='M12 2l9 4v7q0 6-9 9-9-3-9-9V6zM8 11l3 3 5-6'/>",
 "drop":"<path d='M12 2C10 6 5 11 5 15a7 7 0 0 0 14 0C19 11 14 6 12 2ZM8 15q0 3 3 3'/>",
 "tool":"<path d='M21 7a6 6 0 0 1-8 7l-7 7a3 3 0 0 1-4-4l7-7a6 6 0 0 1 7-8l-4 4 5 5z'/>",
 "up":"<path d='M4 20v-6h3v6zm6 0V9h3v11zm6 0V3h3v17z'/>",
 "case":"<rect x='2' y='7' width='20' height='14' rx='2'/><path d='M8 7V3h8v4M2 12h20m-10 0v3'/>",
 "coins":"<ellipse cx='11' cy='6' rx='8' ry='3'/><path d='M3 6v11c0 5 16 5 16 0V6M3 10c0 5 16 5 16 0M3 14c0 5 16 5 16 0'/>",
 "store":"<path d='M3 9l2-6h14l2 6q0 5-6 2-3 3-6 0-6 3-6-2ZM5 13v8h14v-8M9 21v-6h6v6M9 4v6m6-6v6'/>",
 "hook":"<path d='M8 2h8v7H8zM12 9v4a4 4 0 1 1-4 4'/>",
 "house":"<path d='M2 11L12 3l10 8M5 10v11h14V10M10 21v-7h4v7'/>",
 "horn":"<g transform='rotate(-25 12 12)'><circle cx='5' cy='12' r='3.7'/><path d='M9 11h3q4 0 7-5v12q-3-5-7-5H9M22 9v6'/></g>",
 "handbrake":"<circle cx='12' cy='12' r='7.4'/><path d='M4 5a10.7 10.7 0 0 0 0 14M20 5a10.7 10.7 0 0 1 0 14M10 16V8h2.5a2.4 2.4 0 0 1 0 4.8H10'/>",
 "search":"<circle cx='10' cy='10' r='7'/><path d='M15 15l6 6'/>",
 "map":"<path d='M4 5l5-2 6 3 5-2v15l-5 2-6-3-5 2zM9 3v15M15 6v15'/>",
 "bag":"<rect x='5' y='7' width='14' height='14' rx='2'/><path d='M9 7V5a3 3 0 016 0v2M5 12h14M10 15h4'/>",
 "car":"<path d='M4 12l2-6h12l2 6v7H4zM4 13h16M7 16h2M15 16h2M5 19v2M19 19v2'/>",
 "tags":"<path d='M3 4h9l9 9-8 8-10-10z'/><circle cx='8' cy='9' r='1'/>",
 "smart":"<path d='M2 5h8l10 10-7 7L2 11zM17 2v8M13 6h8'/><circle cx='7' cy='10' r='1'/>",
 "hidden":"<path d='M3 3l18 18M8 4h4l9 9-2 2M4 8v4l9 9 2-2'/>",
 "quest":"<rect x='6' y='4' width='12' height='17' rx='2'/><path d='M9 3h6v4H9zM9 11h6M9 15h6M9 18h4'/>",
 "shop":"<path d='M3 4h3l3 11h10l2-8H7'/><circle cx='10' cy='19' r='1.5'/><circle cx='18' cy='19' r='1.5'/>",
 "more":"<circle cx='6' cy='7' r='1.6'/><circle cx='12' cy='7' r='1.6'/><circle cx='18' cy='7' r='1.6'/><circle cx='6' cy='16' r='1.6'/><circle cx='12' cy='16' r='1.6'/><circle cx='18' cy='16' r='1.6'/>",
 "bell":"<path d='M5 17h14l-2-4V9a5 5 0 00-10 0v4zM10 20h4'/>",
 "settings":"<path d='M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2'/><circle cx='12' cy='12' r='7'/><circle cx='12' cy='12' r='2.5'/>",
 "person":"<circle cx='12' cy='7' r='4'/><path d='M4 21v-3a8 8 0 0116 0v3z'/>",
 "money":"<path d='M3 8l13-4 5 4-13 5zM3 8v7l5 4 13-5V8M8 13v6M12 6l5 5'/>",
 "vossen":"<circle cx='12' cy='12' r='10.2' fill='#252728' stroke='#888b90' stroke-width='2.1'/><circle cx='12' cy='12' r='7.3' fill='#333537' stroke-width='1.3'/><circle cx='12' cy='12' r='2.1' fill='#e8b83d'/><path d='M12 9.8L10.8 5.2M14.1 11.3l4.8-1.6M13.3 13.8l2.8 4.1M10.7 13.8l-3 4.1M9.9 11.3L5.2 9.7' stroke-width='2.1'/>",
 "engine":"<path d='M3 9h3l3-3h6l3 3h3v9h-3l-2 2H7l-4-4zM10 3h5M12 3v3M2 12H1M23 12h-2M9 10v6m4-6v6'/>",
 "suspension":"<path d='M9 2h6v3H9zM8 5h8l-8 3 8 3-8 3 8 3H8M10 17v5h4v-5'/>",
 "seat":"<path d='M6 3h5l2 10h6a2 2 0 012 2v3H8L4 7zM8 18v3m10-3v3'/>",
 "battery":"<rect x='3' y='7' width='18' height='14' rx='2'/><path d='M6 7V4h4v3m4 0V4h4v3M6 13h4m-2-2v4m6-2h4'/>",
 "metal":"<path d='M3 17l5-8 5 4 4-9 5 13-7 4H5zM8 9l2 8m5-4 3 4'/>",
 "starter":"<rect x='5' y='6' width='12' height='12' rx='4'/><path d='M2 10h3m12 0h5v4h-5M9 6V3h5v3M9 18v3h5v-3'/>",
 "radiator":"<rect x='3' y='4' width='18' height='16' rx='2'/><path d='M7 7v10m3-10v10m4-10v10m3-10v10M8 4V2m8 18v2'/>",
 "doors":"<path d='M3 21V12L8 3h11l2 9v9zM4 12h17M8 6l-3 6m5 3h4'/>",
 "clock":"<circle cx='12' cy='12' r='9'/><path d='M12 6v6l4 2'/>",
 "compass":"<circle cx='12' cy='12' r='10'/><path d='M15 6l-2 8-7 4 4-8z'/>"
}

static var icon_cache := {}
static func texture(id: String,c: Color=LIGHT) -> Texture2D:
    var key := id + c.to_html()
    if icon_cache.has(key):return icon_cache[key]
    var s: String=ICONS.get(id.trim_prefix("pin_"),ICONS["more"])
    if id.begins_with("pin_"):
        s="<path d='M12 23L6 18A10 10 0 1 1 18 18Z' fill='#161311' stroke='#ffcf70' stroke-width='1.1'/><g transform='translate(5.5 4) scale(.54)'>"+s+"</g>"
    var svg: String="<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 24 24' fill='none' stroke='#"+c.to_html(false)+"' stroke-width='1.8' stroke-linejoin='round' stroke-linecap='round'>"+s+"</svg>"
    var img:=Image.new()
    img.load_svg_from_string(svg)
    icon_cache[key] = ImageTexture.create_from_image(img)
    return icon_cache[key]
