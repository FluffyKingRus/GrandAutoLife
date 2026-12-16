"""Mid-tier fleet. Components in metres, +Y forward and +Z up before GLB export."""

from dataclasses import dataclass
from math import sin, cos, pi, sqrt, exp
import sys
import numpy as np
import mesh
from mesh import line, tube, fan, quad, grid, surface, box


@dataclass(frozen=True)
class Profile:
    key: str
    color: str
    wheelbase: float
    half_track: float
    tyre: float
    width: float
    front: float
    back: float
    floor: float
    belt: float
    hood: float
    boot: float
    windscreen: float
    rear_window: float
    roof_front: float
    roof_rear: float
    height: float
    roof_width: float
    post: float


models = {
    "priora": Profile(
        "priora",
        "353945",
        2.492,
        0.704,
        0.292,
        0.836,
        2.095,
        2.065,
        0.169,
        0.903,
        0.738,
        0.971,
        0.888,
        -1.619,
        0.077,
        -0.973,
        1.42,
        0.606,
        -0.157,
    ),
    "niva": Profile(
        "niva",
        "83944d",
        2.20,
        0.711,
        0.348,
        0.812,
        1.726,
        1.766,
        0.316,
        1.008,
        0.946,
        1.015,
        0.715,
        -1.702,
        0.193,
        -1.335,
        1.641,
        0.658,
        -0.42,
    ),
    "mazda6": Profile(
        "fourteen",
        "326394",
        2.675,
        0.773,
        0.318,
        0.89,
        2.266,
        2.208,
        0.156,
        0.947,
        0.733,
        1.008,
        0.977,
        -1.746,
        0.038,
        -0.877,
        1.438,
        0.622,
        -0.178,
    ),
    "lc80": Profile(
        "crossover",
        "2a5156",
        2.85,
        0.795,
        0.392,
        0.921,
        2.254,
        2.344,
        0.342,
        1.175,
        1.061,
        1.168,
        0.953,
        -2.305,
        0.281,
        -1.976,
        1.884,
        0.756,
        -0.173,
    ),
}
name = sys.argv[1]
c = models[name]
pr, ni, mz, lc = [name == k for k in models]
truck = ni or lc
W, F, R, H, A, r = c.width, c.front, c.back, c.height, c.wheelbase / 2, c.tyre
arc = r + (0.062 if truck else 0.041)
mesh.palette["Paint"] = (c.color, 0.23 if ni else 0.54, 0.235)
mesh.palette["Glass"] = ("3d5267", 0.18, 0.13, 0.38)
mesh.palette["Red"] = ("b70e19", 0.22, 0.19)
mesh.palette["Pin"] = ("626668", 0.46, 0.34)
mesh.palette["Silver"] = ("bcc3cb", 0.53, 0.28)


def span(l, h, n=12):
    return np.linspace(l, h, n + 1)


def mix(a, b, u):
    return a + (b - a) * u


def clamp(t):
    return max(0, min(t, 1))


def oval(m, center, a, b, rad=0.005, n=28):
    o = np.asarray(center)
    u = np.asarray(a)
    v = np.asarray(b)
    tube(m, [o + u * cos(t) + v * sin(t) for t in span(0, 2 * pi, n)], rad, 6)


def belt(y):
    if y > c.windscreen:
        t = clamp((y - c.windscreen) / (F - c.windscreen))
        return c.belt - (c.belt - c.hood) * (0.38 * t + 0.62 * t ** (1.35 if truck else 2.45))
    if y < c.rear_window:
        return mix(
            c.boot,
            c.boot - (0.002 if truck else 0.018),
            clamp((c.rear_window - y) / (R + c.rear_window)),
        )
    return mix(c.boot, c.belt, (y - c.rear_window) / (c.windscreen - c.rear_window))


def broad(y):
    v = max(0, (y - A) / (F - A), (-y - A) / (R - A))
    return W - (0.024 if truck else 0.075) * v**2 - 0.006 * (y / 2) ** 2


def outer(y, z):
    # A shallow shoulder crease under the windows and a rolled lower sill.
    t = clamp((z - c.floor) / (belt(y) - c.floor))
    curve = np.interp(
        t,
        [0, 0.06, 0.17, 0.4, 0.7, 0.84, 0.931, 0.978, 1],
        [-0.074, -0.039, -0.026, -0.008, 0, -0.002, -0.009, -0.023, -0.05],
    )
    return broad(y) + curve * (0.62 if ni else 1.18 if mz else 1)


def edge(y):
    return outer(y, belt(y))


def side(s, y, z, d=0):
    return s * (outer(y, z) + d), y, z


def crown(x, t):
    return (1 - x * x) * (0.029 if ni else 0.046) + 0.009 * exp(
        -(((abs(x) - 0.729) / 0.064) ** 2)
    ) * sin(pi * t)


def panel(u, y, t):
    return u * edge(y), y, belt(y) + crown(u, t)


# Door cut lines match the removable sections down to the rocker.
start = c.windscreen - 0.046
end = c.post if ni else (-1.132 if pr else -1.244 if mz else -1.169)
lip = c.floor + 0.055


def low(y, ax):
    if ax is None:
        return c.floor
    return max(c.floor, r + sqrt(max(0, arc**2 - (y - ax) ** 2)))


def panel_row(s, y, bottom):
    b = belt(y)
    return [
        side(s, y, max(bottom, z))
        for z in [c.floor, lip]
        + [
            mix(c.floor, b, t)
            for t in [
                0.14,
                0.27,
                0.39,
                0.45,
                0.53,
                0.62,
                0.7,
                0.8,
                0.84,
                0.89,
                0.93,
                0.96,
                0.978,
                0.993,
                1,
            ]
        ]
    ]


