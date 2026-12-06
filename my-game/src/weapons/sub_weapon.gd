class_name SubWeapon
extends Node2D
## A turret on one of the wall's slots. Each frame it picks the nearest valid
## monster (alive, not phased, its edge within range), turns toward it at
## GameConfig.sub_weapon_turn_speed and, when its cooldown is over and it is aimed
## within the tolerance, emits attacked. It deals no damage itself: Main resolves
## the attack (cone, bolt, arc, piercing bolt). Frozen with the field by Main.
## Implements: design/combat-v2.md §5 (auto-targeting turrets), story-013-sub-weapons-cards.

## Emitted when it attacks [param target] along [param direction] (unit vector).
signal attacked(weapon: SubWeapon, target: Enemy, direction: Vector2)

## The type it is.
var data: SubWeaponData
## Current level (1..data.max_level).
var level: int = 1

var _config: GameConfig
var _enemies: Node
var _cooldown_left: float = 0.0
## Constellation attack-speed factor (RunStats.sub_rate_scale; Main sets it).
var rate_scale: float = 1.0
var _fire_pose_left: float = 0.0
## Facing (radians, 0 = right). Starts pointing up at the field.
var _angle: float = -PI * 0.5


## Injects the config, the type, the node holding the monsters and the level.
func setup(config: GameConfig, weapon_data: SubWeaponData, enemies: Node, start_level: int) -> void:
	_config = config
	data = weapon_data
	_enemies = enemies
	level = start_level


## Sets the level (a level-up card); the current cooldown is kept.
func set_level(new_level: int) -> void:
	level = clampi(new_level, 1, data.max_level)


## Where its shots start (parent space): the turret centre plus muzzle_offset along the facing.
func muzzle_position() -> Vector2:
	return position + Vector2.from_angle(_angle) * data.muzzle_offset


## The nearest living, unphased monster whose edge is within range, or null.
func find_target() -> Enemy:
	var reach: float = data.range_at(level)
	var best: Enemy = null
	var best_distance: float = INF
	for enemy_node: Node in _enemies.get_children():
		var enemy: Enemy = enemy_node
		if enemy.is_queued_for_deletion() or enemy.is_dead() or enemy.is_phased():
			continue
		var distance: float = enemy.position.distance_to(position)
		if distance - enemy.radius > reach or distance >= best_distance:
			continue
		best = enemy
		best_distance = distance
	return best


func _process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_fire_pose_left = maxf(_fire_pose_left - delta, 0.0)
	var target: Enemy = find_target()
	if target != null:
		var wanted: float = (target.position - position).angle()
		_angle = rotate_toward(_angle, wanted, deg_to_rad(_config.sub_weapon_turn_speed) * delta)
		if _cooldown_left <= 0.0 and absf(angle_difference(_angle, wanted)) \
				<= deg_to_rad(_config.sub_weapon_aim_tolerance_degrees):
			_cooldown_left = data.interval_at(level) / maxf(rate_scale, 0.1)
			_fire_pose_left = _config.sub_weapon_fire_pose_time
			attacked.emit(self, target, Vector2.from_angle(wanted))
	queue_redraw()


func _draw() -> void:
	if data == null or data.turret_texture == null:
		return
	var texture: Texture2D = data.turret_texture
	if _fire_pose_left > 0.0 and data.fire_texture != null:
		texture = data.fire_texture
	var pixel: float = _config.pixel_scale
	# Sprites point up; facing 0 is right, so turn a quarter more.
	draw_set_transform(Vector2.ZERO, _angle + PI * 0.5, Vector2(pixel, pixel))
	draw_texture(texture, -(texture.get_size() * 0.5).floor())
