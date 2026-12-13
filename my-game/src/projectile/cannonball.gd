class_name Cannonball
extends Node2D
## Cannonball with hand-computed movement: constant velocity, reflects off the
## inner face of the left/right stone walls, removed after too many bounces or
## when leaving top/bottom. It pierces enemies, damaging each at most once
## (hit handling lives in Main); shields deflect it via deflect_from().
## Drawn as a pixel sprite with a fading trail of white pixel squares.
## Implements: design/game-brief.md (Controls, Look and references), story-001-pull-and-shoot, story-004-enemy-types,
## story-005-upgrade-cards (radius, bounces and damage from RunStats at launch),
## story-006-score-high-score / story-007-juice (kill_count for multi-kills, bounced for the sound),
## story-008-elements-and-hp (damage element), story-011-terrain-features (bounces off
## boulders via bounce_off, takes a crystal's element via set_element and tints to it),
## story-012-cannon-tech-tree (carries the RunStats whose tech riders Main applies on hits),
## story-023-lodged-balls-release (stalls against a boulder -> lodged: still and harmless,
## until a tap on the glowing boulder fires it out again; design/combat-v3.md §6),
## design/combat-v5-constellation.md §1 (main weapons: apply_weapon scales it, a crossbow
## bolt pierces a set number of enemies and has its own sprite; a mortar shell is lobbed:
## it touches nothing in flight and emits landed at its target).

## Endless Echo: bounce cap (effectively none) and the share of the launch damage
## below which the shot fades out.
const ECHO_BOUNCE_LIMIT := 1000
const ECHO_MIN_SHARE := 0.15

## Emitted when the ball reflects off a side wall or a boulder (not when that bounce removes it).
signal bounced
## A lobbed shell reached its target (Main explodes it, then frees it).
signal landed

const BALL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/cannonball.svg")
const TRAIL_SECONDS := 0.18
const TRAIL_ALPHA := 0.8
## Largest trail square, in art pixels (shrinks to 1 as it fades).
const TRAIL_MAX_PIXELS := 3.0

## Collision radius, read by Main for hit tests.
var radius: float = 0.0
## Base damage dealt to each enemy this ball hits (before matchups), read by Main.
var damage: float = 0.0
## Element of this ball's damage, read by Main.
var element: Element.Type = Element.Type.PHYSICAL
## The run's stats; Main reads the tech riders (burn, splash, chain...) from it at each hit.
var stats: RunStats
## Enemies this ball has killed so far; Main counts it up and uses it for the
## multi-kill bonus, shake and combo label.
var kill_count: int = 0

## True while it sits lodged in a boulder (no movement, no hits; Main keeps it apart).
var lodged: bool = false
## Boulder it is lodged in (null when flying).
var lodged_on: Terrain

## Position at the start of the latest move; Main sweeps previous_position -> position
## for hit tests so fast balls on slow frames cannot tunnel through enemies.
var previous_position: Vector2 = Vector2.ZERO

var _config: GameConfig
var _velocity: Vector2 = Vector2.ZERO
var _bounces: int = 0
var _max_bounces: int = 0
var _trail_points: PackedVector2Array = PackedVector2Array()
var _trail_ages: PackedFloat32Array = PackedFloat32Array()
## Instance ids of enemies this ball already hit (each enemy is damaged once per ball).
var _hit_ids: Dictionary[int, bool] = {}
## Seconds in flight; boulder reflections and the stall count behind lodging.
var _age: float = 0.0
var _last_boulder: Terrain
var _last_boulder_time: float = 0.0
var _boulder_stalls: int = 0
## Enemies this shot may still damage; -1 = no limit (MainWeaponData.pierce).
var pierce_left: int = -1
## True for a charged-volley shot (Lightning Rod).
var charged_shot: bool = false
## Flame Pass: this shot went through flamethrower flames and burns what it hits.
var ignited: bool = false
## Sprite instead of the cannonball (crossbow bolt, mortar shell); drawn along the velocity
## when it is taller than wide.
var sprite: Texture2D
## Lobbed shell: flies to lob_target over lob_time s without touching anything.
var lobbed: bool = false
var lob_target: Vector2 = Vector2.ZERO
var _lob_time: float = 0.0
var _lob_start: Vector2 = Vector2.ZERO


## Injects the config, the run stats (read once: a ball keeps the stats it was
## fired with) and the launch velocity. Call before adding to the tree.
func setup(config: GameConfig, run_stats: RunStats, velocity: Vector2) -> void:
	_config = config
	_velocity = velocity
	stats = run_stats
	radius = run_stats.ball_radius
	damage = run_stats.ball_damage
	element = run_stats.ball_element
	_max_bounces = run_stats.max_bounces