def make_side(s):
    knots = sorted(set([-R, -A - arc, -A + arc, end, c.post, start, A - arc, A + arc, F]))
    for l, h in zip(knots, knots[1:]):
        mid = (l + h) * 0.5
        ax = next((a for a in [-A, A] if abs(mid - a) < arc), None)
        if ax is None:
            ys = span(l, h, 12)
        else:
            lo, hi = np.arccos(np.clip([(ax - l) / arc, (ax - h) / arc], -1, 1))
            ys = [ax - arc * cos(t) for t in span(lo, hi, max(5, round(34 * (hi - lo) / pi)))]
        rows = [panel_row(s, y, low(y, ax)) for y in ys]
        mesh.group = "Body"
        grid("Paint", [row[:2] for row in rows])
        mesh.group = "Doors" if end < mid < start else "Body"
        grid("Paint", [row[1:] for row in rows])

        def zbar(y):
            return mix(c.floor, belt(y), 0.81 if ni else 0.42)

        if not ni and l >= -A + arc - 0.0001 and h <= A - arc + 0.0001:
            grid(
                "Pin" if lc else "Paint",
                [
                    [
                        side(s, y, zbar(y) + dz, d)
                        for dz, d in [
                            (-0.039, -0.003),
                            (-0.029, 0.006),
                            (-0.018, 0.012),
                            (0.021, 0.012),
                            (0.032, 0.006),
                            (0.036, -0.002),
                        ]
                    ]
                    for y in ys
                ],
            )
            tube("Rubber", [side(s, y, zbar(y) - 0.028, 0.009) for y in ys], 0.0035, 6)
        if ni or lc or pr:
            tube(
                "Paint" if not lc else "Pin",
                [side(s, y, belt(y) - (0.152 if ni else 0.102), 0.002) for y in ys],
                0.004,
                6,
            )
        mesh.group = "Body"
        if ax is None:
            grid("Paint", [[side(s, y, c.floor), (s * 0.514, y, c.floor)] for y in ys])
    # Sculpted arches, fender flares, wheel house liners and mud flaps.
    for ax in (-A, A):
        flare = 0.043 if lc else 0.017 if truck else 0.012
        rows = []
        for t in span(0, pi, 38):
            row = []
            for dr, d in [
                (-0.005, -0.218),
                (-0.005, flare * 0.64),
                (0, flare),
                (0.013, flare),
                (0.034 if not lc else 0.065, flare * 0.5),
                (0.05 if not lc else 0.093, -0.007),
            ]:
                y = ax - (arc + dr) * cos(t)
                z = max(c.floor, r + (arc + dr) * sin(t))
                row.append(side(s, y, z, d))
            rows.append(row)
        grid("Pin" if lc else "Paint", [row[1:] for row in rows])
        grid("Dark", [row[:2] for row in rows])
        grid("Dark", [[row[0], (s * 0.518, row[0][1], row[0][2])] for row in rows])
        fan(
            "Dark",
            [(s * 0.518, row[0][1], row[0][2]) for row in rows]
            + [(s * 0.518, ax + arc, c.floor), (s * 0.518, ax - arc, c.floor)],
        )
        for sign in (-1, 1):
            edge_row = rows[0 if sign < 0 else -1]
            grid(
                "Pin" if lc else "Paint",
                [edge_row, [(x, y, c.floor - 0.002) for x, y, z in edge_row]],
            )
            grid(
                "Paint",
                [
                    [side(s, ax + sign * arc, z), side(s, ax + sign * (arc + 0.049), z)]
                    for z in span(c.floor, r + 0.008, 5)
                ],
            )
        z = c.floor + 0.012
        box(
            "Rubber",
            (s * c.half_track, ax - arc - 0.026, z),
            (0.236 if truck else 0.174, 0.022, 0.235 if truck else 0.119),
            0.008,
            (-9, 0, 0),
        )
    # Permanent rocker, door jamb and pillar behind detachable skins.
    box("Paint", (s * (W - 0.102), 0, lip - 0.012), (0.127, 2 * (A - arc), 0.081), 0.017)
    box("Shadow", (s * (W - 0.171), 0, lip - 0.021), (0.145, 2 * (A - arc), 0.057), 0.013)
    for y in sorted(set([start, c.post, end])):
        foot = max(lip, low(y, -A) + 0.035 if abs(y + A) < arc else lip)
        box(
            "Paint",
            (s * (W - 0.091), y, (foot + belt(y)) * 0.5),
            (0.056, 0.067, belt(y) - foot),
            0.015,
        )
        tube(
            "Rubber",
            [
                side(s, y, z, 0.003)
                for z in span(max(low(y, -A) if abs(y + A) < arc else lip, lip), belt(y), 21)
            ],
            0.004,
            6,
        )
    if lc:
        box("Pin", (s * 0.95, 0, 0.313), (0.18, 1.94, 0.075), 0.024)
        for k in [-0.04, 0, 0.04]:
            box("Bumper", (s * (0.95 + k), 0, 0.351), (0.012, 1.855, 0.005))
        for y in [-0.71, 0.71]:
            box("Bumper", (s * 0.815, y, 0.311), (0.29, 0.084, 0.085), 0.009)
    if ni or lc:
        box(
            "Amber",
            side(s, A + 0.148, belt(A + 0.148) - 0.093, 0.006),
            (0.021, 0.117, 0.037),
            0.008,
        )
    if ni:
        box("Bumper", side(s, -1.428, 0.882, 0.004), (0.014, 0.19, 0.042), 0.004)

    mesh.group = "Doors"
    tube("Rubber", [side(s, y, lip, 0.002) for y in span(-A + arc + 0.014, start, 28)], 0.003)
    for y in ([c.post + 0.152] if ni else [c.post + 0.161, end + 0.165]):
        z = belt(y) - (0.117 if ni else 0.136)
        box("Rubber", side(s, y, z, 0.005), (0.017, 0.162, 0.054), 0.007)
        box(
            "Chrome" if ni or lc else "Paint",
            side(s, y, z + 0.008, 0.023),
            (0.026, 0.167, 0.029),
            0.011,
        )
        line("Silver", side(s, y + 0.111, z), side(s, y + 0.111, z, 0.009), 0.01)
        line("Dark", side(s, y + 0.111, z, 0.009), side(s, y + 0.111, z, 0.011), 0.005)
    mesh.group = "Body"


