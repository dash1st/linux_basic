"""리치(3층 보스) 그림을 코드로 찍는다 (0.21.1). 예전엔 16x23 작은 두건 마법사(0x72 necromancer)라 층 보스인데 작고 네모로 보였다.
0x72 큰 괴물(big_demon 32x36)과 같은 크기·화풍: 외곽선 #222222, 칙칙한 2~3단 명암.
두건 쓴 해골 + 금관(붉은 보석) + 빛나는 눈, 보라 법복에 금빛 띠, 양손을 벌려 든 뼈 손, 발 없이 떠 있음.
왼쪽 절반을 그리고 좌우로 뒤집어 붙인다(정면). 4칸: 위아래로 둥실 + 눈이 번쩍.
결과: production/art/source/ext/lich/lich.png (32x36 x 4) — pack_ext.gd가 "lich_boss_anim"으로 넣는다.
실행: python tools/sprites/draw_lich.py  (PREVIEW=경로 로 확대 미리보기)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from draw_priest import write_png  # PNG 쓰기 (zlib)

W, H = 32, 36
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "production", "art", "source", "ext", "lich", "lich.png")

C = {
    "a": (34, 34, 34, 255),     # 외곽선
    "P": (59, 42, 90, 255),     # 법복 어두운
    "p": (90, 62, 138, 255),    # 법복 밝은 면
    "q": (138, 106, 192, 255),  # 법복 빛
    "B": (232, 224, 200, 255),  # 뼈
    "b": (184, 172, 144, 255),  # 뼈 그림자
    "k": (18, 12, 26, 255),     # 눈구멍·입
    "E": (122, 240, 255, 255),  # 눈빛
    "W": (240, 255, 255, 255),  # 눈빛 번쩍
    "G": (250, 203, 62, 255),   # 금
    "g": (238, 142, 46, 255),   # 금 그림자
    "R": (228, 59, 68, 255),    # 보석
}

# 왼쪽 절반 (16칸) — 16번째 칸(가운데)까지 그리고 거울로
HALF = [
    "................",
    "...........a...a",
    "..........aGa.aG",
    "..........aGGaGG",
    ".........agGRGGG",
    ".........aaaaaaa",
    "........aPPaBBBB",
    ".......aPPaBBBBB",
    ".......aPaBBBBBB",
    "......aPPaBkkkBB",
    "......aPPaBkEkBB",
    "......aPPabkkkBB",
    "......aPPabBBBBk",
    "......aPPPabBBBB",
    ".......aPPabBaBa",
    ".......aPPPabbbb",
    ".....aaPPPPPaaaa",
    "....aPPpPPPPPPPP",
    "...aPPqpPPPPPgGP",
    "..aBaPqpPPPPPgGP",
    ".aBBaPpPPPPPPgGP",
    ".abBaPPpPPPPPgGP",
    "..aaaPPpPPPPPgGP",
    "....aPPPpPPPPgGP",
    "....aPPPpPPPPgGP",
    "...aPPPPPpPPPgGP",
    "...aPPPPPpPPPgGP",
    "..aPPPPPPPpPPgGP",
    "..aPPPPPPPPpPgGP",
    ".aPPPPPPPPPPpgGP",
    ".aPPPaPPPPaPPgGa",
    ".aPPa.aPPa.aPga.",
    "..aa...aa...aa..",
    "................",
    "................",
    "................",
]


def mirror(rows):
    return [r + r[::-1] for r in rows]


def frame(f):
    rows = mirror(HALF)
    lift = [0, 1, 2, 1][f]
    rows = rows[lift:] + ["." * W] * lift
    if f == 2:
        rows = [r.replace("E", "W") for r in rows]
    if f in (1, 3):  # 옷자락 끝이 살랑
        i = 31 - lift
        rows[i] = rows[i].replace(".aPPa.aPPa.aPga.", "..aPa.aPPa.aPa..", 1)
    assert all(len(r) == W for r in rows)
    return [[C[ch] if ch != "." else (0, 0, 0, 0) for ch in r] for r in rows]


if __name__ == "__main__":
    frames = [frame(i) for i in range(4)]
    strip = [[(0, 0, 0, 0)] * (W * 4) for _ in range(H)]
    for i, fr in enumerate(frames):
        for y in range(H):
            for x in range(W):
                strip[y][i * W + x] = fr[y][x]
    write_png(OUT, strip)
    print("ok", os.path.normpath(OUT))
    if os.environ.get("PREVIEW"):
        k = 8
        big = [[px for px in row for _ in range(k)] for row in strip for _ in range(k)]
        big = [[p if p[3] else (58, 52, 64, 255) for p in row] for row in big]
        write_png(os.environ["PREVIEW"], big)
