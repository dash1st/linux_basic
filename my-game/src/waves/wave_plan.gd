class_name WavePlan
extends RefCounted
## Pure wave-composition logic: (wave number, config, seeded RNG) -> spawn list.
## No nodes and no global randomness, so the same seed always gives the same waves.
## Implements: design/game-brief.md (First minute, Challenge, Core loop),
## story-003-lane-waves, story-004-enemy-types (type mix, boss waves),
## story-009-new-monsters-bosses (boss rotation), story-010-random-map-themes (paths instead
## of lanes, theme monster weights).
##
## Formulas (all values from GameConfig):
##   count(n)    = opening_enemy_counts[n-1] for the opening waves, else
##                 min(wave_count_base + floor(wave_count_growth * (n-1)), wave_count_max)
##   speed(n)    = min(1 + wave_speed_growth * (n-1), wave_speed_scale_max)
##   interval(n) = max(spawn_interval - spawn_interval_decay * (n-1), spawn_interval_min)
##   boss wave   : n % boss_wave_interval == 0 -> boss + floor(count(n) * boss_wave_escort_ratio)
##   boss(n)     = boss_types[(n / boss_wave_interval - 1) % boss_types.size()]


## One enemy to spawn: which type, which path, and when.
class Entry:
	extends RefCounted
	## Enemy type to spawn.
	var data: EnemyData
	## Index into the stage map's paths (MapLayout.paths).
	var path_index: int
	## Seconds after the wave starts.
	var delay: float

	func _init(entry_data: EnemyData, entry_path: int, entry_delay: float) -> void:
		data = entry_data
		path_index = entry_path
		delay = entry_delay


## Number of regular (non-boss) enemies before the boss-wave reduction.
static func enemy_count(wave: int, config: GameConfig) -> int:
	if wave >= 1 and wave <= config.opening_enemy_counts.size():
		return config.opening_enemy_counts[wave - 1]
	return mini(config.wave_count_base + floori(config.wave_count_growth * (wave - 1)),
		config.wave_count_max)


## Number of distinct paths the wave uses out of [param total] (opening waves are narrower).
static func path_count(wave: int, total: int, config: GameConfig) -> int:
	if wave >= 1 and wave <= config.opening_path_counts.size():
		return clampi(config.opening_path_counts[wave - 1], 1, total)
	return total


## Multiplier applied to every enemy's base speed in this wave.
static func speed_scale(wave: int, config: GameConfig) -> float:
	return minf(1.0 + config.wave_speed_growth * (wave - 1), config.wave_speed_scale_max)


## Seconds between consecutive spawns in this wave.
static func spawn_interval(wave: int, config: GameConfig) -> float:
	return maxf(config.spawn_interval - config.spawn_interval_decay * (wave - 1),
		config.spawn_interval_min)


## True when this wave brings a boss.
static func is_boss_wave(wave: int, config: GameConfig) -> bool:
	return not config.boss_types.is_empty() and config.boss_wave_interval > 0 \
		and wave >= config.boss_wave_interval and wave % config.boss_wave_interval == 0


## Boss of [param wave] in rotation order, or null when the wave has no boss.
static func boss_for_wave(wave: int, config: GameConfig) -> EnemyData:
	if not is_boss_wave(wave, config):
		return null
	@warning_ignore("integer_division")
	var boss_index: int = wave / config.boss_wave_interval - 1
	return config.boss_types[boss_index % config.boss_types.size()]


## Enemy types allowed in the random mix of this wave ([param theme] may zero a weight).
static func available_types(wave: int, config: GameConfig, theme: StageTheme = null) -> Array[EnemyData]:
	var types: Array[EnemyData] = []
	for data: EnemyData in config.enemy_types:
		if data != null and data.first_wave <= wave and _weight(data, theme) > 0.0:
			types.append(data)
	return types


## Builds the spawn list of [param wave] over a map with [param total_paths]
## paths, weighting types by [param theme] (null = base weights), ordered by
## delay. Consumes [param rng].
static func build(wave: int, config: GameConfig, rng: RandomNumberGenerator, total_paths: int,
		theme: StageTheme = null) -> Array[Entry]:
	var entries: Array[Entry] = []
	# Path order is a seeded Fisher-Yates shuffle (Array.shuffle uses the global RNG).
	var lanes: Array[int] = []
	for i: int in total_paths:
		lanes.append(i)
	for i: int in range(lanes.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = lanes[i]
		lanes[i] = lanes[j]
		lanes[j] = swap
	lanes.resize(path_count(wave, maxi(total_paths, 1), config) if total_paths > 0 else 0)
	if lanes.is_empty():
		return entries

	var count: int = enemy_count(wave, config)
	var interval: float = spawn_interval(wave, config)
	var start_delay: float = 0.0
	var previous_lane: int = -1
	if is_boss_wave(wave, config):
		count = floori(count * config.boss_wave_escort_ratio)
		previous_lane = lanes[rng.randi_range(0, lanes.size() - 1)]
		entries.append(Entry.new(boss_for_wave(wave, config), previous_lane, 0.0))
		start_delay = config.boss_escort_delay

	var types: Array[EnemyData] = available_types(wave, config, theme)
	if types.is_empty():
		return entries
	for i: int in count:
		# The first enemies cover every chosen lane; after that, never the same lane twice in a row.
		var lane: int = lanes[i] if i < lanes.size() and lanes[i] != previous_lane \
			else _pick_lane(lanes, previous_lane, rng)
		entries.append(Entry.new(_pick_type(types, rng, theme), lane, start_delay + i * interval))
		previous_lane = lane
	return entries


static func _pick_lane(lanes: Array[int], avoid: int, rng: RandomNumberGenerator) -> int:
	var candidates: Array[int] = []
	for lane: int in lanes:
		if lane != avoid:
			candidates.append(lane)
	if candidates.is_empty():
		return lanes[0]
	return candidates[rng.randi_range(0, candidates.size() - 1)]


static func _pick_type(types: Array[EnemyData], rng: RandomNumberGenerator,
		theme: StageTheme) -> EnemyData:
	var total: float = 0.0
	for data: EnemyData in types:
		total += _weight(data, theme)
	var roll: float = rng.randf() * total
	for data: EnemyData in types:
		roll -= _weight(data, theme)
		if roll < 0.0:
			return data
	return types[types.size() - 1]


## Mix weight of [param data] in a stage of [param theme] (base weight without a theme).
static func _weight(data: EnemyData, theme: StageTheme) -> float:
	return theme.monster_weight(data) if theme != null else data.weight