for s in [-1, 1]:
    make_side(s)
quad(
    "Dark",
    (-0.52, -R + 0.077, c.floor),
    (0.52, -R + 0.077, c.floor),
    (0.52, F - 0.077, c.floor),
    (-0.52, F - 0.077, c.floor),
)
for lo, hi in [(c.windscreen, F), (-R, c.rear_window)]:
    surface("Paint", lambda u, t: panel(2 * u - 1, mix(lo, hi, t), t), 36, 17)
    for s in [-1, 1]:
        tube(
            "Rubber",
            [panel(s * (0.966 if lo > 0 else 0.798), mix(lo, hi, t), t) for t in span(0, 1, 22)],
            0.0034,
            6,
        )
    tube("Dark", [panel(x, lo if lo > 0 else hi, 0) for x in span(-0.972, 0.972, 25)], 0.004, 6)


# Greenhouse. Each roof interpolates between the same end points as the glazing.
def roof(y):
    u = (y - c.roof_rear) / (c.roof_front - c.roof_rear)
    return H - (0.022 if truck else 0.034) - (0.022 if truck else 0.055) * (2 * u - 1) ** 2


def ends(t, f):
    a, b = (c.windscreen, c.roof_front) if f > 0 else (c.rear_window, c.roof_rear)
    return mix(a, b, t) + f * (0.027 if truck else 0.077) * sin(t * pi)


def upper(s, y, t, d=0):
    u = (y - ends(t, -1)) / (ends(t, 1) - ends(t, -1))
    h = mix(
        H - (0.022 if truck else 0.034) - (0.022 if truck else 0.055),
        H - (0.022 if truck else 0.034),
        4 * u * (1 - u),
    )
    return (
        s * (mix(edge(y), c.roof_width, t) + (0.013 if truck else 0.031) * sin(pi * t) + d),
        y,
        mix(belt(y), h, t),
    )


def glass(x, t, f, d=0):
    y = ends(t, f)
    w, _, z = upper(1, y, t)
    return (
        w * x,
        y + f * ((0.034 if truck else 0.098) * sin(t * pi) * (1 - x * x) + d),
        z + mix(0.029 if ni else 0.046, 0.022 if truck else 0.034, t) * (1 - x * x),
    )


def divisions(t):
    a = ends(t, 1)
    b = ends(t, -1)
    lead = a - (0.089 if truck else 0.112) - (0.048 if truck else 0.157) * t**6
    mid = c.post - 0.044 * t
    last = (
        b
        + (0.139 if ni else 0.145 if lc else 0.193)
        + (0.028 if truck else 0.084) * (t**7 + (1 - t) ** 7)
    )
    if lc:
        return [a, lead, mid + 0.046, mid - 0.046, -1.092, -1.171, last, b]
    if pr:
        return [a, lead, mid + 0.048, mid - 0.048, -0.937 + 0.032 * t, -0.992 + 0.021 * t, last, b]
    return [a, lead, mid + 0.048, mid - 0.048, last, b]


for s in (-1, 1):
    for j in range(len(divisions(0)) - 1):
        mesh.group = "Doors" if j == 1 or (j == 3 and not ni) else "Body"

        def pane(u, t, d=0):
            a = divisions(t)
            return upper(s, mix(a[j], a[j + 1], u), t, d)

        if j % 2 == 0:
            surface("Rubber" if j == 2 and not ni else "Paint", lambda u, t: pane(u, t), 5, 16)
            if j == 2:
                tube("Dark", [pane(0.5, t, 0.002) for t in span(0, 1)], 0.004)
        else:
            for lo, hi, m in [(0, 0.072, "Paint"), (0.072, 0.924, "Glass"), (0.924, 1, "Paint")]:
                surface(m, lambda u, t: pane(u, mix(lo, hi, t)), 10, 14 if m == "Glass" else 3)
            for u in (0, 1):
                tube("Rubber", [pane(u, t) for t in span(0.073, 0.926, 14)], 0.015)
            for t in [0.072, 0.927]:
                tube("Rubber", [pane(u, t) for u in span(0, 1)], 0.014)
            if (ni and j == 1) or (mz and j == 3) or (lc and j == 5):
                tube(
                    "Bumper",
                    [
                        pane(
                            (0.243 - 0.172 * t) if ni else (0.76 + 0.14 * t if mz else 0.52),
                            t,
                            0.002,
                        )
                        for t in span(0.07, 0.93)
                    ],
                    0.01,
                )
    mesh.group = "Body"
    tube(
        "Chrome" if ni else "Bumper",
        [upper(s, y, 0.992, 0.005) for y in span(c.roof_rear + 0.021, c.roof_front - 0.025, 24)],
        0.009,
    )
    if ni or lc:
        for i in range(4):
            y = ends(0.59, -1) + 0.038 + i * 0.021
            tube(
                "Rubber",
                [upper(s, y + ends(t, -1) - ends(0.59, -1), t, 0.004) for t in span(0.41, 0.69, 4)],
                0.005,
            )
    mesh.group = "Doors"
    y = c.windscreen - (0.205 if truck else 0.278)
    z = belt(y) + 0.099
    box("Bumper", (s * (W - 0.028), y, z - 0.052), (0.171, 0.094, 0.052), 0.016)
    box(
        "Rubber" if ni or lc else "Paint",
        (s * (W + 0.089), y, z),
        (0.205, 0.118, 0.145 if truck else 0.115),
        0.026,
        (0, 0, s * 12),
    )
    box(
        "Chrome",
        (s * (W + 0.101), y - 0.061, z),
        (0.168, 0.009, 0.106 if truck else 0.083),
        0.004,
        (0, 0, s * 12),
    )
    mesh.group = "Body"
