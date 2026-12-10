class_name Enemy
extends Node2D
## Shared enemy: walks freely toward the wall at the type's speed (scaled per wave), drawn
## as a 2-frame pixel sprite. Has wave-scaled HP and takes elemental damage
## through Damage (matchups from EnemyData); carries a StatusEffects component
## (burn ticks FIRE damage, slow scales its speed). Shows a small pixel HP bar
## once damaged (bosses always). Small per-type switches from EnemyData: shield
## blocking, zigzag sway (across its heading), hit flash, phasing (balls pass through),
## stopping part-way down the field and shooting arrows, periodic heal pulses and summons (announced by
## signals, carried out by Main), and periodic charges. Death is resolved by Main,
## which watches is_dead(); splitting is done by Main through WaveSpawner.spawn_enemy.
## Implements: design/game-brief.md (First minute, Challenge, Look and references),
## story-002-wall-hp-game-over (damage), story-003-lane-waves, story-004-enemy-types,
## story-008-elements-and-hp (HP curve, matchups, HP bar, status effects; design/combat-v2.md §1-2),
## story-009-new-monsters-bosses (phase, archer, heal, summon, charge; design/combat-v2.md §2),
## story-010-random-map-themes (stage element modifiers; §3),
## story-011-terrain-features (ground patch: speed, FROST duration, damage ticks; §3),
## story-012-cannon-tech-tree (freeze/stun tints, knockback, Breaker's resistance skip; §4),
## story-014-passives (EXPLOIT weakness bonus, EXECUTE threshold, critical flag; §5),
## story-021-free-monster-movement (no fixed paths: steering wander toward the wall, solid
## terrain avoidance, separation from other monsters; design/combat-v3.md §4),
## story-030-siege-zombies (GameConfig enemy_hp/damage multipliers; ranged shots go through
## EnemyShot at the nearest hero in shot_range, else the wall; blasts on death or at the wall;
## last-stretch charge; shield aura giving allies a damage-absorbing barrier; design/combat-v4.md §4).
##
## Steering per frame (every weight in GameConfig monster_*):
##   heading  = DOWN rotated by the wander angle (random walk toward a new random target in
##              +/- monster_wander_max_degrees every monster_wander_change_min..max s)
##            + avoid  (solid terrain ahead within radius + feature radius + monster_avoid_margin,
##                      pushed away and sideways, x monster_avoid_weight)
##            + spread (other monsters within monster_separation_range x the radii sum,
##                      x monster_separation_weight)
##            + walls  (side walls within monster_avoid_margin)
##   heading.y >= monster_min_forward (it always makes progress), turned toward at monster_steer_rate.
##   Overlap with a solid is resolved at once; overlap with a monster by monster_overlap_push per frame.

## Emitted for every damage instance that removed HP (hits and burn ticks).
## Main turns it into a floating damage number.
signal damaged(enemy: Enemy, result: Damage.Result)
## Emitted every EnemyData.heal_interval s; Main heals the enemies within heal_radius.
signal heal_pulsed(enemy: Enemy)
## No longer emitted: since story-030 the enemy fires its own EnemyShot (hero targeting and
## the damage multiplier need it). Kept so existing connections still work.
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
## Palette light cyan ("C") for the barrier part of the HP bar, and the aura ring colours.
const BARRIER_COLOR := Color8(160, 230, 255)
const AURA_COLORS: Array[Color] = [Color8(160, 230, 255), Color8(72, 168, 240)]
## Palette lava orange and yellow ("o", "y") for the blast ring.
const BLAST_COLORS: Array[Color] = [Color8(240, 124, 44), Color8(255, 214, 110)]
## Sibling of the enemies container (Main's EnemyShots) that holds shots and rings, so
## they freeze with the field.
const SHOTS_NODE := ^"EnemyShots"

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
## Terrain patch (water, ice, lava...) it stands in, set every frame by Main (null = plain ground).
var ground: Terrain
## Element of the last damage it took; picks Main's hit and kill effects (story-026-feel-fx-music).
var last_hit_element: Element.Type = Element.Type.PHYSICAL
## Seconds before Main shows another hit effect on it (GameConfig.vfx_hit_cooldown).
var hit_vfx_cooldown_left: float = 0.0
## Damage-absorbing barrier from an ally's shield aura (taken before HP).
var barrier: float = 0.0
## Speed of its whole clock (TIME_SLOW shop item sets it below 1; story-029-shop-items).
var time_scale: float = 1.0
## The hero holding this enemy in place (null = free; design/combat-v6-skill-trees.md §4).
var held_by: Hero

