"""Ground, terrain, projectiles, weapons, icons and UI drawings for make_cartoon.py.
WORLD maps a sprite name to (draw(t) -> Svg, frame count)."""
import math
import random

from cartoon_lib import Svg, shade, SW, OUTLINE

WORLD = {}


def sprite(name, frames=1):
    def wrap(fn):
        WORLD[name] = (fn, frames)
        return fn
    return wrap


# --------------------------------------------------------------------------- symbols
def star(s, cx, cy, r, color, points=5, inner=0.45, sw=SW):
    pts = []
    for i in range(points * 2):
        a = -math.pi / 2 + i * math.pi / points
        rr = r if i % 2 == 0 else r * inner
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    s.poly(pts, s.g(color), sw=sw)


def flame(s, cx, cy, h, color="#ff8a2a", core="#ffe14a", sw=SW):
    w = h * 0.62
    s.path(f"M{cx:.2f} {cy - h / 2:.2f} Q{cx + w * 0.9:.2f} {cy:.2f} {cx + w * 0.55:.2f} {cy + h * 0.32:.2f} "
           f"Q{cx:.2f} {cy + h * 0.62:.2f} {cx - w * 0.55:.2f} {cy + h * 0.32:.2f} Q{cx - w * 0.9:.2f} {cy:.2f} "
           f"{cx:.2f} {cy - h / 2:.2f} Z", s.g(color, 0.12, -0.1), sw=sw)
    s.path(f"M{cx:.2f} {cy - h * 0.1:.2f} Q{cx + w * 0.42:.2f} {cy + h * 0.14:.2f} {cx + w * 0.24:.2f} "
           f"{cy + h * 0.3:.2f} Q{cx:.2f} {cy + h * 0.44:.2f} {cx - w * 0.24:.2f} {cy + h * 0.3:.2f} "
           f"Q{cx - w * 0.42:.2f} {cy + h * 0.14:.2f} {cx:.2f} {cy - h * 0.1:.2f} Z", core, sw=0)


def snowflake(s, cx, cy, r, color="#bdf0ff"):
    for i in range(3):
        a = i * math.pi / 3
        dx, dy = math.cos(a) * r, math.sin(a) * r
        s.line(cx - dx, cy - dy, cx + dx, cy + dy, OUTLINE, sw=r * 0.42)
        s.line(cx - dx, cy - dy, cx + dx, cy + dy, color, sw=r * 0.22)
    s.circle(cx, cy, r * 0.22, "#ffffff", sw=0)


def bolt(s, cx, cy, h, color="#ffe14a"):
    w = h * 0.5
    s.poly([(cx + w * 0.2, cy - h / 2), (cx - w * 0.5, cy + h * 0.06), (cx - w * 0.02, cy + h * 0.06),
            (cx - w * 0.22, cy + h / 2), (cx + w * 0.5, cy - h * 0.08), (cx + w * 0.04, cy - h * 0.08)],
           s.g(color, 0.15, -0.1))


def shield_shape(s, cx, cy, h, color="#3a64b8", trim="#f6c443"):
    w = h * 0.8
    s.path(f"M{cx - w / 2:.2f} {cy - h * 0.38:.2f} Q{cx:.2f} {cy - h * 0.56:.2f} {cx + w / 2:.2f} {cy - h * 0.38:.2f} "
           f"L{cx + w / 2:.2f} {cy + h * 0.02:.2f} Q{cx:.2f} {cy + h * 0.56:.2f} {cx - w / 2:.2f} {cy + h * 0.02:.2f} Z",
           s.g(color))
    s.line(cx, cy - h * 0.36, cx, cy + h * 0.36, trim, sw=h * 0.1)


def heart(s, cx, cy, r, color="#e8414b", sw=SW):
    s.path(f"M{cx:.2f} {cy + r * 0.9:.2f} C{cx - r * 1.6:.2f} {cy - r * 0.1:.2f} {cx - r * 0.8:.2f} "
           f"{cy - r * 1.2:.2f} {cx:.2f} {cy - r * 0.35:.2f} C{cx + r * 0.8:.2f} {cy - r * 1.2:.2f} "
           f"{cx + r * 1.6:.2f} {cy - r * 0.1:.2f} {cx:.2f} {cy + r * 0.9:.2f} Z", s.g(color), sw=sw)
    s.shine(cx - r * 0.5, cy - r * 0.35, r * 0.28, r * 0.2)


def coin_shape(s, cx, cy, r, sw=SW):
    s.circle(cx, cy, r, s.g("#f6c443", 0.2, -0.15, radial=True), sw=sw)
    s.circle(cx, cy, r * 0.62, "none", sw=sw * 0.6, stroke=shade("#f6c443", -0.25))
    s.shine(cx - r * 0.35, cy - r * 0.4, r * 0.25, r * 0.18)


def ball(s, cx, cy, r, color="#3a3f4a"):
    s.circle(cx, cy, r, s.g(color, 0.22, -0.12, radial=True))
    s.shine(cx - r * 0.35, cy - r * 0.38, r * 0.3, r * 0.22, opacity=0.6)


def skull(s, cx, cy, r):
    s.ellipse(cx, cy, r, r * 0.92, s.g("#f4efe1", radial=True))
    s.ellipse(cx - r * 0.38, cy, r * 0.26, r * 0.3, OUTLINE, sw=0)
    s.ellipse(cx + r * 0.38, cy, r * 0.26, r * 0.3, OUTLINE, sw=0)
    s.rect(cx - r * 0.4, cy + r * 0.55, r * 0.8, r * 0.5, "#f4efe1", rx=r * 0.15, sw=SW * 0.6)


