# ElevenLabs — production audio

Separate API-based pipeline, not a ChatGPT MCP connection. No key in the browser or repository. Requires an ElevenLabs account, a restricted API key and a plan supporting the chosen endpoint.

1. In ElevenLabs: Developers → API Keys → Create API key. Enable only Music, Sound Effects and Text to Speech as needed; set a small credit quota. Do not send the key in chat.
2. In GitHub: Settings → Secrets and variables → Actions → New repository secret. Name: ELEVENLABS_API_KEY. Paste the key only into the secret field.
3. Actions → ElevenLabs Audio → Run workflow (main). Select preview first; this prints a request without contacting ElevenLabs. Select generate only after reviewing credits and license. Each generate run makes one API request, no retries; repeating a run may spend credits again.
4. Choose music (instrumental, 3–120 s), sfx (1–30 s, optional seamless loop), or speech (voice ID required, max 1000 characters). All outputs MP3 44.1 kHz 128 kbps. Music model music_v1; SFX eleven_text_to_sound_v2; TTS eleven_multilingual_v2. Duration/loop requests are not guarantees of artistic quality.
5. On successful run download elevenlabs-audio artifact: audio.mp3, manifest.json, probe.json. Review sound, looping, level, license and provenance before integrating via a separate commit. No automatic game deployment.

Public repository: workflow logs and artifacts may be accessible to GitHub users. Never submit private scripts, voice IDs that must remain private, personal details, or unreleased confidential material here. Use a private environment if required. The API key is only exposed to the generate step on main. Keep the workflow and generation script reviewed; use scoped credits to limit risk.

Offline test: python3 -m unittest discover -s tools/audio -p 'test_*.py' -v. Push only runs offline tests, no network generation. Documentation: https://elevenlabs.io/docs/api-reference/music/compose ; https://elevenlabs.io/docs/api-reference/text-to-sound-effects/convert ; https://elevenlabs.io/docs/api-reference/text-to-speech/convert . Music for games may require additional commercial licensing; do not assume subscription covers it.
