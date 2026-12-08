"""One explicitly authorized ElevenLabs generation. No automatic retries."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import urllib.error
import urllib.request

BASE = "https://api.elevenlabs.io/v1/"
FORMAT = "mp3_44100_128"
MAX_BYTES = 20 * 1024 * 1024

def request_spec(kind, prompt, seconds=10, loop=False, voice_id=""):
    prompt = prompt.strip()
    if not 1 <= len(prompt) <= 1000:
        raise ValueError("Prompt must contain 1–1000 characters")
    if kind == "music":
        if not 3 <= seconds <= 120:
            raise ValueError("Music duration must be 3–120 seconds")
        endpoint = "music"
        payload = {"prompt": prompt, "music_length_ms": round(seconds * 1000),
                   "model_id": "music_v1", "force_instrumental": True}
    elif kind == "sfx":
        if not 1 <= seconds <= 30:
            raise ValueError("SFX duration must be 1–30 seconds")
        endpoint = "sound-generation"
        payload = {"text": prompt, "duration_seconds": seconds, "loop": loop,
                   "model_id": "eleven_text_to_sound_v2"}
    elif kind == "speech":
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,100}", voice_id):
            raise ValueError("A valid voice_id is required for speech")
        endpoint = "text-to-speech/" + voice_id
        payload = {"text": prompt, "model_id": "eleven_multilingual_v2"}
    else:
        raise ValueError("Unknown audio kind")
    return BASE + endpoint + "?output_format=" + FORMAT, payload

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

def generate(url, payload, output, key):
    if not key:
        raise ValueError("Missing ELEVENLABS_API_KEY GitHub secret")
    if output.exists():
        raise ValueError("Output directory already exists; refusing overwrite")
    request = urllib.request.Request(
        url, data=json.dumps(payload).encode("utf-8"), method="POST",
        headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    opener = urllib.request.build_opener(NoRedirect())
    try:
        with opener.open(request, timeout=300) as response:
            if not response.headers.get_content_type().startswith("audio/"):
                raise ValueError("API did not return audio")
            audio = response.read(MAX_BYTES + 1)
            request_id = response.headers.get("request-id")
            cost = response.headers.get("character-cost")
    except urllib.error.HTTPError as exc:
        # Never print response body or auth headers to public Actions logs.
        raise ValueError(f"ElevenLabs returned HTTP {exc.code}; check permissions, quota and plan. No retry.") from None
    if not 4 <= len(audio) <= MAX_BYTES or not (
        audio.startswith(b"ID3") or (audio[0] == 255 and audio[1] & 224 == 224)
    ):
        raise ValueError("Unexpected MP3 data or size")
    output.mkdir(parents=True, exist_ok=False)
    (output / "audio.mp3").write_bytes(audio)
    metadata = {"provider": "ElevenLabs", "endpoint": url, "request": payload,
                "request_id": request_id, "reported_character_cost": cost,
                "sha256": hashlib.sha256(audio).hexdigest(), "bytes": len(audio),
                "license_status": "REVIEW_REQUIRED", "approved_for_game": False}
    (output / "manifest.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Generated {len(audio)} bytes; commercial license and artistic review pending.")

def main():
    parser = argparse.ArgumentParser()
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--preview", action="store_true")
    action.add_argument("--generate", action="store_true")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        url, payload = request_spec(
            os.getenv("AUDIO_KIND", ""), os.getenv("AUDIO_PROMPT", ""),
            float(os.getenv("AUDIO_SECONDS") or "10"),
            os.getenv("AUDIO_LOOP", "").lower() == "true",
            os.getenv("AUDIO_VOICE_ID", "").strip())
        if args.preview:
            print(json.dumps({"endpoint": url, "request": payload, "api_calls": 0}, ensure_ascii=False, indent=2))
        else:
            if args.output is None:
                raise ValueError("--output is required for generation")
            generate(url, payload, args.output, os.getenv("ELEVENLABS_API_KEY", ""))
    except (ValueError, OSError) as exc:
        # Network exceptions may contain implementation details. Never expose them.
        print(str(exc) if isinstance(exc, ValueError) else "Network or file error; inspect connection and output path. No retry.", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    sys.exit(main())
