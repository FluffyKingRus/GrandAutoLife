import unittest
from unittest.mock import patch
from pathlib import Path
import tempfile
from generate import request_spec, generate, NoRedirect

class AudioTests(unittest.TestCase):
    def test_music(self):
        url, p = request_spec("music", "Original village theme", 20)
        self.assertIn("/v1/music?", url)
        self.assertEqual(p["music_length_ms"], 20000)
        self.assertTrue(p["force_instrumental"])

    def test_sfx(self):
        url, p = request_spec("sfx", "Ocean", 8, True)
        self.assertIn("/sound-generation?", url)
        self.assertTrue(p["loop"])
        self.assertEqual(p["duration_seconds"], 8)

    def test_speech(self):
        url, p = request_spec("speech", "Привет!", voice_id="VoiceID123")
        self.assertIn("/text-to-speech/VoiceID123?", url)
        self.assertEqual(p["text"], "Привет!")

    def test_invalid_inputs(self):
        for args in [("music", "x", 121), ("music", "x", 2),
                     ("sfx", "x", 31), ("sfx", "x", 0), ("sfx", "x", float("nan")),
                     ("speech", "x", 10, False, "../bad"), ("other", "x"),
                     ("music", " "), ("music", "a" * 1001)]:
            with self.subTest(args=args), self.assertRaises(ValueError):
                request_spec(*args)

    def test_no_key_no_network(self):
        with tempfile.TemporaryDirectory() as tmp, patch("generate.urllib.request.build_opener") as opener:
            with self.assertRaises(ValueError):
                generate("https://api.elevenlabs.io/v1/music", {}, Path(tmp) / "audio", "")
            opener.assert_not_called()

    def test_refuse_redirect(self):
        self.assertIsNone(NoRedirect().redirect_request(None, None, 302, "", {}, "https://example.com"))

if __name__ == "__main__":
    unittest.main()
