"""Generate one Japanese-market car. Metres, X right, Y forward, Z up."""

import sys
import numpy as np
from math import exp, sin, cos, pi, sqrt
import mesh
from mesh import surface, grid, quad, fan, tube, line, box

model = sys.argv[1]
if model not in ("sedan", "hatchback"):
    raise SystemExit("Specify sedan or hatchback")
carina = model == "sedan"


def choose(toyota, mazda):
    return toyota if carina else mazda


def mix(a, b, t):
    return a + (b - a) * t


def span(a, b, n=12):
    return np.linspace(a, b, n + 1)


mesh.palette["Paint"] = choose(("b5bac2", 0.58, 0.26), ("bf152c", 0.28, 0.22))
mesh.palette["Glass"] = ("3e5261", 0.13, 0.14, 0.42)
mesh.palette["Red"] = ("ad081b", 0.26, 0.19)
mesh.palette["Chrome"] = ("e1e4ec", 0.77, 0.16)
mesh.palette["Shadow"] = ("373440", 0.01, 0.77)
mesh.palette["Lamp"] = ("d0d5d4", 0.51, 0.22)
# Each end has a separate bumper, belt height and panel crown.
front, rear = choose((1.30, 1.28), (1.235, 1.215))
nose, tail = choose((2.153, 2.185), (1.921, 1.892))
width = choose(0.84, 0.827)
radius = choose(0.302, 0.281)
arc = radius + 0.048
cowl, deck = choose((0.935, -1.642), (0.86, -1.788))
roof_f, roof_r = choose((0.092, -0.986), (0.207, -1.324))
post = choose(-0.202, -0.463)
paint_strip = choose("Bumper", "Paint")


def belt(y):
    if carina:
        return (
            0.923
            - 0.034 * y
            - 0.151 * max(0, (y - 0.84) / 1.313) ** 1.39
            - 0.047 * max(0, -y - 1.6)
        )
    return 0.88 - 0.032 * y - 0.094 * max(0, (y - 0.79) / 1.131) ** 1.24 - 0.085 * max(0, -y - 1.71)


def shoulder(y):
    t = max(0, (y - front) / (nose - front), (-y - rear) / (tail - rear))
    return width - 0.014 * (abs(y) / 2) ** 2 - choose(0.073, 0.051) * t**3


def outer(y, z):
    b = belt(y)
    return shoulder(y) + np.interp(
        z,
        [0.155, 0.204, 0.279, 0.45, b - 0.126, b - 0.078, b - 0.042, b - 0.013, b],
        [-0.074, -0.039, -0.021, -0.004, 0, -0.004, -0.011, -0.023, -0.05],
    )


def edge(y):
    return outer(y, belt(y))


def side(s, y, z, d=0):
    return (s * (outer(y, z) + d), y, z)


def wheelwell(y):
    for a in (front, -rear):
        if abs(y - a) < arc + 1e-6:
            return radius + sqrt(max(0, arc**2 - (y - a) ** 2))
    return 0.168


def doorback(z):
    return (
        np.interp(
            z, [0.34, 0.53, 0.61, 0.695, 0.77, 1.0], [-0.861, -0.972, -1.086, -1.133, -1.139, -1.17]
        )
        if carina
        else post
    )


doorfront = choose(0.855, 0.786)


def start(y):
    if abs(y + rear) < arc + 1e-5 or abs(y - front) < arc + 1e-5:
        return wheelwell(y)
    if y > front + arc or y < -rear - arc:
        return 0.443
    return 0.169


# Horizontal loops and raised flanges around the four wheel wells.
def flank_row(s, y, bottom):
    b = belt(y)
    zs = [
        0.169,
        0.197,
        0.235,
        0.278,
        0.322,
        0.399,
        0.449,
        0.499,
        0.536,
        0.578,
        0.616,
        0.65,
        b - 0.126,
        b - 0.079,
        b - 0.048,
        b - 0.03,
        b - 0.015,
        b,
    ]
    return [side(s, y, max(bottom, z)) for z in sorted(zs)]


def assign_y(y, z):
    return "Doors" if doorback(z) < y < doorfront and z > 0.217 else "Body"