var _config: GameConfig
## The run's stats (EXPLOIT, EXECUTE); null = no passives.
var _passives: RunStats
var _speed: float = 0.0
## Walking direction (unit vector); the shield faces it.
var _facing: Vector2 = Vector2.DOWN
## Stage theme for element modifiers (null = none).
var _environment: StageTheme
var _age: float = 0.0
var _frame: int = 0
# Walk motion clock (advances only while it walks), see _draw.
var _walk_clock: float = 0.0
var _flash_left: float = 0.0
var _heal_left: float = 0.0
var _shot_left: float = 0.0
var _summon_left: float = 0.0
var _is_stopped: bool = false
## Seconds until the ground patch's next damage tick.
var _ground_tick_left: float = 0.0
## Stage terrain whose solid features it walks around (null = open field).
var _field: TerrainField
## Own random stream for the wander (seeded by the spawner).
var _rng := RandomNumberGenerator.new()
## Current wander angle (radians, 0 = straight down) and the one it turns toward.
var _wander_angle: float = 0.0
var _wander_target: float = 0.0
var _wander_left: float = 0.0
## Side (-1 / +1) it passes obstacles dead ahead on, so it never stalls head-on.
var _pass_side: float = 1.0
var _aura_left: float = 0.0
var _has_exploded: bool = false
var _vulnerable_left: float = 0.0
var _vulnerable_bonus: float = 0.0


## Injects the config and type data; [param speed_scale] is the wave's speed
## multiplier and [param wave] sets the HP curve. It starts at [param at] and walks
## freely toward the wall around the solids of [param field] (may be null);
## [param environment] is the stage theme whose element modifiers apply to damage
## and statuses it takes (may be null). [param steer_seed] seeds its wander.
## Call before adding to the tree.
func setup(config: GameConfig, enemy_data: EnemyData, speed_scale: float, wave: int,
		at: Vector2, environment: StageTheme, field: TerrainField, steer_seed: int) -> void:
	_config = config
	position = at
	_field = field
	_rng.seed = steer_seed
	_pass_side = -1.0 if _rng.randf() < 0.5 else 1.0
	_wander_left = _rng.randf_range(config.monster_wander_change_min, config.monster_wander_change_max)
	_wander_target = deg_to_rad(_rng.randf_range(-config.monster_wander_max_degrees,
		config.monster_wander_max_degrees))
	_environment = environment
	data = enemy_data
	radius = enemy_data.radius
	damage = enemy_data.damage
	max_health = Damage.wave_hp(enemy_data.base_hp, wave, config,
		config.boss_types.has(enemy_data)) * config.enemy_hp_multiplier
	damage = scaled_wall_damage(enemy_data.damage)
	health = max_health
	status = StatusEffects.new(config)
	_speed = enemy_data.speed * speed_scale
	_heal_left = enemy_data.heal_interval
	_shot_left = enemy_data.shot_interval
	_summon_left = enemy_data.summon_interval
	_aura_left = enemy_data.shield_aura_interval


## [param base] wall damage times GameConfig.enemy_damage_multiplier, kept whole: the
## fraction rounds up with that chance (this enemy's own random stream).
func scaled_wall_damage(base: int) -> int:
	var scaled: float = base * _config.enemy_damage_multiplier
	var whole: int = floori(scaled)
	return whole + (1 if _rng.randf() < scaled - whole else 0)


