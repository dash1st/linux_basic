class_name EnemyShot
extends Node2D
## Shot fired by a ranged enemy at a hero (group HERO_GROUP) or at the wall below it.
## Three flights, picked by the shooter's EnemyData:
##   direct  - flies at its target (follows a hero) and hits it on arrival;
##   lobbed  - shot_area_radius > 0: arcs to the aimed point and hurts every hero within
##             the radius on landing (the wall too when it was aimed at the wall);
##   pierce  - shot_pierce: flies straight through the aimed point to the wall line,
##             hurting every hero on its line once.
## Reaching the wall damages it, shakes the screen, plays the wall sound and, for
## poison shots, poisons the cannon reload. Wall, cannon and sound are found through
## their groups (Wall.GROUP, Cannon.GROUP, Sfx.GROUP) so Main needs no wiring.
## Also holds the shared hero helpers enemies use (nearest_hero, hurt_heroes, spawn_ring).
## Implements: design/combat-v4.md §4, story-030-siege-zombies (replaces Main's Arrow
## for every enemy shot so the damage multiplier and hero targeting apply).

## Group heroes join (src/heroes); every member is expected to have take_damage(amount: float).
const HERO_GROUP := &"heroes"
const ARROW_TEXTURE: Texture2D = preload("res://assets/sprites/arrow.png")
## Palette greys ("L", "S") for the ring of a landing rock or bolt.
const IMPACT_COLORS: Array[Color] = [Color8(160, 172, 190), Color8(104, 116, 140)]

## Speed of its flight clock (TIME_SLOW shop item; story-029-shop-items).
var time_scale: float = 1.0
var _config: GameConfig
var _data: EnemyData
var _target: Node2D
var _wall_damage: int = 0
var _hero_damage: float = 0.0
var _from := Vector2.ZERO
var _aim := Vector2.ZERO
var _direction := Vector2.DOWN
var _flight_time: float = 0.0
var _age: float = 0.0
var _hit_heroes: Array[Node2D] = []
var _done: bool = false


## Sets the shot up from [param shooter_data]: it starts at [param from] (global) and flies
## at [param target] (a hero, or null for the wall line straight below). [param wall_damage]
## and [param hero_damage] already include the enemy damage multiplier. Call before adding
## to the tree.
func setup(config: GameConfig, shooter_data: EnemyData, from: Vector2, target: Node2D,
		wall_damage: int, hero_damage: float) -> void:
	_config = config
	_data = shooter_data
	_target = target
	_wall_damage = wall_damage
	_hero_damage = hero_damage
	_from = from
	_aim = target.global_position if target != null else Vector2(from.x, config.wall_line_y)
	_direction = (_aim - from).normalized() if not (_aim - from).is_zero_approx() else Vector2.DOWN
	_flight_time = from.distance_to(_aim) / maxf(shooter_data.arrow_speed, 1.0)
	position = from


func _process(delta: float) -> void:
	if _config == null or _done:
		return
	delta *= time_scale
	_age += delta
	if _data.shot_area_radius > 0.0:
		_fly_lobbed()
	elif _data.shot_pierce:
		_fly_piercing(delta)
	else:
		_fly_direct(delta)
	queue_redraw()


func _fly_lobbed() -> void:
	var t: float = clampf(_age / _flight_time, 0.0, 1.0) if _flight_time > 0.0 else 1.0
	global_position = _from.lerp(_aim, t)
	if t < 1.0:
		return
	hurt_heroes(get_tree(), _aim, _data.shot_area_radius, _hero_damage)
	spawn_ring(get_parent(), _config, _aim, _data.shot_area_radius, IMPACT_COLORS)
	if _target == null:
		_hit_wall()
	_finish()


func _fly_piercing(delta: float) -> void:
	global_position += _direction * _data.arrow_speed * delta
	for node: Node in get_tree().get_nodes_in_group(HERO_GROUP):
		var hero := node as Node2D
		if not is_hero_alive(hero) or _hit_heroes.has(hero):
			continue
		if hero.global_position.distance_to(global_position) <= _data.shot_pierce_width:
			_hit_heroes.append(hero)
			hero.call(&"take_damage", _hero_damage)
	if global_position.y >= _config.wall_line_y:
		_hit_wall()
		_finish()
	elif not Rect2(Vector2.ZERO, _config.field_size).grow(_config.spawn_margin).has_point(global_position):
		_finish()