def hourglass(s, cx, cy, h):
    w = h * 0.55
    s.rect(cx - w * 0.7, cy - h / 2, w * 1.4, h * 0.12, s.g("#9a6a3a"), rx=0.3)
    s.rect(cx - w * 0.7, cy + h * 0.38, w * 1.4, h * 0.12, s.g("#9a6a3a"), rx=0.3)
    s.poly([(cx - w / 2, cy - h * 0.38), (cx + w / 2, cy - h * 0.38), (cx, cy), (cx + w / 2, cy + h * 0.38),
            (cx - w / 2, cy + h * 0.38), (cx, cy)], "#dff4ff", sw=SW * 0.7)
    s.poly([(cx - w * 0.3, cy + h * 0.36), (cx + w * 0.3, cy + h * 0.36), (cx, cy + h * 0.12)], "#f6c443", sw=0)


def hammer(s, cx, cy, h):
    s.rect(cx - h * 0.07, cy - h * 0.2, h * 0.14, h * 0.7, s.g("#9a6a3a"), rx=0.3, rot=35)
    s.rect(cx - h * 0.32, cy - h * 0.42, h * 0.64, h * 0.28, s.g("#9aa3b6"), rx=0.4, rot=35)


def bomb(s, cx, cy, r):
    ball(s, cx, cy + r * 0.1, r, "#2c2f3a")
    s.rect(cx + r * 0.3, cy - r * 0.95, r * 0.45, r * 0.4, "#9aa3b6", rx=0.2, rot=40, sw=SW * 0.6)
    s.stroke_path(f"M{cx + r * 0.6:.2f} {cy - r * 0.9:.2f} Q{cx + r:.2f} {cy - r * 1.4:.2f} "
                  f"{cx + r * 1.25:.2f} {cy - r * 1.1:.2f}", sw=SW * 0.6)
    star(s, cx + r * 1.25, cy - r * 1.15, r * 0.45, "#ffcf3c", sw=SW * 0.5)


def icon_frame(s, w, h, color, round_=True):
    s.rect(0.6, 0.6, w - 1.2, h - 1.2, s.g(color, 0.16, -0.18), rx=(w * 0.22 if round_ else 1.0), sw=SW * 1.1)
    s.path(f"M1.6 {h * 0.42:.2f} Q{w / 2:.2f} {h * 0.18:.2f} {w - 1.6:.2f} {h * 0.42:.2f} L{w - 1.6:.2f} 2.4 "
           f"Q{w - 1.6:.2f} 1.6 {w - 2.4:.2f} 1.6 L2.4 1.6 Q1.6 1.6 1.6 2.4 Z", "#ffffff", sw=0, opacity=0.18)


def _icon(name, size, color, draw):
    @sprite(name)
    def fn(t):
        s = Svg(size, size)
        icon_frame(s, size, size, color)
        draw(s, size / 2, size / 2, size)
        return s
    return fn


# --------------------------------------------------------------------------- ground tiles
THEMES = {
    "grass": ("#86c25a", "#6fae47", "#a3d76c"),
    "sand": ("#e8c98a", "#d9b46e", "#f4dca8"),
    "snow": ("#eef5fb", "#d4e4f0", "#ffffff"),
    "swamp": ("#6f8a4f", "#5c7642", "#86a05f"),
    "basalt": ("#5a5560", "#4a4550", "#6f6a76"),
}


def _tile(color, dark, light, seed, detail):
    s = Svg(16, 16)
    s.rect(0, 0, 16, 16, color, rx=0, sw=0)
    rnd = random.Random(seed)
    if detail:
        for _ in range(3):
            x, y = rnd.uniform(3, 13), rnd.uniform(3, 13)
            s.ellipse(x, y, rnd.uniform(1.6, 2.8), rnd.uniform(0.9, 1.5), dark, sw=0, opacity=0.45)
        for _ in range(4):
            x, y = rnd.uniform(2.5, 13.5), rnd.uniform(2.5, 13.5)
            s.stroke_path(f"M{x:.2f} {y:.2f} q0.4 -1.2 0.9 -1.4", light, sw=0.5, opacity=0.8)
    return s


for theme, (c, d, l) in THEMES.items():
    for suffix, seed, detail in (("a", 1, True), ("b", 2, True), ("plain", 3, False)):
        WORLD[f"{theme}_{suffix}"] = ((lambda t, c=c, d=d, l=l, seed=seed + len(theme), detail=detail:
                                       _tile(c, d, l, seed, detail)), 1)

PATHS = {"dirt": "#c9a06a", "sand": "#f0d79c", "snow": "#ffffff", "mud": "#8a6a44", "ash": "#7a6e6a"}
for theme, color in PATHS.items():
    for suffix, seed in (("a", 5), ("b", 6)):
        def path_tile(t, color=color, seed=seed):
            s = Svg(8, 8)
            s.rect(0, 0, 8, 8, color, rx=0, sw=0)
            rnd = random.Random(seed)
            for _ in range(2):
                x, y = rnd.uniform(1.6, 6.4), rnd.uniform(1.6, 6.4)
                s.ellipse(x, y, 0.8, 0.55, shade(color, -0.12), sw=0)
                s.ellipse(x - 0.2, y - 0.2, 0.4, 0.25, shade(color, 0.1), sw=0)
            return s
        WORLD[f"path_{theme}_{suffix}"] = (path_tile, 1)