def make_sides(s):
    cuts = [-tail, -rear - arc, -rear + arc, doorfront, front - arc, front + arc, nose]
    for l, r in zip(cuts, cuts[1:]):
        a = (l + r) / 2
        arch = abs(abs(r - l) - 2 * arc) < 0.00001
        ys = [a - arc * cos(t) for t in span(0, pi, 36)] if arch else list(span(l, r, 16))
        if l < post < r:
            ys = sorted(ys + [post])
        for i, j in zip(ys, ys[1:]):
            low = lambda y: (
                wheelwell(y)
                if arch
                else 0.443 if (l + r) / 2 > front or (l + r) / 2 < -rear else 0.169
            )
            left, right = flank_row(s, i, low(i)), flank_row(s, j, low(j))
            for k in range(len(left) - 1):
                z = (left[k][2] + right[k + 1][2]) / 2
                mesh.group = assign_y((i + j) / 2, z)
                quad("Paint", left[k], left[k + 1], right[k + 1], right[k])
        mesh.group = "Body"
        if arch:
            rows = []
            for t in span(0, pi, 36):
                row = []
                for dr, d in [
                    (-0.004, -0.178),
                    (-0.004, 0.003),
                    (0.001, 0.009),
                    (0.012, 0.01),
                    (0.026, 0.004),
                    (0.033, -0.003),
                ]:
                    row.append(side(s, a - (arc + dr) * cos(t), radius + (arc + dr) * sin(t), d))
                rows.append(row)
            grid("Paint", [r[1:] for r in rows])
            grid("Dark", [r[:2] for r in rows])
            fan(
                "Dark",
                [(s * 0.55, p[0][1], p[0][2]) for p in rows]
                + [(s * 0.55, r, 0.162), (s * 0.55, l, 0.162)],
            )
            grid("Dark", [[p[0], (s * 0.55, p[0][1], p[0][2])] for p in rows])
            for sign in (-1, 1):
                y = a + sign * arc
                grid(
                    "Paint",
                    [
                        [
                            side(s, y + sign * d, z, off)
                            for d, off in [(0, -0.135), (0, 0.008), (0.014, 0.01), (0.034, -0.004)]
                        ]
                        for z in span(0.17, radius, 6)
                    ],
                )
            box(
                "Rubber",
                (s * 0.701, a - arc - 0.006, 0.204),
                (0.17, 0.019, 0.202),
                0.007,
                (-6, 0, 0),
            )
        else:
            if abs(a) < front:
                grid("Paint", [[side(s, y, 0.169), (s * 0.52, y, 0.166)] for y in ys])
    # door seams, handles, keyholes and rubbing strips
    for y in [doorfront, post] + ([-1.17] if carina else []):
        mesh.group = "Doors"
        zs = span(0.226 if y > -1 else 0.462, belt(y) - 0.005, 28)
        tube("Rubber", [side(s, doorback(z) if y < -1 else y, z, 0.002) for z in zs], 0.0037, 6)
    for y in ([post + 0.128, -0.996] if carina else [post + 0.146]):
        z = belt(y) - 0.149
        box("Rubber", side(s, y, z, 0.002), (0.012, 0.152, 0.04), 0.005)
        box("Paint", side(s, y, z + 0.012, 0.012), (0.021, 0.161, 0.026), 0.008)
        line("Chrome", side(s, y + 0.111, z, 0.003), side(s, y + 0.111, z, 0.012), 0.012, 12)
        line("Dark", side(s, y + 0.111, z, 0.012), side(s, y + 0.111, z, 0.013), 0.006)
    for l, r in zip(
        [-rear + arc + 0.028, post + 0.007, doorfront + 0.006],
        [post - 0.007, doorfront - 0.006, front - arc - 0.018],
    ):
        mesh.group = assign_y((l + r) / 2, 0.48)
        grid(
            paint_strip,
            [
                [
                    side(s, y, 0.47 - 0.016 * y + dz, d)
                    for dz, d in [
                        (-0.044, -0.004),
                        (-0.039, 0.009),
                        (-0.03, 0.014),
                        (0.029, 0.013),
                        (0.04, 0.006),
                        (0.043, -0.004),
                    ]
                ]
                for y in span(l, r, 10)
            ],
        )
        tube("Rubber", [side(s, y, 0.447 - 0.016 * y, 0.014) for y in span(l, r, 10)], 0.0026)
    mesh.group = "Body"
    tube(
        "Rubber",
        [side(s, y, 0.222, 0.002) for y in span(-rear + arc + 0.015, front - arc - 0.015, 24)],
        0.003,
    )
    for a, b in [
        (-tail + 0.095, doorback(0.9)),
        (doorback(0.9), doorfront),
        (doorfront, nose - 0.10),
    ]:
        mesh.group = assign_y((a + b) / 2, 0.9)
        tube("Paint", [side(s, y, belt(y) - 0.085, 0.002) for y in span(a, b, 26)], 0.0046)
    mesh.group = "Body"
    box("Paint", (s * 0.745, post, 0.548), (0.048, 0.079, 0.718), 0.013)
    box("Bumper", (s * 0.767, post, 0.561), (0.022, 0.058, 0.68), 0.006)
    box("Shadow", (s * 0.658, -0.01, 0.22), (0.19, 1.699, 0.097), 0.018)
    if not carina:
        box("Paint", side(s, 0.887, 0.568, 0.003), (0.015, 0.122, 0.041), 0.005)
    if s == choose(-1, 1):
        y = -rear - 0.232
        z = belt(y) - 0.149
        for h in [z - 0.069, z + 0.069]:
            tube("Rubber", [side(s, k, h, 0.002) for k in span(y - 0.084, y + 0.084, 7)], 0.0026)
        for k in [y - 0.084, y + 0.084]:
            tube("Rubber", [side(s, k, h, 0.002) for h in span(z - 0.069, z + 0.069, 7)], 0.0026)


