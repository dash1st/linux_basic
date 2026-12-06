"""Monster and hero drawings for make_cartoon.py. Each function takes the frame t (0/1)
and returns an Svg the size of the old sprite (see cartoon_lib)."""
from cartoon_lib import Svg, shade, SW, OUTLINE


# --------------------------------------------------------------------------- slimes
def _slime(w, h, t, color, crown=False):
    s = Svg(w, h)
    squash = 0.06 if t else 0.0
    cx, base = w / 2, h - 1.2
    rx, ry = w * (0.44 + squash), h * (0.40 - squash)
    s.ground_shadow(cx, base, rx * 0.95)
    cy = base - ry
    s.path(f"M{cx - rx:.2f} {base:.2f} Q{cx - rx:.2f} {cy - ry * 0.9:.2f} {cx:.2f} {cy - ry:.2f} "
           f"Q{cx + rx:.2f} {cy - ry * 0.9:.2f} {cx + rx:.2f} {base:.2f} Z", s.g(color, 0.18, -0.12))
    s.shine(cx - rx * 0.45, cy - ry * 0.45, rx * 0.22, ry * 0.16)
    s.eyes(cx, cy + ry * 0.05, rx * 0.62, min(rx, ry) * 0.26)
    s.mouth(cx, cy + ry * 0.55, rx * 0.35)
    if crown:
        y = cy - ry * 0.95
        s.poly([(cx - 4, y + 1), (cx - 4, y - 3), (cx - 2, y - 1), (cx, y - 4), (cx + 2, y - 1), (cx + 4, y - 3),
                (cx + 4, y + 1)], s.g("#f6c443"))
    return s


def slime(t):
    return _slime(20, 16, t, "#6cc24a")


def small_slime(t):
    return _slime(12, 10, t, "#9fdc5a")


def big_slime(t):
    return _slime(28, 21, t, "#3f9a52", crown=True)


# --------------------------------------------------------------------------- flyers
def bat(t):
    s = Svg(22, 12)
    up = -2.2 if t else 1.4
    for side in (-1, 1):
        x0 = 11 + side * 2.5
        s.path(f"M{x0:.2f} 5 L{11 + side * 10.4:.2f} {3 + up:.2f} L{11 + side * 8:.2f} {6.5 + up * 0.4:.2f} "
               f"L{11 + side * 6:.2f} {5.6 + up * 0.2:.2f} L{11 + side * 4.4:.2f} 8 Z", s.g("#6b4c9a"))
    s.ellipse(11, 6.6, 3.8, 3.6, s.g("#7d5cb0", radial=True))
    s.poly([(8.6, 3.6), (9.1, 1.2), (10.2, 3.2)], "#7d5cb0", sw=SW * 0.7)
    s.poly([(13.4, 3.6), (12.9, 1.2), (11.8, 3.2)], "#7d5cb0", sw=SW * 0.7)
    s.eyes(11, 6.2, 3.0, 1.05, look=(0, 0.4), angry=True)
    s.poly([(10.2, 8.4), (10.6, 9.6), (11.0, 8.4)], "#ffffff", sw=0)
    s.poly([(11.0, 8.4), (11.4, 9.6), (11.8, 8.4)], "#ffffff", sw=0)
    return s


def ghost(t):
    s = Svg(16, 17)
    dy = -0.6 if t else 0.4
    s.ground_shadow(8, 16, 4.5, 0.9)
    wave = 0.8 if t else -0.8
    s.path(f"M2.6 {14 + dy:.2f} L2.6 {7 + dy:.2f} Q2.6 {1.2 + dy:.2f} 8 {1.2 + dy:.2f} Q13.4 {1.2 + dy:.2f} 13.4 "
           f"{7 + dy:.2f} L13.4 {14 + dy:.2f} Q12 {12.6 + dy + wave:.2f} 10.7 {14 + dy:.2f} Q9.35 "
           f"{15.4 + dy - wave:.2f} 8 {14 + dy:.2f} Q6.65 {12.6 + dy + wave:.2f} 5.3 {14 + dy:.2f} Q4 "
           f"{15.4 + dy - wave:.2f} 2.6 {14 + dy:.2f} Z", s.g("#eef4ff", 0.02, -0.12), opacity=0.92)
    s.shine(5.4, 4.6 + dy, 1.4, 1.0)
    s.ellipse(6, 7 + dy, 1.2, 1.6, "#2a2a44", sw=0)
    s.ellipse(10, 7 + dy, 1.2, 1.6, "#2a2a44", sw=0)
    s.ellipse(8, 10.4 + dy, 1.1, 1.4, "#2a2a44", sw=0)
    return s


