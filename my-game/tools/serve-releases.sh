#!/usr/bin/env bash
# Serve every released version: http://localhost:8060/ lists them, /v<version>/ plays one.
# For phones on Tailscale: `tailscale serve --bg 8060` gives https://<machine>.<tailnet>.ts.net/
# (Godot web builds need HTTPS or localhost.)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${1:-8060}"
cd "$ROOT/build/releases"
exec "$(command -v python3 || command -v python)" -m http.server "$PORT" --bind 0.0.0.0
