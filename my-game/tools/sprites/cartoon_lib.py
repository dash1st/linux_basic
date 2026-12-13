"""Shared SVG helpers for make_cartoon.py (design/combat-v6-skill-trees.md §5).

Drawing units are the old pixel-art pixels: a 16x17 hero is drawn in a 16x17 viewBox and
written DENSITY times larger, so the game draws it at the same logical size (Art helper)
but with 4x the detail. Style: thick dark outlines, soft vertical gradients, big eyes,
white shine spots (after the principles benchmarked from Kingdom Rush, nothing copied).
"""
import colorsys

DENSITY = 4
OUTLINE = "#2b1a12"
SW = 0.85


def _rgb(hex_color):
    h = hex_color.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _hex(rgb):
    return "#" + "".join(f"{max(0, min(255, round(c * 255))):02x}" for c in rgb)


def shade(hex_color, amount):
    """Lighter (amount > 0) or darker (amount < 0) in HLS lightness."""
    h, l, s = colorsys.rgb_to_hls(*_rgb(hex_color))
    l = max(0.0, min(1.0, l + amount))
    return _hex(colorsys.hls_to_rgb(h, l, s))


class Svg:
    """One image: shapes appended in paint order, gradients collected in defs (ids are
    unique per instance, so one drawing can be embedded in another)."""

    _count = 0

    def __init__(self, w, h):
        Svg._count += 1
        self.prefix = f"s{Svg._count}"
        self.w, self.h = w, h
        self.defs = []
        self.body = []
        self._grads = {}

    # --- paint ------------------------------------------------------------
    def g(self, color, light=0.14, dark=-0.16, radial=False):
        """A gradient fill url from a lighter top to a darker bottom of color."""
        key = (color, light, dark, radial)
        if key not in self._grads:
            gid = f"{self.prefix}g{len(self._grads)}"
            self._grads[key] = gid
            top, bottom = shade(color, light), shade(color, dark)
            if radial:
                self.defs.append(f'<radialGradient id="{gid}" cx="0.38" cy="0.32" r="0.75">'
                                 f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/>'
                                 f'</radialGradient>')
            else:
                self.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">'
                                 f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/>'
                                 f'</linearGradient>')
        return f"url(#{self._grads[key]})"

    def _style(self, fill, sw, opacity=1.0, stroke=OUTLINE):
        stroke_part = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"' \
            if sw > 0 else ""
        op = f' opacity="{opacity}"' if opacity < 1.0 else ""
        return f'fill="{fill}"{stroke_part}{op}'

    def ellipse(self, cx, cy, rx, ry, fill, sw=SW, opacity=1.0, rot=0.0, stroke=OUTLINE):
        tr = f' transform="rotate({rot} {cx} {cy})"' if rot else ""
        self.body.append(f'<ellipse cx="{cx:.2f}" cy="{cy:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" '
                         f'{self._style(fill, sw, opacity, stroke)}{tr}/>')

    def circle(self, cx, cy, r, fill, sw=SW, opacity=1.0, stroke=OUTLINE):
        self.ellipse(cx, cy, r, r, fill, sw, opacity, stroke=stroke)

    def rect(self, x, y, w, h, fill, rx=0.6, sw=SW, opacity=1.0, rot=0.0, stroke=OUTLINE):
        tr = f' transform="rotate({rot} {x + w / 2:.2f} {y + h / 2:.2f})"' if rot else ""
        self.body.append(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" rx="{rx:.2f}" '
                         f'{self._style(fill, sw, opacity, stroke)}{tr}/>')

    def path(self, d, fill, sw=SW, opacity=1.0, stroke=OUTLINE):
        self.body.append(f'<path d="{d}" {self._style(fill, sw, opacity, stroke)}/>')

    def poly(self, points, fill, sw=SW, opacity=1.0, stroke=OUTLINE):
        d = "M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in points) + " Z"
        self.path(d, fill, sw, opacity, stroke)

    def line(self, x1, y1, x2, y2, color=OUTLINE, sw=SW, opacity=1.0):
        op = f' opacity="{opacity}"' if opacity < 1.0 else ""
        self.body.append(f'<line x1="{x1:.2f}" y1="{y1:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" stroke="{color}" '
                         f'stroke-width="{sw}" stroke-linecap="round"{op}/>')

    def stroke_path(self, d, color=OUTLINE, sw=SW, opacity=1.0):
        op = f' opacity="{opacity}"' if opacity < 1.0 else ""
        self.body.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{sw}" '
                         f'stroke-linecap="round" stroke-linejoin="round"{op}/>')

    # --- cartoon bits -----------------------------------------------------
    def shine(self, cx, cy, rx, ry, opacity=0.55):
        self.ellipse(cx, cy, rx, ry, "#ffffff", sw=0, opacity=opacity)

    def ground_shadow(self, cx, cy, rx, ry=None):
        self.ellipse(cx, cy, rx, ry if ry is not None else rx * 0.32, "#000000", sw=0, opacity=0.22)

    def eye(self, cx, cy, r, look=(0.0, 0.25), angry=0, white="#ffffff", pupil="#1a1010"):
        """One big cartoon eye; angry > 0 adds a slanted brow (+1 left eye, -1 right eye)."""
        self.ellipse(cx, cy, r, r * 1.12, white, sw=SW * 0.7)
        self.circle(cx + look[0] * r * 0.45, cy + look[1] * r * 0.45, r * 0.55, pupil, sw=0)
        self.circle(cx + look[0] * r * 0.45 - r * 0.22, cy + look[1] * r * 0.45 - r * 0.25, r * 0.2,
                    "#ffffff", sw=0)
        if angry:
            x1, x2 = cx - r * 1.1, cx + r * 1.1
            y_out, y_in = cy - r * 1.25, cy - r * 0.75
            if angry > 0:
                self.line(x1, y_out, x2, y_in, sw=SW * 1.1)
            else:
                self.line(x1, y_in, x2, y_out, sw=SW * 1.1)

    def eyes(self, cx, cy, gap, r, look=(0.0, 0.25), angry=False, white="#ffffff", pupil="#1a1010"):
        self.eye(cx - gap / 2, cy, r, look, 1 if angry else 0, white, pupil)
        self.eye(cx + gap / 2, cy, r, look, -1 if angry else 0, white, pupil)

    def glow_eyes(self, cx, cy, gap, r, color):
        for x in (cx - gap / 2, cx + gap / 2):
            self.circle(x, cy, r * 1.8, color, sw=0, opacity=0.35)
            self.circle(x, cy, r, shade(color, 0.25), sw=0)

    def mouth(self, cx, cy, w, open_h=0.0, teeth=False):
        if open_h > 0:
            self.ellipse(cx, cy, w / 2, open_h / 2, "#5a1a1a", sw=SW * 0.7)
            if teeth:
                self.poly([(cx - w * 0.3, cy - open_h / 2), (cx - w * 0.15, cy), (cx, cy - open_h / 2)],
                          "#ffffff", sw=0)
                self.poly([(cx, cy - open_h / 2), (cx + w * 0.15, cy), (cx + w * 0.3, cy - open_h / 2)],
                          "#ffffff", sw=0)
        else:
            self.stroke_path(f"M{cx - w / 2:.2f} {cy:.2f} Q{cx:.2f} {cy + w * 0.35:.2f} {cx + w / 2:.2f} {cy:.2f}",
                             sw=SW * 0.8)

    def text(self):
        inner = "".join(self.body)
        defs = f"<defs>{''.join(self.defs)}</defs>" if self.defs else ""
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w * DENSITY}" height="{self.h * DENSITY}" '
                f'viewBox="0 0 {self.w} {self.h}">{defs}{inner}</svg>\n')
