extends RefCounted
## Shared helpers for the AI sprite importers (import_grok.gd, import_frames.gd): keying a
## flat background out of an image, and the logical height a sprite is drawn at.

const CARTOON := "res://assets/sprites/cartoon"
## Keyed fully transparent below this colour distance from the background, opaque above FAR.
const NEAR := 0.16
const FAR := 0.34
## GLOW_PREFIXES sprites: opaque only above this distance, so their glow halo becomes
## see-through glow (un-mixed from the key) instead of a pink rim.
const FAR_GLOW := 0.8
## Bigger in game than the sprite they replace (heroes read as heroes; Kingdom Rush principle).
const SCALE_BY_PREFIX := {"hero_": 1.5}
## Glowing sprites whose soft glow blends into the key colour: every pixel (not only
## the outline) loses its key tint. Only for subjects with no real magenta in them.
const GLOW_PREFIXES := ["crystal_"]
## Sprites with no cartoon SVG to size by: their screen height in px (map decorations).
const SCREEN_HEIGHT := {
	"deco_tree": 72, "deco_snow_pine": 72, "deco_dead_tree": 64, "deco_cactus": 56,
	"deco_snowman": 48, "deco_vent": 44, "deco_ice": 44, "deco_bush": 40, "deco_dry_bush": 40,
	"deco_snow_bush": 36, "deco_rock": 36, "deco_sandstone": 36, "deco_lava_rock": 36,
	"deco_mushrooms": 36, "deco_blue_mushrooms": 32, "deco_toadstool": 32, "deco_ash_rocks": 32,
	"deco_flowers": 32, "deco_skull": 32, "deco_mud": 28,
}
## Screen height (px) of skill tree icons (skill_*): the tree scales them into its tiles.
const SKILL_ICON_HEIGHT := 64


## Logical height (old pixels) the sprite [param name] is drawn at, from its cartoon SVG.
static func logical_height(name: String) -> float:
	if SCREEN_HEIGHT.has(name):
		return SCREEN_HEIGHT[name] / 4.0
	if name.begins_with("skill_"):
		return SKILL_ICON_HEIGHT / 4.0
	var path: String = CARTOON.path_join(name + ".svg")
	if not FileAccess.file_exists(path):
		path = CARTOON.path_join(name + "_0.svg")
	if not FileAccess.file_exists(path):
		return 0.0
	var text: String = FileAccess.get_file_as_string(path)
	var at: int = text.find("height=\"")
	if at < 0:
		return 0.0
	var svg_h: float = text.substr(at + 8, text.find("\"", at + 8) - at - 8).to_float()
	var scale: float = 1.0
	for prefix: String in SCALE_BY_PREFIX:
		if name.begins_with(prefix):
			scale = SCALE_BY_PREFIX[prefix]
	return svg_h / Art.DENSITY * scale


## Background colour = the corners' average; pixels near it fade out, spill is removed.
static func key(image: Image, glow: bool = false) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var bg := Color(0, 0, 0)
	for corner: Vector2i in [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]:
		bg += image.get_pixelv(corner) * 0.25
	for y: int in h:
		for x: int in w:
			var c: Color = image.get_pixel(x, y)
			var d: float = Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length()
			var a: float = clampf((d - NEAR) / ((FAR_GLOW if glow else FAR) - NEAR), 0.0, 1.0)
			if a >= 1.0:
				continue
			if a <= 0.0:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Un-mix the background from an edge pixel: c = a * true + (1 - a) * key.
			var r: float = clampf((c.r - bg.r * (1.0 - a)) / a, 0.0, 1.0)
			var g: float = clampf((c.g - bg.g * (1.0 - a)) / a, 0.0, 1.0)
			var b: float = clampf((c.b - bg.b * (1.0 - a)) / a, 0.0, 1.0)
			image.set_pixel(x, y, Color(r, g, b, a))
	_despill(image, bg, glow)


## Edge pixels still tinted by the background (anti-aliased outlines) lose that tint: on
## pixels next to transparency, the part of the colour that leans toward the key is removed.
static func _despill(image: Image, key: Color, glow: bool = false) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var source: Image = image.duplicate()
	for y: int in h:
		for x: int in w:
			var c: Color = source.get_pixel(x, y)
			if c.a <= 0.0 or (not glow and not _near_clear(source, x, y, w, h)):
				continue
			# Magenta-like keys: red and blue above green is the spill.
			var spill: float = minf(c.r, c.b) - c.g
			if key.r > 0.5 and key.b > 0.5 and key.g < 0.3 and spill > 0.08:
				var cut: float = spill if glow else spill * 0.8
				image.set_pixel(x, y, Color(maxf(c.r - cut, 0.0), c.g, maxf(c.b - cut, 0.0), c.a))


## True when a pixel within 2 px of (x, y) is fully transparent.
static func _near_clear(image: Image, x: int, y: int, w: int, h: int) -> bool:
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var qx: int = x + dx
			var qy: int = y + dy
			if qx >= 0 and qy >= 0 and qx < w and qy < h and image.get_pixel(qx, qy).a <= 0.0:
				return true
	return false


## True for sprites named with one of GLOW_PREFIXES.
static func is_glow(name: String) -> bool:
	for prefix: String in GLOW_PREFIXES:
		if name.begins_with(prefix):
			return true
	return false
