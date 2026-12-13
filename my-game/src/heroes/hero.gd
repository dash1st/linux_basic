class_name Hero
extends Node2D
## A deployed hero on the field (design/combat-v3.md §7, story-024-heroes; reworked in
## design/combat-v6-skill-trees.md §4). It holds a post: it fights monsters within
## GameConfig.hero_engage_radius of the post, walks back past hero_leash, and falls back
## behind the post to heal below hero_retreat_share. Melee heroes hold up to block_count
## monsters in place (not GIANT or FLYING ones, and they cannot hit FLYING ones); held
## monsters hit back. move_to() sends it to a new post (it walks there without fighting).
## It heals hero_idle_regen per s while not fighting, plus regen (the tree's). Its skill is manual (design/combat-v4.md §2,
## story-028-hero-skill-control): once learned and off cooldown, cast_at() makes it
## dash to a point at GameConfig.hero_dash_speed and cast there; the cooldown is
## skill_interval. Its HP is its saved energy (design/combat-v4.md §1,
## story-027-hero-energy): touching monsters and take_damage() wear it down; at 0 the
## hero dies for good (hidden, out of group "heroes"; Main ends its hire).
## It only decides and reports: Main applies the damage of attacked / skill_cast
## (so kills, gold and effects go through Main).
## All numbers come from HeroData and GameConfig.

## A basic attack lands on [param target] (Main applies damage and effects).
signal attacked(hero: Hero, target: Enemy)
## The skill goes off centred on [param center].
signal skill_cast(hero: Hero, center: Vector2)
## Energy reached 0: the hero died and leaves the field for the rest of the run.
signal died(hero: Hero)

## Group of the living heroes on the field (monsters look heroes up through it).
const GROUP := &"heroes"
## Command link: a focus target counts within this × hero_leash of the post.
const FOCUS_SIGHT_SCALE := 1.2
## Px beyond touching within which a melee hero grabs a monster, and lets go of it.
const HOLD_REACH := 6.0
const HOLD_SLACK := 24.0

## Palette colours (tools/sprites/make_sprites.py) of the HP bar.
const BAR_BACK := Color8(26, 28, 44)
const BAR_FILL := Color8(130, 190, 80)
const BAR_LOW := Color8(240, 124, 44)
## Energy share under which the bar turns BAR_LOW.
const LOW_SHARE := 0.35

## Hero type.
var data: HeroData
## Run level (1-based) and skill level (0 = not learned).
var level: int = 1
var skill_level: int = 0
## Current and max HP (the energy; its share of max is what the save keeps).
var health: float = 0.0
var max_health: float = 0.0
## Constellation hero toughness: damage taken is divided by it (Main sets it).
var toughness: float = 1.0
## Command link: the enemy this hero should attack first when it can see it (Main sets it).
var focus: Enemy
## Where it stands guard (its rally point).
var post: Vector2 = Vector2.ZERO
## Tree bonuses Main sets: max HP share healed per s, extra held monsters, skill cooldown cut.
var regen: float = 0.0
var block_bonus: int = 0
var skill_cooldown_cut: float = 0.0
## Monsters it holds in place now.
var held: Array[Enemy] = []
## Monster it is fighting (null while roaming).
var target: Enemy

var _config: GameConfig
var _enemies: Node
var _field: TerrainField
var _rng := RandomNumberGenerator.new()
var _dead: bool = false
var _retreating: bool = false
var _relocating: bool = false
var _dashing: bool = false
var _dash_to: Vector2 = Vector2.ZERO
var _attack_left: float = 0.0
var _skill_left: float = 0.0
var _retarget_left: float = 0.0
var _frame: int = 0
var _frame_left: float = 0.0
var _facing_left: bool = false
# Body motion (see _draw): clock, walked this frame, and the time left of each one-shot pose.
var _anim_time: float = 0.0
var _stepping: bool = false
var _walking: bool = false
var _attack_anim: float = 0.0
var _attack_dir := Vector2.RIGHT
var _hurt_anim: float = 0.0
var _hurt_gap: float = 0.0
var _knock_dir := Vector2.DOWN
var _cast_anim: float = 0.0
var _death_anim: float = 0.0