surface(
    "Paint",
    lambda u, v: (
        (2 * u - 1) * c.roof_width,
        mix(c.roof_rear, c.roof_front, v),
        roof(mix(c.roof_rear, c.roof_front, v)) + (0.022 if truck else 0.034) * 4 * u * (1 - u),
    ),
    26,
    26,
)
if lc:
    for i in [-2, -1, 0, 1, 2]:
        tube(
            "Paint",
            [
                (i * 0.224, y, roof(y) + 0.022 * (1 - (i * 0.224 / c.roof_width) ** 2))
                for y in span(-1.861, -0.359, 16)
            ],
            0.012,
        )
for f in [1, -1]:
    w = 0.929 if f == 1 else (0.877 if truck else 0.843)
    for a, b in [(-1, -w), (w, 1)]:
        surface("Paint", lambda u, t: glass(mix(a, b, u), t, f), 4, 16)
    for a, b, m in [(0, 0.066, "Paint"), (0.066, 0.924, "Glass"), (0.924, 1, "Paint")]:
        surface(
            m, lambda u, t: glass((2 * u - 1) * w, mix(a, b, t), f), 24, 16 if m == "Glass" else 4
        )
    for t in [0.066, 0.924]:
        tube("Rubber", [glass(x, t, f) for x in span(-w, w, 28)], 0.014)
    for x in [-w, w]:
        tube("Rubber", [glass(x, t, f) for t in span(0.066, 0.924, 18)], 0.015)
    if f > 0 or truck:
        for x in ([-0.459, 0.369] if f > 0 else [-0.12]):
            tube(
                "Bumper",
                [
                    glass(x, 0.029, f, 0.019),
                    glass(x, 0.123, f, 0.023),
                    glass(x + 0.186, 0.154, f, 0.029),
                ],
                0.011,
            )
            tube(
                "Rubber", [glass(v, 0.154, f, 0.021) for v in span(x - 0.185, x + 0.536, 16)], 0.008
            )


# Concentrically shaped reflectors, bezels and patterned lenses.
def lamp(f, x, z, depth, rad, m="Lamp"):
    y = F if f == 1 else -R

    def p(d):
        return (x, y + f * (depth + d), z)

    line("Dark", p(-0.018), p(0), rad, 24)
    line(m, p(0), p(0.006), rad * 0.877, 24)
    for mult in [0.9, 0.67, 0.40]:
        oval(
            "Chrome" if m == "Lamp" else m,
            p(0.008),
            (rad * mult, 0, 0),
            (0, 0, rad * mult),
            0.0025,
            20,
        )
    line("Chrome" if m == "Lamp" else "Lens", p(0.007), p(0.012), rad * 0.255, 16)


def panel_face(f):
    y = F if f > 0 else -R
    lo = c.floor + 0.016

    def point(u, t):
        a, b, h = panel(u, y, 1 if f > 0 else 0)
        return mix(u * outer(y, mix(lo, belt(y), t)), a, t**10), b, mix(lo, h, t)

    surface("Paint", lambda u, t: point(2 * u - 1, t), 38, 20)
    for s in [-1, 1]:
        grid("Paint", [[point(s, t), side(s, y, mix(lo, belt(y), t))] for t in span(0, 1, 18)])


for f in [1, -1]:
    panel_face(f)


def plate(f, z, d, wide=True):
    y = (F if f > 0 else -R) + f * d
    width = 0.49 if wide else 0.397
    box("Dark", (0, y, z), (width + 0.037, 0.038, 0.153), 0.011)
    box("Bumper", (0, y - f * 0.031, z), (width * 0.84, 0.069, 0.092), 0.012)
    box("Plate", (0, y + f * 0.023, z), (width, 0.012, 0.116), 0.005)
    for x in [-width * 0.407, width * 0.407]:
        line("Pin", (x, y + f * 0.029, z), (x, y + f * 0.035, z), 0.0055)


def bumper(f):
    end = F if f > 0 else R
    if ni:
        box("Silver", (0, f * (end + 0.117), 0.465), (1.72, 0.143, 0.121), 0.013)
        box("Rubber", (0, f * (end + 0.19), 0.466), (1.54, 0.013, 0.047), 0.004)
        for s in [-1, 1]:
            box("Bumper", (s * 0.804, f * (end + 0.087), 0.468), (0.143, 0.225, 0.124), 0.017)
            box("Dark", (s * 0.484, f * end, 0.457), (0.051, 0.24, 0.082), 0.006)
        return
    top = (0.703 if lc else 0.556 if mz else 0.58) if f > 0 else (0.621 if lc else 0.623)
    base = c.floor + 0.014
    extension = 0.148 if lc else 0.119
    y0 = A + arc + (0.027 if lc else 0.056)
    X = W + (0.026 if lc else -0.003)
    path = [
        (-X + 0.028, y0),
        (-X, mix(y0, end, 0.45)),
        (-X + 0.017, end - 0.081),
        (-X + 0.035, end - 0.019),
        (-X + 0.062, end + 0.03),
        (-X + 0.124, end + 0.073),
    ]
    path = (
        path
        + [(x, end + extension - 0.033 * (x / W) ** 2) for x in span(-X + 0.174, X - 0.174, 24)]
        + [(-x, y) for x, y in reversed(path)]
    )

    def at(x, y, h, d):
        t = clamp((y - y0) / (end - y0))
        taper = 0 if lc else (0.046 * t * t + 0.004 * (1 - t))
        inset = (0.023 if not lc else 0.008) * (1 - h) ** 2
        return (
            x * (1 - d - taper - inset),
            f * (y - (d + inset) * min(1.0, (y - y0) * 4)),
            mix(base, top, h),
        )

    levels = [
        (0, 0.189),
        (0.005, 0.059),
        (0.042, 0.027),
        (0.109, 0.015),
        (0.278, 0.009),
        (0.56, 0),
        (0.792, -0.003),
        (0.924, 0.009),
        (0.98, 0.024),
        (1, 0.061),
        (1, 0.218),
    ]
    if lc:
        levels = [
            (0, 0.177),
            (0.07, 0.048),
            (0.17, 0.023),
            (0.74, 0.002),
            (0.85, 0),
            (0.948, 0.009),
            (1, 0.034),
            (1, 0.202),
        ]
    mat = "Pin" if lc else "Paint"
    grid(mat, [[at(x, y, h, d) for h, d in levels] for x, y in path])
    for k in (0, -1):
        fan(mat, [at(*path[k], h, d) for h, d in levels])
    if lc:
        tube("Dark", [at(x, y, 0.815, -0.003) for x, y in path], 0.009)
    if f > 0:
        y = end + extension
        if lc:
            box("Dark", (0, y + 0.004, 0.522), (0.851, 0.03, 0.105), 0.009)
            for z in [0.501, 0.54]:
                box("Pin", (0, y + 0.022, z), (0.843, 0.016, 0.009))
        else:
            low = 0.251 if pr else 0.241

            def grille(l, h, z1, z2, m, extra=0):
                surface(
                    m,
                    lambda u, v: (
                        mix(l, h, u),
                        y - 0.033 * (mix(l, h, u) / W) ** 2 + 0.008 + extra,
                        mix(z1, z2, v),
                    ),
                    18,
                    2,
                )

            w = 0.41 if pr else 0.684
            grille(-w, w, low, low + 0.132, "Dark")
            for k in range(4):
                grille(-w, w, low + 0.014 + k * 0.029, low + 0.019 + k * 0.029, "Bumper", 0.004)
            for s in [-1, 1]:
                if pr:
                    box(
                        "Bumper",
                        (s * 0.593, y - 0.012, 0.321),
                        (0.249, 0.052, 0.082),
                        0.022,
                        (0, 0, -s * 4),
                    )
                    lamp(1, s * 0.622, 0.324, extension + 0.013, 0.044)
                else:
                    for z in [0.253, 0.359]:
                        box("Silver", (s * 0.59, y - 0.001, z), (0.191, 0.024, 0.011), 0.004)
                    box("Silver", (s * 0.491, y - 0.002, 0.306), (0.011, 0.026, 0.114), 0.004)
        plate(1, 0.538 if lc else 0.408 if mz else 0.429, extension + 0.028)
    else:
        if not lc:
            for s in [-1, 1]:

                def reflector(u, v):
                    x = s * (0.476 + 0.175 * u)
                    a, b, z = at(x, end + extension - 0.033 * (x / W) ** 2, 0.278, 0.008)
                    return a, b - 0.005, z + v * 0.028

                surface("Red", reflector, 10, 2)