def wisp(t):
    s = Svg(16, 16)
    flick = 0.8 if t else 0.0
    s.circle(8, 9, 6.6, "#7fd8ff", sw=0, opacity=0.28)
    s.path(f"M8 {1.5 - flick:.2f} Q12.4 6 12.2 9.6 Q12 14 8 14 Q4 14 3.8 9.6 Q3.8 6.6 6 5 Q6.4 7.4 7.4 7.6 "
           f"Q6.8 4.2 8 {1.5 - flick:.2f} Z", s.g("#5ec8ff", 0.2, -0.1))
    s.ellipse(8, 10.4, 2.6, 2.4, "#e6fbff", sw=0, opacity=0.85)
    s.eyes(8, 10.2, 2.6, 0.75, look=(0, 0.3))
    return s


def imp(t):
    s = Svg(16, 17)
    up = -1.2 if t else 0.6
    s.ground_shadow(8, 16.2, 3.6, 0.8)
    for side in (-1, 1):
        s.path(f"M{8 + side * 2:.2f} 8 L{8 + side * 7.4:.2f} {4 + up:.2f} L{8 + side * 6.2:.2f} {8.4 + up * 0.5:.2f} "
               f"L{8 + side * 4.6:.2f} {7.4:.2f} L{8 + side * 3.2:.2f} 10 Z", s.g("#a3272b"))
    s.ellipse(8, 11.6, 3.4, 3.4, s.g("#e0473f"))
    s.circle(8, 6.6, 4.2, s.g("#e65a45", radial=True))
    s.poly([(4.6, 4.4), (3.8, 0.8), (6.2, 3.2)], "#f3e2c0", sw=SW * 0.7)
    s.poly([(11.4, 4.4), (12.2, 0.8), (9.8, 3.2)], "#f3e2c0", sw=SW * 0.7)
    s.eyes(8, 6.4, 3.0, 1.05, look=(0, 0.3), angry=True, white="#ffe066")
    s.mouth(8, 9.0, 2.4, 0.9, teeth=True)
    s.stroke_path("M10.6 13.6 Q13.6 14.4 13.8 11.8", sw=SW * 0.8)
    s.poly([(13.2, 11.6), (14.6, 10.8), (14.4, 12.4)], "#e0473f", sw=SW * 0.6)
    return s


# --------------------------------------------------------------------------- humanoid monsters
def _legs(s, cx, y, color, t, spread=1.6, length=2.6, width=1.6):
    swing = 0.5 if t else -0.5
    s.rect(cx - spread - width / 2 + swing, y, width, length, s.g(color), rx=0.5)
    s.rect(cx + spread - width / 2 - swing, y, width, length, s.g(color), rx=0.5)


def goblin(t):
    s = Svg(16, 17)
    dy = 0.4 if t else 0.0
    s.ground_shadow(8, 16.2, 4.2)
    _legs(s, 8, 13, "#5a3d22", t)
    s.rect(4.6, 9 + dy, 6.8, 5, s.g("#8a5a2e"), rx=1.6)
    s.poly([(2.2, 4.6 + dy), (0.6, 2.8 + dy), (3.4, 6.8 + dy)], s.g("#7cbf4a"), sw=SW * 0.8)
    s.poly([(13.8, 4.6 + dy), (15.4, 2.8 + dy), (12.6, 6.8 + dy)], s.g("#7cbf4a"), sw=SW * 0.8)
    s.ellipse(8, 6.4 + dy, 5, 4.4, s.g("#7cbf4a", radial=True))
    s.eyes(8, 6.0 + dy, 3.6, 1.15, look=(0, 0.35), angry=True, white="#fff3a0")
    s.mouth(8, 8.9 + dy, 3.0, 1.0, teeth=True)
    s.rect(11.8, 7.4 + dy, 1.6, 7, s.g("#9a6a3a"), rx=0.6, rot=20)
    s.ellipse(13.6, 7.6 + dy, 1.7, 1.9, s.g("#9a6a3a"))
    return s


def shaman(t):
    s = Svg(16, 18)
    dy = 0.4 if t else 0.0
    s.ground_shadow(8, 17.2, 4.2)
    s.path(f"M3.6 {16.4:.2f} L5 {9 + dy:.2f} L11 {9 + dy:.2f} L12.4 16.4 Z", s.g("#5f7f3a"))
    s.ellipse(8, 7 + dy, 4.6, 4.2, s.g("#8cc65a", radial=True))
    s.rect(3.2, 5.2 + dy, 9.6, 4.4, s.g("#f0e2c4"), rx=2.0)
    s.ellipse(6.2, 7.2 + dy, 1.0, 1.2, "#2a1d14", sw=0)
    s.ellipse(9.8, 7.2 + dy, 1.0, 1.2, "#2a1d14", sw=0)
    s.line(5.0, 8.8 + dy, 11, 8.8 + dy, "#c0392b", sw=0.6)
    for i, c in enumerate(("#e74c3c", "#f1c40f", "#3498db")):
        s.ellipse(5.4 + i * 2.6, 2.4 + dy, 0.9, 2.4, c, sw=SW * 0.6, rot=-20 + i * 20)
    s.line(13.4, 3 + dy, 13.4, 16.6, "#7a4e26", sw=1.2)
    s.circle(13.4, 3 + dy, 1.6, s.g("#8ef0ff", radial=True), sw=SW * 0.7)
    return s


