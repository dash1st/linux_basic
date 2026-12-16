"""배경음악 듣기 페이지를 build/releases/bgm/ 에 만든다 (허브: https://<허브>/ashen-oath/bgm/).

실행: python tools/releases/publish_bgm.py   (build_stages.sh 끝에서도 부른다)
assets/audio/bgm/*.wav 를 복사하고, 곡마다 재생기·"이음매 듣기"(끝 4초 전으로) 버튼이 있는 index.html을 쓴다.
곡 정보(조성·BPM·마디)는 tools/audio/gen_bgm.py 의 악보(TRACKS)에서 읽는다.
"""
import importlib.util
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "audio" / "bgm"
OUT = ROOT / "build" / "releases" / "bgm"

INFO = {
    "bgm_lobby": ("대기실·정비", "F장조", "모닥불 같은 따뜻한 플럭 — 타이틀·대기실·도감·대장간"),
    "bgm_dungeon_early": ("1~3층 던전", "D 도리안", "명랑하고 쫀득한 탐험·전투"),
    "bgm_dungeon_deep": ("4~7층 심층부", "E 화성단음계", "32분 아르페지오, 긴장·속도감"),
    "bgm_boss": ("보스전", "C 단조", "16분 베이스 오스티나토, 웅장한 리드"),
    "bgm_story": ("이야기 (인트로·엔딩)", "A 단조", "느린 아르페지오와 긴 리드, 끝에서 밝아짐"),
}


def load_tracks():
    spec = importlib.util.spec_from_file_location("gen_bgm", ROOT / "tools" / "audio" / "gen_bgm.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.TRACKS


def main():
    tracks = load_tracks()
    OUT.mkdir(parents=True, exist_ok=True)
    cards = []
    for name, (title, key, mood) in INFO.items():
        wav = SRC / f"{name}.wav"
        if not wav.exists():
            continue
        shutil.copy2(wav, OUT / wav.name)
        t = tracks[name]
        bars = sum(len(s["chords"]) for s in t["sections"])
        secs = bars * 4 * 60.0 / t["bpm"]
        cards.append(
            f'<div class="t"><b>{title}</b> <code>{name}.wav</code>'
            f'<small>{key} · {t["bpm"]} BPM · {bars}마디 ({secs:.0f}초 반복) — {mood}</small>'
            f'<audio controls loop preload="none" data-src="{name}.wav"></audio><span class="st">불러오는 중…</span>'
            f'<button>이음매 듣기</button></div>')
    html = """<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>잿빛 던전의 맹세 — 배경음악</title>
<style>body{background:#0d0b10;color:#e8e2d0;font-family:system-ui,sans-serif;max-width:640px;margin:20px auto;padding:0 14px}
h1{color:#ffd36b;font-size:20px;margin-bottom:4px}a{color:#8fe3ff}.t{border:1px solid #6b5a7e;border-radius:8px;padding:12px;margin:12px 0}
.t b{color:#ffd36b}code{color:#9b93a6;font-size:12px}small{color:#9b93a6;display:block;margin:4px 0 8px}audio{width:100%}
button{background:#2a2233;color:#e8e2d0;border:1px solid #6b5a7e;border-radius:6px;padding:6px 12px;margin-top:6px;cursor:pointer}
p{color:#9b93a6;font-size:13px}.st{color:#9b93a6;font-size:12px}</style>
<p><a href="../../">← 허브</a> · <a href="../">단계별 보기</a></p>
<h1>잿빛 던전의 맹세 — 배경음악</h1>
<p>모두 코드로 작곡·합성한 칩튠 (외부 음원 없음, <code>tools/audio/gen_bgm.py</code>). 곡마다 끝없이 반복됩니다.
"이음매 듣기"는 끝 4초 전으로 넘겨 끝→처음 이어지는 부분을 들려줍니다. 게임 안에선 위기(심장박동)·일시정지·패배 때 먹먹해집니다.</p>
""" + "\n".join(cards) + """
<script>
// 허브 서버는 부분 요청(Range)을 안 받아서 휴대폰(특히 아이폰)이 바로 재생·되감기를 못 한다 →
// 곡을 통째로 받아 브라우저 메모리(Blob)에서 재생 (한 곡 1.4~2.5MB)
const all=[...document.querySelectorAll('audio')];
for(const a of all){
  const st=a.parentElement.querySelector('.st');
  fetch(a.dataset.src).then(r=>r.blob()).then(b=>{a.src=URL.createObjectURL(b);a.preload='auto';st.textContent='';})
    .catch(()=>{a.src=a.dataset.src;st.textContent='';});
  a.onplay=()=>all.forEach(o=>o!==a&&o.pause());
  a.parentElement.querySelector('button').onclick=()=>{
    const go=()=>{a.currentTime=Math.max(0,a.duration-4);a.play()};
    (!a.src||isNaN(a.duration))?(a.onloadedmetadata=()=>{a.onloadedmetadata=null;go()}):go();
  };
}
</script></html>
"""
    (OUT / "index.html").write_text(html, encoding="utf-8")
    print(f"bgm 페이지: {OUT} ({len(cards)}곡)")


if __name__ == "__main__":
    main()