## Injects the config, the hero type, its run levels, the monsters' parent node,
## the stage's terrain (may be null), its [param at] post, a wander seed and its
## saved [param energy] (fraction of max HP, 0..1). Call before adding to the tree.
func setup(config: GameConfig, hero_data: HeroData, hero_level: int, hero_skill_level: int,
		enemies: Node, field: TerrainField, at: Vector2, seed_value: int, energy: float) -> void:
	_config = config
	data = hero_data
	_enemies = enemies
	_field = field
	_rng.seed = seed_value
	post = at
	position = at
	set_levels(hero_level, hero_skill_level)
	health = max_health * clampf(energy, 0.0, 1.0)
	_attack_left = data.attack_interval
	_skill_left = 0.0
	_frame_left = data.frame_time


func _ready() -> void:
	if not _dead:
		add_to_group(GROUP)


## Applies new run levels; a level up raises current HP by the max HP gained.
func set_levels(hero_level: int, hero_skill_level: int) -> void:
	var old_max: float = max_health
	level = hero_level
	skill_level = hero_skill_level
	max_health = data.hp_at(level)
	if old_max > 0.0 and not _dead:
		health = minf(health + max_health - old_max, max_health)
	queue_redraw()


## New stage: new terrain, back at [param at] (energy unchanged; Main heals on a clear).
func reset_at(at: Vector2, field: TerrainField) -> void:
	_field = field
	post = at
	position = at
	_dashing = false
	_relocating = false
	_retreating = false
	_release_all()
	target = null
	queue_redraw()


## True once its energy reached 0 (it stays dead for the rest of the run).
func is_dead() -> bool:
	return _dead


## Energy as a fraction of max HP (what the save keeps; 0 when dead).
func energy_share() -> float:
	if _dead:
		return 0.0
	return clampf(health / maxf(max_health, 1.0), 0.0, 1.0)


## Heals [param fraction] of max HP (a stage clear; capped at max, nothing when dead).
func heal(fraction: float) -> void:
	if _dead or fraction <= 0.0:
		return
	health = minf(health + max_health * fraction, max_health)
	queue_redraw()


## True when the skill is learned, off cooldown and the hero alive and not dashing.
func can_cast() -> bool:
	return not _dead and not _dashing and skill_level > 0 and _skill_left <= 0.0


## Cooldown still to run as a fraction of the skill cooldown (0 = ready).
func skill_cooldown_share() -> float:
	return clampf(_skill_left / maxf(skill_cooldown(), 0.01), 0.0, 1.0)


## Skill cooldown after the tree's cut (at least 30 % of skill_interval).
func skill_cooldown() -> float:
	return data.skill_interval * maxf(1.0 - skill_cooldown_cut, 0.3)


## Sends the hero to a new post at [param point] (kept above the wall): it lets go of
## what it holds and walks there without fighting.
func move_to(point: Vector2) -> void:
	if _dead:
		return
	post = Vector2(clampf(point.x, data.radius, _config.field_size.x - data.radius),
		clampf(point.y, data.radius, _config.wall_line_y - data.radius))
	_release_all()
	target = null
	_relocating = true
	_retreating = false


## True while it walks to a new post or falls back to heal.
func is_retreating() -> bool:
	return _retreating


## Damage factor against [param enemy] from its traits (strong ×hero_strong_factor,
## weak ×hero_weak_factor; both apply when both match).
func matchup_factor(enemy: Enemy) -> float:
	var factor: float = 1.0
	for which: EnemyData.Trait in enemy.data.traits:
		if data.strong_vs.has(which):
			factor *= _config.hero_strong_factor
		if data.weak_vs.has(which):
			factor *= _config.hero_weak_factor
	return factor