for s in [-1, 1]:
    make_sides(s)
quad(
    "Dark",
    (-0.57, -tail + 0.18, 0.166),
    (0.57, -tail + 0.18, 0.166),
    (0.57, nose - 0.18, 0.166),
    (-0.57, nose - 0.18, 0.166),
)


# Hood and boot with pressed shoulders.
def lid(u, y):
    x = u * edge(y)
    rise = choose(0.048, 0.031) * (1 - u * u) + 0.009 * exp(-(((abs(u) - 0.71) / 0.09) ** 2))
    return x, y, belt(y) + rise


for left, right in [(cowl, nose), (-tail, deck)]:
    surface("Paint", lambda u, t: lid(2 * u - 1, mix(left, right, t)), 42, 16)
    for s in [-1, 1]:
        tube(
            "Rubber",
            [lid(s * (0.966 if left > 0 else 0.853), y) for y in span(left, right, 24)],
            0.0038,
            6,
        )
    tube(
        "Dark", [lid(x, cowl + 0.046 if left > 0 else deck) for x in span(-0.967, 0.967, 24)], 0.004
    )


# Cabin, shaped posts and separately removable door frames.
def roof(y):
    u = (y - roof_r) / (roof_f - roof_r)
    return choose(1.38, 1.355) + choose(0.049, 0.024) * 4 * u * (1 - u)


def wind(t, f):
    if carina:
        return (
            mix(cowl, roof_f, t) + 0.066 * sin(pi * t)
            if f > 0
            else mix(deck, roof_r, t) - 0.041 * sin(pi * t)
        )
    return (
        mix(cowl, roof_f, t) + 0.037 * sin(pi * t)
        if f > 0
        else mix(deck, roof_r, t) - 0.023 * sin(pi * t)
    )


def sideglass(s, y, t, d=0):
    z = mix(belt(y) - 0.003, roof(y), t)
    return s * (mix(edge(y) + 0.007, choose(0.605, 0.632), t) + 0.026 * sin(pi * t) + d), y, z


def windscreen(u, t, f, d=0):
    y = wind(t, f)
    x, _, z = sideglass(1, y, t)
    return (
        u * x,
        y + f * (0.078 * sin(pi * t) * (1 - u * u) + d),
        z + mix(choose(0.048, 0.031), choose(0.032, 0.025), t) * (1 - u * u),
    )


