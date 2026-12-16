"""잿빛 던전의 맹세 단계 목록 페이지를 만든다: build/releases/index.html (새 것이 위).

    python tools/releases/make_index.py

production/releases/versions.json 한 곳이 원본. 빌드는 tools/releases/build_stages.sh.
표준 라이브러리만.
"""
import html
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "production", "releases", "versions.json")
OUT = os.path.join(ROOT, "build", "releases")


def main():
    versions = json.load(open(DATA, encoding="utf-8"))["versions"]
    versions = list(reversed(versions))
    cards = []
    for i, v in enumerate(versions):
        latest = ' <span class="tag">최신</span>' if i == 0 else ""
        changes = "".join(f"<li>{html.escape(c)}</li>" for c in v["changes"])
        built = os.path.isfile(os.path.join(OUT, v["path"], "index.pck"))
        play = (f'<a class="play" href="{html.escape(v["path"])}">플레이 ▶</a>' if built
                else '<span class="missing">빌드 없음 — tools/releases/build_stages.sh</span>')
        cards.append(f"""
    <article>
      <header><h2>v{html.escape(v['version'])}{latest}</h2><time>{html.escape(v['date'])} · {html.escape(v['commit'])}</time></header>
      <h3>{html.escape(v['title'])}</h3>
      <p>{html.escape(v['summary'])}</p>
      <ul>{changes}</ul>
      {play}
    </article>""")
    page = f"""<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>잿빛 던전의 맹세 — 단계별</title>
<style>
  :root {{ --bg:#0d0b10; --card:#1a1620; --line:#3c3248; --text:#e8e2d0; --dim:#9b93a6; --gold:#ffd36b; --ember:#ff9a4d; }}
  * {{ box-sizing:border-box; }}
  body {{ margin:0; background:var(--bg); color:var(--text); font:16px/1.55 system-ui, "Apple SD Gothic Neo", "Malgun Gothic", sans-serif; }}
  main {{ max-width:720px; margin:0 auto; padding:24px 16px 48px; }}
  a.back {{ color:var(--dim); text-decoration:none; }}
  h1 {{ color:var(--gold); font-size:28px; margin:8px 0 4px; }}
  .sub {{ color:var(--dim); margin:0 0 24px; }}
  article {{ background:var(--card); border:2px solid var(--line); border-radius:6px; padding:16px; margin:0 0 14px; }}
  article header {{ display:flex; justify-content:space-between; align-items:baseline; gap:8px; flex-wrap:wrap; }}
  h2 {{ margin:0; font-size:20px; }}
  h3 {{ margin:6px 0 4px; font-size:17px; color:var(--ember); }}
  time {{ color:var(--dim); font-size:13px; }}
  p {{ margin:4px 0 6px; }}
  ul {{ margin:4px 0 10px; padding-left:20px; color:var(--dim); }}
  .tag {{ background:var(--gold); color:#1b1a24; font-size:12px; padding:1px 6px; border-radius:3px; vertical-align:middle; }}
  a.play {{ display:inline-block; background:var(--ember); color:#1b1a24; font-weight:700; padding:8px 16px; border-radius:4px; text-decoration:none; }}
  .missing {{ color:var(--dim); font-size:14px; }}
</style>
</head>
<body>
<main>
  <a class="back" href="../">← 게임 목록</a>
  <h1>잿빛 던전의 맹세</h1>
  <p class="sub">뱀서 장르 판타지 던전 서바이벌. 만든 단계마다 그때의 빌드를 그대로 플레이할 수 있어요 (위가 최신).</p>
  <p class="sub"><a href="bgm/" style="color:#8fe3ff">♪ 배경음악 4곡 들어보기</a></p>
  {''.join(cards)}
</main>
</body>
</html>
"""
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "index.html"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write(page)
    print(f"index.html: 단계 {len(versions)}개")


if __name__ == "__main__":
    main()
