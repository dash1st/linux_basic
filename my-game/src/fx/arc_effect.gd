class_name ArcEffect
extends Node2D
## A short-lived SHOCK arc between two points: a jagged chain of art-pixel squares
## in the SHOCK colour that fades out over GameConfig.arc_effect_time, then frees
## itself. Visual only; the damage is dealt by Main.
## Implements: story-012-cannon-tech-tree (Chain / Storm arcs; design/combat-v2.md §4).

## Art pixels between two kinks of the jagged line.
const STEP_PIXELS := 4.0
## Largest sideways kink, in art pixels.
const JITTER_PIXELS := 2.0

var _config: GameConfig
var _points: PackedVector2Array = PackedVector2Array()
var _time_left: float = 0.0


## Injects the config and builds the jagged line from [param from] to [param to]
## (positions in the parent's space) with kinks from [param rng]. Call before adding to the tree.
func setup(config: GameConfig, from: Vector2, to: Vector2, rng: RandomNumberGenerator) -> void:
	_config = config
	_time_left = config.arc_effect_time
	var pixel: float = config.pixel_scale
	var length: float = from.distance_to(to)
	var steps: int = maxi(ceili(length / (STEP_PIXELS * pixel)), 1)
	var side: Vector2 = (to - from).normalized().orthogonal()
	for i: int in steps + 1:
		var point: Vector2 = from.lerp(to, float(i) / steps)
		if i > 0 and i < steps:
			point += side * rng.randf_range(-JITTER_PIXELS, JITTER_PIXELS) * pixel
		_points.append(point)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var pixel: float = _config.pixel_scale
	var color := Color(Element.COLORS[Element.Type.SHOCK], clampf(_time_left / _config.arc_effect_time, 0.0, 1.0))
	for i: int in _points.size() - 1:
		var a: Vector2 = _points[i]
		var b: Vector2 = _points[i + 1]
		var squares: int = maxi(ceili(a.distance_to(b) / pixel), 1)
		for j: int in squares + 1:
			var p: Vector2 = a.lerp(b, float(j) / squares).snapped(Vector2(pixel, pixel))
			draw_rect(Rect2(p, Vector2(pixel, pixel)), color)
