#!/usr/bin/env bash
# Render a pixelfx effect to a sprite sheet (PNG + Aseprite-style JSON) and import it into Godot as SpriteFrames.
#
#   bash tools/pixelfx-export.sh <effect-id> [asset-name] [--opts '<json>'] [--seed N] [--no-import]
#
#   bash tools/pixelfx-export.sh spawn/poof
#   bash tools/pixelfx-export.sh fire/torch blue_torch --opts '{"palette":["#102","#215","#43a","#8cf","#fff"]}'
#
# Steps: 1) node tools/pixelfx/tools/render.mjs <id> --sheet  (pinned vendor copy, see tools/pixelfx/PIN.md)
#        2) copy <name>.png + <name>.json to assets/vfx/<asset-name>/
#        3) Godot headless: --import, then addons/pixelfx_importer/import_all.gd writes <asset-name>.frames.tres
# The engine binary is engine.path from project.yaml, else `godot` on PATH (override with GODOT=...).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PFX="$ROOT/tools/pixelfx"

[ $# -ge 1 ] || { sed -n '2,12p' "${BASH_SOURCE[0]}"; exit 2; }
ID="$1"; shift
NAME="${ID##*/}"; NAME="${NAME//-/_}"
if [ $# -ge 1 ] && [[ "$1" != --* ]]; then NAME="$1"; shift; fi
RENDER_ARGS=(); DO_IMPORT=1
while [ $# -gt 0 ]; do
  case "$1" in
    --opts|--seed|--fps) RENDER_ARGS+=("$1" "$2"); shift 2 ;;
    --no-import) DO_IMPORT=0; shift ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

command -v node >/dev/null || { echo "node (18+) is required" >&2; exit 1; }
BASE="${ID##*/}"
( cd "$PFX" && node tools/render.mjs "$ID" --sheet ${RENDER_ARGS[@]+"${RENDER_ARGS[@]}"} )
SRC="$PFX/records/$ID"
[ -f "$SRC/$BASE.png" ] && [ -f "$SRC/$BASE.json" ] || { echo "render produced no sheet in $SRC" >&2; exit 1; }

DEST="$ROOT/assets/vfx/$NAME"
mkdir -p "$DEST"
cp "$SRC/$BASE.png" "$DEST/$NAME.png"
# Point the JSON's meta.image at the renamed PNG.
node -e '
const fs=require("fs"); const [f,img]=process.argv.slice(1);
const d=JSON.parse(fs.readFileSync(f,"utf8")); d.meta.image=img; fs.writeFileSync(process.argv[3], JSON.stringify(d,null,1));
' "$SRC/$BASE.json" "$NAME.png" "$DEST/$NAME.json"
echo "sheet -> assets/vfx/$NAME/$NAME.png + $NAME.json"

[ "$DO_IMPORT" = 1 ] || exit 0
GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  GODOT="$(sed -n 's/^  path: "\(.*\)".*/\1/p' "$ROOT/project.yaml" | head -1)"
  [ -n "$GODOT" ] && [ -x "$GODOT" ] || GODOT="godot"
fi
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT" -s res://addons/pixelfx_importer/import_all.gd