func _fly_direct(delta: float) -> void:
	if _target != null:
		if is_hero_alive(_target):
			_aim = _target.global_position
		else:
			_target = null
			_hero_damage = 0.0
			_wall_damage = 0
	var to_aim: Vector2 = _aim - global_position
	var step: float = _data.arrow_speed * delta
	if to_aim.length() > step:
		_direction = to_aim.normalized()
		global_position += _direction * step
		return
	global_position = _aim
	if _target != null:
		_target.call(&"take_damage", _hero_damage)
	elif _wall_damage > 0:
		_hit_wall()
	_finish()


## Damages the wall (no effect once it fell) with the same shake and sound as an enemy
## reaching it, and poisons the cannon reload when the shooter's type does and the wall
## was not shielded.
func _hit_wall() -> void:
	var wall := get_tree().get_first_node_in_group(Wall.GROUP) as Wall
	if wall == null or wall.health <= 0 or _wall_damage <= 0:
		return
	var shielded: bool = wall.is_shielded()
	wall.take_damage(_wall_damage)
	var shake := get_viewport().get_camera_2d() as ScreenShake
	if shake != null:
		shake.add_shake(_config.shake_wall_strength, _config.shake_wall_duration)
	if wall.health <= 0:
		return
	var sfx := get_tree().get_first_node_in_group(Sfx.GROUP) as Sfx
	if sfx != null:
		sfx.play(Sfx.BOUNCE if shielded else Sfx.WALL_DAMAGED)
	if not shielded:
		var cannon := get_tree().get_first_node_in_group(Cannon.GROUP) as Cannon
		if cannon != null:
			cannon.poison_reload(_data.poison_reload_multiplier, _data.poison_reload_duration)


func _finish() -> void:
	_done = true
	queue_free()


func _draw() -> void:
	if _config == null:
		return
	var texture: Texture2D = _data.shot_texture if _data.shot_texture != null else ARROW_TEXTURE
	var pixel: float = _config.pixel_scale
	var lift := Vector2.ZERO
	var angle: float = _direction.angle() - PI * 0.5
	if _data.shot_area_radius > 0.0 and _flight_time > 0.0:
		var t: float = clampf(_age / _flight_time, 0.0, 1.0)
		lift = Vector2(0.0, -4.0 * _config.enemy_lob_height * t * (1.0 - t))
		angle = 0.0
	# Sprites point down (+Y); rotate them onto the flight direction.
	draw_set_transform(lift, angle, Vector2(pixel, pixel))
	draw_texture(texture, -(texture.get_size() * 0.5).floor())


## True for a hero node still in the tree that can take damage and is not knocked out.
static func is_hero_alive(hero: Node2D) -> bool:
	if hero == null or not is_instance_valid(hero) or not hero.is_inside_tree() \
			or hero.is_queued_for_deletion() or not hero.has_method(&"take_damage"):
		return false
	return not (hero.has_method(&"is_down") and hero.call(&"is_down"))


## Nearest living hero within [param reach] px of [param from] (global), or null.
static func nearest_hero(tree: SceneTree, from: Vector2, reach: float) -> Node2D:
	if reach <= 0.0:
		return null
	var best: Node2D = null
	var best_distance: float = reach
	for node: Node in tree.get_nodes_in_group(HERO_GROUP):
		var hero := node as Node2D
		if not is_hero_alive(hero):
			continue
		var distance: float = hero.global_position.distance_to(from)
		if distance <= best_distance:
			best = hero
			best_distance = distance
	return best


## Deals [param amount] to every living hero within [param radius] px of [param center].
static func hurt_heroes(tree: SceneTree, center: Vector2, radius: float, amount: float) -> void:
	if radius <= 0.0 or amount <= 0.0:
		return
	for node: Node in tree.get_nodes_in_group(HERO_GROUP):
		var hero := node as Node2D
		if is_hero_alive(hero) and hero.global_position.distance_to(center) <= radius:
			hero.call(&"take_damage", amount)


## Adds a pixel ring (HealPulse in [param colors]) growing to [param radius] at
## [param at] (global) under [param parent].
static func spawn_ring(parent: Node, config: GameConfig, at: Vector2, radius: float,
		colors: Array[Color]) -> void:
	if parent == null or radius <= 0.0:
		return
	var ring := HealPulse.new()
	ring.setup(config, radius, colors)
	parent.add_child(ring)
	ring.global_position = at
