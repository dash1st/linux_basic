"""Builds the version list page and the game changelog from production/releases/versions.json.

    python tools/releases/make_index.py [--out build/releases]

Writes:
  <out>/index.html                    the version list (newest first) with a play link per version
  production/releases/CHANGELOG.md    the player-facing changelog (same data, Markdown)

versions.json is the single source: one entry per version
  {"version": "2.0.0", "date": "2026-12-03", "title": "...", "summary": "...",
   "changes": ["...", ...], "path": "v2.0.0/", "kind": "godot" | "prototype"}
Stdlib only.
"""
import argparse
import html
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "production", "releases", "versions.json")
CHANGELOG = os.path.join(ROOT, "production", "releases", "CHANGELOG.md")


def load_versions():
    with open(DATA, encoding="utf-8") as fh:
        versions = json.load(fh)["versions"]
    return sorted(versions, key=lambda v: (v["date"], v["version"]), reverse=True)


def write_changelog(versions):
    lines = ["# 슬링 가드 — 변경 내역 (Changelog)", "",
             "플레이어가 보는 변경 사항을 버전별로 적습니다. `production/releases/versions.json`에서 자동 생성되니",
             "직접 고치지 말고 versions.json을 고친 뒤 `python tools/releases/make_index.py`를 실행하세요.", ""]
    for v in versions:
        lines += [f"## v{v['version']} — {v['title']} ({v['date']})", "", v["summary"], ""]
        lines += [f"- {c}" for c in v.get("changes", [])]
        lines.append("")
    with open(CHANGELOG, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))


def write_index(versions, out_dir):
    cards = []
    for i, v in enumerate(versions):
        latest = ' <span class="tag">최신</span>' if i == 0 else ""
        kind = '<span class="tag proto">프로토타입</span>' if v.get("kind") == "prototype" else ""
        changes = "".join(f"<li>{html.escape(c)}</li>" for c in v.get("changes", []))
        present = os.path.isdir(os.path.join(out_dir, v["path"].rstrip("/")))
        play = (f'<a class="play" href="{html.escape(v["path"])}">플레이 ▶</a>' if present
                else '<span class="missing">빌드 없음 — tools/release.sh --rebuild</span>')
        cards.append(f"""
    <article>
      <header><h2>v{html.escape(v['version'])}{latest} {kind}</h2><time>{html.escape(v['date'])}</time></header>
      <h3>{html.escape(v['title'])}</h3>
      <p>{html.escape(v['summary'])}</p>
      <details><summary>변경 내역 {len(v.get('changes', []))}개</summary><ul>{changes}</ul></details>
      {play}
    </article>""")
    page = f"""<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>슬링 가드 — 버전 목록</title>
<style>
  :root {{ --bg:#1b1a24; --card:#2a2734; --line:#4a4458; --text:#efe9df; --dim:#a69fb3; --gold:#f2c14e; --green:#7bc96f; }}
  * {{ box-sizing:border-box; }}
  body {{ margin:0; background:var(--bg); color:var(--text); font:16px/1.55 system-ui, "Apple SD Gothic Neo", "Malgun Gothic", sans-serif; }}
  main {{ max-width:720px; margin:0 auto; padding:24px 16px 48px; }}
  h1 {{ color:var(--gold); font-size:28px; margin:0 0 4px; }}
  .sub {{ color:var(--dim); margin:0 0 24px; }}
  article {{ background:var(--card); border:2px solid var(--line); border-radius:6px; padding:16px; margin:0 0 16px; }}
  article header {{ display:flex; justify-content:space-between; align-items:baseline; gap:8px; }}
  h2 {{ margin:0; font-size:20px; }}
  h3 {{ margin:6px 0 4px; font-size:17px; color:var(--gold); }}
  time {{ color:var(--dim); font-size:14px; white-space:nowrap; }}
  p {{ margin:4px 0 8px; }}
  ul {{ margin:6px 0 0; padding-left:20px; }}
  details summary {{ cursor:pointer; color:var(--dim); }}
  .tag {{ background:var(--green); color:#122; font-size:12px; padding:1px 6px; border-radius:3px; vertical-align:middle; }}
  .tag.proto {{ background:var(--line); color:var(--text); }}
  .play {{ display:inline-block; margin-top:12px; background:var(--gold); color:#221; font-weight:700; text-decoration:none; padding:10px 18px; border-radius:4px; }}
  .missing {{ display:inline-block; margin-top:12px; color:var(--dim); font-size:14px; }}
  footer {{ color:var(--dim); font-size:13px; margin-top:24px; }}
</style>
</head>
<body>
<main>
  <h1>슬링 가드</h1>
  <p class="sub">버전별로 플레이해 볼 수 있어요. 버전마다 저장(최고 기록·골드)이 따로 남아요.</p>
  {''.join(cards)}
  <footer>개발 일지: production/devlog/ · 변경 내역: production/releases/CHANGELOG.md · 크레딧: THIRD_PARTY_NOTICES.md</footer>
</main>
</body>
</html>
"""
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "index.html"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write(page)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, "build", "releases"))
    args = ap.parse_args()
    versions = load_versions()
    write_changelog(versions)
    write_index(versions, args.out)
    print(f"index: {len(versions)} versions -> {os.path.join(args.out, 'index.html')}; changelog -> {CHANGELOG}")


if __name__ == "__main__":
    sys.exit(main())
