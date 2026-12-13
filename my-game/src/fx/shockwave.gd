class_name Shockwave
extends Node2D
## Cartoon impact for blasts and hero skills (design/combat-v6-skill-trees.md §5): a
## white flash disc, a thick outlined ring in the blast colour that races out to the
## blast radius with an ease-out, and a few soft dust puffs, all fading. Frees itself.
## Timing and sizes come from GameConfig (shockwave_*).

const OUTLINE := Color8(43, 26, 18)

var _config: GameConfig
var _radius: float = 0.0
var _color: Color = Color.WHITE
var _age: float = 0.0
var _puffs: Array[Vector2] = []


## Ring grows to [param radius] (px) in [param color]. Call before adding to the tree.
func setup(config: GameConfig, radius: float, color: Color) -> void:
	_config = config
	_radius = radius
	_color = color
	for i: int in config.shockwave_puffs:
		var angle: float = TAU * (i + randf() * 0.6) / maxf(config.shockwave_puffs, 1)
		_puffs.append(Vector2.from_angle(angle) * randf_range(0.55, 0.95))


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.shockwave_duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	var t: float = clampf(_age / _config.shockwave_duration, 0.0, 1.0)
	var grow: float = 1.0 - pow(1.0 - t, 3.0)
	var fade: float = 1.0 - t
	if t < 0.3:
		draw_circle(Vector2.ZERO, _radius * 0.55 * (0.6 + t), Color(1.0, 1.0, 0.92, 0.75 * (1.0 - t / 0.3)))
	for spot: Vector2 in _puffs:
		var puff: float = _radius * 0.22 * (0.6 + grow * 0.6)
		draw_circle(spot * _radius * grow, puff, Color(0.93, 0.9, 0.82, 0.45 * fade))
	var ring: float = _radius * (0.25 + 0.75 * grow)
	var width: float = _config.shockwave_width * (0.4 + fade * 0.6)
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, Color(OUTLINE, 0.8 * fade), width + 4.0, true)
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, Color(_color.lightened(0.25), fade), width, true)