for f in [-1, 1]:
    bumper(f)
if ni:
    plate(1, 0.434, 0.208)
    box("Rubber", (0, F + 0.016, 0.691), (1.418, 0.062, 0.28), 0.026)
    for i in range(8):
        box("Bumper", (0, F + 0.056, 0.58 + 0.032 * i), (1.37, 0.027, 0.014), 0.005)
    for i in range(-5, 6):
        box("Bumper", (i * 0.079, F + 0.059, 0.698), (0.012, 0.024, 0.231))
    for s in [-1, 1]:
        lamp(1, s * 0.564, 0.693, 0.082, 0.115)
        box("Bumper", (s * 0.603, F + 0.012, 0.889), (0.215, 0.054, 0.107), 0.018)
        for i, m in enumerate(["Lamp", "Amber"]):
            box(m, (s * (0.561 + i * 0.09), F + 0.046, 0.889), (0.086, 0.024, 0.071), 0.009)
    box("Chrome", (0, F + 0.082, 0.694), (0.069, 0.022, 0.09), 0.009)
    box("Red", (0, F + 0.098, 0.694), (0.049, 0.011, 0.073), 0.005)
elif lc:
    box("Bumper", (0, F + 0.023, 0.901), (1.589, 0.069, 0.293), 0.022)
    for z in [0.769, 0.805, 0.843, 0.882, 0.921, 0.962, 1.005, 1.039]:
        box(
            "Chrome" if z in (0.769, 1.039) else "Pin",
            (0, F + 0.072, z),
            (0.852, 0.035, 0.015),
            0.006,
        )
    for s in [-1, 1]:
        box("Chrome", (s * 0.417, F + 0.067, 0.905), (0.021, 0.038, 0.27), 0.006)
        for k in range(2):
            x = s * (0.516 + 0.179 * k)
            box("Silver", (x, F + 0.069, 0.929), (0.17, 0.039, 0.159), 0.013)
            lamp(1, x, 0.929, 0.094, 0.069)
            box("Lens", (x, F + 0.111, 0.929), (0.164, 0.019, 0.147), 0.009)
        box("Amber", (s * 0.622, F + 0.033, 0.775), (0.307, 0.079, 0.059), 0.011)
        box("Lamp", (s * 0.795, F + 0.021, 0.916), (0.079, 0.063, 0.193), 0.012)
        box("Amber", (s * 0.828, F - 0.039, 0.775), (0.031, 0.158, 0.062), 0.009)
    oval("Chrome", (0, F + 0.109, 0.91), (0.093, 0, 0), (0, 0, 0.061))
    oval("Chrome", (0, F + 0.114, 0.91), (0.027, 0, 0), (0, 0, 0.052))
    oval("Chrome", (0, F + 0.113, 0.931), (0.074, 0, 0), (0, 0, 0.023))