for s in [-1, 1]:

    def sill(t):
        return mix(post, post - 0.04, t)

    def edges(t):
        a = wind(t, 1)
        b = wind(t, -1)
        frontmost = a - 0.096 - choose(0.172, 0.10) * t**6
        rearmost = (
            b
            + choose(0.185, 0.169)
            + choose(0.128, 0.022) * t**6
            + choose(0.102, 0.035) * (1 - t) ** 7
        )
        return [a, frontmost, sill(t) + 0.05, sill(t) - 0.05, rearmost, b]

    def win(j, u, t, d=0):
        a = edges(t)
        return sideglass(s, mix(a[j], a[j + 1], u), t, d)

    for j in range(5):
        mesh.group = "Doors" if j == 1 or (j == 3 and carina) else "Body"
        if j % 2 == 0:
            surface("Rubber" if j == 2 else "Paint", lambda u, v: win(j, u, v), 6, 20)
            if j == 2:
                tube("Dark", [win(j, 0.5, t, 0.002) for t in span(0, 1, 18)], 0.004)
        else:
            for lo, hi, m in [
                (0, 0.048, "Paint"),
                (0.048, 0.078, "Rubber"),
                (0.078, 0.91, "Glass"),
                (0.91, 0.957, "Rubber"),
                (0.957, 1, "Paint"),
            ]:
                surface(
                    m,
                    lambda u, v: win(j, u, mix(lo, hi, v), -0.003 if m == "Glass" else 0),
                    12,
                    16 if m == "Glass" else 3,
                )
            for u in [0, 1]:
                tube("Rubber", [win(j, u, t) for t in span(0.064, 0.94, 18)], 0.014)
            for t in [0.071, 0.927]:
                tube("Rubber", [win(j, u, t) for u in span(0, 1, 14)], 0.011)
            if carina and j == 3:
                tube(
                    "Rubber",
                    [win(j, 0.741 + 0.20 * t, t, 0.001) for t in span(0.075, 0.918, 12)],
                    0.009,
                )
    mesh.group = "Body"
    tube(
        "Rubber",
        [sideglass(s, y, 0.985, 0.002) for y in span(roof_r + 0.047, roof_f - 0.038, 24)],
        0.008,
    )
    mesh.group = "Doors"
    fan("Rubber", [win(1, 0, 0.057, 0.006), win(1, 0.206, 0.068, 0.006), win(1, 0, 0.307, 0.008)])
    box("Rubber", (s * 0.788, cowl - 0.273, 0.933), (0.171, 0.106, 0.066), 0.024)
    box("Paint", (s * 0.897, cowl - 0.282, 0.979), (0.192, 0.128, 0.126), 0.031, (0, 0, s * 13))
    box("Rubber", (s * 0.91, cowl - 0.341, 0.979), (0.169, 0.016, 0.105), 0.007, (0, 0, s * 13))
    box("Chrome", (s * 0.91, cowl - 0.35, 0.979), (0.148, 0.009, 0.087), 0.004, (0, 0, s * 13))
mesh.group = "Body"
surface(
    "Paint",
    lambda u, v: (
        (2 * u - 1) * choose(0.605, 0.632),
        mix(roof_r, roof_f, v),
        roof(mix(roof_r, roof_f, v)) + choose(0.032, 0.025) * (1 - (2 * u - 1) ** 2),
    ),
    24,
    18,
)
for f in [1, -1]:
    w = choose(0.917, 0.931) if f == 1 else choose(0.862, 0.917)

    def glass(u, t, d=0):
        return windscreen(u, t, f, d)

    for l, r in [(-1, -w), (w, 1)]:
        surface("Paint", lambda u, t: glass(mix(l, r, u), t), 4, 20)
    for a, b, m in [(0, 0.068, "Paint"), (0.068, 0.94, "Glass"), (0.94, 1, "Paint")]:
        surface(m, lambda u, v: glass((2 * u - 1) * w, mix(a, b, v)), 24, 18 if m == "Glass" else 3)
    for u in [-w, w]:
        tube("Rubber", [glass(u, t) for t in span(0.062, 0.943, 18)], 0.013)
    for t in [0.068, 0.941]:
        tube("Rubber", [glass(x, t) for x in span(-w, w, 28)], 0.014)
    if f > 0 or not carina:
        for x in ([-0.35, 0.49] if f > 0 else [0.1]):
            tube(
                "Bumper",
                [
                    glass(x, 0.039, 0.018),
                    glass(x - 0.028, 0.098, 0.029),
                    glass(x - 0.214, 0.142, 0.024),
                ],
                0.008,
            )
            tube("Rubber", [glass(i, 0.14, 0.021) for i in span(x - 0.54, x + 0.147, 16)], 0.009)
if not carina:
    box("Paint", (0, -1.399, 1.371), (1.308, 0.178, 0.044), 0.015, (6, 0, 0))
    box("Red", (0, -1.475, 1.344), (0.36, 0.021, 0.028), 0.008)
