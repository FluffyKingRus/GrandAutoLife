import numpy as np
from math import sqrt, cos, sin, pi, exp
from mesh import box, grid, line, surface, tube, quad, fan, sculta, save
import mesh


def lerp(a, b, t):
    return a + (b - a) * t


def width(y):
    return 0.819 - 0.009 * (y / 2) ** 2 - 0.05 * (max(abs(y) - 1.62, 0) / 0.34) ** 2


def belt(y):
    return 0.882 - 0.041 * y - 0.099 * max(0, y - 0.82)


def flank(y, z):
    return width(y) + np.interp(
        z,
        [0.176, 0.214, 0.29, 0.315, 0.64, 0.65, 0.66, 0.8, 0.97],
        [-0.062, -0.037, -0.024, -0.016, 0, 0, -0.004, -0.016, -0.048],
    )


def shoulder(y):
    return flank(y, belt(y))


def edge(y):
    return shoulder(y) - 0.048


def crown(x):
    return 0.032 * (1 - x * x)


axles = (-1.225, 1.235)


def lip(y):
    return max(
        [0.176]
        + [0.282 + sqrt(max(0, 0.334**2 - (y - a) ** 2)) for a in axles if abs(y - a) <= 0.33401]
    )


ys = [-1.955, -1.933, -1.89, -1.83, -1.77, -1.7, -1.63, 1.63, 1.7, 1.77, 1.83, 1.89, 1.93, 1.96]
ys += list(np.linspace(-0.89, 0.9, 18))
for a in axles:
    ys.extend(a + 0.334 * cos(t) for t in np.linspace(0, pi, 29))
ys = sorted(ys + [-1.064, 0.786, -0.875])
for s in [-1, 1]:

    def side(y, z, d=0):
        return (s * (flank(y, z) + d), y, z)

    def section(y):
        h = max(lip(y), 0.302 if abs(y) > 1.56 else 0.176)
        b = belt(y)
        return [side(y, max(z, h)) for z in [0.176, 0.214, 0.29, 0.315, 0.64, 0.65, 0.66]] + [
            side(y, b - 0.045),
            side(y, b - 0.018, -0.003),
            side(y, b - 0.004, -0.011),
            (s * (shoulder(y) - 0.024), y, b + 0.004),
            (s * edge(y), y, b + 0.006),
        ]

    for a, b in zip(ys, ys[1:]):
        l, r = section(a), section(b)
        for j in range(len(l) - 1):
            mesh.group = "Doors" if -1.064 < (a + b) / 2 < 0.786 and j > 0 else "Body"
            quad("Paint", l[j], l[j + 1], r[j + 1], r[j])
    mesh.group = "Body"
    box("Shadow", (s * 0.68, -0.06, 0.22), (0.109, 1.636, 0.097), 0.018)
    box("Paint", (s * 0.728, -0.214, 0.56), (0.048, 0.078, 0.708), 0.01)
    box("Bumper", (s * 0.75, -0.216, 0.561), (0.022, 0.058, 0.69), 0.006)
    for a in axles:
        rings = []
        for t in np.linspace(pi, 0, 33):
            row = []
            for r, d in [
                (0.33, -0.105),
                (0.33, 0.004),
                (0.335, 0.012),
                (0.345, 0.013),
                (0.361, 0.002),
                (0.367, -0.004),
            ]:
                y = a + r * cos(t)
                z = 0.282 + r * sin(t)
                row.append(side(y, z, d))
            rings.append(row)
        grid("Paint", rings)
        fan(
            "Dark",
            [(s * 0.52, row[0][1], row[0][2]) for row in rings]
            + [(s * 0.52, a + 0.33, 0.176), (s * 0.52, a - 0.33, 0.176)],
        )
        grid("Dark", [[row[0], (s * 0.52, row[0][1], row[0][2])] for row in rings])
        for sign in (-1, 1):
            y = a + sign * 0.334
            quad(
                "Paint",
                side(y, 0.177),
                side(y, 0.282),
                side(y + sign * 0.009, 0.285),
                side(y + sign * 0.009, 0.177),
            )
        box("Rubber", (s * 0.701, a - 0.351, 0.19), (0.201, 0.022, 0.224), 0.006, (-8, 0, 0))
    for y0, y1 in [(-1.95, -1.563), (-0.888, 0.898), (1.57, 1.942)]:
        grid(
            "Paint",
            [
                [
                    side(y, 0.31 if abs(y) > 1.56 else 0.176),
                    (s * 0.515, y, 0.31 if abs(y) > 1.56 else 0.176),
                ]
                for y in np.linspace(y0, y1, 13)
            ],
        )
    mesh.group = "Doors"
    for y in [0.786, -0.206, -1.127]:
        path = [
            side(y, z, 0.002) for z in np.linspace(0.648 if y < -1 else 0.221, belt(y) - 0.013, 19)
        ]
        if y < -1:
            path = [
                side(-0.948, 0.536, 0.003),
                side(-0.966, 0.565, 0.003),
                side(-1.013, 0.607, 0.003),
                side(-1.102, 0.639, 0.003),
            ] + path
        tube("Dark", path, 0.0047)
    for a, b in [(-1.942, -1.064), (-1.064, 0.786), (0.786, 1.94)]:
        mesh.group = "Doors" if a == -1.064 else "Body"
        tube("Dark", [side(y, 0.65, 0.001) for y in np.linspace(a, b, 24)], 0.0026)
        for z in [0.008, 0.016]:
            tube(
                "Pin",
                [
                    side(y, belt(y) - z - 0.048, 0.003)
                    for y in np.linspace(max(a, -1.835), min(b, 1.91), 24)
                ],
                0.0016,
                5,
            )
    mesh.group = "Doors"
    tube("Dark", [side(y, 0.271, 0.001) for y in np.linspace(-0.875, 0.786, 30)], 0.0026)
    for y in [-0.065, -0.925]:
        z = belt(y) - 0.133
        box("Rubber", side(y, z, 0.005), (0.017, 0.072, 0.077), 0.007, (0, -s * 6, 0))
        box("Bumper", side(y, z, 0.021), (0.028, 0.178, 0.026), 0.009, (-2, 0, 0))
        line("Chrome", side(y - 0.025, z - 0.056), side(y - 0.025, z - 0.056, 0.01), 0.01)
    mesh.group = "Body"
    box("Amber", side(0.935, 0.711, 0.006), (0.021, 0.097, 0.045), 0.009)
    box("Bumper", side(0.828, 0.378, 0.008), (0.023, 0.125, 0.061), 0.006)
    for i in range(4):
        box("Rubber", side(0.83, 0.36 + i * 0.011, 0.021), (0.005, 0.115, 0.004))