@sprite("dirt_path")
def dirt_path(t):
    return _tile("#c9a06a", "#b08850", "#e0c08a", 9, True)


@sprite("courtyard_floor")
def courtyard_floor(t):
    s = Svg(16, 16)
    s.rect(0, 0, 16, 16, "#9a8f84", rx=0, sw=0)
    for x, y, w, h in ((0.4, 0.4, 7.2, 7.2), (8.4, 0.4, 7.2, 7.2), (0.4, 8.4, 7.2, 7.2), (8.4, 8.4, 7.2, 7.2)):
        s.rect(x, y, w, h, s.g("#b5aa9c", 0.06, -0.08), rx=1.2, sw=0.5, stroke="#6f655c")
    return s


@sprite("battlement")
def battlement(t):
    s = Svg(16, 16)
    s.rect(0, 4, 16, 12, s.g("#a8a094", 0.08, -0.2), rx=0, sw=0)
    s.rect(1, 0.6, 6, 6, s.g("#c4bcae"), rx=1)
    s.rect(9, 0.6, 6, 6, s.g("#c4bcae"), rx=1)
    for y in (8.5, 12.5):
        s.line(0, y, 16, y, "#7a7268", sw=0.5)
    s.line(5, 8.5, 5, 12.5, "#7a7268", sw=0.5)
    s.line(11, 12.5, 11, 16, "#7a7268", sw=0.5)
    return s


def _liquid(color, light, t, bubbles=False):
    s = Svg(8, 8)
    s.rect(0, 0, 8, 8, color, rx=0, sw=0)
    off = 1.6 if t else 0.0
    s.stroke_path(f"M{0.8 + off:.2f} 2.6 q1 -0.8 2 0", light, sw=0.5, opacity=0.9)
    s.stroke_path(f"M{4.2 - off:.2f} 5.6 q1 -0.8 2 0", light, sw=0.5, opacity=0.9)
    if bubbles:
        s.circle(5.6 - off, 2.4 + off * 0.4, 0.6, light, sw=0, opacity=0.9)
    return s


WORLD["water"] = ((lambda t: _liquid("#4aa8e0", "#bfe8ff", t)), 2)
WORLD["lava"] = ((lambda t: _liquid("#e8542a", "#ffd24a", t, True)), 2)
WORLD["bog"] = ((lambda t: _liquid("#5a6a32", "#9aae5a", t, True)), 2)
WORLD["ice"] = ((lambda t: _liquid("#bfe6f6", "#ffffff", t)), 2)


@sprite("flame", 2)
def flame_sprite(t):
    s = Svg(4, 4)
    flame(s, 2, 2.1 - 0.2 * t, 3.6 + 0.3 * t, sw=SW * 0.5)
    return s


# --------------------------------------------------------------------------- terrain decorations
def _boulder(color, cap=None):
    def fn(t):
        s = Svg(14, 11)
        s.ground_shadow(7, 10, 6, 1.2)
        s.path("M1.4 9.4 Q0.8 5 3.4 3.2 Q6 0.8 9.6 1.8 Q13.2 3 13 7 Q12.8 9.8 9.6 9.8 L3.4 9.8 Q1.6 9.8 1.4 9.4 Z",
               s.g(color, 0.16, -0.2))
        s.stroke_path("M7.6 3.6 L8.6 5.8 L7.8 7.4", shade(color, -0.3), sw=0.45)
        s.shine(4.6, 3.8, 1.6, 0.8, opacity=0.35)
        if cap:
            s.path("M2.6 4.2 Q6 0.4 10.4 2.0 Q12.4 3 12.2 4.4 Q9 3.4 6.4 4.6 Q4 5.4 2.6 4.2 Z", cap, sw=SW * 0.6)
        return s
    return fn


WORLD["boulder"] = (_boulder("#9a958a"), 1)
WORLD["boulder_basalt"] = (_boulder("#4f4a56"), 1)
WORLD["boulder_moss"] = (_boulder("#8a8f80", "#6fae4f"), 1)
WORLD["boulder_sand"] = (_boulder("#d2a86a"), 1)
WORLD["boulder_snow"] = (_boulder("#9aa3ae", "#ffffff"), 1)


def _small_rock(w, h, color, cap=None):
    def fn(t):
        s = Svg(w, h)
        s.ellipse(w / 2, h * 0.62, w * 0.44, h * 0.36, s.g(color, 0.16, -0.18))
        s.shine(w * 0.38, h * 0.5, w * 0.12, h * 0.08, opacity=0.4)
        if cap:
            s.ellipse(w / 2, h * 0.42, w * 0.34, h * 0.16, cap, sw=SW * 0.5)
        return s
    return fn


WORLD["rock"] = (_small_rock(8, 6, "#9a958a"), 1)
WORLD["desert_stone"] = (_small_rock(8, 5, "#d2a86a"), 1)
WORLD["snow_rock"] = (_small_rock(8, 5, "#9aa3ae", "#ffffff"), 1)
WORLD["ember_stone"] = (_small_rock(8, 5, "#4f4a56", "#ff7a2a"), 1)
WORLD["zombie_rock"] = (_small_rock(6, 6, "#8d8a80"), 1)


