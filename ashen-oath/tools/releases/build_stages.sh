#!/usr/bin/env bash
# 단계(마일스톤)마다 그 커밋으로 웹 빌드를 만들어 build/releases/v<버전>/ 에 둔다. 단계 목록은 production/releases/versions.json.
#   bash tools/releases/build_stages.sh            # 빌드가 없는 단계만
#   bash tools/releases/build_stages.sh 0.12.0     # 이 단계만 다시
# 엔진(index.wasm·index.js)은 모든 단계가 같아서 첫 빌드 것과 하드 링크로 묶어 디스크를 아낀다.
# 끝나면 단계 목록 페이지(build/releases/index.html)를 다시 만든다.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"     # ashen-oath
REPO="$(cd "$ROOT/.." && pwd)"
OUT="$ROOT/build/releases"
GODOT="${GODOT:-godot}"
PY="$(command -v python3 || command -v python)"
WT="${WT_DIR:-$(mktemp -d)}"
ONLY="${1:-}"
mkdir -p "$OUT" "$WT"
touch "$ROOT/build/.gdignore"

# "버전 커밋" 줄 목록. 윈도우 파이썬은 줄 끝에 CR을 붙이므로 tr로 지운다
"$PY" -c 'import json,sys; [print(v["version"], v["commit"]) for v in json.load(open(sys.argv[1], encoding="utf-8"))["versions"]]' \
  "$ROOT/production/releases/versions.json" | tr -d '\r' > "$WT/list.txt"

first_wasm=""
while read -r ver commit; do
  dest="$OUT/v$ver"
  if [ -n "$ONLY" ] && [ "$ONLY" != "$ver" ]; then
    [ -z "$first_wasm" ] && [ -f "$dest/index.wasm" ] && first_wasm="$dest/index.wasm"
    continue
  fi
  if [ -z "$ONLY" ] && [ -f "$dest/index.pck" ]; then
    echo "v$ver 있음 — 건너뜀"; [ -z "$first_wasm" ] && first_wasm="$dest/index.wasm"; continue
  fi
  echo "== v$ver ($commit)"
  tree="$WT/v$ver"
  if ! git -C "$REPO" worktree add --detach "$tree" "$commit" >/dev/null 2>"$WT/err.txt"; then
    echo "   worktree 실패: $(tail -1 "$WT/err.txt")"; continue
  fi
  proj="$tree/ashen-oath"
  # 웹 내보내기 설정이 없던 초기 커밋은 지금 설정을 쓴다
  # (그때 프로젝트는 휴대폰용 텍스처 압축(ETC2/ASTC)을 안 켜 두었으므로 그 옵션은 끈다)
  if ! grep -q 'name="Web"' "$proj/export_presets.cfg" 2>/dev/null; then
    sed 's#vram_texture_compression/for_mobile=true#vram_texture_compression/for_mobile=false#' "$ROOT/export_presets.cfg" > "$proj/export_presets.cfg"
  fi
  "$GODOT" --headless --path "$proj" --import >/dev/null 2>&1
  rm -rf "$dest"; mkdir -p "$dest"
  "$GODOT" --headless --path "$proj" --export-release "Web" "$dest/index.html" >/dev/null 2>&1
  rm -f "$dest"/*.import
  if [ -f "$dest/index.pck" ]; then
    if [ -n "$first_wasm" ] && cmp -s "$first_wasm" "$dest/index.wasm"; then
      ln -f "$first_wasm" "$dest/index.wasm"
      cmp -s "$(dirname "$first_wasm")/index.js" "$dest/index.js" && ln -f "$(dirname "$first_wasm")/index.js" "$dest/index.js"
    fi
    [ -z "$first_wasm" ] && first_wasm="$dest/index.wasm"
    echo "   완료"
  else
    echo "   실패 v$ver"
  fi
  git -C "$REPO" worktree remove --force "$tree" >/dev/null 2>&1
done < "$WT/list.txt"
git -C "$REPO" worktree prune
"$PY" "$ROOT/tools/releases/make_index.py"
"$PY" "$ROOT/tools/releases/publish_bgm.py"