# bonnet with crown, stamping and rim
def top(x, y):
    return (
        x * edge(y),
        y,
        belt(y) + 0.006 + crown(x) + 0.008 * exp(-(((abs(x) - 0.54) / 0.075) ** 2)),
    )


surface("Paint", lambda u, v: top(2 * u - 1, lerp(0.798, 1.96, v)), 32, 12)
for s in [-1, 1]:
    tube("Dark", [top(s * 0.982, y) for y in np.linspace(0.823, 1.957, 22)], 0.004)
tube("Dark", [top(x, 0.839) for x in np.linspace(-1, 1, 29)], 0.005)
# trapezoidal headlamps recessed between grille and fender
for s in [-1, 1]:

    def front(u, v, offset=0):
        return (
            s * lerp(0.296 + 0.048 * v, 0.761 - 0.022 * v, u),
            1.987 - 0.032 * v - 0.019 * u + offset,
            0.509 + (0.207 - 0.021 * u) * v,
        )

    for m, l, r in [("Lamp", 0, 0.812), ("Amber", 0.812, 1)]:
        surface(m, lambda u, v: front(lerp(l, r, u), v), 8, 4)
        for u in np.linspace(l, r, 26 if l == 0 else 10):
            line(
                "Chrome" if l == 0 else "Amber",
                front(u, 0.03, 0.002),
                front(u, 0.97, 0.002),
                0.0014,
                5,
            )
        if l == 0:
            for cx, rx, rz in [(0.276, 0.204, 0.378), (0.638, 0.13, 0.326)]:
                for scale in [0.83, 1.0]:
                    tube(
                        "Chrome",
                        [
                            front(cx + rx * scale * cos(t), 0.51 + rz * scale * sin(t), 0.0035)
                            for t in np.linspace(0, 2 * pi, 25)
                        ],
                        0.0019,
                        5,
                    )
                line("Silver", front(cx, 0.51, 0.002), front(cx, 0.51, 0.007), 0.021, 12)
        surface("Lens", lambda u, v: front(lerp(l, r, u), v, 0.005), 5, 2)
    for u in [0, 0.812, 1]:
        line("Rubber", front(u, 0, 0.005), front(u, 1, 0.005), 0.006)
    for v in [0, 1]:
        line("Rubber", front(0, v, 0.004), front(1, v, 0.004), 0.006)
    grid("Paint", [[front(u, 1), top(s * lerp(0.475, 1, u), 1.96)] for u in np.linspace(0, 1, 17)])
    grid(
        "Paint",
        [[front(1, v), side(1.96, lerp(0.509, belt(1.96), v))] for v in np.linspace(0, 1, 9)],
    )
