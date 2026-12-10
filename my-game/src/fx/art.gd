class_name Art
extends RefCounted
## Sprite size helpers for the cartoon art (design/combat-v6-skill-trees.md §5). Cartoon
## textures (assets/sprites/cartoon/*.svg, written by tools/sprites/make_cartoon.py) are
## DENSITY times larger than the pixel sprites they replace; their logical size is the old
## one, so layouts and node scales stay the same and the extra pixels become detail.

## Texture pixels per logical pixel of a cartoon texture (tools/sprites/cartoon_lib.py).
const DENSITY := 4.0
## Texture pixels per logical pixel of an AI-made sprite (assets/sprites/grok/, written by
## tools/sprites/import_grok.gd): sharp on 2x phone screens.
const GROK_DENSITY := 8.0


## Texture pixels per logical pixel of [param texture] (1 for a pixel-art texture).
static func density(texture: Texture2D) -> float:
	if texture == null:
		return 1.0
	if texture.resource_path.contains("/grok/"):
		return GROK_DENSITY
	return DENSITY if texture.resource_path.contains("/cartoon/") else 1.0


## Logical size of [param texture] (its size in old sprite pixels).
static func size(texture: Texture2D) -> Vector2:
	return texture.get_size() / density(texture) if texture != null else Vector2.ZERO


## Draws [param texture] at its logical size centred on [param at] (rounded like the old
## pixel drawing for pixel textures), tinted [param tint].
static func draw_centered(canvas: CanvasItem, texture: Texture2D, at: Vector2 = Vector2.ZERO,
		tint: Color = Color.WHITE) -> void:
	var logical: Vector2 = size(texture)
	var top_left: Vector2 = at - logical * 0.5
	if density(texture) == 1.0:
		top_left = at.floor() - (logical * 0.5).floor()
	canvas.draw_texture_rect(texture, Rect2(top_left, logical), false, tint)


## Draws [param texture] at its logical size with its top-left at [param at].
static func draw_at(canvas: CanvasItem, texture: Texture2D, at: Vector2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect(texture, Rect2(at, size(texture)), false, tint)


## Fills [param rect] with [param texture] repeated at its logical size (a tiled
## draw_texture_rect that works for cartoon textures too); edge tiles are cut.
static func draw_tiled(canvas: CanvasItem, texture: Texture2D, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var d: float = density(texture)
	if d == 1.0:
		canvas.draw_texture_rect(texture, rect, true, tint)
		return
	var tile: Vector2 = size(texture)
	var y: float = rect.position.y
	while y < rect.end.y - 0.001:
		var h: float = minf(tile.y, rect.end.y - y)
		var x: float = rect.position.x
		while x < rect.end.x - 0.001:
			var w: float = minf(tile.x, rect.end.x - x)
			canvas.draw_texture_rect_region(texture, Rect2(x, y, w, h), Rect2(Vector2.ZERO, Vector2(w, h) * d), tint)
			x += tile.x
		y += tile.y