## Tops its barrier up to [param amount] (an aura pulse never stacks). Dead enemies get none.
func add_barrier(amount: float) -> void:
	if is_dead() or amount <= barrier:
		return
	barrier = amount
	queue_redraw()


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
	if _vulnerable_left > 0.0 and status.has(StatusEffects.Kind.FREEZE):
		base *= 1.0 + _vulnerable_bonus
	var result: Damage.Result = Damage.compute(base, element, data, _config, environment,
		ignore_resistance, weak_bonus)
	result.critical = critical
	last_hit_element = element
	var absorbed: float = minf(barrier, result.amount)
	barrier -= absorbed
	health -= result.amount - absorbed
	if executable and _passives != null and _passives.execute_threshold > 0.0 \
			and result.amount > 0.0 and not is_dead() \
			and health < max_health * _passives.execute_threshold:
		health = 0.0
		result.executed = true
	_flash_left = _config.hit_flash_time
	queue_redraw()
	damaged.emit(self, result)
	if is_dead():
		_explode()
	return result


## For [param duration] s, while frozen it takes +[param bonus] damage from apply_damage
## (BLIZZARD shop item, design/combat-v4.md §3).
func mark_frozen_vulnerable(bonus: float, duration: float) -> void:
	_vulnerable_bonus = bonus
	_vulnerable_left = maxf(_vulnerable_left, duration)


## Removes [param amount] HP outright (no resistance, barrier or execute; shop items that
## take a share of max HP). [param element] picks the kill effect. Main removes it once dead.
func lose_health(amount: float, element: Element.Type) -> void:
	if is_dead() or amount <= 0.0:
		return
	last_hit_element = element
	health -= amount
	_flash_left = _config.hit_flash_time
	queue_redraw()
	if is_dead():
		_explode()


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


## Pushes it back [param distance] px away from the wall (HEAVY tech Impact), never
## above its spawn line (radius + spawn_margin above the field).
func knock_back(distance: float) -> void:
	if distance <= 0.0 or is_dead():
		return
	position.y = maxf(position.y - distance, -(radius + _config.spawn_margin))


## True while the type's phase cycle has it phased out: balls pass through it
## without hitting. Phased for the last phase_duration of every phase_period.
func is_phased() -> bool:
	if data.phase_period <= 0.0 or data.phase_duration <= 0.0:
		return false
	return fmod(_age, data.phase_period) >= data.phase_period - data.phase_duration


## True while the type's charge cycle has it charging (charge_speed_multiplier applies).
func is_charging() -> bool:
	if data.charge_after_progress > 0.0 \
			and position.y >= data.charge_after_progress * _config.wall_line_y:
		return true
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
	delta *= time_scale
	_vulnerable_left = maxf(_vulnerable_left - delta, 0.0)
	var was_phased: bool = is_phased()
	_age += delta
	hit_vfx_cooldown_left = maxf(hit_vfx_cooldown_left - delta, 0.0)
	if was_phased != is_phased():
		queue_redraw()
	_move(delta)
	if not is_held() and get_speed() > 0.0:
		_walk_clock += delta
		queue_redraw()
	if data.explode_radius > 0.0 and position.y + radius >= _config.wall_line_y:
		_explode()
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
	if data.frames.size() > 1:
		queue_redraw()


## True while a living hero holds this enemy (it does not move).
func is_held() -> bool:
	if held_by == null:
		return false
	if not is_instance_valid(held_by) or held_by.is_dead():
		held_by = null
		return false
	return true


## True when this enemy's type has [param which].
func has_trait(which: EnemyData.Trait) -> bool:
	return data.traits.has(which)


## One steering step (see the class description): wander, avoid solids, spread from
## other monsters, keep off the side walls, then walk; archers stop at their line.
func _move(delta: float) -> void:
	if is_held():
		return
	var speed: float = get_speed()
	if speed > 0.0:
		_update_wander(delta)
		var desired: Vector2 = Vector2.DOWN.rotated(_wander_angle) \
			+ _avoid_solids() * _config.monster_avoid_weight \
			+ _separation() * _config.monster_separation_weight \
			+ _avoid_side_walls()
		desired = desired.normalized() if not desired.is_zero_approx() else Vector2.DOWN
		if desired.y < _config.monster_min_forward:
			desired = Vector2((signf(desired.x) if desired.x != 0.0 else _pass_side) * sqrt(1.0 - _config.monster_min_forward
				* _config.monster_min_forward), _config.monster_min_forward)
		_facing = _facing.lerp(desired, clampf(_config.monster_steer_rate * delta, 0.0, 1.0)).normalized()
		position += _facing * speed * delta
	if data.zigzag_amplitude > 0.0:
		var omega: float = TAU * data.zigzag_frequency
		var sway: float = data.zigzag_amplitude * (sin(omega * _age) - sin(omega * (_age - delta)))
		position += _facing.orthogonal() * sway
	_resolve_overlaps()
	var stop_y: float = data.stop_path_progress * _config.wall_line_y
	if data.stop_path_progress > 0.0 and position.y >= stop_y and not _is_stopped:
		position.y = stop_y
		_is_stopped = true


