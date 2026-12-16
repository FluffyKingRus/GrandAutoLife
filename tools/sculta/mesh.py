import numpy as np, struct, json, subprocess
from math import cos, sin, pi
from pathlib import Path
from collections import defaultdict

palette = {
    "Paint": ("542740", 0.38, 0.22),
    "Bumper": ("29292b", 0.05, 0.57),
    "Rubber": ("161618", 0, 0.66),
    "Dark": ("090a0d", 0, 0.55),
    "Glass": ("526577", 0.1, 0.14, 0.29),
    "Silver": ("c3c6c8", 0.54, 0.29),
    "Chrome": ("e4e6e9", 0.86, 0.19),
    "Lamp": ("ded9c1", 0.46, 0.22),
    "Lens": ("def3ff", 0.1, 0.12, 0.22),
    "Amber": ("ee7306", 0.21, 0.23),
    "Red": ("b3131e", 0.24, 0.19),
    "Plate": ("e2e4e5", 0.06, 0.4),
    "Cloth": ("393b42", 0, 0.88),
    "Shadow": ("272830", 0, 0.8),
    "Pin": ("a89993", 0.4, 0.36),
}
materials = list(palette)
parts = defaultdict(list)
group = "Body"


def tri(m, a, b, c):
    parts[group, m].append((a, b, c))


def quad(m, a, b, c, d):
    tri(m, a, b, c)
    tri(m, a, c, d)


def grid(m, rings):
    for a, b in zip(rings, rings[1:]):
        for i in range(len(a) - 1):
            quad(m, a[i], a[i + 1], b[i + 1], b[i])


def surface(m, f, n, k):
    grid(m, [[f(i / n, j / k) for i in range(n + 1)] for j in range(k + 1)])


def fan(m, p):
    cen = np.mean(p, axis=0)
    for a, b in zip(p, p[1:] + p[:1]):
        tri(m, cen, a, b)


def tube(m, points, r, n=7):
    rings = []
    for i, p in enumerate(points):
        t = np.subtract(points[min(i + 1, len(points) - 1)], points[max(i - 1, 0)])
        t = t / np.linalg.norm(t)
        u = (
            np.cross(t, (0, 0, 1) if abs(t[2]) < 0.9 else (0, 1, 0))
            if not i
            else u - np.dot(u, t) * t
        )
        u = u / np.linalg.norm(u)
        v = np.cross(t, u)
        rings.append([p + r * (u * cos(a) + v * sin(a)) for a in np.linspace(0, 2 * pi, n + 1)])
    grid(m, rings)
    fan(m, rings[0][:-1])
    fan(m, rings[-1][:-1])


def line(m, p, q, r, n=8):
    tube(m, [p, q], r, n)


commands = []
groups = []


def box(m, p, s, bev=0.0, rot=None):
    def fmt(vals):
        return "(" + ",".join(f"{a:.7f}" for a in vals) + ")"

    code = "box" + fmt(s)
    if bev:
        code += f" | bevel(all,{bev},segs=2)"
    if rot:
        code += " | rot" + fmt(rot)
    groups.append(group)
    commands.append(f"{m}_{len(commands)}={code} | move" + fmt(p))


def sculta():
    Path("details.sculta").write_text("\n".join(commands) + "\n")
    exe = next(
        p
        for p in (Path("node_modules/.bin/sculta"), Path("../node_modules/.bin/sculta"))
        if p.exists()
    )
    subprocess.run(
        [str(exe), "eval", "--strict", "--scene", "--out", "details.glb", "details.sculta"],
        check=True,
        stdout=subprocess.DEVNULL,
    )
    b = Path("details.glb").read_bytes()
    k = struct.unpack_from("<I", b, 12)[0]
    doc = json.loads(b[20 : 20 + k])
    buf = b[28 + k :]

    def acc(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        return np.frombuffer(
            buf,
            {5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]],
            a["count"] * (3 if a["type"] == "VEC3" else 1),
            v.get("byteOffset", 0) + a.get("byteOffset", 0),
        )

    for node in doc["nodes"]:
        assert node["extras"]["sculta"]["watertight"]
        p = doc["meshes"][node["mesh"]]["primitives"][0]
        x, y, z, w = node.get("rotation", [0, 0, 0, 1])
        K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
        R = np.eye(3) + 2 * w * K + 2 * K @ K
        v = (
            acc(p["attributes"]["POSITION"]).reshape(-1, 3) * node.get("scale", [1, 1, 1])
        ) @ R.T + node.get("translation", [0, 0, 0])
        parts[groups[int(node["name"].split("_")[1])], node["name"].split("_")[0]].extend(
            (v[:, [0, 2, 1]] * [1, -1, 1])[acc(p["indices"]).reshape(-1, 3)]
        )
    print(len(commands), "Sculta components")