else:
    # Swept composite headlights. Wrap their outer corners around the front wings.
    def grille_half(s, t):
        if pr:
            return 0.226 + 0.155 * t, 0.567 + 0.151 * t
        return 0.329 * (0.984 - (1 - t) ** 2.8) + 0.076 * t, 0.54 + 0.188 * t

    for s in [-1, 1]:

        def grill(u, t, d=0):
            width, z = grille_half(s, t)
            return s * width * u, F + 0.035 + d, z

        surface("Dark", lambda u, t: grill(u, t), 14, 12)
        for t in span(0.11, 0.87, 5):
            line("Bumper", grill(0, t, 0.004), grill(1, t, 0.004), 0.004)
        tube("Silver", [grill(1, t, 0.01) for t in span(0, 1, 18)], 0.009)
        line("Chrome", grill(0, 1, 0.008), grill(1, 1, 0.008), 0.013)
        if pr:
            line("Silver", grill(0, 0, 0.011), grill(1, 0, 0.011), 0.006)

        def head(u, t, d=0):
            join = 0.75 if mz else 0.81
            offset = max(0, (u - join) / (1 - join))
            y = F - (0.326 if mz else 0.107) * offset
            if mz:
                z = 0.583 + 0.107 * u**2 + (0.119 + 0.023 * sin(pi * u) - 0.114 * u**5) * t
                inside = 0.365 + 0.092 * t
            else:
                z = (
                    0.589
                    + 0.012 * u
                    + 0.043 * u**3
                    + (0.113 + 0.053 * sin(pi * u) - 0.101 * u**5) * t
                )
                inside = 0.298 + 0.113 * t
            x = outer(y, z)
            reach = clamp(u / join)
            return (
                s * (mix(inside, x, reach) + reach**6 * (0.008 + d)),
                y + (0.013 + d) * max(0, 1 - offset * 4),
                z,
            )

        surface("Pin" if mz else "Silver", lambda u, t: head(u, t), 24, 9)
        for u in [0, 1]:
            tube("Rubber", [head(u, t, 0.004) for t in span(0, 1, 8)], 0.005)
        for t in [0, 1]:
            tube("Bumper", [head(u, t, 0.006) for u in span(0, 1, 28)], 0.006)
        for u, rad, m in (
            [(0.149, 0.049, "Lamp"), (0.429, 0.062, "Lamp"), (0.681, 0.041, "Amber")]
            if mz
            else [(0.183, 0.051, "Lamp"), (0.499, 0.064, "Lamp"), (0.733, 0.028, "Amber")]
        ):
            for scale, mat in [(1, "Dark"), (0.91, "Chrome"), (0.68, m)]:
                path = [
                    head(u + scale * rad * 2.52 * cos(a), 0.489 + scale * 0.422 * sin(a), 0.011)
                    for a in span(0, 2 * pi, 26)
                ]
                tube(mat, path, 0.004, 6)
                if scale == 0.68:
                    fan(m, path[:-1])
        surface("Lens", lambda u, t: head(u, t, 0.019), 24, 6)
        for t in (0, 1):
            grid("Bumper", [[head(u, t, 0.018), head(u, t, -0.013)] for u in span(0, 1, 24)])
        for u in (0, 1):
            grid("Bumper", [[head(u, t, 0.018), head(u, t, -0.012)] for t in span(0, 1, 8)])
        if pr:
            box("Lamp", side(s, A - 0.091, 0.706, 0.006), (0.016, 0.075, 0.031), 0.006)
    oval("Chrome", (0, F + 0.066, 0.642), (0.081, 0, 0), (0, 0, 0.04 if pr else 0.058))
    if mz:
        tube(
            "Chrome",
            [(-0.071, F + 0.071, 0.67), (0, F + 0.071, 0.626), (0.071, F + 0.071, 0.67)],
            0.008,
        )
    else:
        tube(
            "Chrome",
            [
                (-0.028, F + 0.072, 0.627),
                (0.017, F + 0.072, 0.633),
                (-0.012, F + 0.072, 0.667),
                (0.027, F + 0.072, 0.663),
            ],
            0.004,
        )
# Tailgates and trunk lids
if truck:
    for s in [-1, 1]:
        x = s * (0.721 if ni else 0.811)
        top = 0.848 if ni else 1.101
        bottom = 0.524 if ni else 0.635
        box("Rubber", (x, -R - 0.019, (top + bottom) / 2), (0.14, 0.059, top - bottom), 0.019)
        for m, a, b in [
            ("Red", 0.021, 0.336),
            ("Red", 0.35, 0.565),
            ("Lamp", 0.579, 0.738),
            ("Amber", 0.756, 0.974),
        ]:
            box(
                m,
                (x, -R - 0.047, mix(bottom, top, (a + b) / 2)),
                (0.119, 0.038, (top - bottom) * (b - a)),
                0.009,
            )
            grid(
                m,
                [
                    [
                        (x + s * 0.055, -R - 0.056, z),
                        side(s, -R + 0.016, z, 0.012),
                        side(s, -R + (0.133 if lc else 0.073), z, 0.009),
                    ]
                    for z in span(mix(bottom, top, a), mix(bottom, top, b), 5)
                ],
            )
        line(
            "Dark",
            (s * (abs(x) - 0.098), -R - 0.008, bottom),
            (s * (abs(x) - 0.098), -R - 0.008, belt(-R)),
            0.004,
        )
    plate(-1, 0.871 if lc else 0.693, 0.048)
    box("Bumper", (0, -R - 0.053, 1.005 if lc else 0.823), (0.472, 0.076, 0.057), 0.011)
    if lc:
        box("Pin", (0, -R - 0.028, 1.03), (1.397, 0.076, 0.103), 0.012)
        box("Bumper", (0, -R - 0.075, 1.036), (0.737, 0.029, 0.063), 0.008)
        oval("Chrome", (0, -R - 0.06, 1.121), (0.06, 0, 0), (0, 0, 0.033))
        line("Rubber", (-0.717, -R - 0.014, 0.744), (0.717, -R - 0.014, 0.744), 0.005)
        for x in [-0.405, 0.405]:
            line("Silver", (x, -R - 0.029, 1.005), (x, -R - 0.081, 1.005), 0.015)
    else:
        box("Pin", (0, -R - 0.011, 0.574), (0.064, 0.024, 0.049), 0.008)