def skeleton(t, w=16, h=18):
    s = Svg(w, h)
    dy = 0.3 if t else 0.0
    cx = w / 2
    s.ground_shadow(cx, h - 0.8, 4)
    _legs(s, cx, h - 4.8, "#e9e2cf", t, spread=1.4, length=3.8, width=1.1)
    s.rect(cx - 2.6, 8.6 + dy, 5.2, 5, s.g("#e9e2cf"), rx=1.2)
    for i in range(3):
        s.line(cx - 1.8, 9.8 + i * 1.2 + dy, cx + 1.8, 9.8 + i * 1.2 + dy, "#8a8070", sw=0.45)
    s.ellipse(cx, 5.4 + dy, 4.2, 4.0, s.g("#f4efe1", radial=True))
    s.ellipse(cx - 1.6, 5.4 + dy, 1.2, 1.4, "#2a1d14", sw=0)
    s.ellipse(cx + 1.6, 5.4 + dy, 1.2, 1.4, "#2a1d14", sw=0)
    s.circle(cx - 1.6, 5.5 + dy, 0.45, "#ff5a3c", sw=0)
    s.circle(cx + 1.6, 5.5 + dy, 0.45, "#ff5a3c", sw=0)
    s.rect(cx - 1.6, 7.8 + dy, 3.2, 1.2, "#e9e2cf", rx=0.3, sw=SW * 0.6)
    return s


def archer(t):
    s = skeleton(t)
    dy = 0.3 if t else 0.0
    s.stroke_path(f"M12.8 {3 + dy:.2f} Q15.8 {9 + dy:.2f} 12.8 {15 + dy:.2f}", "#7a4e26", sw=1.1)
    s.line(12.8, 3 + dy, 12.8, 15 + dy, "#f0f0f0", sw=0.35)
    s.line(9, 9 + dy, 14.6, 9 + dy, "#7a4e26", sw=0.7)
    s.poly([(14.6, 8.2 + dy), (15.8, 9 + dy), (14.6, 9.8 + dy)], "#c9ccd2", sw=SW * 0.5)
    return s


def shield(t):
    s = Svg(18, 19)
    dy = 0.3 if t else 0.0
    s.ground_shadow(9, 18.2, 4.8)
    _legs(s, 9, 14.6, "#4a4a5a", t)
    s.rect(5, 8.6 + dy, 8, 6.6, s.g("#8a93a6"), rx=1.6)
    s.circle(9, 5.6 + dy, 4.0, s.g("#9aa3b6", radial=True))
    s.rect(5.6, 4.6 + dy, 6.8, 1.6, "#2a2a3a", rx=0.6, sw=0)
    s.circle(7.4, 5.4 + dy, 0.55, "#ffd23c", sw=0)
    s.circle(10.6, 5.4 + dy, 0.55, "#ffd23c", sw=0)
    s.path(f"M1.2 {8 + dy:.2f} Q4.6 {6.6 + dy:.2f} 8 {8 + dy:.2f} L8 {13 + dy:.2f} Q4.6 {17.6 + dy:.2f} 1.2 "
           f"{13 + dy:.2f} Z", s.g("#c0392b", 0.12, -0.12))
    s.path(f"M3.4 {9.6 + dy:.2f} L5.8 {9.6 + dy:.2f} L5.8 {12.6 + dy:.2f} Q4.6 {14.2 + dy:.2f} 3.4 {12.6 + dy:.2f} Z",
           "#f6c443", sw=SW * 0.5)
    return s


def beetle(t):
    s = Svg(20, 15)
    s.ground_shadow(10, 14.2, 7.4, 1.4)
    leg = 0.7 if t else -0.7
    for i in range(3):
        y = 7.8 + i * 2.1
        s.line(4, y, 1.2, y + 1.4 + (leg if i % 2 else -leg), sw=0.9)
        s.line(16, y, 18.8, y + 1.4 + (-leg if i % 2 else leg), sw=0.9)
    s.ellipse(10, 9.2, 6.8, 5.0, s.g("#3a6fb0", radial=True))
    s.line(10, 4.6, 10, 14, OUTLINE, sw=0.6)
    s.shine(7.2, 7.0, 1.8, 1.1)
    s.shine(12.8, 7.0, 1.8, 1.1, opacity=0.35)
    s.ellipse(10, 4.2, 3.4, 2.6, s.g("#2c3e50"))
    s.eyes(10, 3.8, 2.6, 0.8, look=(0, 0.3), angry=True, white="#ff9a3c")
    s.stroke_path("M8.4 2.0 Q7.4 0.4 5.8 0.8", sw=0.6)
    s.stroke_path("M11.6 2.0 Q12.6 0.4 14.2 0.8", sw=0.6)
    return s