def save(filename="nine.glb", front=1.235, rear=1.225, track=0.7, radius=0.283):
    doc = dict(
        asset=dict(version="2.0", generator="Grand Auto Life / Sculta + parametric surfaces"),
        scene=0,
        scenes=[dict(nodes=[])],
        nodes=[],
        meshes=[],
        materials=[],
        accessors=[],
        bufferViews=[],
    )
    b = bytearray()

    def attr(a, kind):
        b.extend(bytes(-len(b) % 4))
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(b), byteLength=a.nbytes))
        b.extend(a.tobytes())
        d = dict(
            bufferView=len(doc["bufferViews"]) - 1,
            count=len(a),
            type=kind,
            componentType=5126 if kind == "VEC3" else 5125,
        )
        if kind == "VEC3":
            d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        doc["accessors"].append(d)
        return len(doc["accessors"]) - 1

    for m, (c, metal, rough, *alpha) in palette.items():
        color = [(i / 255) ** 2.2 for i in bytes.fromhex(c)] + (alpha or [1])
        d = dict(
            name=m,
            doubleSided=True,
            pbrMetallicRoughness=dict(
                baseColorFactor=color, metallicFactor=metal, roughnessFactor=rough
            ),
        )
        if alpha:
            d.update(alphaMode="BLEND")
        doc["materials"].append(d)
    count = 0
    for name in ["Body", "Doors", "Interior", "Wheel_L", "Wheel_R"]:
        ps = []
        for (g, m), tris in parts.items():
            if g != name:
                continue
            t = np.array(tris)[:, :, [0, 2, 1]] * [1, 1, -1]
            n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
            ok = np.linalg.norm(n, axis=1) > 1e-10
            t = t[ok]
            n = n[ok]
            n /= np.linalg.norm(n, axis=1)[:, None]
            assert np.isfinite(t).all()
            a = np.concatenate((t.reshape(-1, 3), n.repeat(3, 0)), axis=1).round(6)
            a, ids = np.unique(a, axis=0, return_inverse=True)
            ps.append(
                dict(
                    attributes=dict(
                        POSITION=attr(a[:, :3].astype("<f4"), "VEC3"),
                        NORMAL=attr(a[:, 3:].astype("<f4"), "VEC3"),
                    ),
                    indices=attr(ids.flatten().astype("<u4"), "SCALAR"),
                    material=materials.index(m),
                )
            )
            count += len(t) * (2 if name.startswith("Wheel") else 1)
        doc["meshes"].append(dict(name=name, primitives=ps))
        for end, z in ([("F", -front), ("R", rear)] if name.startswith("Wheel") else [("", 0)]):
            node = dict(
                name="Wheel_" + end + name[-1] if end else name, mesh=len(doc["meshes"]) - 1
            )
            if end:
                node["translation"] = [(track if name[-1] == "R" else -track), radius, z]
            doc["scenes"][0]["nodes"].append(len(doc["nodes"]))
            doc["nodes"].append(node)
    doc["buffers"] = [dict(byteLength=len(b))]
    s = json.dumps(doc, separators=(",", ":")).encode()
    s += b" " * (-len(s) % 4)
    Path(filename).write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(s) + len(b), len(s), b"JSON")
        + s
        + struct.pack("<I4s", len(b), b"BIN\0")
        + b
    )
    print(count, "triangles")
