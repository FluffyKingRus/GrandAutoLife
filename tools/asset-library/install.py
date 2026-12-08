"""Install only catalog-listed, hash-verified model/texture files into Unity."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import shutil
import sys

ROOT=Path(__file__).resolve().parents[2]
catalog=json.loads((ROOT/"tools/asset-library/catalog.json").read_text())
source=Path(sys.argv[1])
reports=json.loads((source/"report.json").read_text())
by_id={r["id"]:r for r in reports}
allowed={".fbx",".png",".jpg",".jpeg",".tga",".tif",".tiff",".bmp",".exr",".dds"}
installed=[]
for pack in catalog:
    report=by_id[pack["id"]]
    if report["status"]!="downloaded_not_editor_validated":
        continue
    rel=Path(pack["category"])/pack["id"]
    src=source/"ThirdParty"/rel
    dest=ROOT/"UnityProject/Assets/ThirdParty"/rel
    provenance=json.loads((src/"GAL-PROVENANCE.json").read_text())
    assert provenance["id"]==pack["id"] and provenance["license"]=="CC0-1.0"
    assert provenance["archive_sha256"]==report["archive_sha256"]
    expected=set()
    for f in provenance["files"]:
        p=PurePosixPath(f["path"])
        assert not p.is_absolute() and ".." not in p.parts and "\\" not in str(p)
        assert not any(part.startswith(".") or ":" in part for part in p.parts)
        assert p.suffix.lower() in allowed
        target=src.joinpath(*p.parts)
        assert target.is_file() and not target.is_symlink() and target.stat().st_size==f["bytes"]<=90*1024**2
        with target.open("rb") as stream:
            assert hashlib.file_digest(stream,"sha256").hexdigest()==f["sha256"]
        expected.add(str(p))
    assert expected=={p.relative_to(src).as_posix() for p in src.rglob("*") if p.is_file() and p.name!="GAL-PROVENANCE.json"}
    assert any(p.lower().endswith(".fbx") for p in expected)
    # Never overwrite previously imported or edited assets.
    if dest.exists():
        print("Already exists, leaving unchanged:", rel)
        continue
    dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copytree(src,dest)
    installed.append(pack["id"])
print("Installed packs:",installed)
