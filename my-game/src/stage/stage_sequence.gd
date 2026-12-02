class_name StageSequence
extends RefCounted
## The run's chain of stages: holds the run seed, the per-run shuffled theme
## order and the current stage's theme and map. Sub-seeds for the theme shuffle
## and each stage's map are derived from the run seed, so generating a map never
## consumes the wave/card RNG stream.
## Implements: design/combat-v2.md §3 (stages, seed), story-010-random-map-themes.

## Salts that keep the derived seed streams apart.
const THEME_ORDER_SALT := &"theme_order"
const MAP_SALT := &"map"
const TERRAIN_SALT := &"terrain"

## Seed of the whole run (captured once at run start).
var run_seed: int = 0
## Stage in progress (1-based; 0 before the first begin_stage).
var stage: int = 0
## Theme of the stage in progress.
var theme: StageTheme
## Map of the stage in progress.
var layout: MapLayout
## Terrain features of the stage in progress (own sub-seed, placed on layout).
var terrain: TerrainField

var _config: GameConfig
var _order: Array[StageTheme] = []


## Shuffles the themes of [param config] with a sub-seed of [param seed_value].
## A non-null [param forced_theme] replaces every stage's theme (debug).
func _init(config: GameConfig, seed_value: int, forced_theme: StageTheme = null) -> void:
	_config = config
	run_seed = seed_value
	if forced_theme != null:
		_order = [forced_theme]
		return
	_order = config.stage_themes.duplicate()
	var shuffle_rng := RandomNumberGenerator.new()
	shuffle_rng.seed = derive_seed(run_seed, THEME_ORDER_SALT, 0)
	# Seeded Fisher-Yates (Array.shuffle uses the global RNG).
	for i: int in range(_order.size() - 1, 0, -1):
		var j: int = shuffle_rng.randi_range(0, i)
		var swap: StageTheme = _order[i]
		_order[i] = _order[j]
		_order[j] = swap


## Deterministic sub-seed of [param base] for stream [param salt], entry [param index].
static func derive_seed(base: int, salt: StringName, index: int) -> int:
	return hash([base, salt, index])


## Seed for the run: [param requested] when non-zero, otherwise a time-based one.
static func resolve_run_seed(requested: int) -> int:
	if requested != 0:
		return requested
	return hash([Time.get_unix_time_from_system(), Time.get_ticks_usec()])


## Stage that [param wave] belongs to: each boss wave closes a stage.
static func stage_for_wave(wave: int, config: GameConfig) -> int:
	if config.boss_wave_interval <= 0 or config.boss_types.is_empty():
		return 1
	@warning_ignore("integer_division")
	return (maxi(wave, 1) - 1) / config.boss_wave_interval + 1


## Theme of [param stage_number]: the shuffled order, repeating after the last theme.
func theme_for_stage(stage_number: int) -> StageTheme:
	if _order.is_empty():
		return null
	return _order[(maxi(stage_number, 1) - 1) % _order.size()]


## Makes [param stage_number] current: picks its theme, generates its map and places its terrain.
func begin_stage(stage_number: int) -> void:
	stage = stage_number
	theme = theme_for_stage(stage_number)
	layout = MapGenerator.generate(derive_seed(run_seed, MAP_SALT, stage_number), _config, theme)
	terrain = TerrainField.generate(derive_seed(run_seed, TERRAIN_SALT, stage_number), _config, theme, layout)
