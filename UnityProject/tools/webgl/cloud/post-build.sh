#!/usr/bin/env bash
# Canonical Unity Build Automation hook inside the project subfolder.
set +x
set -euo pipefail
case "${BUILD_RESULT:-}" in
  [Ff][Aa][Ii][Ll]*|[Ee][Rr][Rr][Oo][Rr]*|[Cc][Aa][Nn][Cc][Ee][Ll]*) echo "GAL_PAGES_UPLOAD_SKIPPED: Unity build failed."; exit 0;;
esac
echo "GAL_POSTBUILD_ENTERED"
if [[ -z "${GAL_GITHUB_PUBLISH_TOKEN:-}" ]]; then
  echo "GAL_PAGES_UPLOAD_SKIPPED: publishing token not configured."
  exit 0
fi
if ! command -v powershell.exe >/dev/null 2>&1 || ! command -v cygpath >/dev/null 2>&1; then
  echo "GAL_PAGES_UPLOAD_FAILED: this hook currently supports Windows builders."
  exit 1
fi
if [[ -z "${UNITY_PLAYER_PATH:-}" ]]; then
  echo "GAL_PAGES_UPLOAD_FAILED: UNITY_PLAYER_PATH missing."
  exit 1
fi
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GAL_PLAYER_PATH="$(cygpath -wa "$UNITY_PLAYER_PATH")"
export GAL_SOURCE_SHA="${BUILD_REVISION:-$(git -C "$script_dir" rev-parse HEAD)}"
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$(cygpath -wa "$script_dir/upload-release.ps1")"
