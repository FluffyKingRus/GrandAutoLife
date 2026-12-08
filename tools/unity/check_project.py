"""Structural checks only: no Editor required."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
project = root / "UnityProject"
assert (project / "Assets").is_dir()
assert (project / "ProjectSettings/ProjectVersion.txt").read_text().strip() == "m_EditorVersion: 6000.6.12f1"
manifest = json.loads((project / "Packages/manifest.json").read_text())
assert manifest["dependencies"]["com.unity.render-pipelines.universal"] == "17.6.0"
assert not (root / "index.html").exists()
assert not (root / ".github/workflows/pages.yml").exists()
print("Unity scaffold and migration layout verified; Editor tests pending license.")