## Monsters it can hold at once.
func block_capacity() -> int:
	return data.block_count + block_bonus if data.attack == HeroData.AttackKind.MELEE else 0


## Dashes to [param point] (kept inside the field above the wall) and casts the skill
## there on arrival (skill_cast). Ignored unless can_cast().
func cast_at(point: Vector2) -> void:
	if not can_cast():
		return
	_dash_to = Vector2(clampf(point.x, data.radius, _config.field_size.x - data.radius),
		clampf(point.y, data.radius, _config.wall_line_y - data.radius))
	_dashing = true
	target = null


## Basic attack damage at the current level (before matchups).
func attack_damage() -> float:
	return data.damage_at(level)


## Skill damage at the current skill level (0 when not learned).
func skill_damage() -> float:
	return data.skill_damage_at(skill_level)


## Takes [param amount] energy (monster hits call this on the "heroes" group); at 0
## the hero dies: hidden, out of the group, inert, and died is emitted once.
func take_damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	health -= amount / maxf(toughness, 0.1)
	if _hurt_gap <= 0.0:
		_hurt_anim = _config.hero_anim_hurt_time
		_hurt_gap = _config.hero_anim_hurt_gap
		_knock_dir = (position - target.position).normalized() if _is_valid(target) else Vector2.DOWN
	if health <= 0.0:
		health = 0.0
		_dead = true
		_dashing = false
		_release_all()
		target = null
		# It topples and fades (_draw), then hides itself (_process).
		_death_anim = _config.hero_anim_death_time
		if is_in_group(GROUP):
			remove_from_group(GROUP)
		died.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	if data == null:
		return
	if _dead:
		if _death_anim > 0.0:
			_death_anim -= delta
			if _death_anim <= 0.0:
				visible = false
			queue_redraw()
		return
	_take_contact_damage(delta)
	if _dead:
		return
	if skill_level > 0:
		_skill_left = maxf(_skill_left - delta, 0.0)
	if _dashing:
		_dash(delta)
		_animate(delta)
		return
	_attack_left = maxf(_attack_left - delta, 0.0)
	var share: float = health / maxf(max_health, 1.0)
	if _retreating and share >= _config.hero_return_share:
		_retreating = false
	elif not _retreating and not _relocating and share < _config.hero_retreat_share:
		_retreating = true
		_release_all()
		target = null
	var fighting: bool = target != null and not _retreating and not _relocating
	var heal_rate: float = regen + (0.0 if fighting else _config.hero_idle_regen)
	if heal_rate > 0.0 and health < max_health:
		health = minf(health + max_health * heal_rate * delta, max_health)
	if _relocating or _retreating:
		var spot: Vector2 = post if _relocating else post + Vector2(0.0, _config.hero_retreat_offset)
		spot.y = minf(spot.y, _config.wall_line_y - data.radius)
		if position.distance_to(spot) <= data.radius * 0.5:
			_relocating = false
		else:
			_walk_toward(spot, delta)
		_animate(delta)
		return
	_update_holds()
	_retarget_left -= delta
	if _retarget_left <= 0.0 or not _is_valid(target) or not _in_post_area(target):
		_retarget_left = _config.hero_retarget_interval
		target = _pick_target()
	var goal: Vector2 = post
	var moving: bool = position.distance_to(post) > data.radius * 0.5
	if target != null:
		var reach: float = data.attack_range + data.radius + target.radius
		var distance: float = position.distance_to(target.position)
		if distance > reach:
			goal = target.position
			moving = true
		else:
			moving = false
			_facing_left = target.position.x < position.x
			if _attack_left <= 0.0:
				_attack_left = data.attack_interval
				_attack_anim = _config.hero_anim_attack_time
				_attack_dir = (target.position - position).normalized()
				attacked.emit(self, target)
	if moving:
		_walk_toward(goal, delta)
	_animate(delta)