def golem(t):
    s = Svg(20, 19)
    dy = 0.4 if t else 0.0
    s.ground_shadow(10, 18.2, 7)
    stone = "#8d8a80"
    s.rect(4, 14 + dy * 0.2, 4, 4, s.g(stone), rx=1)
    s.rect(12, 14 + dy * 0.2, 4, 4, s.g(stone), rx=1)
    s.ellipse(2.6, 10 + dy, 2.4, 3.4, s.g(stone))
    s.ellipse(17.4, 10 + dy, 2.4, 3.4, s.g(stone))
    s.rect(3.6, 4.6 + dy, 12.8, 10.4, s.g(stone, 0.12, -0.2), rx=3)
    s.path(f"M6 {7 + dy:.2f} L8 {9 + dy:.2f} L7 {11 + dy:.2f}", "none", sw=0.5)
    s.stroke_path(f"M13 {11 + dy:.2f} L14.4 {12.6 + dy:.2f}", sw=0.5)
    s.ellipse(10, 4.4 + dy, 4, 3.2, s.g("#a29f94", radial=True))
    s.ellipse(5.6, 3.6 + dy, 1.4, 0.9, "#6fae4f", sw=0)
    s.glow_eyes(10, 4.4 + dy, 3.2, 0.7, "#59e0ff")
    return s


def zombie(t, body="#5e7f45", shirt="#6d5b8a", w=16, h=18, arms=True):
    s = Svg(w, h)
    dy = 0.3 if t else 0.0
    cx = w / 2
    s.ground_shadow(cx, h - 0.8, 4.2)
    _legs(s, cx, h - 4.6, "#4b3f58", t)
    s.rect(cx - 3.4, 8.4 + dy, 6.8, 6, s.g(shirt), rx=1.4)
    s.poly([(cx - 3.4, 13.2 + dy), (cx - 2.2, 14.4 + dy), (cx - 1, 13.2 + dy)], shirt, sw=SW * 0.5)
    s.ellipse(cx, 5.6 + dy, 4.4, 4.2, s.g(body, radial=True))
    s.eye(cx - 1.6, 5.2 + dy, 1.2, look=(0.2, 0.2), white="#fff6c8")
    s.circle(cx + 1.7, 5.4 + dy, 0.8, "#fff6c8", sw=SW * 0.6)
    s.mouth(cx, 8.0 + dy, 2.6, 0.8, teeth=True)
    s.ellipse(cx + 2.2, 3.0 + dy, 1.2, 0.7, shade(body, -0.15), sw=0)
    if arms:
        reach = 0.6 if t else 0.0
        s.rect(cx - 6.4 - reach, 9 + dy, 4, 1.8, s.g(body), rx=0.8)
        s.rect(cx + 2.4 + reach, 9.6 + dy, 4, 1.8, s.g(body), rx=0.8)
    return s


def zombie_bomber(t):
    s = zombie(t, arms=False)
    dy = 0.3 if t else 0.0
    s.rect(9.4, 8.6 + dy, 5.6, 6.6, s.g("#8a5a2e"), rx=1.2)
    s.line(9.4, 10.4 + dy, 15, 10.4 + dy, "#3a2a1a", sw=0.5)
    s.line(9.4, 13.4 + dy, 15, 13.4 + dy, "#3a2a1a", sw=0.5)
    s.stroke_path(f"M12.2 {8.6 + dy:.2f} Q12.8 {6.6 + dy:.2f} 14 {6.4 + dy:.2f}", sw=0.5)
    s.circle(14.2, 6.2 + dy, 0.9 if t else 0.6, "#ffcf3c", sw=0)
    return s


def zombie_spitter(t):
    s = zombie(t, body="#7cae3a", shirt="#4f6f2a")
    dy = 0.3 if t else 0.0
    s.ellipse(8, 11.4 + dy, 4.6, 3.6, s.g("#9ccf4a", radial=True))
    s.ellipse(8, 8.2 + dy, 1.8, 1.2 + (0.4 if t else 0), "#3f6f1a", sw=SW * 0.6)
    return s


def zombie_thrower(t):
    s = zombie(t)
    dy = 0.3 if t else 0.0
    s.circle(13.4, 3.6 + dy - (0.8 if t else 0), 2.4, s.g("#8d8a80", radial=True))
    return s


def zombie_shield(t):
    s = zombie(t, w=18, h=18, arms=False)
    dy = 0.3 if t else 0.0
    s.rect(0.8, 6.4 + dy, 7.4, 10, s.g("#8a5a2e", 0.1, -0.2), rx=0.8)
    for y in (8.4, 11.4, 14.4):
        s.line(1.2, y + dy, 7.8, y + dy, "#5a3a1a", sw=0.5)
    s.circle(2.4, 7.6 + dy, 0.4, "#c9ccd2", sw=0)
    s.circle(6.6, 15.2 + dy, 0.4, "#c9ccd2", sw=0)
    return s


