class_name Enemy
extends Node2D
## Shared enemy: walks along its map path at the type's speed (scaled per wave), drawn
## as a 2-frame pixel sprite. Has wave-scaled HP and takes elemental damage
## through Damage (matchups from EnemyData); carries a StatusEffects component
## (burn ticks FIRE damage, slow scales its speed). Shows a small pixel HP bar
## once damaged (bosses always). Small per-type switches from EnemyData: shield
## blocking, zigzag sway (across the path), hit flash, phasing (balls pass through),
## stopping part-way along the path and shooting arrows, periodic heal pulses and summons (announced by
## signals, carried out by Main), and periodic charges. Death is resolved by Main,
## which watches is_dead(); splitting is done by Main through WaveSpawner.spawn_enemy.
## Implements: design/game-brief.md (First minute, Challenge, Look and references),
## story-002-wall-hp-game-over (damage), story-003-lane-waves, story-004-enemy-types,
## story-008-elements-and-hp (HP curve, matchups, HP bar, status effects; design/combat-v2.md §1-2),
## story-009-new-monsters-bosses (phase, archer, heal, summon, charge; design/combat-v2.md §2),
## story-010-random-map-themes (path following, stage element modifiers; §3),
## story-011-terrain-features (ground patch: speed, FROST duration, damage ticks; §3),
## story-012-cannon-tech-tree (freeze/stun tints, knockback, Breaker's resistance skip; §4),
## story-014-passives (EXPLOIT weakness bonus, EXECUTE threshold, critical flag; §5).

## Emitted for every damage instance that removed HP (hits and burn ticks).
## Main turns it into a floating damage number.
signal damaged(enemy: Enemy, result: Damage.Result)
## Emitted every EnemyData.heal_interval s; Main heals the enemies within heal_radius.
signal heal_pulsed(enemy: Enemy)
## Emitted every EnemyData.shot_interval s once stopped; Main spawns the arrow.
signal arrow_shot(enemy: Enemy)
## Emitted every EnemyData.summon_interval s; Main spawns the summon_type enemies.
signal summon_requested(enemy: Enemy)

## Palette colours (tools/sprites/make_sprites.py) for the HP bar.
const OUTLINE_COLOR := Color8(26, 28, 44)
const EMPTY_COLOR := Color8(58, 64, 88)
const BAR_COLOR := Color8(200, 60, 70)
## HP bar height in art pixels (outline included) and its gap above the sprite.
const BAR_HEIGHT := 4.0
const BAR_GAP := 2.0

## Type data this enemy was set up with.
var data: EnemyData
## False for bosses: the EXECUTE passive never finishes them (set by Main via bind_passives).
var executable: bool = true
## Collision radius, read by Main for hit tests and the wall check.
var radius: float = 0.0
## Wall HP this enemy removes when it reaches the castle wall.
var damage: int = 0
## HP at spawn: Damage.wave_hp(data.base_hp, wave).
var max_health: float = 0.0
## Remaining HP; the enemy is dead at 0 or below.
var health: float = 0.0
## Timed effects (burn, slow, ...); apply through apply_status().
var status: StatusEffects
## Map path it walks (split pieces and summons continue on it).
var path: MapPath
## Arc length (px) walked along path so far.
var path_distance: float = 0.0
## Terrain patch (water, ice, lava...) it stands in, set every frame by Main (null = plain ground).
var ground: Terrain

var _config: GameConfig
## The run's stats (EXPLOIT, EXECUTE); null = no passives.
var _passives: RunStats
var _speed: float = 0.0
## Walking direction (path tangent); the shield faces it.
var _facing: Vector2 = Vector2.DOWN
## Stage theme for element modifiers (null = none).
var _environment: StageTheme
var _age: float = 0.0
var _frame: int = 0
var _frame_time_left: float = 0.0
var _flash_left: float = 0.0
var _heal_left: float = 0.0
var _shot_left: float = 0.0
var _summon_left: float = 0.0
var _is_stopped: bool = false
## Seconds until the ground patch's next damage tick.
var _ground_tick_left: float = 0.0


## Injects the config and type data; [param speed_scale] is the wave's speed
## multiplier and [param wave] sets the HP curve. It walks [param enemy_path]
## from arc length [param start_distance]; [param environment] is the stage
## theme whose element modifiers apply to damage and statuses it takes (may be
## null). Places the enemy; call before adding to the tree.
func setup(config: GameConfig, enemy_data: EnemyData, speed_scale: float, wave: int,
		enemy_path: MapPath, start_distance: float, environment: StageTheme) -> void:
	_config = config
	path = enemy_path
	path_distance = start_distance
	_environment = environment
	data = enemy_data
	radius = enemy_data.radius
	damage = enemy_data.damage
	max_health = Damage.wave_hp(enemy_data.base_hp, wave, config,
		config.boss_types.has(enemy_data))
	health = max_health
	status = StatusEffects.new(config)
	_speed = enemy_data.speed * speed_scale
	_frame_time_left = enemy_data.frame_time
	_heal_left = enemy_data.heal_interval
	_shot_left = enemy_data.shot_interval
	_summon_left = enemy_data.summon_interval
	_update_position()