@sprite("tree")
def tree(t):
    s = Svg(14, 14)
    s.ground_shadow(7, 13, 4.6, 1.0)
    s.rect(6, 8.6, 2, 4.4, s.g("#8a5a2e"), rx=0.5)
    s.circle(4.6, 7, 3.2, s.g("#4f9a3c", radial=True))
    s.circle(9.4, 7, 3.2, s.g("#4f9a3c", radial=True))
    s.circle(7, 4.4, 3.8, s.g("#62b04a", radial=True))
    s.shine(5.8, 3.2, 1.2, 0.8, opacity=0.4)
    return s


@sprite("pine")
def pine(t):
    s = Svg(12, 14)
    s.ground_shadow(6, 13.2, 4, 0.9)
    s.rect(5.2, 10.6, 1.6, 2.8, s.g("#8a5a2e"), rx=0.4)
    for i, (y, w) in enumerate(((10.8, 5.4), (7.6, 4.4), (4.6, 3.2))):
        s.poly([(6 - w, y), (6, y - 4.6), (6 + w, y)], s.g("#3f8a4a" if i % 2 else "#4a9a52"))
    return s


@sprite("snow_pine")
def snow_pine(t):
    s = Svg(7, 7)
    s.poly([(0.6, 6.2), (3.5, 0.6), (6.4, 6.2)], s.g("#3f8a4a"))
    s.poly([(2.2, 3.4), (3.5, 0.9), (4.8, 3.4), (3.5, 2.8)], "#ffffff", sw=SW * 0.4)
    return s


@sprite("dead_tree")
def dead_tree(t):
    s = Svg(14, 15)
    s.ground_shadow(7, 14, 4, 0.9)
    s.path("M6 14 L6.4 7 L3 3.6 L3.8 3 L6.8 5.6 L7 1.2 L8 1.2 L8.2 5.2 L11 2.6 L11.8 3.2 L8.4 7 L8.6 14 Z",
           s.g("#6a5040"))
    return s


@sprite("dead_stump")
def dead_stump(t):
    s = Svg(5, 5)
    s.rect(0.8, 1.6, 3.4, 3, s.g("#7a5a40"), rx=0.5, sw=SW * 0.6)
    s.ellipse(2.5, 1.6, 1.7, 0.7, "#c9a06a", sw=SW * 0.5)
    return s


@sprite("cactus")
def cactus(t):
    s = Svg(10, 12)
    s.ground_shadow(5, 11.4, 3, 0.7)
    s.rect(3.6, 1, 2.8, 10.4, s.g("#4fae4a"), rx=1.4)
    s.path("M3.8 6 L1.4 6 Q0.8 6 0.8 5.2 L0.8 3.4", "none", sw=1.4, stroke=OUTLINE)
    s.path("M3.8 6 L1.4 6 Q0.8 6 0.8 5.2 L0.8 3.4", "none", sw=0.8, stroke="#4fae4a")
    s.path("M6.2 7.4 L8.4 7.4 Q9.2 7.4 9.2 6.6 L9.2 4.4", "none", sw=1.4, stroke=OUTLINE)
    s.path("M6.2 7.4 L8.4 7.4 Q9.2 7.4 9.2 6.6 L9.2 4.4", "none", sw=0.8, stroke="#4fae4a")
    s.circle(5, 1.2, 0.7, "#ff7ab0", sw=SW * 0.4)
    return s


def _tuft(w, h, color, blades=3):
    def fn(t):
        s = Svg(w, h)
        for i in range(blades):
            x = w * (0.25 + 0.5 * i / max(blades - 1, 1))
            s.path(f"M{x - 0.7:.2f} {h - 0.3:.2f} Q{x - 0.4:.2f} {h * 0.3:.2f} {x + 0.2 * (i - 1):.2f} 0.4 "
                   f"Q{x + 0.5:.2f} {h * 0.4:.2f} {x + 0.7:.2f} {h - 0.3:.2f} Z", s.g(color), sw=SW * 0.55)
        return s
    return fn


WORLD["tuft"] = (_tuft(7, 5, "#5fa84a"), 1)
WORLD["reeds"] = (_tuft(7, 5, "#7a8a3a"), 1)
WORLD["dry_bush"] = (_tuft(7, 5, "#b89a5a", 4), 1)
WORLD["snow_tuft"] = (_tuft(7, 3, "#e6f2fa"), 1)
WORLD["swamp_twig"] = (_tuft(6, 5, "#6a5040", 2), 1)


def _flower(color):
    def fn(t):
        s = Svg(7, 7)
        s.line(3.5, 6.6, 3.5, 3.6, "#4f9a3c", sw=0.8)
        for i in range(5):
            a = i * 2 * math.pi / 5
            s.circle(3.5 + math.cos(a) * 1.3, 3 + math.sin(a) * 1.3, 1.0, color, sw=SW * 0.45)
        s.circle(3.5, 3, 0.7, "#ffd84a", sw=0)
        return s
    return fn


WORLD["flower_red"] = (_flower("#ff6a6a"), 1)
WORLD["flower_white"] = (_flower("#ffffff"), 1)


@sprite("bones")
def bones(t):
    s = Svg(8, 4)
    s.rect(0.8, 1.4, 6.4, 1.2, "#f4efe1", rx=0.6, sw=SW * 0.5, rot=12)
    for x, y in ((0.9, 1.0), (0.9, 2.4), (7.1, 1.8), (7.1, 3.0)):
        s.circle(x, y, 0.6, "#f4efe1", sw=SW * 0.4)
    return s


@sprite("dune")
def dune(t):
    s = Svg(11, 4)
    s.path("M0.4 3.8 Q4 -0.6 10.6 3.8 Z", s.g("#e8c98a", 0.1, -0.12), sw=SW * 0.6)
    return s


