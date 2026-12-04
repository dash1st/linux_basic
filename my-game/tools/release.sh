#!/usr/bin/env bash
# Release a playable version: stamp it, export the web build into its own folder, refresh the
# version list + changelog, then commit and tag. Every version stays playable side by side.
#
#   bash tools/release.sh 2.1.0            # release (needs an entry for 2.1.0 in production/releases/versions.json)
#   bash tools/release.sh --rebuild        # re-export any tagged version whose build folder is missing (git worktree)
#   bash tools/release.sh --index          # only regenerate build/releases/index.html + CHANGELOG.md
#
# Builds land in build/releases/v<version>/ (gitignored: rebuildable from the tag). Serve them with
#   bash tools/serve-releases.sh           # http://localhost:8060/  (Tailscale serve proxies this port)
# Before releasing, write the version's entry in versions.json and today's dev journal in production/devlog/.
# The engine binary is engine.path from project.yaml, else `godot` (override with GODOT=...).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/build/releases"
cd "$ROOT"

GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  GODOT="$(sed -n 's/^  path: "\(.*\)".*/\1/p' project.yaml | head -1)"
  [ -n "$GODOT" ] && [ -x "$GODOT" ] || GODOT="godot"
fi
PY="$(command -v python3 || command -v python)"

index() { "$PY" tools/releases/make_index.py --out "$OUT"; }

set_version() {  # $1 = project dir, $2 = version
  "$PY" - "$1/project.godot" "$2" <<'PYEOF'
import re, sys
p, v = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8").read()
if re.search(r'^config/version=.*$', s, flags=re.M):
    s = re.sub(r'^config/version=.*$', f'config/version="{v}"', s, flags=re.M)
else:
    s = s.replace('[application]\n', f'[application]\n\nconfig/version="{v}"\n', 1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
PYEOF
}

export_web() {  # $1 = project dir, $2 = version
  local dest="$OUT/v$2"
  rm -rf "$dest"; mkdir -p "$dest"
  [ -f "$1/export_presets.cfg" ] || cp "$ROOT/export_presets.cfg" "$1/"
  "$GODOT" --headless --path "$1" --import >/dev/null 2>&1 || true
  "$GODOT" --headless --path "$1" --export-release "Web" "$dest/index.html"
  [ -f "$dest/index.pck" ] || { echo "export failed for v$2" >&2; exit 1; }
}

publish_prototypes() {  # browser one-shots in prototypes/ are listed as kind=prototype
  "$PY" - "$OUT" <<'PYEOF'
import json, os, shutil, sys
out = sys.argv[1]
for v in json.load(open("production/releases/versions.json", encoding="utf-8"))["versions"]:
    if v.get("kind") == "prototype" and v.get("source"):
        dest = os.path.join(out, v["path"].rstrip("/"))
        shutil.rmtree(dest, ignore_errors=True)
        shutil.copytree(v["source"], dest, ignore=shutil.ignore_patterns("evidence", "*.md"))
PYEOF
}

case "${1:-}" in
  --index) publish_prototypes; index; exit 0 ;;
  --rebuild)
    for tag in $(git tag -l 'v*'); do
      ver="${tag#v}"
      [ -f "$OUT/$tag/index.pck" ] && continue
      echo "rebuilding $tag"
      tmp="$(mktemp -d)"; git worktree add -q --detach "$tmp" "$tag"
      export_web "$tmp/$(git rev-parse --show-prefix)" "$ver"
      git worktree remove --force "$tmp"
    done
    publish_prototypes; index; exit 0 ;;
  ""|-h|--help) sed -n '2,13p' "${BASH_SOURCE[0]}"; exit 2 ;;
esac

VER="$1"
[[ "$VER" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "version must be X.Y.Z" >&2; exit 2; }
git rev-parse -q --verify "refs/tags/v$VER" >/dev/null && { echo "tag v$VER already exists" >&2; exit 1; }
"$PY" -c "import json,sys; vs=json.load(open('production/releases/versions.json',encoding='utf-8'))['versions']; sys.exit(0 if any(v['version']=='$VER' for v in vs) else 1)" \
  || { echo "add an entry for $VER to production/releases/versions.json first" >&2; exit 1; }
ls production/devlog/*.md >/dev/null 2>&1 || { echo "write today's dev journal in production/devlog/ first" >&2; exit 1; }

set_version "$ROOT" "$VER"
export_web "$ROOT" "$VER"
publish_prototypes
index

TITLE="$("$PY" -c "import json; print(next(v['title'] for v in json.load(open('production/releases/versions.json',encoding='utf-8'))['versions'] if v['version']=='$VER'))")"
git add -A .   # this game folder only (the git root may be a parent folder)
git commit -q -F - <<EOF
chore(release): v$VER — $TITLE

Version history: production/releases/CHANGELOG.md
Dev journal: production/devlog/
Design: design/game-brief.md, design/combat-v2.md, design/combat-v3.md, design/combat-v4.md

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git tag -a "v$VER" -m "v$VER — $TITLE"
echo "released v$VER -> $OUT/v$VER/  (commit $(git rev-parse --short HEAD), tag v$VER)"
