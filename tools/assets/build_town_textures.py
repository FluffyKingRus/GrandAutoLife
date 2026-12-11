"""Bake original, tileable town materials for the Godot Compatibility renderer.

Run with Python, NumPy, SciPy and Pillow. Values wrap at every tile boundary,
including macro variation, brush strokes and the warped lines in the water.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates

OUT = Path(__file__).resolve().parents[2] / "GodotProject/world/environment/textures"
SIZE = 512
Y, X = np.mgrid[:SIZE, :SIZE] / SIZE
rng = np.random.default_rng(24024)


def noise(nx, ny=None):
    ny = ny or nx
    field = rng.normal(size=(ny, nx))
    return map_coordinates(field, [Y * ny, X * nx], order=3, mode="grid-wrap")


def tone(value, rgb):
    return value[..., None] * np.array(rgb)


def tile(name, pixels):
    Image.fromarray(np.uint8(np.clip(pixels, 0, 255))).save(OUT / (name + ".webp"), quality=92)


def groove(phase, width):
    distance = np.abs((phase + .5) % 1 - .5)
    return np.maximum(1 - distance / width, 0)


macro = noise(5)
grain = rng.normal(size=X.shape)
grass = (np.array([126, 146, 79]) + tone(macro, [13, 16, 5])
         + tone(noise(27), [8, 12, 5]) + tone(grain, [4, 6, 3]))
im = Image.fromarray(np.uint8(np.clip(grass, 0, 255)))
draw = ImageDraw.Draw(im, "RGBA")
for _ in range(9200):
    x, y = rng.integers(0, SIZE, 2)
    dx, dy = int(rng.integers(1, 5)), int(rng.integers(2, 8))
    color = (194, 188, 105, 80) if rng.random() > .45 else (64, 91, 48, 82)
    for xx in ([x, x-SIZE] if x+dx >= SIZE else [x]):
        for yy in ([y, y+SIZE] if y-dy < 0 else [y]):
            draw.line((xx, yy, xx+dx, yy-dy), fill=color, width=1)
im.save(OUT / "meadow.webp", quality=92)

aggregate = noise(135) * 7 + grain * 5 + macro * 6
asphalt = tone(aggregate + 96, [1.02, 1.01, 1.00])
# Hairline repairs break up the broad tone. A second field gates their length.
cracks = np.maximum(0, 1 - abs(noise(7) + noise(40)*.13) * 15) * np.clip(noise(4), 0, 1)
tile("asphalt", asphalt - tone(cracks, [28,27,25]))

def masonry(name, cols, rows, stagger):
    row = np.floor(Y*rows).astype(int)
    u = X*cols + (row % 2)*stagger
    joint = np.maximum(groove(u, .024), groove(Y*rows,.046))
    bevel = np.maximum(groove(u-.033,.027),groove(Y*rows-.063,.047))
    blocks = rng.uniform(-15,15,(rows,cols))[row,np.floor(u).astype(int)%cols]
    grain_value = 196+blocks+grain*4+noise(26)*4-joint*67+bevel*13
    tile(name, tone(grain_value,[1.015,1,.975]))

masonry("brick", 4, 9, .5)
masonry("concrete", 2, 2, 0)
rib = np.cos(2*np.pi*X*12)
laps = groove(Y*2,.013)
fasteners = groove(X*6,.08)*groove(Y*2-.023,.015)
tile("sheet_metal", tone(194 + 21*rib + 9*noise(3,12) + 3*grain - 50*laps - 80*fasteners,[.98,1,1.015]))

# Dust settlement, metallic flakes and the softer upper reflection on enamel.
tile("enamel",tone(221 + noise(3,8)*8 + noise(35)*2 + grain*2 +
                    13*np.cos(2*np.pi*Y),[.99,1,1.01]))
chevron = groove(Y*14 + abs((X+.5)%1-.5)*5, .17)
tile("tread",tone(199 - 65*chevron + grain*4,[1,1,1]))

flow = np.sin(2*np.pi*X*2)*.49 + noise(4)*.24
crest = groove(Y*11 + flow,.17)
broken = np.clip(.4 + noise(8,4)*.46,0,1)
tile("wavelets",np.stack((90 + 86*crest*broken + 20*noise(4),
                          37 + 172*crest*broken, 128+35*noise(9)),axis=-1))

# Compacted pale dirt with pebbles and shallow parallel wheel impressions.
ruts = groove(X + .08*np.sin(2*np.pi*Y), .045) + groove(X-.21+.08*np.sin(2*np.pi*Y), .045)
gravel = 199 + noise(5)*8 + noise(140)*7 + grain*5 - 13*ruts
tile("gravel",tone(gravel,[1.08,1.00,.86]))
reflection = np.cos(2*np.pi*(Y + .32*np.sin(2*np.pi*X)))
glint = np.maximum(0,reflection)**7
tile("glazing",np.array([170,193,202])+tone(reflection,[23,20,16])+tone(glint,[38,29,27])+tone(noise(5)*2,[1,1,1]))