def zombie_warlock(t):
    s = Svg(18, 17)
    dy = 0.3 if t else 0.0
    s.ground_shadow(9, 16.2, 4.6)
    s.path(f"M3.4 16 L5.6 {7 + dy:.2f} L12.4 {7 + dy:.2f} L14.6 16 Z", s.g("#4a2a6a"))
    s.path(f"M3.6 {8.4 + dy:.2f} Q9 {-1.6 + dy:.2f} 14.4 {8.4 + dy:.2f} Z", s.g("#5b3482"))
    s.ellipse(9, 7.2 + dy, 3.2, 2.8, s.g("#6f9a4f", radial=True))
    s.glow_eyes(9, 7 + dy, 2.4, 0.6, "#c86bff")
    glow = 1.2 if t else 0.8
    s.circle(15, 9.6 + dy, 2.6 * glow, "#c86bff", sw=0, opacity=0.3)
    s.circle(15, 9.6 + dy, 1.7, s.g("#d38bff", radial=True), sw=SW * 0.6)
    return s


def zombie_brute(t):
    s = Svg(28, 27)
    dy = 0.5 if t else 0.0
    s.ground_shadow(14, 26, 9, 1.6)
    _legs(s, 14, 21, "#3d3348", t, spread=3.4, length=5, width=3.4)
    s.ellipse(14, 15 + dy, 9, 7.4, s.g("#5c7a3c", radial=True))
    s.rect(7, 16 + dy, 14, 5, s.g("#6a4a2a"), rx=1.6)
    s.ellipse(3.6, 15 + dy, 3, 4.6, s.g("#5c7a3c"))
    s.ellipse(24.4, 15 + dy, 3, 4.6, s.g("#5c7a3c"))
    s.ellipse(14, 7.2 + dy, 5.4, 4.8, s.g("#6f8f4a", radial=True))
    s.eyes(14, 6.8 + dy, 4.0, 1.2, look=(0, 0.3), angry=True, white="#fff6c8")
    s.mouth(14, 10 + dy, 3.6, 1.3, teeth=True)
    s.line(9, 13 + dy, 12, 15 + dy, "#3a4a2a", sw=0.6)
    return s


def zombie_ram(t):
    s = Svg(28, 20)
    dy = 0.3 if t else 0.0
    s.ground_shadow(14, 19.2, 11, 1.4)
    for x in (6, 22):
        z = zombie(t, w=12, h=16)
        s.body.append(f'<g transform="translate({x - 6} 3)">' + "".join(z.body) + "</g>")
        s.defs.extend(d for d in z.defs if d not in s.defs)
    s.rect(1, 8.6 + dy, 26, 4.2, s.g("#9a6a3a", 0.1, -0.2), rx=2)
    s.rect(0.4, 8.0 + dy, 4, 5.4, s.g("#8d8a80"), rx=1)
    for x in (9, 15, 21):
        s.line(x, 9 + dy, x, 12.4 + dy, "#5a3a1a", sw=0.5)
    return s


def zombie_ballista(t):
    s = Svg(28, 21)
    dy = 0.3 if t else 0.0
    s.ground_shadow(14, 20.2, 12, 1.4)
    s.rect(4, 10 + dy, 20, 5, s.g("#8a5a2e"), rx=1)
    for x in (7, 21):
        s.circle(x, 16.4, 3, s.g("#6a4a2a", radial=True))
        s.circle(x, 16.4, 0.8, "#3a2a1a", sw=0)
    s.stroke_path(f"M3 {6 + dy:.2f} Q14 {1 + dy:.2f} 25 {6 + dy:.2f}", "#5a3a1a", sw=1.6)
    s.line(3, 6 + dy, 14, 9 + dy, "#e0e0e0", sw=0.4)
    s.line(25, 6 + dy, 14, 9 + dy, "#e0e0e0", sw=0.4)
    s.rect(13, 1.6 + dy, 2, 10, s.g("#c9ccd2"), rx=0.5)
    s.poly([(12.4, 2 + dy), (14, -0.4 + dy), (15.6, 2 + dy)], "#c9ccd2", sw=SW * 0.6)
    z = zombie(t, w=12, h=16)
    s.body.insert(0, '<g transform="translate(16 3)">' + "".join(z.body) + "</g>")
    s.defs.extend(d for d in z.defs if d not in s.defs)
    return s


# --------------------------------------------------------------------------- bosses
def boss(t):
    s = Svg(32, 32)
    dy = 0.6 if t else 0.0
    s.ground_shadow(16, 30.6, 12, 2)
    _legs(s, 16, 25, "#5a2a1a", t, spread=4, length=5, width=4)
    s.ellipse(16, 18 + dy, 11.4, 9, s.g("#c0503a", radial=True))
    s.rect(8, 20 + dy, 16, 5.6, s.g("#4a3a2a"), rx=1.6)
    s.circle(16, 22.6 + dy, 1.8, s.g("#f6c443", radial=True))
    s.ellipse(4.2, 18 + dy, 3.6, 5, s.g("#c0503a"))
    s.ellipse(27.8, 18 + dy, 3.6, 5, s.g("#c0503a"))
    s.ellipse(16, 9.6 + dy, 7.4, 6.6, s.g("#d8644a", radial=True))
    s.poly([(9.4, 6 + dy), (6.4, 0.8 + dy), (11.8, 4.4 + dy)], s.g("#f3e2c0"))
    s.poly([(22.6, 6 + dy), (25.6, 0.8 + dy), (20.2, 4.4 + dy)], s.g("#f3e2c0"))
    s.poly([(11, 4.2 + dy), (11, 1.6 + dy), (13.4, 3 + dy), (16, 0.6 + dy), (18.6, 3 + dy), (21, 1.6 + dy),
            (21, 4.2 + dy)], s.g("#f6c443"))
    s.eyes(16, 9.2 + dy, 5.4, 1.6, look=(0, 0.3), angry=True, white="#fff07a")
    s.mouth(16, 13.4 + dy, 5.4, 2.2, teeth=True)
    return s