## Random walk of the heading angle toward a target re-rolled every few seconds.
func _update_wander(delta: float) -> void:
	_wander_left -= delta
	if _wander_left <= 0.0:
		_wander_left = _rng.randf_range(_config.monster_wander_change_min, _config.monster_wander_change_max)
		_wander_target = deg_to_rad(_rng.randf_range(-_config.monster_wander_max_degrees,
			_config.monster_wander_max_degrees))
	_wander_angle = move_toward(_wander_angle, _wander_target,
		deg_to_rad(_config.monster_wander_turn_rate_degrees) * delta)


## Push away from (and around) the solid features ahead of it.
func _avoid_solids() -> Vector2:
	var push := Vector2.ZERO
	if _field == null:
		return push
	for feature: Terrain in _field.features:
		if feature.removed or not feature.data.is_solid():
			continue
		var away: Vector2 = position - feature.position
		var reach: float = feature.data.radius + radius + _config.monster_avoid_margin
		var distance: float = away.length()
		if distance >= reach or feature.position.y < position.y - radius:
			continue
		var strength: float = 1.0 - distance / reach
		var side: float = signf(away.x) if absf(away.x) > 1.0 else _pass_side
		push += Vector2(side, 0.0) * strength
		if distance > 0.0:
			push += away / distance * strength
	return push


## Push away from other living monsters that crowd it.
func _separation() -> Vector2:
	var push := Vector2.ZERO
	var parent: Node = get_parent()
	if parent == null:
		return push
	for node: Node in parent.get_children():
		var other := node as Enemy
		if other == null or other == self or other.is_queued_for_deletion() or other.is_dead():
			continue
		var away: Vector2 = position - other.position
		var reach: float = (radius + other.radius) * _config.monster_separation_range
		var distance: float = away.length()
		if distance >= reach:
			continue
		var direction: Vector2 = away / distance if distance > 0.0 else Vector2(_pass_side, 0.0)
		push += direction * (1.0 - distance / reach)
	return push


## Push back toward the middle when it comes within monster_avoid_margin of a side wall.
func _avoid_side_walls() -> Vector2:
	var left: float = _config.side_wall_width + radius
	var right: float = _config.field_size.x - _config.side_wall_width - radius
	var margin: float = _config.monster_avoid_margin
	if position.x < left + margin:
		return Vector2.RIGHT * (1.0 - (position.x - left) / margin)
	if position.x > right - margin:
		return Vector2.LEFT * (1.0 - (right - position.x) / margin)
	return Vector2.ZERO


## Hard limits: never inside a solid or a side wall; overlapping monsters are eased apart.
func _resolve_overlaps() -> void:
	if _field != null:
		for feature: Terrain in _field.features:
			if feature.removed or not feature.data.is_solid():
				continue
			var away: Vector2 = position - feature.position
			var touch: float = feature.data.radius + radius
			if away.length() < touch:
				var direction: Vector2 = away.normalized() if not away.is_zero_approx() else Vector2(_pass_side, 0.0)
				position = feature.position + direction * touch
	var parent: Node = get_parent()
	if parent != null and _config.monster_overlap_push > 0.0:
		for node: Node in parent.get_children():
			var other := node as Enemy
			if other == null or other == self or other.is_queued_for_deletion() or other.is_dead():
				continue
			var away: Vector2 = position - other.position
			var touch: float = radius + other.radius
			var distance: float = away.length()
			if distance < touch:
				var direction: Vector2 = away / distance if distance > 0.0 else Vector2(_pass_side, 0.0)
				position += direction * (touch - distance) * 0.5 * _config.monster_overlap_push
	position.x = clampf(position.x, _config.side_wall_width + radius,
		_config.field_size.x - _config.side_wall_width - radius)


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
			_shoot()
	if data.summon_type != null and data.summon_interval > 0.0:
		_summon_left -= delta
		if _summon_left <= 0.0:
			_summon_left += data.summon_interval
			summon_requested.emit(self)
	if data.shield_aura_interval > 0.0:
		_aura_left -= delta
		if _aura_left <= 0.0:
			_aura_left += data.shield_aura_interval
			_pulse_shield_aura()