## True when a ball moving with [param ball_velocity] hits this enemy's shield
## (the angle between the ball's direction and the enemy's facing is at least
## the type's threshold) and must be deflected instead of doing damage.
func blocks_ball(ball_velocity: Vector2) -> bool:
	if not data.shielded or ball_velocity.is_zero_approx():
		return false
	return rad_to_deg(absf(ball_velocity.angle_to(_facing))) >= data.shield_block_angle_degrees


## Reads the passives in [param stats] on every later hit; [param can_be_executed]
## false (bosses) shields it from EXECUTE. Call when it spawns.
func bind_passives(stats: RunStats, can_be_executed: bool) -> void:
	_passives = stats
	executable = can_be_executed


## Deals [param base] damage of [param element] after this type's matchups (plus the
## EXPLOIT weakness bonus), flashes, emits damaged and returns the result. Dead enemies
## take no damage (the result then has amount 0). [param ignore_resistance] skips the
## type's resistance to the element (HEAVY tech Breaker); [param critical] marks a
## CRITICAL hit (base already multiplied). Any damage that leaves it alive under the
## EXECUTE threshold of its max HP kills it (not when executable is false).
func apply_damage(base: float, element: Element.Type, ignore_resistance: bool = false,
		critical: bool = false) -> Damage.Result:
	if is_dead():
		return Damage.Result.new(0.0, Damage.Kind.NEUTRAL)
	var environment: float = _environment.damage_multiplier(element) if _environment != null else 1.0
	var weak_bonus: float = _passives.weak_bonus if _passives != null else 0.0
	var result: Damage.Result = Damage.compute(base, element, data, _config, environment,
		ignore_resistance, weak_bonus)
	result.critical = critical
	health -= result.amount
	if executable and _passives != null and _passives.execute_threshold > 0.0 \
			and result.amount > 0.0 and not is_dead() \
			and health < max_health * _passives.execute_threshold:
		health = 0.0
		result.executed = true
	_flash_left = _config.hit_flash_time
	queue_redraw()
	damaged.emit(self, result)
	return result


## Sets the terrain patch it stands in ([param patch] null = none). Entering a new
## patch restarts its damage tick timer (the first tick lands one tick_interval in).
func set_ground(patch: Terrain) -> void:
	if patch == ground:
		return
	ground = patch
	_ground_tick_left = patch.data.tick_interval if patch != null else 0.0


## True when the ground patch's ticks cannot hurt it (it resists the patch's
## element and the patch has immune_if_resists, e.g. fire imps on lava).
func is_immune_to_ground() -> bool:
	return ground != null and ground.data.immune_if_resists and data.resistances.has(ground.data.element)


## Applies a timed status effect (see StatusEffects for the stacking rules).
## Defaults per kind live in GameConfig (burn_*, slow_*). The stage theme's
## frost_slow_duration_multiplier lengthens SLOW (the FROST rider).
func apply_status(kind: StatusEffects.Kind, potency: float, duration: float) -> void:
	if is_dead():
		return
	if kind == StatusEffects.Kind.SLOW and _environment != null:
		duration *= _environment.frost_slow_duration_multiplier
	if kind == StatusEffects.Kind.SLOW and ground != null:
		duration *= ground.data.frost_duration_multiplier
	status.apply(kind, potency, duration)
	queue_redraw()


## Pushes it back [param distance] px along its path (HEAVY tech Impact), never
## before the path's start.
func knock_back(distance: float) -> void:
	if distance <= 0.0 or is_dead():
		return
	path_distance = maxf(path_distance - distance, 0.0)
	_update_position()


## True while the type's phase cycle has it phased out: balls pass through it
## without hitting. Phased for the last phase_duration of every phase_period.
func is_phased() -> bool:
	if data.phase_period <= 0.0 or data.phase_duration <= 0.0:
		return false
	return fmod(_age, data.phase_period) >= data.phase_period - data.phase_duration


## True while the type's charge cycle has it charging (charge_speed_multiplier applies).
func is_charging() -> bool:
	if data.charge_interval <= 0.0 or data.charge_duration <= 0.0:
		return false
	return fmod(_age, data.charge_interval) >= data.charge_interval - data.charge_duration


## True once it reached its stop line (archers) and stands still.
func is_stopped() -> bool:
	return _is_stopped