## Applies [param main]'s factors (damage, radius, bounces, pierce, sprite); a
## [param charged] shot also takes the charged damage and radius factors.
func apply_weapon(main: MainWeaponData, charged: bool) -> void:
	if main == null:
		return
	charged_shot = charged
	damage *= main.damage_scale * (main.charge_damage_scale * stats.charge_damage_factor if charged else 1.0)
	radius *= main.radius_scale * (main.charge_radius_scale if charged else 1.0)
	if main.bounces >= 0:
		_max_bounces = main.bounces
	pierce_left = main.pierce
	sprite = main.projectile
	if stats.echo_decay > 0.0:
		# Endless Echo: no bounce or pierce limit; each one costs damage (_echo).
		_max_bounces = ECHO_BOUNCE_LIMIT
		pierce_left = -1


## Turns this shot into a lobbed shell that lands on [param target] after [param time] s.
func lob_to(target: Vector2, time: float) -> void:
	lobbed = true
	lob_target = target
	_lob_time = maxf(time, 0.05)
	_lob_start = position
	_velocity = (target - position) / _lob_time


## One enemy was damaged: spends one pierce; returns false when the shot is now spent (freed).
func spend_pierce() -> bool:
	if stats != null and stats.echo_decay > 0.0:
		return _echo()
	if pierce_left < 0:
		return true
	pierce_left -= 1
	if pierce_left <= 0:
		queue_free()
		return false
	return true


## Current velocity (px/s).
func get_velocity() -> Vector2:
	return _velocity


## True when this ball already hit [param target] (an enemy or a terrain feature).
func has_hit(target: Object) -> bool:
	return _hit_ids.has(target.get_instance_id())


## Records that this ball hit [param target], so it cannot affect it again.
func mark_hit(target: Object) -> void:
	_hit_ids[target.get_instance_id()] = true


## Changes this ball's damage element for the rest of its flight (crystal); the
## sprite and trail tint to the element's colour.
func set_element(new_element: Element.Type) -> void:
	element = new_element
	queue_redraw()


## Reflects the ball off a solid circle at [param center] (boulder) whose surface is
## [param clearance] px from the centre for the ball's centre. The contact point is
## where the last move segment first touched the circle; the ball is put back there.
## A reflection counts as a bounce (max_bounces); returns false when that bounce
## removed the ball.
func bounce_off(center: Vector2, clearance: float) -> bool:
	var move: Vector2 = position - previous_position
	var from_center: Vector2 = previous_position - center
	var contact: Vector2 = previous_position
	var a: float = move.length_squared()
	var c: float = from_center.length_squared() - clearance * clearance
	if a > 0.0 and c > 0.0:
		var b: float = 2.0 * from_center.dot(move)
		var discriminant: float = b * b - 4.0 * a * c
		if discriminant >= 0.0:
			contact = previous_position + move * clampf((-b - sqrt(discriminant)) / (2.0 * a), 0.0, 1.0)
	var normal: Vector2 = (contact - center).normalized()
	if normal.is_zero_approx():
		normal = -_velocity.normalized()
	position = center + normal * clearance
	previous_position = position
	if _velocity.dot(normal) >= 0.0:
		return true
	_velocity = _velocity.bounce(normal)
	return _count_bounce()


## Records an inbound contact with [param boulder]; returns true once it reflected off
## the same boulder lodge_stall_contacts times, each within lodge_contact_window s of
## the previous one (it is stuck and should lodge).
func note_boulder_contact(boulder: Terrain) -> bool:
	if boulder == _last_boulder and _age - _last_boulder_time <= _config.lodge_contact_window:
		_boulder_stalls += 1
	else:
		_boulder_stalls = 1
	_last_boulder = boulder
	_last_boulder_time = _age
	return _boulder_stalls >= _config.lodge_stall_contacts


## True when its next bounce would remove it (max_bounces spent).
func is_last_bounce() -> bool:
	return _bounces >= _max_bounces


## Stops it at [param at] lodged in [param boulder]: no movement, no trail, no hits.
func lodge(boulder: Terrain, at: Vector2) -> void:
	lodged = true
	lodged_on = boulder
	_velocity = Vector2.ZERO
	position = at
	previous_position = at
	_trail_points.clear()
	_trail_ages.clear()
	set_process(false)
	queue_redraw()


## Fires a lodged ball off with [param velocity]: bounces and hit memory start over,
## its element stays.
func release_from_lodge(velocity: Vector2) -> void:
	lodged = false
	lodged_on = null
	_velocity = velocity
	_bounces = 0
	_boulder_stalls = 0
	_last_boulder = null
	_hit_ids.clear()
	previous_position = position
	set_process(true)


