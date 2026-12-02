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
## story-012-cannon-tech-tree (carries the RunStats whose tech riders Main applies on hits).

## Emitted when the ball reflects off a side wall or a boulder (not when that bounce removes it).
signal bounced

const BALL_TEXTURE: Texture2D = preload("res://assets/sprites/cannonball.png")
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


## Bounces counted so far (side walls and boulders).
func get_bounce_count() -> int:
	return _bounces


## Counts one bounce; frees the ball past max_bounces (returns false), otherwise emits bounced.
func _count_bounce() -> bool:
	_bounces += 1
	if _bounces > _max_bounces:
		queue_free()
		return false
	bounced.emit()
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
	previous_position = position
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sprite_scale, sprite_scale))
	draw_texture(BALL_TEXTURE, -BALL_TEXTURE.get_size() * 0.5, tint)
