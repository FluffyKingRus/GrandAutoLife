"""Independent GLB container, content and output budget checks."""
import hashlib
import json
import struct
import sys
from pathlib import Path

def main():
    out = Path(sys.argv[1])
    glb = out / "road-smoke.glb"
    raw = glb.read_bytes()
    assert len(raw) >= 20
    magic, version, length = struct.unpack_from("<4sII", raw)
    assert (magic, version, length) == (b"glTF", 2, len(raw))
    pos, chunks = 12, {}
    while pos < len(raw):
        n, kind = struct.unpack_from("<I4s", raw, pos)
        pos += 8
        assert n % 4 == 0 and pos + n <= len(raw) and kind not in chunks
        chunks[kind] = raw[pos:pos+n]
        pos += n
    assert pos == len(raw) and b"JSON" in chunks and b"BIN\x00" in chunks
    doc = json.loads(chunks[b"JSON"])
    assert doc["asset"]["version"] == "2.0"
    names = {node.get("name") for node in doc["nodes"] if "mesh" in node}
    expected = {"Road_Asphalt", "Sidewalk_L", "Sidewalk_R", "Curb_L", "Curb_R",
                "EdgeLine_L", "EdgeLine_R", *[f"CenterDash_{i:02}" for i in range(4)]}
    assert names == expected, names
    assert len(doc["materials"]) == 4
    assert not doc.get("extensionsRequired"), doc.get("extensionsRequired")
    assert all("uri" not in buf for buf in doc["buffers"])
    triangles = 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            assert primitive.get("mode", 4) == 4
            assert "POSITION" in primitive["attributes"]
            accessor = primitive.get("indices", primitive["attributes"]["POSITION"])
            count = doc["accessors"][accessor]["count"]
            assert count % 3 == 0
            triangles += count // 3
    assert 0 < triangles <= 5000 and len(raw) <= 1024 * 1024
    png = (out / "road-smoke.png").read_bytes()
    assert png[:8] == b"\x89PNG\r\n\x1a\n" and png[12:16] == b"IHDR"
    assert struct.unpack_from(">II", png, 16) == (960, 720)
    blend = (out / "road-smoke.blend").read_bytes()
    assert len(blend) > 1024
    report = {"glb_version": version, "mesh_nodes": len(names), "materials": len(doc["materials"]),
              "triangles": triangles, "glb_bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest(),
              "generator": doc["asset"].get("generator"), "preview_size": [960, 720]}
    (out / "validation.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))

if __name__ == "__main__":
    main()
