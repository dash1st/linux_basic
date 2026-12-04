class_name WaveSpawner
extends Node
## Runs the waves: asks WavePlan for the spawn list, spawns enemies just above the
## top of the field at their lane's start (plus monster_spawn_x_jitter) on schedule,
## from where they roam freely (story-021-free-monster-movement), ends the wave when every enemy of it is gone
## (killed or reached the wall), pauses, then starts the next one. When Main shows
## the upgrade cards it freezes this node and calls begin_next_wave() after the pick.
## Main hands it each stage's map and theme through set_stage().
## Implements: design/game-brief.md (First minute, Challenge, Core loop),
## story-003-lane-waves, story-004-enemy-types, story-005-upgrade-cards,
## story-010-random-map-themes (paths and theme weights; design/combat-v2.md §3),
## story-019-stages-service-screen (wave progress: monsters killed / monsters of the wave).

## Emitted when a wave begins spawning.
signal wave_started(wave_number: int)
## Emitted for every enemy this spawner adds (wave entries and split-off pieces).
signal enemy_spawned(enemy: Enemy)
## Emitted when the wave's kill count or monster total changes (HUD progress bar).
## [param total] = planned monsters + splits and summons spawned during the wave.
signal wave_progress_changed(killed: int, total: int)
## Emitted when every enemy of the wave is gone.
signal wave_cleared(wave_number: int)

const ENEMY_SCENE: PackedScene = preload("res://src/enemies/enemy.tscn")

## Number of the wave in progress (or the one just cleared, during the pause).
var current_wave: int = 0

var _config: GameConfig
var _rng: RandomNumberGenerator
var _enemies: Node2D
var _layout: MapLayout
var _theme: StageTheme
var _terrain: TerrainField
## Spawn jitter and per-monster wander seeds (kept apart from the wave RNG stream).
var _steer_rng := RandomNumberGenerator.new()
var _plan: Array[WavePlan.Entry] = []
var _next_entry: int = 0
var _wave_time: float = 0.0
var _pause_left: float = 0.0
var _speed_scale: float = 1.0
var _is_wave_running: bool = false
var _wave_total: int = 0
var _wave_kills: int = 0
var _spawning_planned: bool = false


## Injects the config, the seeded RNG and the node enemies are added to.
func setup(config: GameConfig, rng: RandomNumberGenerator, enemies: Node2D) -> void:
	_config = config
	_rng = rng
	_enemies = enemies
	_steer_rng.seed = hash([rng.seed, &"steer"])


## Sets the stage map whose lanes spread the spawn points, the theme that weights
## the mix and modifies element damage, and the terrain monsters walk around
## (may be null). Applies from the next wave planned.
func set_stage(layout: MapLayout, theme: StageTheme, terrain: TerrainField = null) -> void:
	_layout = layout
	_theme = theme
	_terrain = terrain


## Starts the run at [param first_wave] (1 for a normal run). Call after set_stage().
func start(first_wave: int) -> void:
	_begin_wave(maxi(first_wave, 1))


## Starts the next wave now, skipping what is left of the rest between waves.
func begin_next_wave() -> void:
	_begin_wave(current_wave + 1)


## Spawns one enemy of [param data] at [param at], using the current wave's speed
## scale, HP curve, stage theme and terrain. Also used for split-off pieces and
## summons, which appear around their parent.
func spawn_enemy(data: EnemyData, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup(_config, data, _speed_scale, current_wave, at, _theme, _terrain, _steer_rng.randi())
	_enemies.add_child(enemy)
	enemy_spawned.emit(enemy)
	if not _spawning_planned:
		# A split piece or a summon: one more monster to kill this wave.
		_wave_total += 1
		wave_progress_changed.emit(_wave_kills, _wave_total)
	return enemy


## Counts one monster killed this wave (Main calls it for every kill).
func count_kill() -> void:
	_wave_kills = mini(_wave_kills + 1, _wave_total)
	wave_progress_changed.emit(_wave_kills, _wave_total)


func _process(delta: float) -> void:
	if _config == null or _layout == null:
		return
	if not _is_wave_running:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_begin_wave(current_wave + 1)
		return
	_wave_time += delta
	while _next_entry < _plan.size() and _plan[_next_entry].delay <= _wave_time:
		var entry: WavePlan.Entry = _plan[_next_entry]
		_next_entry += 1
		var path: MapPath = _layout.paths[entry.path_index]
		# Appears just above the top edge (radius + spawn_margin above y = 0) near its lane start.
		var top: float = -(entry.data.radius + _config.spawn_margin)
		var jitter: float = _config.monster_spawn_x_jitter
		var x: float = path.sample(path.distance_at_y(top)).x + _steer_rng.randf_range(-jitter, jitter)
		x = clampf(x, _config.side_wall_width + entry.data.radius,
			_config.field_size.x - _config.side_wall_width - entry.data.radius)
		_spawning_planned = true
		spawn_enemy(entry.data, Vector2(x, top))
		_spawning_planned = false
	if _next_entry >= _plan.size() and _count_alive() == 0:
		_is_wave_running = false
		_pause_left = _config.wave_pause
		wave_cleared.emit(current_wave)


func _begin_wave(wave: int) -> void:
	current_wave = wave
	var path_total: int = _layout.paths.size() if _layout != null else 0
	_plan = WavePlan.build(wave, _config, _rng, path_total, _theme)
	_speed_scale = WavePlan.speed_scale(wave, _config)
	_next_entry = 0
	_wave_time = 0.0
	_is_wave_running = true
	_wave_total = _plan.size()
	_wave_kills = 0
	wave_started.emit(wave)
	wave_progress_changed.emit(_wave_kills, _wave_total)


func _count_alive() -> int:
	var alive: int = 0
	for enemy_node: Node in _enemies.get_children():
		if not enemy_node.is_queued_for_deletion():
			alive += 1
	return alive