grid("Paint", [[top(x, 1.96), (x * 0.728, 1.939, 0.708)] for x in np.linspace(-0.475, 0.475, 17)])
box("Dark", (0, 1.94, 0.604), (0.627, 0.048, 0.207), 0.008)
for z in [0.522, 0.585, 0.65]:
    box("Paint", (0, 1.992 - (z - 0.51) * 0.17, z), (0.596 + (z - 0.5) * 0.49, 0.033, 0.025), 0.006)
box("Chrome", (0, 2.006, 0.59), (0.048, 0.014, 0.078), 0.006)
box("Dark", (0, 2.014, 0.59), (0.038, 0.004, 0.064))
tube(
    "Chrome",
    [(-0.01, 2.018, 0.57), (0.012, 2.018, 0.578), (-0.007, 2.018, 0.608), (0.01, 2.018, 0.611)],
    0.0028,
)
# wraparound bumpers
for s in [-1, 1]:
    end = 1.99 if s > 0 else 2.003
    low = 0.301 if s > 0 else 0.328
    high = 0.507 if s > 0 else 0.522
    path = [
        (-0.83, 1.565),
        (-0.83, 1.83),
        (-0.822, end - 0.064),
        (-0.806, end - 0.034),
        (-0.771, end - 0.011),
        (-0.714, end),
        (-0.48, end + 0.012),
        (0, end + 0.017),
        (0.48, end + 0.012),
        (0.714, end),
        (0.771, end - 0.011),
        (0.806, end - 0.034),
        (0.822, end - 0.064),
        (0.83, 1.83),
        (0.83, 1.565),
    ]

    def rim(x, y, d, z):
        return (x * (1 - d), s * (y - d * min(1, max(0, (y - 1.565) * 3))), z)

    grid(
        "Bumper",
        [
            [
                rim(x, y, d, z)
                for d, z in [
                    (0.121, low + 0.006),
                    (0.024, low),
                    (0.008, low + 0.008),
                    (0.002, low + 0.035),
                    (0, high - 0.036),
                    (0.003, high - 0.012),
                    (0.013, high),
                    (0.106, high),
                ]
            ]
            for x, y in path
        ],
    )
    for k in [-1, 1]:
        box("Bumper", (k * 0.791, s * 1.573, (low + high) / 2), (0.076, 0.03, high - low), 0.009)
        if s > 0:
            box("Rubber", (k * 0.83, 1.755, 0.411), (0.018, 0.19, 0.075), 0.007)
            box("Amber", (k * 0.842, 1.755, 0.411), (0.01, 0.147, 0.05), 0.004)
    grid(
        "Rubber",
        [
            [rim(x, y, 0.031, low), rim(x, y, 0.086, 0.173), rim(x, y, 0.175, 0.174)]
            for x, y in path
        ],
    )
box("Bumper", (0, 2.016, 0.388), (0.584, 0.064, 0.186), 0.012)
box("Plate", (0, 2.055, 0.389), (0.327, 0.013, 0.161), 0.006)
for x in [-0.13, 0.13]:
    line("Dark", (x, 2.06, 0.448), (x, 2.066, 0.448), 0.005)


# greenhouse
def roof(y):
    return 1.389 - 0.029 * ((y + 0.615) / 0.814) ** 2


def pillar(y, t, s, d=0):
    return (
        s * (lerp(shoulder(y) - 0.028, 0.621, t) + 0.013 * sin(t * pi) + d),
        y,
        lerp(belt(y) + 0.002, roof(y), t),
    )


def y_at(t, f):
    return lerp(0.807, 0.126, t) if f == 1 else lerp(-1.886, -1.364, t)


