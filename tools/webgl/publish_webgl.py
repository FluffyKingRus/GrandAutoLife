"""Import an already built Unity WebGL ZIP. No compilation or Unity credentials."""
import argparse
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import tempfile
import urllib.parse
import urllib.request
import urllib.error
import zipfile

API = "https://build-automation.services.api.unity.com"
MAX = 900 * 1024**2
HOSTS = ("unity.com", "unity3d.com", "googleapis.com", "googleusercontent.com", "amazonaws.com", "blob.core.windows.net", "unitycloud.com", "cloudfront.net")

def safe_url(url, base=API):
    # Normalize before any request. Never send an HTTP request or accept credentials.
    if not isinstance(url, str) or not url.strip():
        raise ValueError("Artifact URL is empty or not a string")
    value = url.strip()
    if any(ord(c) < 32 or ord(c) == 127 for c in value) or "\\" in value:
        raise ValueError("Artifact URL contains invalid characters")
    p = urllib.parse.urlsplit(urllib.parse.urljoin(base, value))
    trusted = bool(p.hostname and any(p.hostname == h or p.hostname.endswith("." + h) for h in HOSTS))
    if p.scheme not in ("http", "https") or p.username is not None or p.password is not None or p.port not in (None, 443) or not trusted:
        print("Artifact URL diagnostics:", json.dumps({
            "scheme": p.scheme if p.scheme in ("http", "https") else "other",
            "trusted_host": trusted,
            "has_credentials": p.username is not None or p.password is not None,
            "standard_port": p.port in (None, 443)
        }))
        raise ValueError("Artifact URL rejected; expected trusted HTTPS storage")
    if p.scheme == "http":
        print("Unity returned a legacy HTTP URL; upgrading to HTTPS before request.")
    return urllib.parse.urlunsplit(p._replace(scheme="https", fragment=""))

class Redirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, safe_url(newurl, req.full_url))

def open_url(url):
    return urllib.request.build_opener(Redirect()).open(
        urllib.request.Request(safe_url(url), headers={"User-Agent":"GrandAutoLife-WebGL-Publisher"}), timeout=90)

def share_id(link):
    import html
    value = html.unescape(link.strip().strip("\"'").strip())
    if not value:
        raise ValueError("UNITY_WEBGL_SHARE_LINK is empty; add the repository Actions secret")
    p = urllib.parse.urlsplit(value)
    val = value
    known_host = p.hostname in ("cloud.unity.com", "developer.cloud.unity3d.com")
    public_route = p.path.startswith("/public/") or p.path.startswith("/share/")
    query = urllib.parse.parse_qsl(p.query, keep_blank_values=True)
    if "?" in p.fragment:
        query += urllib.parse.parse_qsl(p.fragment.split("?", 1)[1], keep_blank_values=True)
    values = [v for k, v in query if k.lower().replace("_", "").replace("-", "") == "shareid"]
    if p.scheme == "https" and known_host and not p.username and not p.password and p.port in (None, 443):
        if len(values) == 1:
            val = values[0]
        elif not values and public_route:
            for prefix in ("/public/build-automation/", "/share/"):
                if p.path.startswith(prefix):
                    tail = p.path[len(prefix):].strip("/")
                    parts = tail.split("/")
                    if parts[0] == "share":
                        parts = parts[1:]
                    if len(parts) == 2 and parts[1].lower() == "webgl":
                        parts = parts[:1]
                    if len(parts) == 1 and parts[0] not in ("share", "share.html", "webgl"):
                        val = urllib.parse.unquote(parts[0])
                    break
    if not re.fullmatch(r"[A-Za-z0-9_+./=-]{1,256}", val) or val in (".", "..") or val.startswith("/") or "://" in val:
        # Fixed categories only: never print URL, hostname, ID, or arbitrary query keys.
        print("Share format diagnostics:", json.dumps({
            "https": p.scheme == "https",
            "recognized_unity_host": known_host,
            "public_route": public_route,
            "share_id_parameter_count": len(values),
            "has_query": bool(p.query),
            "has_fragment": bool(p.fragment),
            "input_length": len(value)
        }))
        raise ValueError("Unsupported Unity share format; see redacted diagnostics or use release ZIP")
    return val

def primary_zip(info, base=API):
    # The authenticated HTTPS metadata service may offer both a signed storage
    # address and an internal download endpoint. Prefer an allowed URL; never
    # broaden the network policy solely to accept an unexpected storage origin.
    direct = []
    internal = []
    for obj in [info, info.get("build"), info.get("buildInfo"), info.get("buildAttempt")]:
        if not isinstance(obj, dict):
            continue
        links = obj.get("links", {})
        artifacts = links.get("artifacts", [])
        candidates = [f for a in artifacts if a.get("primary") or a.get("key") == "primary"
                      for f in a.get("files", []) if str(f.get("filename") or "").lower().endswith(".zip") and f.get("href")]
        if len(candidates) > 1:
            raise ValueError("Multiple primary ZIPs; use a downloaded ZIP instead")
        for f in candidates:
            direct.append(f["href"])
        link = links.get("download_primary", {})
        if isinstance(link, dict) and link.get("href"):
            internal.append(link["href"])
    print("Metadata link availability:", json.dumps({"primary_zip": bool(direct), "download_primary": bool(internal)}))
    for group in (direct, internal):
        allowed = set()
        for href in group:
            try:
                allowed.add(safe_url(href, base))
            except (ValueError, TypeError):
                continue
        if len(allowed) > 1:
            raise ValueError("Ambiguous artifact URLs; use the ZIP fallback")
        if allowed:
            return allowed.pop()
    raise ValueError("No allowed primary download link; use the ZIP fallback")