# Radiused wrap-around bumpers and front/rear valances.
for f, end, ax in [(1, nose, front), (-1, tail, rear)]:
    h = choose(0.561, 0.532) if f == 1 else choose(0.552, 0.517)
    low = choose(0.19, 0.178)
    y0 = ax + arc + 0.002
    face = end + choose(0.093, 0.087)

    def bow(x):
        return face - 0.053 * (abs(x) / 0.744) ** 2

    path = [
        (-0.842, y0),
        (-0.841, mix(y0, end, 0.45)),
        (-0.827, end - 0.072),
        (-0.807, end - 0.014),
        (-0.771, end + 0.026),
    ]
    path = (
        path + [(x, bow(x)) for x in span(-0.718, 0.718, 24)] + [(-x, y) for x, y in reversed(path)]
    )

    def ring(x, y, d, z):
        return x * (1 - d), f * (y - d * min(0.745, (y - y0) * 2)), z

    for m, prof in [
        (
            "Paint",
            [
                (0.1, low),
                (0.049, low + 0.018),
                (0.02, low + 0.074),
                (0.01, h - 0.162),
                (0.008, h - 0.133),
            ],
        ),
        (
            paint_strip,
            [
                (0.008, h - 0.133),
                (0.002, h - 0.126),
                (0, h - 0.112),
                (0, h - 0.059),
                (0.003, h - 0.047),
                (0.009, h - 0.043),
            ],
        ),
        ("Paint", [(0.009, h - 0.043), (0.016, h - 0.014), (0.029, h), (0.174, h + 0.002)]),
    ]:
        grid(m, [[ring(x, y, d, z) for d, z in prof] for x, y in path])
    for k in (0, -1):
        x, y = path[k]
        fan(
            paint_strip,
            [
                ring(x, y, d, z)
                for d, z in [
                    (0.1, low),
                    (0.02, low + 0.074),
                    (0, h - 0.093),
                    (0.029, h),
                    (0.151, h),
                ]
            ],
        )
    tube("Rubber", [ring(x, y, 0.001, h - 0.116) for x, y in path], 0.004)
    if not carina:
        tube("Dark", [ring(x, y, 0.047, low + 0.01) for x, y in path], 0.019)

    # curved insert in the lower bumper
    def grille(x1, x2, z1, z2, m, offset=0.0):
        surface(
            m,
            lambda u, v: (
                mix(x1, x2, u),
                f * (bow(mix(x1, x2, u)) - 0.003 + offset),
                mix(z1, z2, v),
            ),
            12,
            2,
        )

    if f == 1:
        w = choose(0.461, 0.389)
        grille(-w, w, 0.254, 0.384, "Dark")
        for i in range(3):
            grille(-w, w, 0.265 + i * 0.04, 0.271 + i * 0.04, "Bumper", 0.004)
        for s in [-1, 1]:
            if carina:
                box(
                    "Bumper",
                    (s * 0.59, bow(0.59) - 0.011, 0.318),
                    (0.219, 0.059, 0.127),
                    0.024,
                    (0, 0, -s * 6),
                )
                box(
                    "Lamp",
                    (s * 0.59, bow(0.59) + 0.013, 0.318),
                    (0.173, 0.029, 0.094),
                    0.012,
                    (0, 0, -s * 6),
                )
            else:
                grille(s * 0.453, s * 0.68, 0.25, 0.365, "Dark")
                for i in range(3):
                    grille(
                        s * 0.453, s * 0.68, 0.26 + 0.042 * i, 0.266 + 0.042 * i, "Bumper", 0.003
                    )
    if f == 1 or not carina:
        z = choose(0.34, 0.359)
        box("Rubber", (0, f * (face + 0.012), z), (0.381, 0.033, 0.195), 0.009)
        box("Plate", (0, f * (face + 0.032), z), (0.336, 0.012, 0.165), 0.005)
        for x in [-0.125, 0.125]:
            line(
                "Chrome",
                (x, f * (face + 0.038), z + 0.056),
                (x, f * (face + 0.044), z + 0.056),
                0.006,
            )


# Hood-end fascia
def fascia(s, u, v, d=0):
    x, y, z = lid(s * u, nose)
    return (
        mix(s * u * outer(nose, 0.519), x, v),
        y + d + (0.018 - 0.018 * u * u) * (1 - v),
        mix(0.514, z, v),
    )