for s in [-1, 1]:

    def window(t, y, d=0):
        return pillar(y, t, s, d)

    def band(a, b, m, d=0):
        surface(m, lambda u, t: window(t, lerp(lerp(*a, t), lerp(*b, t), u), d), 3, 10)

    band((0.807, 0.126), (0.717, 0.063), "Paint")
    band((-0.187, -0.215), (-0.261, -0.289), "Paint")
    band((-1.034, -1.007), (-1.094, -1.067), "Paint")
    band((-1.711, -1.303), (-1.886, -1.364), "Paint")
    for a, b in [
        ((0.717, 0.063), (-0.187, -0.215)),
        ((-0.261, -0.289), (-1.034, -1.007)),
        ((-1.094, -1.067), (-1.711, -1.303)),
    ]:
        mesh.group = "Doors" if a[0] > -1 else "Body"

        def pane(u, t, d=0):
            return window(t, lerp(lerp(*a, t), lerp(*b, t), u), d)

        for bottom, stop, mat in [
            (0, 0.061, "Paint"),
            (0.061, 0.108, "Rubber"),
            (0.902, 0.95, "Rubber"),
            (0.95, 1, "Paint"),
            (0.108, 0.902, "Glass"),
        ]:
            surface(
                mat,
                lambda u, v: pane(u, lerp(bottom, stop, v), -0.008 if mat == "Glass" else 0),
                6,
                9,
            )
        if a[0] < -1:
            fan("Paint", [pane(0.86, 0.06, 0.008), pane(1, 0.06, 0.008), pane(1, 0.28, 0.008)])
            tube(
                "Rubber",
                [pane(0.85, 0.08, 0.012), pane(0.94, 0.15, 0.012), pane(1, 0.28, 0.012)],
                0.011,
            )
        for u in [0, 1]:
            tube("Rubber", [pane(u, t) for t in np.linspace(0.075, 0.935, 12)], 0.018)
        for t in [0.082, 0.924]:
            tube("Rubber", [pane(u, t) for u in np.linspace(0, 1, 6)], 0.012)
    tube("Paint", [window(0.996, y, 0.005) for y in np.linspace(-1.38, 0.14, 24)], 0.013)
    tube("Rubber", [window(0.982, y, 0.013) for y in np.linspace(-1.38, 0.14, 24)], 0.006)
    for y, t in [(-0.225, -0.252), (-1.08, -1.047)]:
        tube("Dark", [window(v, lerp(y, t, v), 0.001) for v in np.linspace(0, 1, 11)], 0.004)
    mesh.group = "Doors"
    fan(
        "Rubber",
        [window(0.075, 0.713, 0.008), window(0.075, 0.48, 0.008), window(0.386, 0.503, 0.008)],
    )
    box("Rubber", (s * 0.789, 0.558, 0.944), (0.144, 0.086, 0.055), 0.012)
    box("Bumper", (s * 0.879, 0.55, 0.984), (0.195, 0.109, 0.119), 0.022, (0, 0, s * 13))
    box("Chrome", (s * 0.889, 0.498, 0.986), (0.162, 0.01, 0.084), 0.004, (0, 0, s * 13))
    mesh.group = "Body"
surface(
    "Paint",
    lambda u, v: (
        (2 * u - 1) * 0.625,
        lerp(-1.364, 0.126, v),
        roof(lerp(-1.364, 0.126, v)) + 0.019 * (1 - (2 * u - 1) ** 2),
    ),
    24,
    18,
)
for f in [1, -1]:

    def screen(x, t, d=0):
        y = y_at(t, f)
        w, _, z = pillar(y, t, 1)
        return (
            x * w,
            y + f * (0.051 * (1 - x * x) * sin(pi * t) + d),
            z + lerp(0.039, 0.019, t) * (1 - x * x),
        )

    for l, r in [(-1, -0.923), (0.923, 1)]:
        surface("Paint", lambda u, t: screen(lerp(l, r, u), t), 3, 14)
    for l, r in [(0, 0.076), (0.945, 1)]:
        surface("Paint", lambda u, t: screen(2 * u - 1, lerp(l, r, t)), 26, 3)
    surface("Glass", lambda u, t: screen((2 * u - 1) * 0.924, lerp(0.074, 0.95, t)), 24, 14)
    for x in [-0.921, 0.921]:
        tube("Rubber", [screen(x, t) for t in np.linspace(0.071, 0.951, 18)], 0.017)
    for t in [0.078, 0.947]:
        tube("Rubber", [screen(x, t) for x in np.linspace(-0.926, 0.926, 26)], 0.016)
    for x in ([-0.47, 0.385] if f == 1 else [0]):
        tube(
            "Bumper",
            [
                screen(x, 0.056, 0.018),
                screen(x - 0.025, 0.115, 0.031),
                screen(x + 0.204, 0.154, 0.023),
            ],
            0.009,
        )
        tube(
            "Rubber", [screen(i, 0.154, 0.023) for i in np.linspace(x - 0.168, x + 0.53, 15)], 0.009
        )
    if f == 1:
        grid("Paint", [[screen(x, 0), top(x, 0.817)] for x in np.linspace(-1, 1, 31)])
    else:
        grid(
            "Paint",
            [
                [screen(x, 0), (x * 0.765, -1.956, 0.881), (x * 0.768, -1.965, 0.715)]
                for x in np.linspace(-1, 1, 25)
            ],
        )
