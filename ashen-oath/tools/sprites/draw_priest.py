"""성직자(사제) 그림을 코드로 찍는다 — 0.21.1에서 0x72 영웅들과 같은 화풍으로 다시 그림.
0x72 규칙: 16x28 칸 아래쪽 약 20줄에 2등신 옆모습, 외곽선 #222222 한 줄, 칙칙한 2~3단 명암, 눈은 파란 점 둘,
무기는 그림에 들지 않음(무기는 따로 그린다).
성직자다움: 흰 두건과 사제복, 금빛 테두리, 파란 띠, 머리 위 작은 금빛 후광.
priest.png(남) · priest_f.png(여 — 두건 아래로 갈색 머리): 대기 4 + 달리기 4 + 맞음 1 = 9칸을 가로로.
외부 라이브러리 없이 zlib으로 PNG를 쓴다. 실행: python tools/sprites/draw_priest.py  (PREVIEW=경로 로 확대 미리보기)
"""
import struct, zlib, os

W, H = 16, 28
DIR = os.path.join(os.path.dirname(__file__), "..", "..", "production", "art", "source", "ext", "priest")  # pack_ext.gd가 확장 묶음에 넣는다

# 0x72 영웅들이 쓰는 색에서 골랐다 (흰 fdf7ed·그림자 d3bfa9·금 facb3e/ee8e2e·피부 fccba3/e2b694·눈 5698cc·파랑 5956bd)
C = {
    "a": (34, 34, 34, 255),     # 외곽선
    "W": (253, 247, 237, 255),  # 사제복 밝은 면
    "w": (211, 191, 169, 255),  # 사제복 그림자
    "v": (161, 140, 122, 255),  # 사제복 깊은 그림자 (등 쪽)
    "G": (250, 203, 62, 255),   # 금
    "g": (238, 142, 46, 255),   # 금 그림자
    "e": (252, 203, 163, 255),  # 피부
    "d": (226, 182, 148, 255),  # 피부 그림자
    "f": (86, 152, 204, 255),   # 눈
    "B": (89, 86, 189, 255),    # 띠
    "b": (63, 60, 140, 255),    # 띠 그림자
    "H": (138, 80, 62, 255),    # 머리카락 (여)
    "h": (181, 128, 87, 255),
    "L": (255, 236, 150, 255),  # 후광 빛
}

# 위 = 칸의 4번째 줄부터. 후광(3줄) + 머리·몸 20줄 = 23줄, 맨 아래가 27번째 줄
HALO = [
    "......aaaaa.....",
    ".....aGLGGGa....",
    "......aaaaa.....",
]
HEAD_M = [
    "................",
    "......aaaaa.....",
    ".....aWWWWWa....",
    "...avWWWWWWWWa..",
    "...avWWwaaaaaWa.",
    "...avWwaeeeeeaa.",
    "...avWwaefeefa..",
    "...avWwaeeeeda..",
    "...avWWwaddda...",
]
HEAD_F = [
    "................",
    "......aaaaa.....",
    ".....aWWWWWa....",
    "...avWWWWWWWWa..",
    "...avWWaHHHHhWa.",
    "..aHvWaHHheeeaa.",
    "..aHvWaHefeefa..",
    "..aHHvaHeeeeda..",
    "..aHhHvHaddda...",
]
BODY = [
    "..avvWWWwaaaWa..",
    "..aGGGGGGGGGGa..",
    "..avwWWBWWWWWa..",
    ".avvwWWBWWWWWWa.",
    ".avvwWWBWWWWdea.",
    ".avvwWWbWWWWdda.",
    ".avvwWWBWWWWWWa.",
    ".avvwWWBWWWWWWa.",
    ".agggGGGGGGGGGa.",
    "..aaaaaaaaaaaa..",
]
# 달리기 발 (몸 아래 1줄 위로 올라가고 발이 번갈아)
RUN_FEET = [
    ["..aaaaaaaaaaaa..", "..aWa......aWa..", "..aa........aa.."],
    ["..aaaaaaaaaaaa..", "...aWa...aWa....", "...aa.....aa...."],
    ["..aaaaaaaaaaaa..", ".....aWa..aWa...", ".....aa...aa...."],
    ["..aaaaaaaaaaaa..", "...aWa...aWa....", "...aa.....aa...."],
]


def blank():
    return [["."] * W for _ in range(H)]


def put(grid, rows, top):
    for y, r in enumerate(rows):
        assert len(r) == W, (len(r), r)
        for x, ch in enumerate(r):
            if ch != "." and 0 <= top + y < H:
                grid[top + y][x] = ch


def frame(head, kind, f):
    g = blank()
    if kind == "idle":
        bob = 1 if f in (1, 2) else 0          # 0x72 대기: 2·3칸에서 몸이 한 줄 내려감
        put(g, HALO if f != 2 else [r.replace("L", "G") for r in HALO], 5 + bob)
        put(g, head, 8 + bob)
        put(g, BODY[:-1], 17 + bob)
        put(g, [BODY[-1]], 27)
    elif kind == "run":
        lift = 1 if f % 2 == 1 else 2           # 달리기: 몸이 떠오르고 발이 번갈아
        put(g, HALO, 5 - lift)
        put(g, head, 8 - lift)
        put(g, BODY[:-2], 17 - lift)
        put(g, RUN_FEET[f], 25 - lift + 1)
        # 옷자락이 뒤로 날림
        if f in (0, 2):
            g[24 - lift][1] = "a"
            g[24 - lift][2] = "g"
    else:  # 맞음: 몸이 뒤로 젖혀지고 후광이 비뚤
        put(g, [r[1:] + "." for r in HALO], 6)
        put(g, [("." + r[:-1]) for r in head], 9)
        put(g, BODY, 18)
    return [[C[ch] if ch != "." else (0, 0, 0, 0) for ch in row] for row in g]


def strip_for(head):
    frames = [frame(head, "idle", i) for i in range(4)] + [frame(head, "run", i) for i in range(4)] + [frame(head, "hit", 0)]
    out = [[(0, 0, 0, 0)] * (W * len(frames)) for _ in range(H)]
    for i, fr in enumerate(frames):
        for y in range(H):
            for x in range(W):
                out[y][i * W + x] = fr[y][x]
    return out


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


if __name__ == "__main__":
    for name, head in [("priest.png", HEAD_M), ("priest_f.png", HEAD_F)]:
        s = strip_for(head)
        write_png(os.path.join(DIR, name), s)
        print("ok", os.path.normpath(os.path.join(DIR, name)))
        if os.environ.get("PREVIEW"):
            k = 10
            big = [[px for px in row for _ in range(k)] for row in s for _ in range(k)]
            big = [[p if p[3] else (58, 52, 64, 255) for p in row] for row in big]
            write_png(os.environ["PREVIEW"].replace(".png", "_" + name), big)
