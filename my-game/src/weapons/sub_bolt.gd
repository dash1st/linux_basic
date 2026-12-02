class_name SubBolt
extends Node2D
## A bolt shot by a frost crossbow or a ballista: flies straight at the type's
## bolt_speed until it travelled the weapon's range or used up its pierce. Main
## tests it against monsters (swept, like cannonballs) and applies the hits.
## Implements: design/combat-v2.md §5 (frost bolts, piercing ballista bolt), story-013-sub-weapons-cards.

## The type that shot it (damage, element and rider come from here).
var weapon: SubWeaponData
## Level of the turret when it fired.
var level: int = 1
## Monsters it can still hit before it disappears.
var pierce_left: int = 1
## Position at the start of this frame's move (for the swept hit test).
var previous_position: Vector2 = Vector2.ZERO

var _config: GameConfig
var _velocity: Vector2 = Vector2.ZERO
var _distance_left: float = 0.0
var _hit_ids: Dictionary[int, bool] = {}


## Injects the config and fires from [param origin] along [param direction] (unit vector).
func setup(config: GameConfig, weapon_data: SubWeaponData, weapon_level: int,
		origin: Vector2, direction: Vector2) -> void:
	_config = config
	weapon = weapon_data
	level = weapon_level
	pierce_left = weapon_data.pierce_at(weapon_level)
	position = origin
	previous_position = origin
	_velocity = direction * weapon_data.bolt_speed
	_distance_left = weapon_data.range_at(weapon_level)
	rotation = direction.angle() + PI * 0.5


## Velocity (px/s).
func get_velocity() -> Vector2:
	return _velocity


## True once it hit [param enemy].
func has_hit(enemy: Enemy) -> bool:
	return _hit_ids.has(enemy.get_instance_id())


## Remembers that it hit [param enemy] (each monster is hit at most once).
func mark_hit(enemy: Enemy) -> void:
	_hit_ids[enemy.get_instance_id()] = true


func _process(delta: float) -> void:
	previous_position = position
	var step: Vector2 = _velocity * delta
	position += step
	_distance_left -= step.length()
	if _distance_left <= 0.0:
		queue_free()


func _draw() -> void:
	var texture: Texture2D = weapon.bolt_texture if weapon != null else null
	if texture == null:
		return
	var pixel: float = _config.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	draw_texture(texture, -(texture.get_size() * 0.5).floor())