## Node that holds this enemy's shots and rings (Main's EnemyShots; else Main itself).
func _shots_parent() -> Node:
	var root: Node = get_parent().get_parent() if get_parent() != null else null
	if root == null:
		return null
	var shots: Node = root.get_node_or_null(SHOTS_NODE)
	return shots if shots != null else root


## Fires one EnemyShot at the nearest hero within shot_range, else at the wall below.
func _shoot() -> void:
	var parent: Node = _shots_parent()
	if parent == null:
		return
	var target: Node2D = EnemyShot.nearest_hero(get_tree(), global_position, data.shot_range)
	var shot := EnemyShot.new()
	shot.setup(_config, data, global_position, target, scaled_wall_damage(data.arrow_damage),
		data.shot_hero_damage * _config.enemy_damage_multiplier)
	parent.add_child(shot)
	shot.global_position = global_position


## Gives every living enemy within shield_aura_radius (itself included) a barrier of
## shield_aura_percent of its own max HP, with a cyan ring.
func _pulse_shield_aura() -> void:
	for node: Node in get_parent().get_children():
		var ally := node as Enemy
		if ally != null and not ally.is_queued_for_deletion() \
				and ally.position.distance_to(position) <= data.shield_aura_radius:
			ally.add_barrier(ally.max_health * data.shield_aura_percent)
	EnemyShot.spawn_ring(_shots_parent(), _config, global_position, data.shield_aura_radius, AURA_COLORS)


## Blast (once): heroes within explode_radius take explode_hero_damage. Main still removes
## it and, at the wall, deals its wall damage.
func _explode() -> void:
	if _has_exploded or data.explode_radius <= 0.0 or not is_inside_tree():
		return
	_has_exploded = true
	EnemyShot.hurt_heroes(get_tree(), global_position, data.explode_radius,
		data.explode_hero_damage * _config.enemy_damage_multiplier)
	EnemyShot.spawn_ring(_shots_parent(), _config, global_position, data.explode_radius, BLAST_COLORS)


func _draw() -> void:
	if _config == null or data.frames.is_empty():
		return
	# Walk frames follow the walk clock (they stop while held, frozen or stunned).
	var framed: bool = data.frames.size() > 1
	if framed and data.frame_time > 0.0:
		_frame = int(_walk_clock / data.frame_time) % data.frames.size()
	var texture: Texture2D = data.frames[_frame % data.frames.size()]
	var pixel: float = _config.pixel_scale
	# Body motion: walkers hop and sway, flyers float (each monster on its own phase).
	var phase: float = _walk_clock * TAU * _config.monster_anim_step_rate * 0.5 + float(get_instance_id() % 97)
	var motion: float = _config.monster_anim_framed_motion if framed else 1.0
	var hop: float = absf(sin(phase)) * _config.monster_anim_hop * motion
	var sway: float = sin(phase) * _config.monster_anim_sway * motion
	if has_trait(EnemyData.Trait.FLYING):
		hop = (sin(phase * 0.5) + 1.0) * _config.monster_anim_float
		sway = 0.0
	draw_set_transform(Vector2(0.0, -hop * pixel), sway, Vector2(pixel, pixel))
	var top_left: Vector2 = -(Art.size(texture) * 0.5).floor()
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
	Art.draw_centered(self, texture, Vector2.ZERO, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	if data.hp_bar_always or health < max_health or barrier > 0.0:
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
	if barrier > 0.0 and max_health > 0.0:
		# Barrier as a cyan strip over the top row of the bar, sized against max HP.
		var shield_fill: float = ceilf((width - 2.0) * clampf(barrier / max_health, 0.0, 1.0))
		draw_rect(Rect2(left + 1.0, top + 1.0, shield_fill, 1.0), BARRIER_COLOR)
