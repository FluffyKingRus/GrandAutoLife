import tempfile
import unittest
from pathlib import Path
import zipfile
from publish_webgl import prepare, share_id, primary_zip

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
    def test_share_metadata(self):
        self.assertEqual(share_id("https://cloud.unity.com/public/build-automation/share?shareId=abc123456"),"abc123456")
        self.assertEqual(primary_zip({"links":{"artifacts":[{"primary":True,"files":[{"filename":"build.zip","href":"https://storage.googleapis.com/example"}]}]}}),"https://storage.googleapis.com/example")
if __name__ == "__main__":
    unittest.main()