## Holds touching monsters up to block_capacity() and lets go of those out of reach.
func _update_holds() -> void:
	for i: int in range(held.size() - 1, -1, -1):
		var enemy: Enemy = held[i] if is_instance_valid(held[i]) else null
		if enemy == null or not _is_valid(enemy) \
				or enemy.position.distance_to(position) > enemy.radius + data.radius + HOLD_SLACK:
			if enemy != null and enemy.held_by == self:
				enemy.held_by = null
			held.remove_at(i)
	var capacity: int = block_capacity()
	if capacity <= 0 or held.size() >= capacity or _enemies == null:
		return
	for node: Node in _enemies.get_children():
		var enemy: Enemy = node as Enemy
		if held.size() >= capacity:
			break
		if not _is_valid(enemy) or enemy.is_held() or enemy.has_trait(EnemyData.Trait.GIANT) \
				or enemy.has_trait(EnemyData.Trait.FLYING):
			continue
		if enemy.position.distance_to(position) <= enemy.radius + data.radius + HOLD_REACH:
			enemy.held_by = self
			held.append(enemy)


func _release_all() -> void:
	for enemy: Enemy in held:
		if is_instance_valid(enemy) and enemy.held_by == self:
			enemy.held_by = null
	held.clear()


## True when [param target] is a monster this hero may fight from its post.
## Untyped on purpose: focus or a held monster may already be freed, and a freed object
## passed to an Enemy parameter is a script error.
func _can_fight(target: Variant) -> bool:
	if not is_instance_valid(target):
		return false
	var enemy: Enemy = target as Enemy
	if not _is_valid(enemy) or enemy.position.y < 0.0:
		return false
	if data.attack == HeroData.AttackKind.MELEE and enemy.has_trait(EnemyData.Trait.FLYING):
		return false
	return true


## True when [param enemy] is inside the area the hero guards (ranged heroes: in range from the post).
func _in_post_area(enemy: Enemy) -> bool:
	var area: float = _config.hero_engage_radius
	if data.attack != HeroData.AttackKind.MELEE:
		area = maxf(area, data.attack_range)
	return enemy.position.distance_to(post) <= area + enemy.radius


## Target choice: a monster it holds, then the command focus, then the monster nearest
## to the post inside its area (null = none).
func _pick_target() -> Enemy:
	for enemy: Enemy in held:
		if _can_fight(enemy):
			return enemy
	if _can_fight(focus) and focus.position.distance_to(post) <= _config.hero_leash * FOCUS_SIGHT_SCALE:
		return focus
	var best: Enemy = null
	var best_distance: float = INF
	if _enemies == null:
		return null
	for node: Node in _enemies.get_children():
		var enemy: Enemy = node as Enemy
		if not _can_fight(enemy) or not _in_post_area(enemy):
			continue
		var distance: float = enemy.position.distance_to(post)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## Moves straight to the dash point at hero_dash_speed; on arrival casts the skill there.
func _dash(delta: float) -> void:
	var to_point: Vector2 = _dash_to - position
	var step: float = _config.hero_dash_speed * delta
	if absf(to_point.x) > 0.1:
		_facing_left = to_point.x < 0.0
	if to_point.length() > step:
		position += to_point.normalized() * step
		_stepping = true
		return
	position = _dash_to
	_dashing = false
	_retarget_left = 0.0
	_skill_left = skill_cooldown()
	_cast_anim = _config.hero_anim_cast_time
	skill_cast.emit(self, position)


