class_name HitEffect
extends Node2D
## Enemy death puff: a few pixel squares in the enemy type's palette colours burst
## outward, slow down, shrink and fade, then the node frees itself. Hand-drawn
## squares snapped to the art-pixel grid (no particle node, so it looks the same
## in the Compatibility renderer and on web).
## Implements: design/game-brief.md (Hooks, Look and references), story-007-juice (death effect).

var _config: GameConfig
var _offsets: PackedVector2Array = PackedVector2Array()
var _velocities: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _age: float = 0.0


## Injects the config and creates the squares with colours picked from
## [param colors] using [param rng]. Call before adding to the tree, with
## position already set to the enemy's centre.
func setup(config: GameConfig, colors: PackedColorArray, rng: RandomNumberGenerator) -> void:
	_config = config
	for i: int in maxi(config.puff_particle_count, 0):
		var angle: float = rng.randf_range(0.0, TAU)
		var speed: float = rng.randf_range(config.puff_speed_min, config.puff_speed_max)
		_offsets.append(Vector2.ZERO)
		_velocities.append(Vector2.from_angle(angle) * speed)
		_colors.append(colors[rng.randi_range(0, colors.size() - 1)] if not colors.is_empty() else Color.WHITE)


func _process(delta: float) -> void:
	_age += delta
	if _config == null or _age >= _config.puff_lifetime:
		queue_free()
		return
	var damping: float = maxf(1.0 - _config.puff_drag * delta, 0.0)
	for i: int in _offsets.size():
		_offsets[i] += _velocities[i] * delta
		_velocities[i] *= damping
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	var pixel: float = _config.pixel_scale
	var life: float = clampf(1.0 - _age / _config.puff_lifetime, 0.0, 1.0)
	var side: float = pixel * maxf(ceilf(_config.puff_pixel_size * life), 1.0)
	for i: int in _offsets.size():
		# Snap each square to the field's art-pixel grid.
		var corner: Vector2 = (global_position + _offsets[i] - Vector2(side, side) * 0.5).snapped(
			Vector2(pixel, pixel)) - global_position
		var color: Color = _colors[i]
		color.a = life
		draw_rect(Rect2(corner, Vector2(side, side)), color)
