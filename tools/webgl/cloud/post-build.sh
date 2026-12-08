#!/usr/bin/env bash
# Unity Build Automation post-build hook, repository-relative path.
set +x
set -euo pipefail
if [[ -z "${GAL_GITHUB_PUBLISH_TOKEN:-}" ]]; then
  echo "GAL_PAGES_UPLOAD_SKIPPED: publishing token not configured."
  exit 0
fi
printf '::mask-value::%s\n' "$GAL_GITHUB_PUBLISH_TOKEN"
if [[ "${BUILDER_OS:-}" != "WINDOWS" ]]; then
  echo "GAL_PAGES_UPLOAD_FAILED: this hook currently supports Windows builders."
  exit 1
fi
if [[ -z "${UNITY_PLAYER_PATH:-}" ]]; then
  echo "GAL_PAGES_UPLOAD_FAILED: UNITY_PLAYER_PATH missing."
  exit 1
fi
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GAL_PLAYER_PATH="$(cygpath -wa "$UNITY_PLAYER_PATH")"
export GAL_SOURCE_SHA="$(git -C "$script_dir" rev-parse HEAD)"
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$(cygpath -wa "$script_dir/upload-release.ps1")"