@sprite("ice_shard")
def ice_shard(t):
    s = Svg(7, 6)
    s.poly([(0.8, 5.6), (2.2, 1.2), (3.4, 5.6)], s.g("#bfe8ff"), sw=SW * 0.55)
    s.poly([(3, 5.6), (4.8, 0.4), (6.4, 5.6)], s.g("#9adcff"), sw=SW * 0.55)
    return s


@sprite("lava_crack")
def lava_crack(t):
    s = Svg(7, 4)
    s.stroke_path("M0.6 2.4 L2.4 1.6 L3.6 2.8 L5 1.2 L6.4 2", "#ff7a2a", sw=1.0)
    s.stroke_path("M0.6 2.4 L2.4 1.6 L3.6 2.8 L5 1.2 L6.4 2", "#ffe14a", sw=0.4)
    return s


@sprite("lily_pad")
def lily_pad(t):
    s = Svg(8, 5)
    s.path("M4 2.6 L7.4 1.6 Q7.8 4.6 4 4.6 Q0.2 4.6 0.6 2.4 Q1.4 0.4 4 0.6 Z", s.g("#5fae4a"), sw=SW * 0.55)
    return s


@sprite("smoke_vent")
def smoke_vent(t):
    s = Svg(7, 5)
    s.ellipse(3.5, 3.8, 3, 1.0, "#3a3540", sw=SW * 0.5)
    s.circle(3, 2.4, 1.2, "#b0aab4", sw=0, opacity=0.7)
    s.circle(4.4, 1.2, 0.9, "#d0cad4", sw=0, opacity=0.6)
    return s


@sprite("swamp_mushroom")
def swamp_mushroom(t):
    s = Svg(5, 5)
    s.rect(2, 2.4, 1, 2.2, "#f0e6d0", rx=0.3, sw=SW * 0.4)
    s.path("M0.4 2.8 Q2.5 -0.6 4.6 2.8 Z", s.g("#c0503a"), sw=SW * 0.5)
    s.circle(1.8, 1.8, 0.35, "#ffffff", sw=0)
    return s


@sprite("barrel")
def barrel(t):
    s = Svg(10, 12)
    s.ground_shadow(5, 11.4, 3.6, 0.7)
    s.path("M1.4 2 Q0.4 6 1.4 10.4 L8.6 10.4 Q9.6 6 8.6 2 Z", s.g("#b0703a"))
    for y in (3.4, 9):
        s.line(1.0, y, 9.0, y, "#5a5a64", sw=0.8)
    s.ellipse(5, 2, 3.6, 1.0, "#8a5a2e", sw=SW * 0.6)
    skull(s, 5, 6.2, 1.5)
    return s


# --------------------------------------------------------------------------- projectiles
def _bolt_shape(w, h, shaft, head, fletch):
    def fn(t):
        s = Svg(w, h)
        cx = w / 2
        s.line(cx, 2.4, cx, h - 1.2, OUTLINE, sw=1.1)
        s.line(cx, 2.4, cx, h - 1.2, shaft, sw=0.55)
        s.poly([(cx - w * 0.42, 2.8), (cx, 0.2), (cx + w * 0.42, 2.8)], head, sw=SW * 0.45)
        s.poly([(cx - w * 0.45, h - 0.2), (cx, h - 2.2), (cx + w * 0.45, h - 0.2)], fletch, sw=SW * 0.4)
        return s
    return fn


WORLD["arrow"] = (_bolt_shape(3, 8, "#9a6a3a", "#c9ccd2", "#e74c3c"), 1)
WORLD["bolt"] = (_bolt_shape(3, 9, "#9a6a3a", "#c9ccd2", "#ffffff"), 1)
WORLD["frost_bolt"] = (_bolt_shape(3, 8, "#7fd8ff", "#ffffff", "#bdf0ff"), 1)
WORLD["ballista_bolt"] = (_bolt_shape(3, 12, "#8a5a2e", "#e0e4ea", "#f6c443"), 1)
WORLD["siege_bolt"] = (_bolt_shape(3, 10, "#5a3a1a", "#9aa3b6", "#c0392b"), 1)


@sprite("poison_glob")
def poison_glob(t):
    s = Svg(3, 6)
    s.path("M1.5 0.3 Q2.8 3 2.6 4.4 Q2.4 5.7 1.5 5.7 Q0.6 5.7 0.4 4.4 Q0.2 3 1.5 0.3 Z", s.g("#9ccf4a"),
           sw=SW * 0.5)
    return s


@sprite("cannonball")
def cannonball(t):
    s = Svg(7, 7)
    ball(s, 3.5, 3.5, 2.9)
    return s


@sprite("mortar_shell")
def mortar_shell(t):
    s = Svg(7, 7)
    ball(s, 3.5, 3.6, 2.8, "#4a3a2a")
    s.line(1.0, 3.6, 6.0, 3.6, "#f6c443", sw=0.6)
    return s


def _crystal_shot(color):
    def fn(t):
        s = Svg(8, 12)
        s.ellipse(4, 6, 3.4, 5.4, color, sw=0, opacity=0.3)
        s.poly([(4, 0.6), (6.6, 6), (4, 11.4), (1.4, 6)], s.g(color, 0.25, -0.1))
        s.poly([(4, 2.2), (5.2, 6), (4, 9.8), (2.8, 6)], "#ffffff", sw=0, opacity=0.5)
        return s
    return fn