for s in [-1, 1]:
    surface("Paint", lambda u, v: fascia(s, u, v), 28, 5)
    grid("Paint", [[fascia(s, 1, v), side(s, nose, fascia(s, 1, v)[2])] for v in span(0, 1, 16)])

    # Clear, ribbed headlight lenses + corner indicators
    def head(u, v, d=0):
        inner = choose(0.435 + 0.119 * v, 0.398 + 0.037 * v)
        outerU = choose(1.0 - 0.141 * v**3, 1 - 0.045 * v)
        return fascia(
            s, mix(inner, outerU, u), mix(0.209, 0.932, v) - choose(0.1, 0.025) * u * v, d + 0.012
        )

    for start_u, end_u, mat in [(0, 0.707, "Lamp"), (0.707, 1, choose("Lamp", "Amber"))]:
        surface(mat, lambda u, v: head(mix(start_u, end_u, u), v), 12, 5)
        for x in span(start_u, end_u, 21 if start_u == 0 else 10):
            line(
                "Chrome" if start_u == 0 else mat,
                head(x, 0.06, 0.002),
                head(x, 0.93, 0.002),
                0.0014,
                5,
            )
    for center, rad in [(0.232, 0.173), (0.557, 0.098), (0.827, 0.091)]:
        m = "Amber" if center > 0.8 else "Chrome"
        tube(
            m,
            [
                head(center + rad * cos(t), 0.51 + 0.357 * sin(t), 0.004)
                for t in span(0, 2 * pi, 24)
            ],
            0.0046,
        )
        line(
            m,
            head(center, 0.51, 0.002),
            head(center, 0.51, 0.008),
            0.024 if center > 0.8 else 0.012,
            14,
        )
    surface("Lens", lambda u, v: head(u, v, 0.01), 15, 4)
    for u in [0, 0.707, 1]:
        tube("Bumper", [head(u, v, 0.01) for v in span(0, 1, 8)], 0.004)
    for v in [0, 1]:
        tube("Rubber", [head(u, v, 0.01) for u in span(0, 1, 14)], 0.005)
    grid(
        choose("Lamp", "Amber"),
        [
            [
                head(1, v),
                side(s, nose - 0.026, head(1, v)[2], 0.009),
                side(s, nose - 0.138 + 0.056 * v * v, 0.554 + v * 0.097, 0.005),
            ]
            for v in span(0, 1, 12)
        ],
    )

    # Upper grille and model-specific bars
    def vent(u, v, d=0):
        return fascia(
            s,
            u * choose(0.402 + 0.114 * v, 0.381 + 0.032 * v),
            mix(0.232, choose(0.92, 0.712), v),
            d + 0.016,
        )

    surface("Dark", lambda u, v: vent(u, v), 14, 5)
    for v in choose([0, 0.36, 0.71, 1], [0, 1]):
        tube(
            choose("Chrome", "Paint"),
            [vent(u, v, 0.009) for u in span(0, 1, 13)],
            choose(0.009, 0.006),
        )
    tube(choose("Chrome", "Bumper"), [vent(1, v, 0.005) for v in span(0, 1, 7)], 0.007)
    if carina:
        tube("Rubber", [lid(s * 0.965, y) for y in span(cowl, nose, 18)], 0.002)
tube(
    "Chrome",
    [
        (0.052 * cos(t), nose + 0.052, choose(0.642, 0.61) + 0.023 * sin(t))
        for t in span(0, 2 * pi, 30)
    ],
    0.004,
)
if carina:
    tube(
        "Chrome",
        [(0.012 * cos(t), nose + 0.054, 0.642 + 0.022 * sin(t)) for t in span(0, 2 * pi, 25)],
        0.003,
    )


# Boot or third door
def endcap(x, z, d=0):
    return x, -tail - d - 0.014 * (1 - x * x), z


for s in [-1, 1]:
    grid(
        "Paint",
        [
            [
                lid(s * u, -tail),
                endcap(s * u * outer(-tail, 0.782), 0.782),
                endcap(s * u * outer(-tail, 0.50), 0.50),
            ]
            for u in span(0, 1, 24)
        ],
    )
    grid(
        "Paint",
        [
            [
                endcap(s * mix(outer(-tail, 0.782), edge(-tail), t), mix(0.782, belt(-tail), t)),
                side(s, -tail, mix(0.782, belt(-tail), t)),
            ]
            for t in span(0, 1, 18)
        ],
    )
    grid(
        "Paint",
        [[endcap(s * outer(-tail, 0.782), z), side(s, -tail, z)] for z in span(0.50, 0.782, 15)],
    )

    def taillight(u, v, d=0):
        x = mix(choose(0.354 + 0.053 * v, 0.456), 0.766 - 0.035 * (1 - v) ** 3 - 0.014 * v**4, u)
        return endcap(s * x, choose(0.624, 0.593) + choose(0.207, 0.22) * v - 0.015 * u, d + 0.017)

    for z1, z2, m in [
        (0, 0.082, choose("Red", "Bumper")),
        (0.082, 0.449, "Lamp"),
        (0.449, 1, "Red"),
    ]:
        surface(m, lambda u, v: taillight(u, mix(z1, z2, v)), 14, 4)
    if carina:
        surface("Amber", lambda u, v: taillight(0.40 + 0.23 * u, 0.104 + 0.32 * v, 0.003), 6, 3)
    for u in [0, 1]:
        tube("Dark", [taillight(u, v, 0.005) for v in span(0, 1, 9)], 0.006)
    for v in [0, 0.449, 1]:
        tube("Rubber", [taillight(u, v, 0.004) for u in span(0, 1, 14)], 0.004)
    for k in range(5):
        tube("Red", [taillight(u, 0.51 + 0.097 * k, 0.004) for u in span(0, 1, 10)], 0.002)
    for m, z1, z2 in [("Red", 0, 0.082), ("Lamp", 0.082, 0.449), ("Red", 0.449, 1)]:

        def wrapped(v):
            p = taillight(1, v)
            z = p[2]
            return [
                p,
                side(s, -tail + 0.014, z, 0.019),
                side(s, -tail + 0.056, z, 0.012),
                side(
                    s, -tail + choose(0.238, 0.216) - choose(0.084, 0.02) * (1 - v) ** 2, z, 0.005
                ),
            ]

        grid(m, [wrapped(v) for v in span(z1, z2, 6)])
    tube(
        "Dark",
        [
            endcap(s * 0.503, 0.557, 0.006),
            endcap(s * 0.528, 0.623, 0.006),
            endcap(s * 0.587, 0.85, 0.006),
            endcap(s * 0.601, belt(-tail), 0.002),
        ],
        0.004,
    )
    if carina:
        box("Chrome", endcap(s * 0.491, 0.584, 0.01), (0.148, 0.013, 0.024), 0.003)
