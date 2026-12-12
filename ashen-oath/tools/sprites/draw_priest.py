"""성직자(사제) 그림을 코드로 찍는다 — 16x28 프레임 8장(대기 4 + 달리기 4)을 가로로 이어 PNG 하나로.
흰 사제복·금빛 테두리·파란 띠, 금빛 후광, 오른손에 빛나는 구슬 지팡이.
외부 라이브러리 없이 zlib으로 PNG를 쓴다. 실행: python tools/sprites/draw_priest.py
"""
import struct, zlib, os

W, H, N = 16, 28, 8
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "production", "art", "source", "ext", "priest", "priest.png")  # pack_ext.gd가 확장 묶음에 넣는다

C = {
    "o": (34, 26, 44, 255),     # 외곽선
    "W": (236, 232, 220, 255),  # 사제복
    "w": (184, 176, 160, 255),  # 사제복 그림자
    "G": (242, 193, 78, 255),   # 금빛 테두리
    "g": (176, 128, 44, 255),
    "B": (80, 120, 214, 255),   # 파란 띠
    "S": (241, 199, 160, 255),  # 피부
    "s": (201, 150, 115, 255),
    "H": (120, 84, 50, 255),    # 머리카락
    "E": (34, 26, 44, 255),     # 눈
    "h": (255, 236, 140, 255),  # 후광
    "t": (122, 82, 48, 255),    # 지팡이
    "O": (170, 245, 255, 255),  # 구슬
    "q": (90, 200, 230, 255),
}

# 대기 기본 모양 (16 x 26 — 위 2줄은 흔들림 여유)
BASE = [
    "................",
    ".....hhhhhh.....",
    "....h......h.qO.",
    ".....hhhhhh.qOOq",
    ".....oHHHHo..qO.",
    "....oHHHHHHo.t..",
    "....oHSSSSHo.t..",
    "....oHESSEHo.t..",
    "....oHSSSSHo.t..",
    ".....osSSso..t..",
    "....oGWGGWGo.t..",
    "...oWWWGGWWWoSs.",
    "..oWWWWGGWWWWSo.",
    "..oSWWWGGWWWWto.",
    "..osWBBBBBBWWt..",
    "...oWWWGGWWWwt..",
    "...oWWWGGWWWwt..",
    "...oWWWGGWWwwt..",
    "..oWWWWGGWWwwt..",
    "..oWWWWGGWWwwot.",
    "..oWWWWGGWWwwo..",
    ".oWWWWWGGWWwwwo.",
    ".oGGGGGGGGGGGGo.",
    "..oooooooooooo..",
    "...oHo....oHo...",
    "...oo......oo...",
]


def frame(kind: str, f: int):
    img = [[(0, 0, 0, 0)] * W for _ in range(H)]
    rows = [list(r) for r in BASE]
    bob = 0
    if kind == "idle":
        bob = 1 if f in (1, 2) else 0
        if f % 2 == 1:  # 후광이 반짝
            rows[1] = list(".....hhhhhh.....".replace("h", "G" if f == 3 else "h"))
    else:
        bob = 1 if f % 2 == 1 else 0
        # 발: 번갈아 앞으로
        feet = [("..oHo......oo...", "..oo.......oHo.."), ("...oHo...oHo....", "...oo.....oo...."),
                ("......oHo..oHo..", ".......oo..oo..."), ("...oHo...oHo....", "...oo.....oo....")][f]
        rows[24], rows[25] = list(feet[0]), list(feet[1])
        # 옷자락 흔들림
        if f in (0, 2):
            rows[21] = list(".oWWWWWGGWWwwwo.")
            rows[22] = list("oGGGGGGGGGGGGGo.") if f == 0 else list(".oGGGGGGGGGGGGGo"[:16])
    top = 2 + (0 if bob == 0 else 1)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r[:W]):
            if ch != "." and 0 <= y + top - 2 < H:
                img[y + top - 2 + (0 if y < 24 else -bob)][x] = C[ch]
    return img


def write_png(path, pixels):
    h = len(pixels)
    w = len(pixels[0])
    raw = b"".join(b"\x00" + b"".join(struct.pack("4B", *p) for p in row) for row in pixels)

    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(data)


strip = [[(0, 0, 0, 0)] * (W * N) for _ in range(H)]
for i in range(N):
    fr = frame("idle" if i < 4 else "run", i % 4)
    for y in range(H):
        for x in range(W):
            strip[y][i * W + x] = fr[y][x]
write_png(OUT, strip)
print("ok", os.path.normpath(OUT))

if os.environ.get("PREVIEW"):
    k = 10
    big = [[px for px in row for _ in range(k)] for row in strip for _ in range(k)]
    big = [[p if p[3] else (40, 36, 48, 255) for p in row] for row in big]
    write_png(os.environ["PREVIEW"], big)