WORLD["crystal_fire"] = (_crystal_shot("#ff7a2a"), 1)
WORLD["crystal_frost"] = (_crystal_shot("#5ec8ff"), 1)
WORLD["crystal_shock"] = (_crystal_shot("#ffe14a"), 1)


# --------------------------------------------------------------------------- main weapons and wall
def _barrel(body, band, muzzle):
    def fn(t):
        s = Svg(8, 22)
        s.rect(1.2, 2, 5.6, 17, s.g(body, 0.2, -0.15), rx=1.4)
        s.rect(0.4, 0.6, 7.2, 3.2, s.g(muzzle), rx=1)
        for y in (8, 14):
            s.rect(0.8, y, 6.4, 1.6, s.g(band), rx=0.6, sw=SW * 0.6)
        s.shine(2.6, 10, 0.6, 5, opacity=0.35)
        return s
    return fn


WORLD["cannon_barrel"] = (_barrel("#3e4452", "#f6c443", "#2c303a"), 1)
WORLD["mortar_barrel"] = (_barrel("#5a4a3a", "#c9ccd2", "#3a2e24"), 1)


@sprite("crossbow_barrel")
def crossbow_barrel(t):
    s = Svg(8, 22)
    s.rect(2.6, 3, 2.8, 17, s.g("#9a6a3a"), rx=0.8)
    s.stroke_path("M0.6 9 Q4 3.6 7.4 9", "#5a3a1a", sw=1.4)
    s.line(0.6, 9, 4, 12, "#f0f0f0", sw=0.35)
    s.line(7.4, 9, 4, 12, "#f0f0f0", sw=0.35)
    s.poly([(3.2, 3), (4, 0.4), (4.8, 3)], "#c9ccd2", sw=SW * 0.5)
    return s


@sprite("crystal_barrel")
def crystal_barrel(t):
    s = Svg(8, 22)
    s.rect(2.4, 10, 3.2, 10, s.g("#6a4a8a"), rx=0.8)
    s.circle(4, 6, 3.8, "#c86bff", sw=0, opacity=0.3)
    s.poly([(4, 0.4), (7, 6), (4, 12), (1, 6)], s.g("#b07aff", 0.25, -0.1))
    s.poly([(4, 2.2), (5.4, 6), (4, 9.8), (2.6, 6)], "#ffffff", sw=0, opacity=0.45)
    return s


@sprite("cannon_base")
def cannon_base(t):
    s = Svg(24, 20)
    s.ground_shadow(12, 18.6, 11, 1.6)
    s.path("M1.4 18 L3.4 6 Q12 2 20.6 6 L22.6 18 Z", s.g("#a8a094", 0.12, -0.22))
    for x in (6, 12, 18):
        s.line(x, 7, x - (x - 12) * 0.2, 18, "#7a7268", sw=0.5)
    s.line(2.4, 12, 21.6, 12, "#7a7268", sw=0.5)
    s.rect(4, 4, 16, 3.4, s.g("#8a5a2e"), rx=1)
    return s


@sprite("cannon_hub")
def cannon_hub(t):
    s = Svg(10, 10)
    s.circle(5, 5, 4.2, s.g("#5a4a3a", radial=True))
    s.circle(5, 5, 1.6, s.g("#f6c443", radial=True), sw=SW * 0.6)
    return s


@sprite("pedestal")
def pedestal(t):
    s = Svg(16, 8)
    s.rect(1, 1.6, 14, 5.8, s.g("#b5aa9c", 0.1, -0.22), rx=1.4)
    s.rect(0.4, 0.6, 15.2, 2.2, s.g("#c9bfb2"), rx=1)
    return s


def _side_wall(flip):
    def fn(t):
        s = Svg(4, 16)
        s.rect(0, 0, 4, 16, s.g("#8a8276", 0.06, -0.06), rx=0, sw=0)
        x = 3.6 if not flip else 0.4
        s.line(x, 0, x, 16, OUTLINE, sw=0.6)
        for y in (4, 8, 12):
            s.line(0.4, y, 3.6, y, "#6a6258", sw=0.45)
        return s
    return fn


WORLD["wall_side_left"] = (_side_wall(False), 1)
WORLD["wall_side_right"] = (_side_wall(True), 1)


def _turret(kind, firing):
    def fn(t):
        s = Svg(16, 16)
        s.ground_shadow(8, 14.6, 6, 1.2)
        s.path("M2.4 14.4 L3.6 8.4 Q8 6.4 12.4 8.4 L13.6 14.4 Z", s.g("#a8a094", 0.1, -0.2))
        if kind == "crossbow":
            s.rect(6.8, 2, 2.4, 9, s.g("#9a6a3a"), rx=0.6)
            s.stroke_path("M3 6.4 Q8 1.6 13 6.4", "#5a3a1a", sw=1.3)
            s.poly([(7.2, 2.2), (8, 0.4), (8.8, 2.2)], "#c9ccd2", sw=SW * 0.5)
        elif kind == "ballista":
            s.rect(6.6, 1.6, 2.8, 10, s.g("#8a5a2e"), rx=0.6)
            s.stroke_path("M1.6 7 Q8 0.4 14.4 7", "#4a2a12", sw=1.6)
            s.poly([(6.8, 2), (8, -0.2), (9.2, 2)], "#e0e4ea", sw=SW * 0.5)
        elif kind == "flamer":
            s.rect(5.6, 3, 4.8, 7.4, s.g("#c0503a"), rx=1.4)
            s.rect(6.6, 0.8, 2.8, 3, s.g("#3e4452"), rx=0.6)
            if firing:
                flame(s, 8, 0.6, 3.6, sw=SW * 0.5)
        elif kind == "tesla":
            s.rect(7, 4, 2, 6.4, s.g("#9a6a3a"), rx=0.5)
            for y in (5, 7, 9):
                s.ellipse(8, y, 2.6, 0.7, "#d08a3a", sw=SW * 0.5)
            s.circle(8, 3, 2.2, s.g("#7fd8ff", 0.25, -0.1, radial=True))
            if firing:
                s.circle(8, 3, 3.6, "#bdf0ff", sw=0, opacity=0.45)
        if firing and kind in ("crossbow", "ballista"):
            s.circle(8, 1.2, 1.6, "#fff3a0", sw=0, opacity=0.7)
        return s
    return fn


