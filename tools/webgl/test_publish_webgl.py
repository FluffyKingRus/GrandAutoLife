import tempfile
import unittest
from pathlib import Path
import zipfile
from publish_webgl import prepare, share_id, primary_zip, safe_url, download_share
from unittest.mock import patch
from io import BytesIO
from email.message import Message
import urllib.error
import json

class PublishTests(unittest.TestCase):
    def fixture(self, path, extra=None, missing=None):
        with zipfile.ZipFile(path, "w") as z:
            files = {"index.html":"<html><head></head><body><canvas id='unity-canvas'></canvas><script>createUnityInstance()</script></body></html>",
                     "Build/game.loader.js":"loader", "Build/game.framework.js":"framework",
                     "Build/game.wasm":b"\x00asm", "Build/game.data":"data",
                     "TemplateData/style.css":"body{}", "other.log":"not published"}
            if missing:
                files.pop(missing)
            if extra:
                files.update(extra)
            for name, value in files.items():
                z.writestr("outer/WebGL/" + name, value)
    def test_prepare(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            self.fixture(root / "build.zip")
            prepare(root / "build.zip", root / "site")
            self.assertTrue((root / "site/Build/game.wasm").is_file())
            self.assertFalse((root / "site/other.log").exists())
            self.assertIn("gal-responsive", (root / "site/index.html").read_text())
    def test_reject_incomplete(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            self.fixture(root / "build.zip", missing="Build/game.data")
            with self.assertRaises(ValueError):
                prepare(root / "build.zip", root / "site")
    def test_traversal(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            self.fixture(root / "build.zip", extra={"../../../oops":"bad"})
            with self.assertRaises(ValueError):
                prepare(root / "build.zip", root / "site")
    def test_share_formats(self):
        for link in [
            "abc123456",
            "https://cloud.unity.com/public/build-automation/abc123456",
            "https://cloud.unity.com/public/build-automation/share/abc123456",
            "https://developer.cloud.unity3d.com/share/abc123456",
            "https://cloud.unity.com/public/build-automation/share?shareid=abc123456"
        ]:
            with self.subTest(link=link):
                self.assertEqual(share_id(link), "abc123456")
        for invalid in ["", "https://cloud.unity.com/home", "https://example.com/share/abc123456"]:
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                share_id(invalid)
    def test_additional_share_formats(self):
        for link, expected in [
            ("https://cloud.unity.com/public/build-automation/share?ShareID=abc123", "abc123"),
            ("https://cloud.unity.com/public/build-automation/share?share_id=abc123", "abc123"),
            ("https://cloud.unity.com/public/build-automation/share?shareId=a%2Bb%3D", "a+b="),
            ("https://cloud.unity.com/public/build-automation/share/abc123/webgl", "abc123"),
            ("https://cloud.unity.com/public/build-automation/#/share?shareId=abc123", "abc123"),
            ('"https://cloud.unity.com/public/build-automation/share?shareId=abc123"', "abc123")
        ]:
            self.assertEqual(share_id(link), expected)
        for link in ["https://example.com/public/build-automation/share?shareId=abc123", "..", "/abc123"]:
            with self.assertRaises(ValueError):
                share_id(link)
    def test_share_query_on_alternate_unity_route(self):
        self.assertEqual(share_id("https://cloud.unity.com/alternate/route?shareId=abc123456"), "abc123456")
        with self.assertRaises(ValueError):
            share_id("https://example.com/alternate/route?shareId=abc123456")
        with self.assertRaises(ValueError):
            share_id("https://cloud.unity.com/alternate/route")
    def test_artifact_urls(self):
        self.assertEqual(safe_url("http://storage.googleapis.com/b/file.zip?signature=a%2Bb"), "https://storage.googleapis.com/b/file.zip?signature=a%2Bb")
        self.assertEqual(safe_url("/v2/download/file"), "https://build-automation.services.api.unity.com/v2/download/file")
        self.assertEqual(safe_url("//storage.googleapis.com/file.zip"), "https://storage.googleapis.com/file.zip")
        for value in ["http://example.com/file", "ftp://storage.googleapis.com/file", "https://user@storage.googleapis.com/file", "https://storage.googleapis.com:80/file"]:
            with self.assertRaises(ValueError):
                safe_url(value)
    def test_download_303_signed_url(self):
        class Response(BytesIO):
            def __init__(self, value, mime):
                super().__init__(value)
                self.headers = Message()
                self.headers["Content-Type"] = mime
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            self.fixture(root / "source.zip")
            meta = {"links":{"artifacts":[{"primary":True,"files":[{"filename":"build.zip","href":"http://build-automation.services.api.unity.com/v2/download/fixture"}]}]}}
            headers = Message()
            redirect = urllib.error.HTTPError("https://build-automation.services.api.unity.com/v2/download/fixture",303,"See Other",headers,BytesIO(json.dumps("https://storage.googleapis.com/fixture.zip").encode()))
            with patch("publish_webgl.open_url", side_effect=[Response(json.dumps(meta).encode(),"application/json"), redirect, Response((root / "source.zip").read_bytes(),"application/zip")]) as call:
                download_share("abc123456", root / "download.zip")
                self.assertEqual(call.call_args_list[1].args[0],"https://build-automation.services.api.unity.com/v2/download/fixture")
                self.assertEqual(call.call_args_list[2].args[0],"https://storage.googleapis.com/fixture.zip")
                prepare(root / "download.zip", root / "site")
                self.assertTrue((root / "site/Build/game.wasm").is_file())
    def test_alternate_primary_download(self):
        info = {"links":{"artifacts":[{"primary":True,"files":[{"filename":"build.zip","href":"https://unrecognized.example:8443/file.zip"}]}],"download_primary":{"href":"/v2/download/fixture"}}}
        self.assertEqual(primary_zip(info),"https://build-automation.services.api.unity.com/v2/download/fixture")
        del info["links"]["download_primary"]
        with self.assertRaises(ValueError):
            primary_zip(info)
    def test_share_metadata(self):
        self.assertEqual(share_id("https://cloud.unity.com/public/build-automation/share?shareId=abc123456"),"abc123456")
        self.assertEqual(primary_zip({"links":{"artifacts":[{"primary":True,"files":[{"filename":"build.zip","href":"https://storage.googleapis.com/example"}]}]}}),"https://storage.googleapis.com/example")
if __name__ == "__main__":
    unittest.main()