def giant(t):
    s = Svg(32, 32)
    dy = 0.6 if t else 0.0
    steel = "#7f8c9a"
    s.ground_shadow(16, 30.6, 12, 2)
    _legs(s, 16, 24, "#4f5a66", t, spread=4.4, length=6, width=4.6)
    s.rect(6, 12 + dy, 20, 13, s.g(steel, 0.14, -0.2), rx=3)
    s.ellipse(4, 15 + dy, 4, 5, s.g(steel))
    s.ellipse(28, 15 + dy, 4, 5, s.g(steel))
    for x in (10, 16, 22):
        s.circle(x, 14.4 + dy, 0.7, "#c9ccd2", sw=0.4)
    s.rect(9, 2 + dy, 14, 11, s.g("#95a3b3", 0.12, -0.18), rx=4)
    s.rect(10.6, 6 + dy, 10.8, 2.4, "#1d2430", rx=1, sw=0)
    s.glow_eyes(16, 7.2 + dy, 5.2, 0.9, "#ff7a3c")
    s.rect(15, -0.4 + dy, 2, 3.4, "#c0392b", rx=0.6, sw=SW * 0.6)
    return s


def lich(t):
    s = Svg(32, 32)
    dy = -0.6 if t else 0.4
    s.ground_shadow(16, 30.8, 10, 1.8)
    s.path(f"M6 30 L10 {12 + dy:.2f} L22 {12 + dy:.2f} L26 30 Q21 28 16 30 Q11 28 6 30 Z", s.g("#4a2a6a", 0.1, -0.2))
    s.path(f"M8 {14 + dy:.2f} Q16 {8 + dy:.2f} 24 {14 + dy:.2f} L22 {18 + dy:.2f} Q16 {15 + dy:.2f} 10 "
           f"{18 + dy:.2f} Z", s.g("#6b3a96"))
    s.ellipse(16, 9 + dy, 5.4, 5.2, s.g("#efe8d6", radial=True))
    s.ellipse(13.8, 9 + dy, 1.6, 1.8, "#1a1020", sw=0)
    s.ellipse(18.2, 9 + dy, 1.6, 1.8, "#1a1020", sw=0)
    s.glow_eyes(16, 9.2 + dy, 4.4, 0.7, "#59ffb0")
    s.rect(13.4, 12 + dy, 5.2, 1.6, "#efe8d6", rx=0.4, sw=SW * 0.5)
    s.poly([(10.6, 5 + dy), (11.4, 1 + dy), (13.4, 3.6 + dy), (16, 0 + dy), (18.6, 3.6 + dy), (20.6, 1 + dy),
            (21.4, 5 + dy)], s.g("#6fdc9a"))
    s.line(27, 4 + dy, 27, 30, "#5a3a1a", sw=1.4)
    glow = 1.25 if t else 1.0
    s.circle(27, 4 + dy, 3.4 * glow, "#59ffb0", sw=0, opacity=0.3)
    s.circle(27, 4 + dy, 2.2, s.g("#8affc8", radial=True))
    return s


# --------------------------------------------------------------------------- heroes
def _hero(t, skin, cloth, cloth2, hair, hat=None, weapon=None, cape=None):
    s = Svg(16, 17)
    dy = 0.35 if t else 0.0
    s.ground_shadow(8, 16.3, 4.2)
    if cape:
        s.path(f"M4.6 {8 + dy:.2f} L3 15.2 L13 15.2 L11.4 {8 + dy:.2f} Z", s.g(cape))
    _legs(s, 8, 12.8, cloth2, t, spread=1.5, length=2.8, width=1.7)
    s.rect(4.8, 8.2 + dy, 6.4, 5.4, s.g(cloth), rx=1.6)
    s.line(4.8, 11.4 + dy, 11.2, 11.4 + dy, shade(cloth2, -0.1), sw=0.8)
    s.circle(8, 5.4 + dy, 3.9, s.g(skin, radial=True))
    if hair:
        s.path(f"M4.2 {5.2 + dy:.2f} Q4.4 {1.0 + dy:.2f} 8 {1.2 + dy:.2f} Q11.6 {1.0 + dy:.2f} 11.8 "
               f"{5.2 + dy:.2f} Q9.8 {3.2 + dy:.2f} 8 {3.8 + dy:.2f} Q6 {3.2 + dy:.2f} 4.2 {5.2 + dy:.2f} Z",
               s.g(hair))
    s.eyes(8, 5.8 + dy, 2.8, 0.95, look=(0.1, 0.3))
    s.circle(5.6, 7.2 + dy, 0.6, "#ff8f8f", sw=0, opacity=0.6)
    s.circle(10.4, 7.2 + dy, 0.6, "#ff8f8f", sw=0, opacity=0.6)
    if hat:
        hat(s, dy)
    if weapon:
        weapon(s, dy, t)
    return s


