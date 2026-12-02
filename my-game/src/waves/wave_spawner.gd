class_name WaveSpawner
extends Node
## Runs the waves: asks WavePlan for the spawn list, spawns enemies at the top of
## their map paths on schedule, ends the wave when every enemy of it is gone
## (killed or reached the wall), pauses, then starts the next one. When Main shows
## the upgrade cards it freezes this node and calls begin_next_wave() after the pick.
## Main hands it each stage's map and theme through set_stage().
## Implements: design/game-brief.md (First minute, Challenge, Core loop),
## story-003-lane-waves, story-004-enemy-types, story-005-upgrade-cards,
## story-010-random-map-themes (paths and theme weights; design/combat-v2.md §3).

## Emitted when a wave begins spawning.
signal wave_started(wave_number: int)
## Emitted for every enemy this spawner adds (wave entries and split-off pieces).
signal enemy_spawned(enemy: Enemy)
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
var _plan: Array[WavePlan.Entry] = []
var _next_entry: int = 0
var _wave_time: float = 0.0
var _pause_left: float = 0.0
var _speed_scale: float = 1.0
var _is_wave_running: bool = false


## Injects the config, the seeded RNG and the node enemies are added to.
func setup(config: GameConfig, rng: RandomNumberGenerator, enemies: Node2D) -> void:
	_config = config
	_rng = rng
	_enemies = enemies


## Sets the stage map whose paths enemies walk and the theme that weights the
## mix and modifies element damage. Applies from the next wave planned.
func set_stage(layout: MapLayout, theme: StageTheme) -> void:
	_layout = layout
	_theme = theme


## Starts the run at [param first_wave] (1 for a normal run). Call after set_stage().
func start(first_wave: int) -> void:
	_begin_wave(maxi(first_wave, 1))


## Starts the next wave now, skipping what is left of the rest between waves.
func begin_next_wave() -> void:
	_begin_wave(current_wave + 1)


## Spawns one enemy of [param data] on [param path] at arc length [param distance],
## using the current wave's speed scale, HP curve and stage theme. Also used for
## split-off pieces and summons, which continue on their parent's path.
func spawn_enemy(data: EnemyData, path: MapPath, distance: float) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup(_config, data, _speed_scale, current_wave, path, distance, _theme)
	_enemies.add_child(enemy)
	enemy_spawned.emit(enemy)
	return enemy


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
		# Appears just above the top edge, as before: radius + spawn_margin above y = 0.
		spawn_enemy(entry.data, path, path.distance_at_y(-(entry.data.radius + _config.spawn_margin)))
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
	wave_started.emit(wave)


func _count_alive() -> int:
	var alive: int = 0
	for enemy_node: Node in _enemies.get_children():
		if not enemy_node.is_queued_for_deletion():
			alive += 1
	return alive