## Advances the walk frames and the body-motion clocks, and redraws.
func _animate(delta: float) -> void:
	_anim_time += delta
	_walking = _stepping
	_stepping = false
	_attack_anim = maxf(_attack_anim - delta, 0.0)
	_hurt_anim = maxf(_hurt_anim - delta, 0.0)
	_hurt_gap = maxf(_hurt_gap - delta, 0.0)
	_cast_anim = maxf(_cast_anim - delta, 0.0)
	# Walk frames cycle only while walking; standing still shows the first frame.
	if _walking and data.frames.size() > 1:
		_frame_left -= delta
		if _frame_left <= 0.0:
			_frame_left = data.frame_time
			_frame = (_frame + 1) % data.frames.size()
	else:
		_frame = 0
		_frame_left = 0.0
	queue_redraw()


## Living monsters touching it wear its HP down.
func _take_contact_damage(delta: float) -> void:
	if _enemies == null:
		return
	var loss: float = 0.0
	for node: Node in _enemies.get_children():
		var enemy: Enemy = node as Enemy
		if not _is_valid(enemy):
			continue
		if enemy.held_by == self:
			loss += enemy.damage * _config.hero_block_damage * delta
		elif enemy.position.distance_to(position) < enemy.radius + data.radius:
			loss += enemy.damage * _config.hero_contact_damage_scale * delta
	take_damage(loss)


## True for a living, non-phased monster still in the tree ([param enemy] may be freed).
func _is_valid(enemy: Variant) -> bool:
	if enemy == null or not is_instance_valid(enemy) or not (enemy is Enemy):
		return false
	var monster: Enemy = enemy
	return not monster.is_queued_for_deletion() and not monster.is_dead() and not monster.is_phased()


## Steps toward [param goal] around solid terrain, inside the field.
func _walk_toward(goal: Vector2, delta: float) -> void:
	var to_goal: Vector2 = goal - position
	if to_goal.length() < 1.0:
		return
	var direction: Vector2 = to_goal.normalized() + _avoid_solids()
	if direction.is_zero_approx():
		return
	direction = direction.normalized()
	if absf(direction.x) > 0.1:
		_facing_left = direction.x < 0.0
	position += direction * data.speed * delta
	_stepping = true
	position.x = clampf(position.x, data.radius, _config.field_size.x - data.radius)
	position.y = clampf(position.y, data.radius, _config.wall_line_y - data.radius)


## Push away from nearby solid features (same reach rule as the monsters).
func _avoid_solids() -> Vector2:
	var push := Vector2.ZERO
	if _field == null:
		return push
	for feature: Terrain in _field.features:
		if feature.removed or not feature.data.is_solid():
			continue
		var away: Vector2 = position - feature.position
		var reach: float = feature.data.radius + data.radius + _config.monster_avoid_margin
		var distance: float = away.length()
		if distance >= reach or distance <= 0.0:
			continue
		push += away / distance * (1.0 - distance / reach) * 2.0
	return push


func _draw() -> void:
	if data == null or data.frames.is_empty() or (_dead and _death_anim <= 0.0):
		return
	var texture: Texture2D = data.frames[_frame % data.frames.size()]
	var pixel: float = _config.pixel_scale
	var size: Vector2 = Art.size(texture) * pixel
	var feet := Vector2(0.0, size.y * 0.5)
	var pose: Dictionary = _pose()
	var lift: float = pose.lift
	# Ground shadow: shrinks while the hero is in the air.
	var shadow: float = size.x * 0.36 / (1.0 + lift / maxf(size.y, 1.0))
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, shadow, Color(0.0, 0.0, 0.0, 0.25 * pose.tint.a))
	# The picture pivots on its feet: squash, lean and hop keep the feet planted.
	var flip: float = -1.0 if _facing_left else 1.0
	var body_scale: Vector2 = pose.scale
	draw_set_transform(feet + pose.offset + Vector2(0.0, -lift), pose.angle, Vector2(body_scale.x * flip, body_scale.y))
	draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, pose.tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _dead:
		return
	var bar_y: float = -size.y * 0.5 - pixel * 2.0
	var width: float = _config.hero_bar_width
	draw_rect(Rect2(-width * 0.5 - pixel * 0.5, bar_y - pixel * 0.5, width + pixel, pixel * 2.0), BAR_BACK)
	var share: float = energy_share()
	draw_rect(Rect2(-width * 0.5, bar_y, width * share, pixel), BAR_FILL if share > LOW_SHARE else BAR_LOW)