else:
    plate(-1, 0.771, 0.044)
    box("Chrome", (0, -R - 0.041, 0.864), (0.531, 0.04, 0.031), 0.009)
    oval("Chrome", (0, -R - 0.023, 0.918), (0.058, 0, 0), (0, 0, 0.039))
    if mz:
        box("Red", (0, -R - 0.02, 0.981), (0.39, 0.024, 0.024), 0.006)
    for s in [-1, 1]:

        def tail_lens(u, v, d=0):
            join = 0.65 if pr else 0.748
            offset = clamp((u - join) / (1 - join))
            y = -R + (0.203 if pr else 0.351) * offset
            if pr:
                z = 0.636 + 0.019 * u + v * (0.253 - 0.091 * u * u - 0.086 * u**8)
                inside = 0.486 + 0.034 * v
            else:
                z = 0.708 + 0.121 * u**2 + v * (0.195 - 0.185 * u**3)
                inside = 0.297 + 0.047 * v
            reach = clamp(u / join)
            return (
                s * (mix(inside, outer(y, z), reach) + reach**6 * (0.009 + d)),
                y - (0.014 + d) * max(0, 1 - 4 * offset),
                z,
            )

        for lo, hi, m in (
            [(0, 0.29, "Red"), (0.29, 0.64, "Lamp"), (0.64, 1, "Red")] if pr else [(0, 1, "Pin")]
        ):
            surface(m, lambda u, t: tail_lens(u, mix(lo, hi, t)), 24, 6)
        for u in [0, 1]:
            tube("Rubber", [tail_lens(u, t, 0.005) for t in span(0, 1, 7)], 0.006)
        for t in [0, 1]:
            tube("Dark", [tail_lens(u, t, 0.005) for u in span(0, 1, 24)], 0.006)
        if mz:
            for u in [0.145, 0.508, 0.751]:
                p = [
                    tail_lens(u + 0.116 * cos(a), 0.499 + 0.367 * sin(a), 0.015)
                    for a in span(0, 2 * pi, 26)
                ]
                tube("Silver", p, 0.008)
                fan("Red", p[:-1])
                ring = [
                    tail_lens(u + 0.063 * cos(a), 0.499 + 0.21 * sin(a), 0.017)
                    for a in span(0, 2 * pi, 18)
                ]
                tube("Chrome", ring, 0.003)
                fan("Red" if u < 0.8 else "Amber", ring[:-1])
            tube("Dark", [tail_lens(0.319, t, 0.025) for t in span(0, 1, 10)], 0.005)
        else:
            for u in [0.173, 0.448]:
                p = [
                    tail_lens(u + 0.124 * cos(a), 0.457 + 0.145 * sin(a), 0.016)
                    for a in span(0, 2 * pi, 18)
                ]
                tube("Silver", p, 0.005)
                fan("Amber" if u > 0.3 else "Lens", p[:-1])
        surface("Lens", lambda u, t: tail_lens(u, t, 0.021), 24, 6)
        for v in (0, 1):
            grid(
                "Rubber", [[tail_lens(u, v, 0.02), tail_lens(u, v, -0.009)] for u in span(0, 1, 24)]
            )
        for u in (0, 1):
            grid(
                "Rubber", [[tail_lens(u, v, 0.02), tail_lens(u, v, -0.012)] for v in span(0, 1, 9)]
            )
        tube(
            "Rubber",
            [
                (s * 0.441, -R - 0.006, 0.624),
                (s * 0.466, -R - 0.007, 0.869),
                (s * 0.552, -R - 0.003, belt(-R)),
            ],
            0.004,
        )
        box("Chrome", (s * 0.381, -R - 0.012, 0.681 if pr else 0.93), (0.122, 0.015, 0.022), 0.005)
for x in ([-0.58, 0.58] if mz else [-0.462]):
    line("Silver", (x, -R + 0.255, c.floor), (x, -R - 0.147, c.floor - 0.026), 0.039, 20)
    line("Dark", (x, -R - 0.147, c.floor - 0.026), (x, -R - 0.15, c.floor - 0.026), 0.033, 20)

# Interior, door cards, seats and left hand steering
mesh.group = "Interior"
z = c.belt
box("Shadow", (0, 0, c.floor + 0.091), (1.16, 2 * (A - arc), 0.117), 0.031)
box("Shadow", (0, c.windscreen - 0.194, z - 0.104), (2 * W - 0.254, 0.396, 0.193), 0.049)
box("Rubber", (-0.357, c.windscreen - 0.37, z - 0.017), (0.413, 0.237, 0.126), 0.046)
box("Shadow", (0, 0.126, z - 0.456), (0.235, 0.775, 0.213), 0.04)
line("Bumper", (0, 0.218, z - 0.37), (0, 0.184, z - 0.213), 0.017)
box("Bumper", (0, 0.184, z - 0.196), (0.056, 0.067, 0.077), 0.018)
if not truck:
    box("Shadow", (0, c.rear_window + 0.218, c.boot - 0.11), (1.382, 0.606, 0.142), 0.028)
# Keep the rear cushion and seat rails on the floor, clear of the wheel housings.
bench_width = 1.026 if truck else 1.244
base = c.floor + 0.117
bench = z - 0.43
box("Shadow", (0, -0.685, (base + bench) / 2), (1.004, 0.438, bench - base), 0.018)
box("Cloth", (0, -0.678, bench), (bench_width, 0.49, 0.136), 0.041)
box("Cloth", (0, -0.944, z - 0.166), (bench_width, 0.207, 0.548), 0.067, (14, 0, 0))
for s in [-1, 1]:
    x = s * (W - 0.483)
    for dx in [-0.139, 0.139]:
        box("Bumper", (x + dx, 0.048, (base + bench) / 2), (0.053, 0.43, bench - base), 0.013)
    box("Cloth", (x, 0.048, z - 0.435), (0.486, 0.511, 0.147), 0.048)
    box("Cloth", (x, -0.15, z - 0.177), (0.467, 0.147, 0.557), 0.044, (14, 0, 0))
    for sign in [-1, 1]:
        box(
            "Shadow",
            (x + sign * 0.199, -0.091, z - 0.174),
            (0.095, 0.147, 0.491),
            0.034,
            (14, 0, 0),
        )
        line(
            "Silver",
            (x + sign * 0.072, -0.202, z + 0.034),
            (x + sign * 0.072, -0.262, z + 0.168),
            0.009,
        )
    box("Cloth", (x, -0.264, z + 0.169), (0.267, 0.127, 0.195), 0.034)
    if not ni:
        box("Cloth", (x, -1.018, z + 0.105), (0.277, 0.146, 0.155), 0.038)
    mesh.group = "Doors"
    inner_start = max(end, -A + arc + 0.026)
    box(
        "Shadow",
        (s * (W - 0.106), (inner_start + start) / 2, (c.floor + z) * 0.5),
        (0.057, start - inner_start - 0.03, z - c.floor - 0.217),
        0.021,
    )
    mesh.group = "Interior"