for s in [-1, 1]:
    fan(
        "Paint",
        [
            pillar(-1.886, 0, s),
            (s * edge(-1.886), -1.886, belt(-1.886) + 0.006),
            (s * edge(-1.955), -1.955, belt(-1.955) + 0.006),
            (s * 0.716, -1.955, 0.961),
        ],
    )
    grid(
        "Paint",
        [
            [pillar(-1.886, 0, s), (0.765 * s, -1.956, 0.881), (0.768 * s, -1.965, 0.715)],
            [(0.716 * s, -1.955, 0.961), (0.746 * s, -1.955, 0.881), (0.77 * s, -1.955, 0.715)],
        ],
    )
    tube(
        "Dark",
        [(s * 0.695, -1.969, 0.714), (s * 0.692, -1.961, 0.886), (s * 0.679, -1.892, 0.966)],
        0.005,
    )
    box("Rubber", (s * 0.51, -1.967, 0.614), (0.53, 0.043, 0.19), 0.008)
    for i in range(4):
        x = s * (0.314 + i * 0.131)
        box("Red", (x, -1.992, 0.654), (0.129, 0.018, 0.089), 0.004)
        box(["Red", "Lamp", "Lamp", "Red"][i], (x, -1.992, 0.565), (0.129, 0.018, 0.082), 0.004)
    for i in range(6):
        box("Red", (s * 0.51, -2.002, 0.624 + 0.013 * i), (0.51, 0.004, 0.003))
    box("Chrome", (s * 0.518, -1.968, 0.783), (0.172, 0.01, 0.028), 0.002)
box("Bumper", (0, -1.973, 0.615), (0.502, 0.036, 0.192), 0.007)
box("Plate", (0, -1.996, 0.615), (0.438, 0.014, 0.116), 0.004)
line("Chrome", (0, -1.961, 0.812), (0, -1.977, 0.812), 0.016)
line("Silver", (0.532, -1.711, 0.169), (0.532, -2.044, 0.143), 0.027, 16)
line("Dark", (0.532, -2.044, 0.143), (0.532, -2.046, 0.143), 0.023, 16)
# cockpit
box("Dark", (0, 0, 0.26), (1.05, 3.54, 0.15), 0.03)
box("Shadow", (0, 0.618, 0.769), (1.42, 0.373, 0.188), 0.043)
box("Rubber", (-0.354, 0.477, 0.851), (0.414, 0.242, 0.134), 0.039)
box("Shadow", (0, -1.51, 0.827), (1.356, 0.641, 0.076), 0.014)
box("Cloth", (0, -0.965, 0.677), (1.32, 0.217, 0.561), 0.059, (13, 0, 0))
for s in [-1, 1]:
    box("Cloth", (s * 0.352, 0.061, 0.469), (0.488, 0.485, 0.146), 0.047)
    box("Cloth", (s * 0.352, -0.183, 0.745), (0.475, 0.158, 0.57), 0.048, (13, 0, 0))
    box("Shadow", (s * 0.352, -0.273, 1.103), (0.271, 0.137, 0.188), 0.04)
    for x in [-0.077, 0.077]:
        line("Chrome", (s * 0.352 + x, -0.23, 0.964), (s * 0.352 + x, -0.272, 1.079), 0.009)