def download_share(link, dest):
    sid = share_id(link)
    endpoint = API + "/v2/shares/" + urllib.parse.quote(sid, safe="") + "?include=links.artifacts"
    print("Share ID parsed; requesting Unity metadata (ID hidden).")
    with open_url(endpoint) as response:
        info = json.load(response)
    url = primary_zip(info, endpoint)
    print("Primary artifact located; downloading ZIP.")
    # Unity's 303 API may return a JSON signed URL rather than a Location header.
    for _ in range(3):
        try:
            response = open_url(url)
        except urllib.error.HTTPError as error:
            if error.code != 303:
                raise
            with error:
                url = safe_url(json.load(error), url)
            continue
        with response:
            if response.headers.get_content_type() == "application/json":
                value = json.load(response)
                if not isinstance(value, str):
                    raise ValueError("Download endpoint did not return a signed URL")
                url = safe_url(value, url)
                continue
            with dest.open("wb") as out:
                size = 0
                while chunk := response.read(1024**2):
                    size += len(chunk)
                    if size > MAX:
                        raise ValueError("ZIP exceeds size limit")
                    out.write(chunk)
            if not zipfile.is_zipfile(dest):
                raise ValueError("Unity download was not a ZIP")
            return
    raise ValueError("Too many download indirections")

def safe_extract(archive, dest):
    total = 0
    seen = set()
    with zipfile.ZipFile(archive) as z:
        if len(z.infolist()) > 10000:
            raise ValueError("Too many archive entries")
        for m in z.infolist():
            p = PurePosixPath(m.filename)
            if p.is_absolute() or ".." in p.parts or "\\" in m.filename or any(":" in x for x in p.parts):
                raise ValueError("Unsafe ZIP path")
            if stat.S_ISLNK(m.external_attr >> 16):
                raise ValueError("ZIP symlink")
            if m.is_dir():
                continue
            if str(p).casefold() in seen:
                raise ValueError("Duplicate ZIP path")
            seen.add(str(p).casefold())
            total += m.file_size
            if total > MAX:
                raise ValueError("Unpacked build exceeds size limit")
            target = dest.joinpath(*p.parts)
            target.parent.mkdir(parents=True, exist_ok=True)
            with z.open(m) as inp, target.open("wb") as out:
                shutil.copyfileobj(inp, out, length=1024**2)

def prepare(archive, site):
    if site.exists():
        raise ValueError("Output directory already exists")
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        safe_extract(archive, tmp)
        candidates = []
        for index in tmp.rglob("index.html"):
            root = index.parent
            build = root / "Build"
            if build.is_dir() and list(build.glob("*.loader.js")):
                candidates.append(root)
        if len(candidates) != 1:
            raise ValueError("Expected exactly one Unity WebGL index.html and Build directory")
        root = candidates[0]
        build = root / "Build"
        if any(f.suffix in (".br", ".gz") for f in build.rglob("*") if f.is_file()):
            raise ValueError("GitHub Pages needs uncompressed WebGL or Unity decompression fallback; raw .br/.gz not supported")
        for pattern in ("*.loader.js", "*.framework.js", "*.wasm", "*.data"):
            if not list(build.glob(pattern)) and not list(build.glob(pattern + ".unityweb")):
                raise ValueError("Missing WebGL output: " + pattern)
        html = (root / "index.html").read_text(encoding="utf-8-sig")
        if "createUnityInstance" not in html:
            raise ValueError("Unexpected Unity WebGL template")
        site.mkdir(parents=True)
        # Ship the player and its static resources only, not sibling build reports.
        for item in root.iterdir():
            if item.name in ("Build", "TemplateData", "StreamingAssets", "index.html"):
                if item.is_dir():
                    shutil.copytree(item, site / item.name)
                else:
                    shutil.copy2(item, site / item.name)
        # Fit the official Unity default template to the viewport without touching WASM or game logic.
        style = """<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<style id="gal-responsive">
html,body{margin:0!important;padding:0!important;width:100%;height:100%;overflow:hidden;background:#182532}
#unity-container{position:fixed!important;inset:0!important;left:0!important;top:0!important;transform:none!important;width:100%!important;height:100%!important}
#unity-canvas{display:block;width:100%!important;height:100%!important;max-width:100vw;max-height:100dvh;touch-action:none}
#unity-footer{display:none!important}
</style>"""
        if "</head>" not in html:
            raise ValueError("Unexpected HTML header")
        html = html.replace("</head>", style + "\n</head>", 1)
        (site / "index.html").write_text(html, encoding="utf-8")
        (site / ".nojekyll").touch()
        print("Prepared verified WebGL layout:", sum(p.stat().st_size for p in site.rglob("*") if p.is_file()), "bytes")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--zip", type=Path)
    parser.add_argument("--share", action="store_true", help="Read UNITY_SHARE_LINK from environment")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if bool(args.zip) == bool(args.share):
        parser.error("Choose exactly one source")
    if args.zip:
        prepare(args.zip, args.output)
    else:
        import os
        with tempfile.TemporaryDirectory() as d:
            archive = Path(d) / "build.zip"
            download_share(os.environ.get("UNITY_SHARE_LINK", ""), archive)
            prepare(archive, args.output)

if __name__ == "__main__":
    try:
        main()
    except urllib.error.HTTPError as e:
        raise SystemExit("Unity download HTTP " + str(e.code) + "; check share link or use ZIP fallback") from None
    except urllib.error.URLError:
        raise SystemExit("Unity download network error; use ZIP fallback") from None
    except (ValueError, TypeError, KeyError, zipfile.BadZipFile) as e:
        # Avoid dumping response bodies or signed URLs in public logs.
        raise SystemExit("Artifact preparation failed: " + type(e).__name__ + ". Check preceding stage messages; ZIP fallback is available.") from None
