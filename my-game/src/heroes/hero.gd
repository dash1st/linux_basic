class_name Hero
extends Node2D
## A deployed hero on the field (design/combat-v3.md §7, story-024-heroes). It roams
## the lower field on its own, picks the nearest living monster in sight, walks into
## reach and attacks every attack_interval. Its skill is manual (design/combat-v4.md §2,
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
## Command link: a focus target counts within this × sight_range.
const FOCUS_SIGHT_SCALE := 1.5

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
## Where it appears and revives.
var post: Vector2 = Vector2.ZERO
## Monster it is fighting (null while roaming).
var target: Enemy

var _config: GameConfig
var _enemies: Node
var _field: TerrainField
var _rng := RandomNumberGenerator.new()
var _dead: bool = false
var _dashing: bool = false
var _dash_to: Vector2 = Vector2.ZERO
var _attack_left: float = 0.0
var _skill_left: float = 0.0
var _retarget_left: float = 0.0
var _roam_left: float = 0.0
var _roam_point: Vector2 = Vector2.ZERO
var _frame: int = 0
var _frame_left: float = 0.0
var _facing_left: bool = false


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
	_roam_point = at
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
	_roam_point = at
	_dashing = false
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


## Cooldown still to run as a fraction of skill_interval (0 = ready).
func skill_cooldown_share() -> float:
	return clampf(_skill_left / maxf(data.skill_interval, 0.01), 0.0, 1.0)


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
	if health <= 0.0:
		health = 0.0
		_dead = true
		_dashing = false
		target = null
		visible = false
		if is_in_group(GROUP):
			remove_from_group(GROUP)
		died.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	if data == null:
		return
	if _dead:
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
	_retarget_left -= delta
	if _retarget_left <= 0.0 or not _is_valid(target):
		_retarget_left = _config.hero_retarget_interval
		target = _nearest_monster()
	_attack_left = maxf(_attack_left - delta, 0.0)
	var goal: Vector2 = _roam_point
	var moving: bool = true
	if target != null:
		var reach: float = data.attack_range + data.radius + target.radius
		var distance: float = position.distance_to(target.position)
		if distance > reach:
			goal = target.position
		else:
			moving = false
			_facing_left = target.position.x < position.x
			if _attack_left <= 0.0:
				_attack_left = data.attack_interval
				attacked.emit(self, target)
	else:
		_roam_left -= delta
		if _roam_left <= 0.0 or position.distance_to(_roam_point) < data.radius:
			_roam_left = _config.hero_roam_change_time
			_roam_point = Vector2(
				_rng.randf_range(_config.hero_roam_margin, _config.field_size.x - _config.hero_roam_margin),
				_rng.randf_range(_config.hero_roam_top, _config.hero_roam_bottom))
	if moving:
		_walk_toward(goal, delta)
	_animate(delta)


## Moves straight to the dash point at hero_dash_speed; on arrival casts the skill there.
func _dash(delta: float) -> void:
	var to_point: Vector2 = _dash_to - position
	var step: float = _config.hero_dash_speed * delta
	if absf(to_point.x) > 0.1:
		_facing_left = to_point.x < 0.0
	if to_point.length() > step:
		position += to_point.normalized() * step
		return
	position = _dash_to
	_dashing = false
	_roam_point = position
	_retarget_left = 0.0
	_skill_left = data.skill_interval
	skill_cast.emit(self, position)


## Advances the walk frames and redraws.
func _animate(delta: float) -> void:
	_frame_left -= delta
	if _frame_left <= 0.0 and data.frames.size() > 0:
		_frame_left = data.frame_time
		_frame = (_frame + 1) % data.frames.size()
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
		if enemy.position.distance_to(position) < enemy.radius + data.radius:
			loss += enemy.damage * _config.hero_contact_damage_scale * delta
	take_damage(loss)


## True for a living, non-phased monster still in the tree ([param enemy] may be freed).
func _is_valid(enemy: Variant) -> bool:
	if enemy == null or not is_instance_valid(enemy) or not (enemy is Enemy):
		return false
	var monster: Enemy = enemy
	return not monster.is_queued_for_deletion() and not monster.is_dead() and not monster.is_phased()


## Nearest living, non-phased monster within sight_range (null = none).
func _nearest_monster() -> Enemy:
	if _is_valid(focus) and focus.position.y >= 0.0 			and focus.position.distance_to(position) <= data.sight_range * FOCUS_SIGHT_SCALE:
		return focus
	var best: Enemy = null
	var best_distance: float = data.sight_range
	if _enemies == null:
		return null
	for node: Node in _enemies.get_children():
		var enemy: Enemy = node as Enemy
		if not _is_valid(enemy) or enemy.position.y < 0.0:
			continue
		var distance: float = enemy.position.distance_to(position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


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
	if data == null or data.frames.is_empty() or _dead:
		return
	var texture: Texture2D = data.frames[_frame % data.frames.size()]
	var pixel: float = _config.pixel_scale
	var size: Vector2 = texture.get_size() * pixel
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if _facing_left else 1.0, 1.0))
	draw_texture_rect(texture, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var bar_y: float = -size.y * 0.5 - pixel * 2.0
	var width: float = _config.hero_bar_width
	draw_rect(Rect2(-width * 0.5 - pixel * 0.5, bar_y - pixel * 0.5, width + pixel, pixel * 2.0), BAR_BACK)
	var share: float = energy_share()
	draw_rect(Rect2(-width * 0.5, bar_y, width * share, pixel), BAR_FILL if share > LOW_SHARE else BAR_LOW)
