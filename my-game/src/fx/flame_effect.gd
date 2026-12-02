class_name FlameEffect
extends Node2D
## One flamethrower puff: GameConfig.flame_particle_count pixel flame particles
## shooting out in a cone and fading over GameConfig.flame_particle_time, then it
## frees itself. Visual only; the damage is dealt by Main.
## Implements: story-013-sub-weapons-cards (flamethrower cone of pixel flame particles).

## Young (bright) and old (dark) flame particle sprites.
const FLAME_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/flame_0.png"),
	preload("res://assets/sprites/flame_1.png"),
]

var _config: GameConfig
var _velocities: PackedVector2Array = PackedVector2Array()
var _offsets: PackedVector2Array = PackedVector2Array()
var _age: float = 0.0


## Injects the config and aims the particles along [param direction] (unit vector)
## out to [param length] px, spread over [param cone_degrees], jittered by [param rng].
## Call before adding to the tree; position it at the muzzle.
func setup(config: GameConfig, direction: Vector2, length: float, cone_degrees: float,
		rng: RandomNumberGenerator) -> void:
	_config = config
	var half: float = deg_to_rad(cone_degrees) * 0.5
	var speed: float = length / maxf(config.flame_particle_time, 0.01)
	for i: int in config.flame_particle_count:
		var angle: float = direction.angle() + rng.randf_range(-half, half)
		var velocity: Vector2 = Vector2.from_angle(angle) * speed * rng.randf_range(config.flame_particle_min_speed, 1.0)
		_velocities.append(velocity)
		_offsets.append(velocity * config.flame_particle_time * rng.randf_range(0.0, config.flame_particle_start_spread))


func _process(delta: float) -> void:
	_age += delta
	if _age >= _config.flame_particle_time:
		queue_free()
		return
	for i: int in _offsets.size():
		_offsets[i] += _velocities[i] * delta
	queue_redraw()


func _draw() -> void:
	var pixel: float = _config.pixel_scale
	var life: float = clampf(_age / _config.flame_particle_time, 0.0, 1.0)
	var tint := Color(1.0, 1.0, 1.0, 1.0 - life * life)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	for i: int in _offsets.size():
		# Young particles are bright, older ones dark; odd ones darken earlier.
		var texture: Texture2D = FLAME_TEXTURES[0 if life < 0.5 - 0.2 * (i % 2) else 1]
		var at: Vector2 = (_offsets[i] / pixel).floor() - (texture.get_size() * 0.5).floor()
		draw_texture(texture, at, tint)