if carina:
    box("Shadow", endcap(0, 0.745, 0.012), (0.479, 0.04, 0.235), 0.018)
    box("Plate", endcap(0, 0.738, 0.036), (0.333, 0.014, 0.166), 0.005)
    box("Paint", endcap(0, 0.858, 0.037), (0.394, 0.049, 0.043), 0.011)
    tube(
        "Chrome",
        [endcap(0.043 * cos(t), 0.913 + 0.021 * sin(t), 0.015) for t in span(0, 2 * pi, 20)],
        0.004,
    )
else:
    box("Red", endcap(0, 0.701, 0.013), (0.926, 0.043, 0.208), 0.013)
    for h in [0.624, 0.752, 0.806]:
        box("Bumper", endcap(0, h, 0.037), (0.912, 0.009, 0.009))
    box("Rubber", endcap(0, 0.731, 0.046), (0.134, 0.021, 0.033), 0.009)
    box("Bumper", endcap(0, 0.856, 0.014), (0.371, 0.024, 0.021), 0.007)
for x in choose([-0.493], [-0.424, -0.487]):
    line("Silver", (x, -tail + 0.18, 0.163), (x, -tail - 0.126, 0.141), 0.029, 20)
    line("Dark", (x, -tail - 0.126, 0.141), (x, -tail - 0.127, 0.141), 0.024, 20)
# Right-hand-drive dashboard, seats, parcel shelf and padded door linings.
mesh.group = "Interior"
box("Dark", (0, -0.213, 0.26), (1.19, 2.77, 0.111), 0.046)
box("Shadow", (0, cowl - 0.202, 0.763), (1.402, 0.459, 0.189), 0.043)
box("Bumper", (0.359, cowl - 0.372, 0.855), (0.429, 0.252, 0.146), 0.047)
box("Shadow", (0, 0.154, 0.426), (0.24, 0.81, 0.19), 0.044)
line("Rubber", (0, 0.288, 0.47), (0, 0.243, 0.677), 0.021)
box("Rubber", (0, 0.242, 0.676), (0.057, 0.071, 0.061), 0.019)
box("Shadow", (0, deck + 0.273, 0.854), (1.372, 0.69, 0.113), 0.031)
box("Cloth", (0, -0.997, 0.703), (1.387, 0.225, 0.549), 0.066, (14, 0, 0))
for s in [-1, 1]:
    box("Cloth", (s * 0.344, 0.072, 0.476), (0.489, 0.504, 0.156), 0.046)
    box("Cloth", (s * 0.344, -0.169, 0.733), (0.462, 0.17, 0.582), 0.046, (14, 0, 0))
    for k in [-1, 1]:
        box(
            "Shadow",
            (s * 0.344 + k * 0.193, -0.111, 0.724),
            (0.104, 0.173, 0.522),
            0.036,
            (14, 0, 0),
        )
        line(
            "Silver",
            (s * 0.344 + k * 0.068, -0.226, 0.968),
            (s * 0.344 + k * 0.068, -0.268, 1.076),
            0.009,
        )
    box("Cloth", (s * 0.344, -0.268, 1.089), (0.27, 0.151, 0.183), 0.045)
    box("Cloth", (s * 0.406, -1.082, 1.001), (0.269, 0.159, 0.178), 0.043)
    mesh.group = "Doors"
    y = choose(-1.039, post)
    box("Shadow", (s * 0.739, (y + doorfront) / 2, 0.593), (0.065, doorfront - y, 0.495), 0.026)
    mesh.group = "Interior"
