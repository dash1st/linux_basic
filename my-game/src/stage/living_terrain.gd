class_name LivingTerrain
extends Node
## Living terrain (story-022, design/combat-v3.md §5): while a wave runs, a new
## terrain feature appears at a random free spot every terrain_spawn_interval s and
## each one placed this way expires terrain_lifetime s later. Both moments blink for
## terrain_blink_time s (Terrain.is_blinking, drawn by TerrainView). The stage's own
## map terrain stays for the whole stage.
##
## Placement: type = theme-weighted pick (TerrainField.theme_types); spot = up to
## terrain_placement_attempts random centres in the same band as the stage terrain,
## kept only when TerrainField.can_place holds (walls, cannon, wall clear zone, other
## features, open lanes) and no living monster is within its radius + the monster's
## radius + terrain_spawn_monster_margin. No free spot = no feature this time.
## Main freezes this node with the field and switches it on per wave (set_active).

## Emitted when a feature is placed (after it joined the field).
signal feature_added(feature: Terrain)
## Emitted when a living feature expires (already removed from the field); Main
## drops whatever was attached to it (lodged balls).
signal feature_expired(feature: Terrain)

var _config: GameConfig
var _rng := RandomNumberGenerator.new()
var _enemies: Node2D
var _field: TerrainField
var _theme: StageTheme
var _active: bool = false
var _spawn_left: float = 0.0


## Injects the config, the seed of its own random stream and the node holding the monsters.
func setup(config: GameConfig, seed_value: int, enemies: Node2D) -> void:
	_config = config
	_rng.seed = seed_value
	_enemies = enemies


## Works on the terrain [param field] of the stage, weighted by [param theme].
func set_stage(field: TerrainField, theme: StageTheme) -> void:
	_field = field
	_theme = theme


## Switches spawning on (a wave runs) or off; the first feature of a wave comes one
## interval after it starts. Expiry keeps ticking either way.
func set_active(active: bool) -> void:
	if active and not _active:
		_spawn_left = _config.terrain_spawn_interval
	_active = active


## Tries to place one theme-weighted feature at a free spot now; returns it or null.
func spawn_one() -> Terrain:
	if _field == null or _theme == null:
		return null
	var types: Array[TerrainData] = TerrainField.theme_types(_config, _theme)
	if types.is_empty():
		return null
	var data: TerrainData = types[_rng.rand_weighted(TerrainField.theme_weights(types, _theme))]
	var min_x: float = _config.side_wall_width + _config.terrain_edge_margin + data.radius
	var max_x: float = _config.field_size.x - _config.side_wall_width - _config.terrain_edge_margin - data.radius
	var top: float = _config.terrain_top_margin + data.radius
	var bottom: float = _field.clear_zone_top() - data.radius
	if max_x <= min_x or bottom <= top:
		return null
	for attempt: int in _config.terrain_placement_attempts:
		var spot := Vector2(_rng.randf_range(min_x, max_x), _rng.randf_range(top, bottom))
		if not _field.can_place(data, spot, _config) or _near_monster(spot, data.radius):
			continue
		var feature: Terrain = _field.place(data, spot, _rng)
		feature.life_left = _config.terrain_lifetime
		feature.appear_left = _config.terrain_blink_time
		feature_added.emit(feature)
		return feature
	return null


func _process(delta: float) -> void:
	if _config == null or _field == null:
		return
	for feature: Terrain in _field.features.duplicate():
		feature.appear_left = maxf(feature.appear_left - delta, 0.0)
		if feature.life_left < 0.0:
			continue
		feature.life_left -= delta
		if feature.life_left <= 0.0:
			_field.remove(feature)
			feature_expired.emit(feature)
	if not _active or _config.terrain_spawn_interval <= 0.0:
		return
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left += _config.terrain_spawn_interval
		spawn_one()


func _near_monster(spot: Vector2, reach: float) -> bool:
	if _enemies == null:
		return false
	for node: Node in _enemies.get_children():
		var enemy := node as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.is_dead():
			continue
		if spot.distance_to(enemy.position) < reach + enemy.radius + _config.terrain_spawn_monster_margin:
			return true
	return false
