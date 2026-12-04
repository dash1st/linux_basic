class_name HealPulse
extends Node2D
## Shaman heal visual: a ring of outlined green pixel squares that grows from the healer to
## the heal radius while fading out, then frees itself. Duration, square count and
## size come from GameConfig (heal_pulse_*).
## Implements: design/combat-v2.md §2 (shaman), story-009-new-monsters-bosses.

## Palette greens (tools/sprites/make_sprites.py "G" and "l"), alternated around the ring.
const COLORS: Array[Color] = [Color8(130, 190, 80), Color8(78, 150, 74)]
## Palette outline ("K") drawn one art pixel around each square so the ring reads on grass.
const OUTLINE_COLOR := Color8(26, 28, 44)

var _config: GameConfig
var _radius: float = 0.0
var _colors: Array[Color] = COLORS
var _age: float = 0.0


## Ring grows to [param radius] (px). [param colors] replaces the green squares (enemy
## shield aura and blasts, story-030-siege-zombies); empty = green. Call before adding
## to the tree, with position set.
func setup(config: GameConfig, radius: float, colors: Array[Color] = []) -> void:
	_config = config
	_radius = radius
	if not colors.is_empty():
		_colors = colors


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.heal_pulse_duration:
		queue_free()
		return
	modulate.a = clampf(1.0 - _age / _config.heal_pulse_duration, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if _config == null or _config.heal_pulse_dot_count <= 0:
		return
	var pixel: float = _config.pixel_scale
	var side: float = _config.heal_pulse_dot_pixels * pixel
	var ring: float = _radius * clampf(_age / _config.heal_pulse_duration, 0.0, 1.0)
	var count: int = _config.heal_pulse_dot_count
	for i: int in count:
		var spot: Vector2 = Vector2.from_angle(TAU * i / count) * ring
		var corner: Vector2 = (spot - Vector2(side, side) * 0.5).snapped(Vector2(pixel, pixel))
		draw_rect(Rect2(corner - Vector2(pixel, pixel), Vector2(side, side) + Vector2(pixel, pixel) * 2.0),
			OUTLINE_COLOR)
		draw_rect(Rect2(corner, Vector2(side, side)), _colors[i % _colors.size()])