## Body pose this frame from the motion clocks: offset (px), lift (px up), angle (rad),
## scale and tint. One-shot poses win over looping ones: death, skill, attack, walk, idle.
func _pose() -> Dictionary:
	var c: GameConfig = _config
	var offset := Vector2.ZERO
	var lift: float = 0.0
	var angle: float = 0.0
	var body_scale := Vector2.ONE
	var tint := Color.WHITE
	if _dead:
		var p: float = 1.0 - clampf(_death_anim / maxf(c.hero_anim_death_time, 0.01), 0.0, 1.0)
		var fall: float = minf(p / 0.45, 1.0)
		angle = (PI * 0.5) * (fall * fall) * (1.0 if _facing_left else -1.0)
		lift = sin(PI * minf(p / 0.25, 1.0)) * c.hero_anim_hop * (1.0 - fall)
		tint.a = 1.0 - clampf((p - 0.45) / 0.55, 0.0, 1.0)
		tint = Color(lerpf(1.0, 0.6, fall), lerpf(1.0, 0.6, fall), lerpf(1.0, 0.6, fall), tint.a)
		return {"offset": offset, "lift": lift, "angle": angle, "scale": body_scale, "tint": tint}
	if _cast_anim > 0.0:
		var p: float = 1.0 - _cast_anim / maxf(c.hero_anim_cast_time, 0.01)
		var arc: float = sin(PI * p)
		lift = c.hero_anim_jump * arc
		body_scale *= 1.0 + c.hero_anim_cast_grow * arc
		if p > 0.85:
			# Landing squash.
			var squash: float = (p - 0.85) / 0.15
			body_scale *= Vector2(1.0 + 0.15 * sin(PI * squash), 1.0 - 0.15 * sin(PI * squash))
	elif _dashing:
		angle = 0.2 * (-1.0 if _facing_left else 1.0)
		lift = c.hero_anim_hop * 0.6
	elif _attack_anim > 0.0:
		var p: float = 1.0 - _attack_anim / maxf(c.hero_anim_attack_time, 0.01)
		# Fast strike out, slower recovery.
		var k: float = sin(PI * minf(p / 0.35, 1.0)) if p < 0.35 else 1.0 - (p - 0.35) / 0.65
		k = clampf(k, 0.0, 1.0)
		offset = _attack_dir * c.hero_anim_lunge * k
		angle = c.hero_anim_lean * k * signf(_attack_dir.x if absf(_attack_dir.x) > 0.05 else 1.0)
		body_scale = Vector2(1.0 + 0.08 * k, 1.0 - 0.06 * k)
	elif _walking:
		var phase: float = _anim_time * TAU * c.hero_anim_step_rate * 0.5
		var motion: float = c.hero_anim_framed_motion if data.frames.size() > 1 else 1.0
		lift = absf(sin(phase)) * c.hero_anim_hop * motion
		angle = sin(phase) * c.hero_anim_sway * motion
	else:
		var breath: float = sin(_anim_time * TAU * c.hero_anim_breath_rate)
		body_scale = Vector2(1.0 - c.hero_anim_breath_amount * 0.5 * breath, 1.0 + c.hero_anim_breath_amount * breath)
	if _hurt_anim > 0.0:
		var h: float = _hurt_anim / maxf(c.hero_anim_hurt_time, 0.01)
		var glow: float = lerpf(1.0, c.hit_flash_brightness, h)
		tint = Color(glow, glow, glow, 1.0)
		offset += _knock_dir * c.hero_anim_knock * h
	return {"offset": offset, "lift": lift, "angle": angle, "scale": body_scale, "tint": tint}