def hero_knight(t):
    def hat(s, dy):
        s.path(f"M3.8 {5.6 + dy:.2f} Q3.8 {0.6 + dy:.2f} 8 {0.6 + dy:.2f} Q12.2 {0.6 + dy:.2f} 12.2 {5.6 + dy:.2f} "
               f"L10.6 {4.4 + dy:.2f} L5.4 {4.4 + dy:.2f} Z", s.g("#c9d2de"))
        s.rect(7.4, -0.6 + dy, 1.2, 2.4, "#d84040", rx=0.5, sw=SW * 0.5)

    def weapon(s, dy, t):
        s.path(f"M0.6 {8.4 + dy:.2f} Q3.2 {7.4 + dy:.2f} 5.4 {8.4 + dy:.2f} L5.4 {12 + dy:.2f} Q3 {15.4 + dy:.2f} 0.6 "
               f"{12 + dy:.2f} Z", s.g("#3a64b8"))
        s.path(f"M2.4 {9.6 + dy:.2f} L3.6 {9.6 + dy:.2f} L3.6 {12.4 + dy:.2f} L2.4 {12.4 + dy:.2f} Z", "#f6c443", sw=0)
        a = -8 if t else 4
        s.rect(12.4, 3.4 + dy, 1.4, 8.4, s.g("#e8edf2"), rx=0.5, rot=a)
        s.rect(11.2, 10.6 + dy, 3.8, 1.2, "#f6c443", rx=0.4, sw=SW * 0.6, rot=a)
    return _hero(t, "#ffd7b0", "#4a78c8", "#2e4a80", None, hat, weapon)


def hero_rogue(t):
    def hat(s, dy):
        s.path(f"M3.6 {6.4 + dy:.2f} Q3.4 {0.4 + dy:.2f} 8 {0.4 + dy:.2f} Q12.6 {0.4 + dy:.2f} 12.4 {6.4 + dy:.2f} "
               f"L11 {4.2 + dy:.2f} Q8 {2.8 + dy:.2f} 5 {4.2 + dy:.2f} Z", s.g("#3a5a3a"))
        s.rect(4.6, 6.8 + dy, 6.8, 1.8, "#2a2a2a", rx=0.6, sw=SW * 0.5)

    def weapon(s, dy, t):
        a = 30 if t else 15
        for x, rot in ((2.4, -a), (13.6, a)):
            s.rect(x - 0.5, 8.6 + dy, 1.0, 4.6, s.g("#e8edf2"), rx=0.4, rot=rot)
    return _hero(t, "#f2c9a0", "#4a6a3a", "#2a3a2a", None, hat, weapon, cape="#2f4a2f")


def hero_ranger(t):
    def hat(s, dy):
        s.path(f"M3.4 {5 + dy:.2f} Q8 {-1.4 + dy:.2f} 12.6 {5 + dy:.2f} L13.6 {6.2 + dy:.2f} L10.4 {3.8 + dy:.2f} "
               f"L5.6 {3.8 + dy:.2f} Z", s.g("#5aa04a"))
        s.ellipse(12.8, 2.8 + dy, 0.8, 2.2, "#e74c3c", sw=SW * 0.5, rot=30)

    def weapon(s, dy, t):
        pull = 0.8 if t else 0.0
        s.stroke_path(f"M13 {3.4 + dy:.2f} Q16 {9 + dy:.2f} 13 {14.6 + dy:.2f}", "#8a5a2e", sw=1.1)
        s.stroke_path(f"M13 {3.4 + dy:.2f} L{12 - pull:.2f} {9 + dy:.2f} L13 {14.6 + dy:.2f}", "#f0f0f0", sw=0.35)
    return _hero(t, "#ffd7b0", "#4f8a3c", "#5a3d22", "#a0522d", hat, weapon)