for kind in ("crossbow", "ballista", "flamer", "tesla"):
    WORLD[f"turret_{kind}"] = (_turret(kind, False), 1)
    WORLD[f"turret_{kind}_fire"] = (_turret(kind, True), 1)


# --------------------------------------------------------------------------- icons
_icon("active_meteor", 16, "#c0503a", lambda s, cx, cy, n: (flame(s, cx + 1.4, cy - 1.2, 9), ball(s, cx - 1.6, cy + 2, 3, "#5a3a2a")))
_icon("active_blizzard", 16, "#3a78b8", lambda s, cx, cy, n: snowflake(s, cx, cy, 5.4))
_icon("active_bulwark", 16, "#5a6a80", lambda s, cx, cy, n: shield_shape(s, cx, cy, 11))
_icon("active_thunder", 16, "#4a3a8a", lambda s, cx, cy, n: bolt(s, cx, cy, 11))
_icon("armory_gold", 16, "#8a5a2e", lambda s, cx, cy, n: coin_shape(s, cx, cy, 5))
_icon("armory_tp", 16, "#3a4a8a", lambda s, cx, cy, n: star(s, cx, cy, 5.6, "#ffe14a"))
_icon("icon_power", 16, "#c0503a", lambda s, cx, cy, n: star(s, cx, cy, 6, "#ffcf3c", points=8, inner=0.55))
_icon("icon_bounce", 16, "#3a8a6a", lambda s, cx, cy, n: (s.stroke_path("M3 12 Q8 1 13 12", "#ffffff", 1.0), ball(s, cx, cy - 1.8, 2.6)))
_icon("icon_double_shot", 16, "#5a6a80", lambda s, cx, cy, n: (ball(s, cx - 2.6, cy + 1.6, 2.6), ball(s, cx + 2.4, cy - 1.8, 2.6)))
_icon("icon_big_ball", 16, "#6a5a8a", lambda s, cx, cy, n: ball(s, cx, cy, 5))
_icon("icon_fast_reload", 16, "#3a6ab0", lambda s, cx, cy, n: (s.circle(cx, cy, 5, s.g("#f4f0e6")), s.line(cx, cy, cx, cy - 3.4), s.line(cx, cy, cx + 2.4, cy + 1)))
_icon("icon_max_wall", 16, "#7a7268", lambda s, cx, cy, n: (s.rect(2.6, 6, 10.8, 7, s.g("#c4bcae"), rx=0.6), heart(s, cx, cy - 2.4, 2.6)))
_icon("icon_repair", 16, "#8a6a3a", lambda s, cx, cy, n: hammer(s, cx, cy, 12))
_icon("icon_crossbow", 16, "#5a4a3a", lambda s, cx, cy, n: (s.stroke_path("M3 9 Q8 2 13 9", "#ffe0a0", 1.4), s.line(8, 4, 8, 14, "#ffe0a0", 1.4)))
_icon("icon_ballista", 16, "#6a4a2a", lambda s, cx, cy, n: (s.stroke_path("M2 10 Q8 1 14 10", "#ffe0a0", 1.8), s.line(8, 2, 8, 14, "#ffffff", 1.4)))
_icon("icon_flamer", 16, "#8a3a2a", lambda s, cx, cy, n: flame(s, cx, cy, 11))
_icon("icon_tesla", 16, "#2a5a8a", lambda s, cx, cy, n: (s.circle(cx, cy - 2, 3, s.g("#7fd8ff", radial=True)), bolt(s, cx + 1, cy + 3, 6)))
_icon("passive_cooldown", 16, "#3a6ab0", lambda s, cx, cy, n: hourglass(s, cx, cy, 11))
_icon("passive_critical", 16, "#a8323a", lambda s, cx, cy, n: (s.circle(cx, cy, 5, "none", 1.4, stroke="#ffffff"), s.circle(cx, cy, 1.6, "#ffffff", 0)))
_icon("passive_execute", 16, "#4a3a4a", lambda s, cx, cy, n: skull(s, cx, cy - 0.6, 4.4))
_icon("passive_exploit", 16, "#8a5a2a", lambda s, cx, cy, n: (shield_shape(s, cx, cy, 11, "#9aa3b6", "#9aa3b6"), s.stroke_path("M6 3 L9 8 L7 10 L10 14", "#2b1a12", 1.0)))
_icon("passive_midas", 16, "#8a6a1a", lambda s, cx, cy, n: (coin_shape(s, cx - 1.6, cy + 1.6, 3.4), coin_shape(s, cx + 1.8, cy - 1.6, 3.4)))
_icon("passive_wall_regen", 16, "#3a8a5a", lambda s, cx, cy, n: heart(s, cx, cy, 4.6, "#ff6a7a"))
_icon("item_barrage", 12, "#8a4a2a", lambda s, cx, cy, n: (ball(s, 3.6, 7.4, 1.8), ball(s, 6, 4.4, 1.8), ball(s, 8.4, 7.4, 1.8)))
_icon("item_blizzard", 12, "#3a78b8", lambda s, cx, cy, n: snowflake(s, cx, cy, 4))
_icon("item_firewall", 12, "#a03a2a", lambda s, cx, cy, n: (flame(s, 3.8, 6.4, 6), flame(s, 8.2, 6.4, 6)))
_icon("item_mines", 12, "#5a6a4a", lambda s, cx, cy, n: (ball(s, cx, cy + 1, 3, "#4a4f5a"), s.circle(cx, cy - 2.4, 0.9, "#ff4a3a", 0.5)))
_icon("item_nuke", 12, "#8a2a2a", lambda s, cx, cy, n: bomb(s, cx - 0.6, cy + 0.8, 3))
_icon("item_repair", 12, "#8a6a3a", lambda s, cx, cy, n: hammer(s, cx, cy, 9))
_icon("item_storm", 12, "#4a4a8a", lambda s, cx, cy, n: (s.ellipse(cx, cy - 1.6, 4, 2.2, s.g("#d0d4e0")), bolt(s, cx, cy + 2.2, 5)))
_icon("item_time_slow", 12, "#3a5a8a", lambda s, cx, cy, n: hourglass(s, cx, cy, 8))