steer_y = c.windscreen - 0.568
oval("Rubber", (-0.356, steer_y, z - 0.03), (0.172, 0, 0), (0, -0.074, 0.159), 0.019, 32)
line("Bumper", (-0.356, steer_y, z - 0.03), (-0.356, steer_y + 0.259, z - 0.132), 0.046)
for x in [-0.519, -0.193]:
    line("Rubber", (-0.356, steer_y, z - 0.03), (x, steer_y, z - 0.038), 0.019)
box("Bumper", (-0.356, steer_y, z - 0.027), (0.187, 0.048, 0.111), 0.023)
box("Rubber", (0, c.roof_front + 0.123, H - 0.159), (0.216, 0.048, 0.078), 0.012)
line("Rubber", (0, c.roof_front + 0.12, H - 0.173), (0, c.roof_front + 0.071, H - 0.062), 0.014)
mesh.sculta()

# Wheel-local coordinates. Lathe tread, brake discs, perforated steel or cast alloy.
for s in [-1, 1]:
    mesh.group = "Wheel_L" if s < 0 else "Wheel_R"
    half = 0.121 if lc else 0.089 if ni else 0.099 if mz else 0.086
    rim = 0.217 if lc or mz else 0.209 if ni else 0.184

    def p(x, d, a):
        return (s * x, d * cos(a), d * sin(a))

    def lathe(m, points, n=52):
        grid(m, [[p(x, d, a) for x, d in points] for a in span(0, 2 * pi, n)])

    wall = [
        (-1, rim),
        (-1, r - 0.06),
        (-0.942, r - 0.022),
        (-0.8, r - 0.004),
        (-0.715, r),
        (-0.41, r),
        (-0.37, r - 0.006),
        (-0.31, r),
        (0.31, r),
        (0.37, r - 0.006),
        (0.41, r),
        (0.715, r),
        (0.8, r - 0.004),
        (0.942, r - 0.022),
        (1, r - 0.06),
        (0.994, rim),
        (-1, rim),
    ]
    lathe("Rubber", [(x * half, y) for x, y in wall])
    for dr in [0.012, 0.029]:
        lathe(
            "Rubber",
            [
                (half - 0.003, rim + dr - 0.005),
                (half + 0.002, rim + dr),
                (half - 0.003, rim + dr + 0.005),
            ],
        )
    lathe("Dark", [(-half, 0), (-half, rim), (half - 0.02, rim), (half - 0.022, 0)])
    lathe("Pin", [(half - 0.02, 0.04), (half - 0.017, rim * 0.809)])
    lathe(
        "Silver",
        [
            (half - 0.02, rim),
            (half + 0.007, rim + 0.003),
            (half + 0.011, rim - 0.007),
            (half + 0.007, rim - 0.018),
            (half - 0.012, rim - 0.021),
        ],
    )
    lathe(
        "Silver",
        [(half + 0.018, 0), (half + 0.018, 0.062), (half + 0.009, 0.081), (half - 0.018, 0.094)],
    )
    if ni:
        lathe("Silver", [(half + 0.004, rim - 0.011), (half + 0.013, 0.142), (half + 0.015, 0.061)])
        for i in range(12):
            t = 2 * pi * i / 12
            line("Dark", p(half + 0.015, 0.154, t), p(half + 0.017, 0.154, t), 0.022, 12)
        line("Chrome", (s * half, 0, 0), (s * (half + 0.042), 0, 0), 0.059, 18)
    else:
        for i in range(6 if lc else 5):
            t = 2 * pi * i / (6 if lc else 5)
            for step in ([-1, 1] if pr or mz else [0]):
                a = t + step * (0.099 if pr else 0.056)
                b = t + step * (0.185 if pr else 0.105)
                k = 0.239 if lc else 0.084 if mz else 0.061
                q = [
                    (a - k * 1.52, 0.059),
                    (a + k * 1.52, 0.059),
                    (b + k, rim - 0.012),
                    (b - k, rim - 0.012),
                ]
                front = [p(half + 0.014, h, v) for v, h in q]
                back = [p(half - 0.014, h, v) for v, h in q]
                fan("Silver", front)
                grid("Pin", [front + front[:1], back + back[:1]])
        line("Chrome", (s * (half + 0.015), 0, 0), (s * (half + 0.021), 0, 0), 0.036, 18)
    for t in span(0, 2 * pi, 6 if lc else 4 if pr else 5)[:-1]:
        line("Dark", p(half + 0.017, 0.05, t), p(half + 0.021, 0.05, t), 0.011, 10)
        line("Silver", p(half + 0.021, 0.05, t), p(half + 0.025, 0.05, t), 0.007, 6)
    for i in range(52):
        a = i * 2 * pi / 52
        for sign in [-1, 1]:
            quad(
                "Dark",
                p(sign * 0.42 * half, r + 0.0003, a),
                p(sign * 0.8 * half, r - 0.003, a + 0.045),
                p(sign * 0.8 * half, r - 0.003, a + 0.065),
                p(sign * 0.42 * half, r + 0.0003, a + 0.02),
            )

# Round the ends of the car consistently across body, lens and bumper materials.
for key, faces in mesh.parts.items():
    if key[0] != "Body":
        continue
    data = np.array(faces, dtype=float)
    x, y, z = data.transpose(2, 0, 1)
    reach = np.where(y > 0, F, R)
    weight = np.clip((abs(y) - reach + 0.49) / 0.49, 0, 1)
    y -= np.sign(y) * weight * (0 if ni else 0.044 if lc else 0.153) * (np.abs(x) / W) ** 3
    mesh.parts[key] = data
mesh.save(c.key + ".glb", A, A, c.half_track, c.tyre)