def hero_frost_archer(t):
    def hat(s, dy):
        s.path(f"M3.6 {5.6 + dy:.2f} Q3.6 {0.4 + dy:.2f} 8 {0.4 + dy:.2f} Q12.4 {0.4 + dy:.2f} 12.4 {5.6 + dy:.2f} "
               f"Q8 {3.4 + dy:.2f} 3.6 {5.6 + dy:.2f} Z", s.g("#e8f6ff"))
        s.poly([(8, -0.4 + dy), (8.8, 1.4 + dy), (7.2, 1.4 + dy)], "#7fd8ff", sw=SW * 0.5)

    def weapon(s, dy, t):
        pull = 0.8 if t else 0.0
        s.stroke_path(f"M13 {3.4 + dy:.2f} Q16 {9 + dy:.2f} 13 {14.6 + dy:.2f}", "#5ec8ff", sw=1.1)
        s.stroke_path(f"M13 {3.4 + dy:.2f} L{12 - pull:.2f} {9 + dy:.2f} L13 {14.6 + dy:.2f}", "#ffffff", sw=0.35)
        s.poly([(13.4, 2.4 + dy), (14.4, 3.6 + dy), (13, 4 + dy)], "#bdf0ff", sw=SW * 0.4)
    return _hero(t, "#ffe0c4", "#7ab8e8", "#3a6a98", "#f0f6ff", hat, weapon)


def hero_cleric(t):
    def hat(s, dy):
        s.ellipse(8, 0.8 + dy, 3.4, 0.9, "none", sw=0.5, stroke="#ffd84a")

    def weapon(s, dy, t):
        s.line(13.2, 3 + dy, 13.2, 15.6, "#c8a050", sw=1.0)
        glow = 1.2 if t else 1.0
        s.circle(13.2, 3 + dy, 2.4 * glow, "#fff3a0", sw=0, opacity=0.4)
        s.rect(12.5, 1.2 + dy, 1.4, 3.6, "#ffd84a", rx=0.3, sw=SW * 0.5)
        s.rect(11.6, 2.1 + dy, 3.2, 1.2, "#ffd84a", rx=0.3, sw=SW * 0.5)
    s = _hero(t, "#ffd7b0", "#f4f0e6", "#c8bfa8", "#e6b84a", hat, weapon)
    return s


def hero_mage(t):
    def hat(s, dy):
        s.path(f"M2.6 {4.6 + dy:.2f} L13.4 {4.6 + dy:.2f} L10 {3.6 + dy:.2f} L9.4 {-1.6 + dy:.2f} L5.4 "
               f"{3.6 + dy:.2f} Z", s.g("#6a3aa8"))
        s.circle(9.4, -0.8 + dy, 0.7, "#ffd84a", sw=SW * 0.4)

    def weapon(s, dy, t):
        s.line(13.4, 4 + dy, 13.4, 15.6, "#7a4e26", sw=1.0)
        glow = 1.3 if t else 1.0
        s.circle(13.4, 3.6 + dy, 2.6 * glow, "#ff8a3c", sw=0, opacity=0.35)
        s.circle(13.4, 3.6 + dy, 1.5, s.g("#ffb24a", radial=True), sw=SW * 0.6)
    return _hero(t, "#ffd7b0", "#7a4ac8", "#4a2a80", "#c0c0c8", hat, weapon)


def hero_storm_shaman(t):
    def hat(s, dy):
        for i, c in enumerate(("#3ab0ff", "#ffd84a", "#3ab0ff")):
            s.ellipse(5.6 + i * 2.4, 1.2 + dy, 0.8, 2.2, c, sw=SW * 0.5, rot=-25 + i * 25)
        s.rect(4, 3 + dy, 8, 1.4, "#c0392b", rx=0.5, sw=SW * 0.5)

    def weapon(s, dy, t):
        s.line(13.4, 3 + dy, 13.4, 15.6, "#6a4a2a", sw=1.0)
        s.poly([(12.4, 0.4 + dy), (14.6, 2.6 + dy), (13.2, 2.8 + dy), (14.2, 5.2 + dy), (11.8, 2.6 + dy),
                (13.2, 2.4 + dy)], "#ffe14a", sw=SW * 0.5)
        if t:
            s.circle(13.4, 2.8 + dy, 3.2, "#7fd8ff", sw=0, opacity=0.35)
    return _hero(t, "#c98a5a", "#2e7a8a", "#3a2a1a", "#2a1a10", hat, weapon)


CHARACTERS = {
    "slime": slime, "small_slime": small_slime, "big_slime": big_slime, "bat": bat, "ghost": ghost,
    "wisp": wisp, "imp": imp, "goblin": goblin, "shaman": shaman, "archer": archer, "shield": shield,
    "beetle": beetle, "golem": golem, "zombie": zombie, "zombie_bomber": zombie_bomber,
    "zombie_spitter": zombie_spitter, "zombie_thrower": zombie_thrower, "zombie_shield": zombie_shield,
    "zombie_warlock": zombie_warlock, "zombie_brute": zombie_brute, "zombie_ram": zombie_ram,
    "zombie_ballista": zombie_ballista, "boss": boss, "giant": giant, "lich": lich,
    "hero_knight": hero_knight, "hero_rogue": hero_rogue, "hero_ranger": hero_ranger,
    "hero_frost_archer": hero_frost_archer, "hero_cleric": hero_cleric, "hero_mage": hero_mage,
    "hero_storm_shaman": hero_storm_shaman,
}
