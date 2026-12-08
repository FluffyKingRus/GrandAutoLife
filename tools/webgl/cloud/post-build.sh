#!/usr/bin/env bash
# Compatibility entrypoint when Unity resolves hooks relative to the repository.
set +x
set -euo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$script_dir/../../../UnityProject/tools/webgl/cloud/post-build.sh" "$@"