## Restores [param amount] HP, capped at max_health, and returns the HP actually
## restored. Dead enemies are not healed.
func heal(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var restored: float = minf(amount, max_health - health)
	health += restored
	queue_redraw()
	return restored


## True once HP reached 0; Main then removes it (and splits it).
func is_dead() -> bool:
	return health <= 0.0


## Current descent speed (px/s): slow, charge and ground patch included, 0 once stopped.
func get_speed() -> float:
	if _is_stopped:
		return 0.0
	var charge: float = data.charge_speed_multiplier if is_charging() else 1.0
	var terrain: float = ground.data.speed_multiplier if ground != null else 1.0
	return _speed * status.speed_multiplier() * charge * terrain


func _process(delta: float) -> void:
	var was_phased: bool = is_phased()
	_age += delta
	if was_phased != is_phased():
		queue_redraw()
	path_distance += get_speed() * delta
	var stop_distance: float = data.stop_path_progress * path.length
	if data.stop_path_progress > 0.0 and path_distance >= stop_distance and not _is_stopped:
		path_distance = stop_distance
		_is_stopped = true
	_update_position()
	if position.y - radius > _config.field_size.y:
		queue_free()
		return
	if not is_dead():
		var had_status: bool = status.is_any_active()
		var burn_damage: float = status.tick(delta)
		if burn_damage > 0.0:
			apply_damage(burn_damage, StatusEffects.BURN_ELEMENT)
		if had_status:
			queue_redraw()
		_tick_ground(delta)
		_tick_abilities(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		queue_redraw()
	_frame_time_left -= delta
	if _frame_time_left <= 0.0:
		_frame_time_left += data.frame_time
		_frame = (_frame + 1) % data.frames.size()
		queue_redraw()


## Places it on its path at path_distance, facing along the path; zigzag types
## sway across the path.
func _update_position() -> void:
	_facing = path.tangent(path_distance)
	position = path.sample(path_distance)
	if data.zigzag_amplitude > 0.0:
		position += _facing.orthogonal() * data.zigzag_amplitude * sin(TAU * data.zigzag_frequency * _age)


## Ground patch damage (lava): data.damage of its element every tick_interval
## while inside, after matchups; immune types take none.
func _tick_ground(delta: float) -> void:
	if ground == null or ground.data.damage <= 0.0 or ground.data.tick_interval <= 0.0:
		return
	_ground_tick_left -= delta
	while _ground_tick_left <= 0.0:
		_ground_tick_left += ground.data.tick_interval
		if not is_immune_to_ground():
			apply_damage(ground.data.damage, ground.data.element)


## Counts down the timed abilities and announces each one that is due.
func _tick_abilities(delta: float) -> void:
	if data.heal_interval > 0.0:
		_heal_left -= delta
		if _heal_left <= 0.0:
			_heal_left += data.heal_interval
			heal_pulsed.emit(self)
	if _is_stopped and data.shot_interval > 0.0:
		_shot_left -= delta
		if _shot_left <= 0.0:
			_shot_left += data.shot_interval
			arrow_shot.emit(self)
	if data.summon_type != null and data.summon_interval > 0.0:
		_summon_left -= delta
		if _summon_left <= 0.0:
			_summon_left += data.summon_interval
			summon_requested.emit(self)


func _draw() -> void:
	if _config == null or data.frames.is_empty():
		return
	var texture: Texture2D = data.frames[_frame]
	var pixel: float = _config.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	var top_left: Vector2 = -(texture.get_size() * 0.5).floor()
	var tint := Color.WHITE
	if status.has(StatusEffects.Kind.BURN):
		tint = tint.lerp(Element.COLORS[Element.Type.FIRE], _config.status_tint_strength)
	elif status.has(StatusEffects.Kind.STUN):
		tint = tint.lerp(Element.COLORS[Element.Type.SHOCK], _config.status_tint_strength)
	elif status.has(StatusEffects.Kind.FREEZE):
		tint = tint.lerp(Element.COLORS[Element.Type.FROST], _config.freeze_tint_strength)
	elif status.has(StatusEffects.Kind.SLOW):
		tint = tint.lerp(Element.COLORS[Element.Type.FROST], _config.status_tint_strength)
	if _flash_left > 0.0:
		var bright: float = _config.hit_flash_brightness
		tint = Color(bright, bright, bright, 1.0)
	if is_phased():
		tint.a = data.phase_alpha
	draw_texture(texture, top_left, tint)
	if data.hp_bar_always or health < max_health:
		_draw_bar(top_left.y)


## Outlined HP bar (art pixels) centred above the sprite.
func _draw_bar(sprite_top: float) -> void:
	var width: float = data.hp_bar_width
	var top: float = sprite_top - BAR_HEIGHT - BAR_GAP
	var left: float = -floorf(width * 0.5)
	draw_rect(Rect2(left, top, width, BAR_HEIGHT), OUTLINE_COLOR)
	draw_rect(Rect2(left + 1.0, top + 1.0, width - 2.0, BAR_HEIGHT - 2.0), EMPTY_COLOR)
	var ratio: float = clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	var fill: float = ceilf((width - 2.0) * ratio)
	draw_rect(Rect2(left + 1.0, top + 1.0, fill, BAR_HEIGHT - 2.0), BAR_COLOR)