tube(
    "Rubber",
    [
        (0.35 + 0.175 * cos(t), 0.288 - 0.073 * sin(t), 0.853 + 0.154 * sin(t))
        for t in span(0, 2 * pi, 32)
    ],
    0.018,
)
line("Shadow", (0.35, cowl - 0.29, 0.698), (0.35, 0.287, 0.853), 0.053)
for x in [0.193, 0.507]:
    line("Rubber", (0.35, 0.289, 0.855), (x, 0.294, 0.851), 0.022)
box("Bumper", (0.35, 0.272, 0.851), (0.163, 0.051, 0.098), 0.023)
box("Bumper", (0, roof_f + 0.108, 1.285), (0.223, 0.054, 0.072), 0.014)
line("Rubber", (0, roof_f + 0.103, 1.279), (0, roof_f + 0.067, 1.366), 0.015)
mesh.sculta()
# Wheel geometry is local to the spinning axle. Each side shares front and rear meshes.
for s in [-1, 1]:
    mesh.group = "Wheel_R" if s > 0 else "Wheel_L"

    def point(x, r, t):
        return s * x, r * cos(t), r * sin(t)

    def lathe(m, points, n=64):
        grid(m, [[point(x, r, t) for x, r in points] for t in span(0, 2 * pi, n)])

    r = radius
    rim = choose(0.185, 0.174)
    lathe(
        "Rubber",
        [
            (-0.086, rim),
            (-0.097, r - 0.083),
            (-0.092, r - 0.032),
            (-0.083, r - 0.012),
            (-0.068, r - 0.001),
            (-0.053, r),
            (-0.036, r),
            (-0.033, r - 0.006),
            (-0.029, r),
            (0.028, r),
            (0.032, r - 0.006),
            (0.036, r),
            (0.055, r),
            (0.071, r - 0.002),
            (0.084, r - 0.012),
            (0.093, r - 0.031),
            (0.096, r - 0.068),
            (0.09, rim),
            (-0.086, rim),
        ],
    )
    for y in [rim + 0.011, rim + 0.019, r - 0.046]:
        lathe("Rubber", [(0.093, y - 0.001), (0.096, y), (0.093, y + 0.002)])
    lathe("Dark", [(-0.079, 0), (-0.079, rim), (0.09, rim), (0.089, 0)])
    lathe(
        "Silver",
        [
            (0.086, rim),
            (0.097, rim + 0.004),
            (0.102, rim - 0.005),
            (0.102, rim - 0.022),
            (0.109, rim - 0.076),
            (0.116, 0.055),
            (0.114, 0),
        ],
    )
    lathe("Chrome", [(0.115, 0.039), (0.12, 0.042), (0.119, 0.046), (0.114, 0.047)])
    slots = choose(6, 10)
    for i in range(slots):
        t = 2 * pi * i / slots
        points = [
            point(x, rim - d, t + k * 2 * pi / slots)
            for x, d, k in [
                (0.107, 0.014, -0.19),
                (0.107, 0.019, -0.247),
                (0.111, 0.042, -0.193),
                (0.113, 0.066, -0.075),
                (0.113, 0.069, 0.061),
                (0.108, 0.047, 0.227),
                (0.107, 0.018, 0.253),
                (0.106, 0.014, 0.19),
            ]
        ]
        fan("Dark", points)
        tube("Silver", points + points[:1], 0.0035, 6)
    for i in range(60):
        a = i * 2 * pi / 60
        for k in [-1, 1]:
            quad(
                "Dark",
                point(k * 0.04, r + 0.0003, a),
                point(k * 0.068, r - 0.001, a + 0.047),
                point(k * 0.068, r - 0.001, a + 0.061),
                point(k * 0.04, r + 0.0003, a + 0.014),
            )
# Soften the transitions around both ends of the vehicle, including the lenses.
for key, faces in mesh.parts.items():
    if key[0] != "Body":
        continue
    points = np.asarray(faces, dtype=float)
    x, y, z = points.transpose(2, 0, 1)
    reach = np.where(y > 0, nose, tail)
    weight = np.clip((np.abs(y) - reach + 0.32) / 0.32, 0, 1)
    y -= np.sign(y) * weight * choose(0.096, 0.059) * (np.abs(x) / 0.83) ** 3
    mesh.parts[key] = points
mesh.save(model + ".glb", front, rear, choose(0.73, 0.704), radius)
