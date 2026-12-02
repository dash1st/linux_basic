class_name ComboLabel
extends Node2D
## Floating multi-kill label ("x2", "x3", ...) drawn with a tiny 3x5 pixel font
## in yellow with a one-art-pixel dark drop shadow. It rises, fades out and frees itself.
## draw_pixel_text() is shared with DamageNumber.
## Implements: design/game-brief.md (Hooks), story-007-juice (multi-kill label),
## story-008-elements-and-hp (shared pixel text, "!" glyph), story-014-passives ("CRIT" glyphs).

## 3x5 glyphs, one string per row, '#' = lit pixel.
const GLYPHS: Dictionary = {
	"x": ["...", "#.#", ".#.", "#.#", "..."],
	"C": ["###", "#..", "#..", "#..", "###"],
	"R": ["##.", "#.#", "##.", "#.#", "#.#"],
	"I": ["###", ".#.", ".#.", ".#.", "###"],
	"T": ["###", ".#.", ".#.", ".#.", ".#."],
	"!": ["#", "#", "#", ".", "#"],
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", "###", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", "..#", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
}
const GLYPH_WIDTH := 3
const GLYPH_HEIGHT := 5
## Palette colours (tools/sprites/make_sprites.py): yellow text, dark shadow.
const FILL_COLOR := Color8(255, 214, 110)
const SHADOW_COLOR := Color8(26, 28, 44)

var _config: GameConfig
var _text: String = ""
var _age: float = 0.0


## Shows "x[param kill_count]". Call before adding to the tree, with position set.
func setup(config: GameConfig, kill_count: int) -> void:
	_config = config
	_text = "x%d" % kill_count


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.combo_label_lifetime:
		queue_free()
		return
	position.y -= _config.combo_label_rise_speed * delta
	modulate.a = clampf(1.0 - _age / _config.combo_label_lifetime, 0.0, 1.0)


func _draw() -> void:
	if _config == null:
		return
	draw_pixel_text(self, _text, _config.combo_label_pixel_size, FILL_COLOR,
		Vector2(_config.pixel_scale, _config.pixel_scale))


## Draws [param text] with GLYPHS on [param canvas], centred on its origin:
## [param cell] screen px per glyph pixel, [param fill] colour, a SHADOW_COLOR
## copy shifted by [param shadow]. Glyphs are as wide as their rows (1-px "!").
## Characters without a glyph are skipped.
static func draw_pixel_text(canvas: CanvasItem, text: String, cell: float, fill: Color,
		shadow: Vector2) -> void:
	var columns: int = -1
	for c: int in text.length():
		columns += _glyph_width(text[c]) + 1
	var origin := Vector2(-columns * cell * 0.5, -GLYPH_HEIGHT * cell * 0.5).round()
	# Shadow pass first, then the fill on top, so a shadow never covers a fill.
	for pass_index: int in 2:
		var column: int = 0
		for c: int in text.length():
			var rows: Array = GLYPHS.get(text[c], [])
			for y: int in rows.size():
				for x: int in (rows[y] as String).length():
					if (rows[y] as String)[x] != "#":
						continue
					var rect := Rect2(origin + Vector2((column + x) * cell, y * cell), Vector2(cell, cell))
					if pass_index == 0:
						canvas.draw_rect(Rect2(rect.position + shadow, rect.size), SHADOW_COLOR)
					else:
						canvas.draw_rect(rect, fill)
			column += _glyph_width(text[c]) + 1


static func _glyph_width(character: String) -> int:
	var rows: Array = GLYPHS.get(character, [])
	return (rows[0] as String).length() if not rows.is_empty() else GLYPH_WIDTH