@sprite("coin")
def coin(t):
    s = Svg(8, 8)
    coin_shape(s, 4, 4, 3.3, sw=SW * 0.8)
    return s


@sprite("heart_full")
def heart_full(t):
    s = Svg(7, 7)
    heart(s, 3.5, 3.6, 2.6, sw=SW * 0.7)
    return s


@sprite("heart_empty")
def heart_empty(t):
    s = Svg(7, 7)
    heart(s, 3.5, 3.6, 2.6, "#5a4a50", sw=SW * 0.7)
    return s


def _badge(color, draw):
    def fn(t):
        s = Svg(7, 7)
        s.circle(3.5, 3.5, 3.0, s.g(color), sw=SW * 0.7)
        draw(s)
        return s
    return fn


WORLD["badge_check"] = (_badge("#4fae4a", lambda s: s.stroke_path("M2 3.6 L3.1 4.8 L5.1 2.4", "#ffffff", 0.8)), 1)
WORLD["badge_cross"] = (_badge("#d84040", lambda s: (s.line(2.3, 2.3, 4.7, 4.7, "#ffffff", 0.8), s.line(4.7, 2.3, 2.3, 4.7, "#ffffff", 0.8))), 1)
WORLD["badge_plus"] = (_badge("#3a8ad8", lambda s: (s.line(3.5, 2, 3.5, 5, "#ffffff", 0.8), s.line(2, 3.5, 5, 3.5, "#ffffff", 0.8))), 1)
WORLD["badge_lock"] = (_badge("#7a7268", lambda s: (s.rect(2.2, 3.2, 2.6, 2.2, "#f6c443", rx=0.3, sw=0.3), s.stroke_path("M2.7 3.2 L2.7 2.4 Q3.5 1.4 4.3 2.4 L4.3 3.2", "#f6c443", 0.5))), 1)


@sprite("pause")
def pause(t):
    s = Svg(12, 12)
    icon_frame(s, 12, 12, "#5a6a80")
    s.rect(3.6, 3, 1.8, 6, "#ffffff", rx=0.4, sw=SW * 0.5)
    s.rect(6.6, 3, 1.8, 6, "#ffffff", rx=0.4, sw=SW * 0.5)
    return s


def _speaker(on):
    def fn(t):
        s = Svg(12, 12)
        icon_frame(s, 12, 12, "#5a6a80")
        s.poly([(2.6, 4.6), (4.4, 4.6), (6.6, 2.6), (6.6, 9.4), (4.4, 7.4), (2.6, 7.4)], "#ffffff", sw=SW * 0.5)
        if on:
            s.stroke_path("M8 4.2 Q9.4 6 8 7.8", "#ffffff", 0.7)
        else:
            s.line(7.8, 4.4, 9.6, 7.6, "#ff6a6a", 0.8)
            s.line(9.6, 4.4, 7.8, 7.6, "#ff6a6a", 0.8)
        return s
    return fn


WORLD["speaker_on"] = (_speaker(True), 1)
WORLD["speaker_off"] = (_speaker(False), 1)


@sprite("panel")
def panel(t):
    s = Svg(12, 12)
    s.rect(0.5, 0.5, 11, 11, s.g("#a8743e", 0.1, -0.18), rx=2.2, sw=SW * 0.9)
    s.rect(2.4, 2.4, 7.2, 7.2, s.g("#e8cf9e", 0.06, -0.06), rx=1.0, sw=SW * 0.5, stroke="#7a4e26")
    for x, y in ((1.5, 1.5), (10.5, 1.5), (1.5, 10.5), (10.5, 10.5)):
        s.circle(x, y, 0.45, "#c9ccd2", sw=0)
    return s


@sprite("skill_button")
def skill_button(t):
    s = Svg(32, 32)
    s.circle(16, 16, 14.6, s.g("#a8743e", 0.12, -0.2), sw=SW * 1.4)
    s.circle(16, 16, 11.4, s.g("#3a3550", 0.08, -0.1), sw=SW)
    s.circle(16, 16, 14.6, "none", sw=0.6, stroke="#f6c443")
    return s
