"""Rebuild the drivable sedan with Blender, from the project-owned scrapyard artwork.

UV landmarks are measured on a 600 px wide copy of sedan_full.webp. The runtime
material uses that original image directly. Dimensions are metres; the axles,
steering pivots and ground plane are shared with the driving controller.
"""
from pathlib import Path
from math import cos, sin, tau

import bpy
from mathutils import Vector

DEST = Path(__file__).resolve().parents[2] / "GodotProject/locations/scrapyard"
bpy.ops.wm.read_factory_settings(use_empty=True)


class PanelMesh:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.uv = []

    def face(self, points, uv, outward):
        # Author in Godot (right, up, rear), export from Blender (right, front, up).
        points = [Vector(p) for p in points]
        if (points[1] - points[0]).cross(points[2] - points[0]).dot(Vector(outward)) < 0:
            points.reverse()
            uv = list(reversed(uv))
        first = len(self.vertices)
        self.vertices.extend((p.x, -p.z, p.y) for p in points)
        self.faces.append(tuple(range(first, first + len(points))))
        self.uv.extend((x / 600, 1 - y / 275) for x, y in uv)

    def finish(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        layer = mesh.uv_layers.new(name="SedanArtwork")
        for loop, uv in zip(layer.data, self.uv):
            loop.uv = uv
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        assert not mesh.validate(), name


shell, doors, wheel = PanelMesh(), PanelMesh(), PanelMesh()
# Side profile perspective correction, calibrated at each axle.
stations = [(96, -1.90), (169, -1.25), (255, -.65), (381, .30),
            (495, 1.25), (593, 1.90)]


def side(sign, point):
    x, y = point
    for (x0, z0), (x1, z1) in zip(stations, stations[1:]):
        if x <= x1:
            break
    z = z0 + (x - x0) * (z1 - z0) / (x1 - x0)
    sill = 219 - .069 * (x - 169)
    belt = 104 - .034 * (x - 169)
    height = .30 + .64 * (sill - y) / (sill - belt)
    width = .832 - max(0, height - .96) * .27 - max(0, .52 - height) * .13
    return (sign * width, height, z)


# Real wheel openings and door apertures, traced from the assembled painting.
front_arch = [(123,205),(127,180),(136,161),(149,151),(165,146),
              (184,147),(200,153),(214,167),(221,185),(226,211)]
rear_arch = [(450,192),(455,171),(464,155),(477,147),(493,143),
             (508,145),(520,151),(530,163),(535,181),(537,188)]
for sign in (-1, 1):
    def panel(group, uv):
        group.face([side(sign, pt) for pt in uv], uv, (sign, 0, 0))

    panel(shell, [(96,112),(126,103),(254,91),(254,209),(226,211)]
          + list(reversed(front_arch[:-1])) + [(96,198)])
    panel(shell, [(496,90),(590,98),(593,115),(590,179),(537,188)]
          + list(reversed(rear_arch[:-1])) + [(452,181),(459,154),(471,143),(495,131)])
    panel(shell, [(225,202),(455,186),(450,194),(226,212)])
    panel(shell, [(253,92),(286,26),(297,21),(265,94)])
    panel(shell, [(366,23),(377,23),(384,93),(372,94)])
    panel(shell, [(442,22),(464,28),(515,87),(491,90)])
    panel(shell, [(286,26),(294,15),(310,11),(426,12),(450,15),(464,28),
                  (444,25),(377,23),(297,24)])
    panel(doors, [(255,99),(382,94),(383,192),(256,201)])
    panel(doors, [(383,94),(495,90),(495,131),(471,143),(459,154),(452,185),(384,192)])
    panel(doors, [(265,95),(297,24),(366,23),(372,94)])
    panel(doors, [(377,23),(442,25),(491,90),(384,93)])
    # Wheel tubs close the inside of the fenders, even with no wheel installed.
    for arch in (front_arch, rear_arch):
        for a,b in zip(arch, arch[1:]):
            pa,pb = side(sign,a),side(sign,b)
            shell.face([pa,pb,(sign*.60,pb[1],pb[2]),(sign*.60,pa[1],pa[2])],
                       [(152,161),(160,157),(162,160),(155,164)],(0,-1,0))


def cross_panel(front, rear, uv, normal):
    shell.face([side(-1,front),side(1,front),side(1,rear),side(-1,rear)],uv,normal)


paint = [(286,146),(345,145),(345,160),(286,161)]
dark = [(148,162),(153,159),(156,161),(150,164)]
silver = [(133,131),(187,128),(187,129),(133,132)]
cross_panel((96,112),(126,103),paint,(0,1,0))
cross_panel((126,103),(254,91),[(271,145),(359,143),(359,166),(271,169)],(0,1,0))
cross_panel((254,91),(294,15),[(248,93),(137,81),(181,23),(278,22)],(0,1,-1))
cross_panel((294,15),(310,11),paint,(0,1,0))
cross_panel((310,11),(426,12),paint,(0,1,0))
cross_panel((426,12),(450,15),paint,(0,1,0))
cross_panel((450,15),(464,28),paint,(0,1,1))
cross_panel((464,28),(515,87),[(295,30),(361,28),(369,86),(289,89)],(0,1,1))
cross_panel((515,87),(590,98),paint,(0,1,0))
cross_panel((590,98),(593,115),paint,(0,1,1))
cross_panel((96,112),(96,198),[(93,116),(5,112),(3,173),(96,191)],(0,0,-1))
cross_panel((593,115),(590,179),paint,(0,0,1))


def box(cx,cy,cz,w,h,l,uv):
    for axis, span in enumerate((w,h,l)):
        u,v=(axis+1)%3,(axis+2)%3
        sizes=(w,h,l)
        for sign in (-1,1):
            points=[]
            for su,sv in [(-1,-1),(1,-1),(1,1),(-1,1)]:
                p=[cx,cy,cz]
                p[axis]+=sign*span/2
                p[u]+=su*sizes[u]/2
                p[v]+=sv*sizes[v]/2
                points.append(p)
            normal=[0,0,0]
            normal[axis]=sign
            shell.face(points,uv,normal)


box(0,.34,0,1.35,.10,3.55,dark)
box(0,.84,-.63,1.51,.14,.20,dark)  # dash behind windscreen
for end in (-1,1):
    box(0,.42,end*1.89,1.74,.095,.135,silver)
    for x in (-.58,.58):
        box(x,.44,end*1.95,.067,.14,.045,dark)
for x in (-.65,.65):
    box(x,.68,1.91,.27,.12,.04,[(44,134),(47,133),(47,140),(44,140)])
box(0,.64,1.91,.34,.12,.035,[(139,192),(145,188),(146,193),(141,197)])

# Turned tyre section; outer faces use the painted steel wheel and hubcap.
segments = 32
profile = [(-.11,.001),(-.116,.20),(-.105,.28),(-.08,.32),
           (.08,.32),(.105,.28),(.116,.20),(.11,.001)]
def ring(x,r,a):
    return (x,r*sin(a),r*cos(a))
def hub_uv(r,a):
    return (170 + 46*r/.32*cos(a),210 - 54*r/.32*sin(a))
for (x0,r0),(x1,r1) in zip(profile,profile[1:]):
    for i in range(segments):
        a,b = tau*i/segments,tau*(i+1)/segments
        points=[ring(x0,r0,a),ring(x0,r0,b),ring(x1,r1,b),ring(x1,r1,a)]
        uv=[hub_uv(r0,a),hub_uv(r0,b),hub_uv(r1,b),hub_uv(r1,a)]
        if r0==r1: uv=dark
        wheel.face(points,uv,(r0-r1,sin((a+b)/2)*(x1-x0),cos((a+b)/2)*(x1-x0)))

shell.finish("Shell")
doors.finish("Doors")
wheel.finish("WheelTemplate")
bpy.ops.export_scene.gltf(filepath=str(DEST/"salvage_sedan.glb"),
                          export_format="GLB",export_materials="NONE",export_texcoords=True)