tube(
    "Rubber",
    [
        (-0.35 + 0.175 * cos(t), 0.288 - 0.073 * sin(t), 0.857 + 0.154 * sin(t))
        for t in np.linspace(0, 2 * pi, 32)
    ],
    0.019,
)
line("Bumper", (-0.35, 0.449, 0.771), (-0.35, 0.29, 0.855), 0.045)
for x in [-0.504, -0.196]:
    line("Rubber", (-0.35, 0.29, 0.855), (x, 0.294, 0.851), 0.018)
line("Rubber", (-0.35, 0.29, 0.855), (-0.35, 0.359, 0.711), 0.017)
box("Bumper", (0, 0.255, 1.272), (0.225, 0.053, 0.074), 0.012)
sculta()
mesh.group = "Interior"

for s in [-1, 1]:
    for a, b in [(-1.80, -1.064), (-1.064, 0.786)]:
        mesh.group = "Doors" if a == -1.064 else "Interior"
        quad(
            "Shadow",
            (s * 0.728, a, belt(a) - 0.038),
            (s * 0.728, b, belt(b) - 0.038),
            (s * 0.728, b, 0.34),
            (s * 0.728, a, 0.34),
        )
mesh.group = "Interior"
quad(
    "Shadow", (-0.72, -1.84, 0.336), (0.72, -1.84, 0.336), (0.72, 0.81, 0.336), (-0.72, 0.81, 0.336)
)
# turned tyre sidewall, cap and cooling slots
quad(
    "Dark", (-0.52, -1.861, 0.174), (0.52, -1.861, 0.174), (0.52, 1.84, 0.174), (-0.52, 1.84, 0.174)
)
for s in [-1, 1]:
    mesh.group = "Wheel_R" if s == 1 else "Wheel_L"

    def polar(x, r, a):
        return (s * x, r * cos(a), r * sin(a))

    def lathe(m, profile, n=56):
        grid(m, [[polar(x, r, a) for x, r in profile] for a in np.linspace(0, 2 * pi, n + 1)])

    lathe(
        "Rubber",
        [
            (-0.074, 0.159),
            (-0.089, 0.21),
            (-0.088, 0.246),
            (-0.08, 0.268),
            (-0.064, 0.281),
            (-0.055, 0.283),
            (-0.036, 0.283),
            (-0.033, 0.277),
            (-0.029, 0.283),
            (-0.006, 0.283),
            (-0.003, 0.277),
            (0.001, 0.283),
            (0.028, 0.283),
            (0.032, 0.277),
            (0.036, 0.283),
            (0.057, 0.283),
            (0.072, 0.278),
            (0.083, 0.267),
            (0.089, 0.243),
            (0.091, 0.221),
            (0.088, 0.199),
            (0.084, 0.177),
            (0.077, 0.16),
            (-0.074, 0.159),
        ],
    )
    for r in [0.195, 0.201, 0.246]:
        lathe("Rubber", [(0.088, r - 0.002), (0.092, r), (0.088, r + 0.002)])
    lathe("Dark", [(-0.074, 0), (-0.074, 0.171), (0.086, 0.177), (0.088, 0)])
    lathe(
        "Silver",
        [
            (0.085, 0.17),
            (0.093, 0.173),
            (0.1, 0.164),
            (0.104, 0.149),
            (0.111, 0.117),
            (0.113, 0.058),
            (0.115, 0),
        ],
    )
    for i in range(14):
        a = i * 2 * pi / 14
        hole = [
            polar(0.112 if r < 0.13 else 0.106, r, a + k)
            for r, k in [
                (0.119, -0.07),
                (0.124, -0.1),
                (0.15, -0.093),
                (0.156, -0.065),
                (0.156, 0.065),
                (0.15, 0.093),
                (0.124, 0.1),
                (0.119, 0.07),
            ]
        ]
        fan("Dark", hole)
        tube("Silver", hole + hole[:1], 0.0018, 5)
    for i in range(4):
        a = i * pi / 2
        line("Dark", polar(0.111, 0.051, a), polar(0.116, 0.051, a), 0.014, 12)
        line("Chrome", polar(0.116, 0.051, a), polar(0.12, 0.051, a), 0.009, 6)
    for i in range(60):
        a = i * 2 * pi / 60
        for k in [-1, 1]:
            quad(
                "Dark",
                polar(k * 0.04, 0.2835, a),
                polar(k * 0.064, 0.2818, a + 0.044),
                polar(k * 0.064, 0.2818, a + 0.06),
                polar(k * 0.04, 0.2835, a + 0.016),
            )

save()