## Bounces counted so far (side walls and boulders).
func get_bounce_count() -> int:
	return _bounces


## Counts one bounce; frees the ball past max_bounces (returns false), otherwise emits bounced.
func _count_bounce() -> bool:
	_bounces += 1
	if _bounces > _max_bounces:
		queue_free()
		return false
	if stats != null and stats.echo_decay > 0.0 and not _echo():
		return false
	bounced.emit()
	return true


## Endless Echo: loses echo_decay of its damage; gone below ECHO_MIN_SHARE of the
## launch damage (returns false).
func _echo() -> bool:
	damage *= 1.0 - stats.echo_decay
	if damage < stats.ball_damage * ECHO_MIN_SHARE:
		queue_free()
		return false
	return true


## Bounces the ball off a round obstacle at [param center] (e.g. a shield) and
## places it [param clearance] px from that centre so it does not overlap again.
func deflect_from(center: Vector2, clearance: float) -> void:
	var normal: Vector2 = (previous_position - center).normalized()
	if normal.is_zero_approx():
		normal = -_velocity.normalized()
	if _velocity.dot(normal) < 0.0:
		_velocity = _velocity.bounce(normal)
	position = center + normal * clearance
	previous_position = position


func _ready() -> void:
	previous_position = position


func _process(delta: float) -> void:
	_age += delta
	previous_position = position
	if lobbed:
		position = _lob_start.lerp(lob_target, minf(_age / _lob_time, 1.0))
		queue_redraw()
		if _age >= _lob_time:
			set_process(false)
			landed.emit()
		return
	position += _velocity * delta

	var min_x: float = _config.side_wall_width + radius
	var max_x: float = _config.field_size.x - _config.side_wall_width - radius
	if (position.x < min_x and _velocity.x < 0.0) or (position.x > max_x and _velocity.x > 0.0):
		position.x = clampf(position.x, min_x, max_x)
		_velocity.x = -_velocity.x
		if not _count_bounce():
			return

	if position.y < -radius or position.y > _config.field_size.y + radius:
		queue_free()
		return

	_trail_points.append(global_position)
	_trail_ages.append(0.0)
	for i: int in _trail_ages.size():
		_trail_ages[i] += delta
	while _trail_ages.size() > 0 and _trail_ages[0] > TRAIL_SECONDS:
		_trail_points.remove_at(0)
		_trail_ages.remove_at(0)
	queue_redraw()


func _draw() -> void:
	var pixel: float = _config.pixel_scale
	# Non-physical balls (crystal) tint sprite and trail to their element's colour.
	var tint := Color.WHITE
	if element != Element.Type.PHYSICAL:
		tint = tint.lerp(Element.COLORS[element], _config.ball_element_tint_strength)
	for i: int in _trail_points.size():
		var life: float = 1.0 - _trail_ages[i] / TRAIL_SECONDS
		var side: float = pixel * maxf(ceilf(TRAIL_MAX_PIXELS * life), 1.0)
		# Snap trail squares to the art-pixel grid of the field.
		var corner: Vector2 = (_trail_points[i] - Vector2(side, side) * 0.5).snapped(
			Vector2(pixel, pixel)) - global_position
		draw_rect(Rect2(corner, Vector2(side, side)), Color(tint, TRAIL_ALPHA * life))
	# The sprite is sized for the base radius; bigger balls (BIG BALL) scale it up.
	var sprite_scale: float = pixel * radius / _config.ball_radius
	var texture: Texture2D = sprite if sprite != null else BALL_TEXTURE
	var angle: float = 0.0
	if texture.get_height() > texture.get_width():
		# Long sprites (bolts) point up in the art; turn them along the flight.
		angle = _velocity.angle() + PI * 0.5
		sprite_scale = pixel
	if lobbed:
		# The shell rises and falls: bigger mid-flight, with a shadow on the ground.
		var progress: float = minf(_age / _lob_time, 1.0)
		var lift: float = 4.0 * progress * (1.0 - progress)
		draw_circle(Vector2.ZERO, radius * 0.6, Color(0.0, 0.0, 0.0, 0.3))
		sprite_scale *= 1.0 + lift * 0.8
		draw_set_transform(Vector2(0.0, -lift * 60.0), 0.0, Vector2(sprite_scale, sprite_scale))
	else:
		draw_set_transform(Vector2.ZERO, angle, Vector2(sprite_scale, sprite_scale))
	Art.draw_centered(self, texture, Vector2.ZERO, tint)
