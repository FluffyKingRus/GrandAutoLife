"""Download only explicitly listed free CC0 assets. Never execute archive contents."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import sys
import urllib.request
import zipfile
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent
CATALOG = json.loads((ROOT / "catalog.json").read_text())
ALLOWED = {".fbx", ".png", ".jpg", ".jpeg", ".tga", ".tif", ".tiff", ".bmp", ".exr", ".dds"}
MAX_FILE = 90 * 1024**2
MAX_TOTAL = 950 * 1024**2

def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def download(pack, dst):
    if pack["method"] == "direct":
        request = urllib.request.Request(pack["url"], headers={"User-Agent": "GrandAutoLife asset library"})
        with urllib.request.urlopen(request, timeout=90) as response, dst.open("wb") as out:
            if not response.geturl().startswith("https://kenney.nl/"):
                raise ValueError("unexpected Kenney redirect")
            total = 0
            while chunk := response.read(1024**2):
                total += len(chunk)
                if total > 350 * 1024**2:
                    raise ValueError("archive exceeds download limit")
                out.write(chunk)
    else:
        # Use the publisher's ordinary free-download UI, never paid files.
        with sync_playwright() as pw:
            browser = pw.chromium.launch(headless=True)
            ctx = browser.new_context(accept_downloads=True)
            page = ctx.new_page()
            page.goto(pack["page"], wait_until="domcontentloaded", timeout=60000)
            page.get_by_text("Download Now", exact=True).first.click(timeout=20000)
            page.get_by_text("No thanks, just take me to the downloads", exact=True).click(timeout=30000)
            file = page.get_by_text(pack["filename"], exact=True).first
            file.wait_for(timeout=30000)
            # Locate the button in the same upload row, not a paid edition.
            row = file.locator("xpath=ancestor::div[contains(concat(' ',normalize-space(@class),' '),' upload ')][1]")
            with page.expect_download(timeout=120000) as event:
                row.get_by_role("button", name="Download", exact=True).or_(row.get_by_role("link", name="Download", exact=True)).first.click(timeout=15000)
            d = event.value
            d.save_as(dst)
            ctx.close()
            browser.close()
        if dst.stat().st_size > 350 * 1024**2:
            raise ValueError("archive exceeds download limit")

def safe_unpack(pack, archive, dst):
    seen = set()
    total = 0
    models = 0
    entries = []
    with zipfile.ZipFile(archive) as z:
        if len(z.infolist()) > 12000:
            raise ValueError("too many entries")
        for member in z.infolist():
            if member.is_dir():
                continue
            p = PurePosixPath(member.filename)
            if p.is_absolute() or ".." in p.parts or "\\" in member.filename or any(part.startswith(".") or ":" in part for part in p.parts):
                raise ValueError("unsafe archive path")
            if stat.S_ISLNK(member.external_attr >> 16):
                raise ValueError("archive symlink")
            suffix = p.suffix.lower()
            if suffix not in ALLOWED:
                continue
            if any(part.lower() == "__macosx" for part in p.parts):
                continue
            if member.file_size > MAX_FILE:
                raise ValueError("individual file exceeds GitHub limit")
            if str(p).casefold() in seen:
                raise ValueError("duplicate archive path")
            seen.add(str(p).casefold())
            total += member.file_size
            if total > MAX_TOTAL:
                raise ValueError("uncompressed pack exceeds limit")
            target = dst.joinpath(*p.parts)
            target.parent.mkdir(parents=True, exist_ok=True)
            with z.open(member) as inp, target.open("wb") as out:
                shutil.copyfileobj(inp, out, length=1024**2)
            if suffix == ".fbx":
                models += 1
            entries.append({"path":str(p),"bytes":target.stat().st_size,"sha256":sha(target)})
    if not models:
        raise ValueError("no FBX found; refusing incomplete pack")
    result = {**pack, "archive_sha256":sha(archive), "fbx_files":models,
              "import_files":len(entries), "bytes":total, "files":entries,
              "status":"downloaded_not_editor_validated"}
    (dst / "GAL-PROVENANCE.json").write_text(json.dumps(result, indent=2, ensure_ascii=False)+"\n")
    return result

def main():
    out = Path(sys.argv[1]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    reports = []
    for pack in CATALOG:
        archive = out / (pack["id"]+".zip")
        dst = out / "ThirdParty" / pack["category"] / pack["id"]
        try:
            print("Downloading", pack["name"], flush=True)
            download(pack, archive)
            dst.mkdir(parents=True, exist_ok=False)
            result = safe_unpack(pack, archive, dst)
            reports.append({k:v for k,v in result.items() if k != "files"})
            print("Validated", pack["id"], result["fbx_files"], "FBX", flush=True)
        except Exception as exc:
            shutil.rmtree(dst, ignore_errors=True)
            reports.append({**pack,"status":"failed","error":str(exc)[:500]})
            print("Failed", pack["id"], str(exc)[:200], flush=True)
        finally:
            archive.unlink(missing_ok=True)
    (out / "report.json").write_text(json.dumps(reports, indent=2, ensure_ascii=False)+"\n")
    print(json.dumps([{k:r[k] for k in ("id","status")} for r in reports], indent=2))

if __name__ == "__main__":
    main()
