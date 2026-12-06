class_name Wall
extends Node2D
## Castle wall: owns the wall HP and draws the stone battlement plus the courtyard
## behind it. Main reports enemies that reach the wall line via take_damage().
## UI never reads this node directly; it subscribes to the signals.
## Implements: design/game-brief.md (Goal & fail state, Challenge), story-002-wall-hp-game-over,
## story-005-upgrade-cards (max HP from RunStats, heal()), story-013-sub-weapons-cards
## (a stone pedestal at every turret slot; the turrets stand on it), story-014-passives
## (WALL_REGEN: heals RunStats.wall_regen_amount every wall_regen_interval s while the
## field runs; Main freezes it with the field during card picks), story-015-active-skills
## (BULWARK: shield() makes it take no damage for a while, with a shimmer over the battlement).

## Emitted whenever the HP changes, and once from setup() with the starting HP.
signal health_changed(current: int, maximum: int)
## Emitted once, when the HP reaches 0.
signal wall_destroyed
## Emitted when the wall actually loses HP (Bulwark strikes back).
signal struck

## Group the wall joins so enemy shots can hit it without a reference from Main
## (story-030-siege-zombies).
const GROUP := &"wall"

const BATTLEMENT_TEXTURE: Texture2D = preload("res://assets/sprites/battlement.png")
const FLOOR_TEXTURE: Texture2D = preload("res://assets/sprites/courtyard_floor.png")
const PEDESTAL_TEXTURE: Texture2D = preload("res://assets/sprites/pedestal.png")
## Shield shimmer (palette frost and white): band opacity range, pulse rate per second,
## spacing (art px) and speed (art px/s) of the light stripes sliding along it.
const SHIELD_COLOR := Color8(160, 230, 255)
const SHIELD_EDGE_COLOR := Color8(244, 244, 244)
const SHIELD_ALPHA_MIN := 0.3
const SHIELD_ALPHA_MAX := 0.55
const SHIELD_PULSE_RATE := 2.0
const SHIELD_STRIPE_SPACING := 12.0
const SHIELD_STRIPE_SPEED := 24.0

## Current wall HP (0 = destroyed). Change it only through take_damage().
var health: int = 0

## Sub-weapon slot centres (px) whose pedestals are drawn on the battlement; Main
## sets them as the slot count grows (story-020-sub-weapon-slots-levels).
var slot_positions: Array[Vector2] = []:
	set(value):
		slot_positions = value
		queue_redraw()
var _config: GameConfig
var _run_stats: RunStats
## Seconds since the last WALL_REGEN heal.
var _regen_elapsed: float = 0.0
## HP healed so far by the constellation regen that did not make a whole point yet.
var _tree_regen: float = 0.0
## Seconds of BULWARK shield left (no damage while above 0).
var _shield_left: float = 0.0
var _shield_time: float = 0.0


## Injects the config and the run stats (which hold the max HP), fills the HP and
## announces it. Connect listeners first.
func setup(config: GameConfig, run_stats: RunStats) -> void:
	_config = config
	_run_stats = run_stats
	health = run_stats.wall_max_health
	health_changed.emit(health, run_stats.wall_max_health)
	queue_redraw()


func _enter_tree() -> void:
	add_to_group(GROUP)


## Removes [param amount] HP (clamped at 0). Ignored once the wall is destroyed.
func take_damage(amount: int) -> void:
	if health <= 0 or amount <= 0 or is_shielded():
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, _run_stats.wall_max_health)
	struck.emit()
	if health == 0:
		wall_destroyed.emit()


## Adds [param amount] HP, up to RunStats.wall_max_health, and announces the HP
## and the (possibly raised) maximum. Ignored once the wall is destroyed.
func heal(amount: int) -> void:
	if health <= 0:
		return
	health = clampi(health + maxi(amount, 0), 0, _run_stats.wall_max_health)
	health_changed.emit(health, _run_stats.wall_max_health)


## BULWARK: takes no damage for [param duration] s (a longer shield already up is kept).
func shield(duration: float) -> void:
	_shield_left = maxf(_shield_left, duration)
	queue_redraw()


## True while a BULWARK shield is up (take_damage does nothing).
func is_shielded() -> bool:
	return _shield_left > 0.0


func _process(delta: float) -> void:
	if _shield_left > 0.0:
		_shield_left = maxf(_shield_left - delta, 0.0)
		_shield_time += delta
		queue_redraw()
	_tick_tree_regen(delta)
	if _run_stats == null or health <= 0 or _run_stats.wall_regen_amount <= 0 \
			or _run_stats.wall_regen_interval <= 0.0:
		_regen_elapsed = 0.0
		return
	_regen_elapsed += delta
	if _regen_elapsed < _run_stats.wall_regen_interval:
		return
	_regen_elapsed -= _run_stats.wall_regen_interval
	if health < _run_stats.wall_max_health:
		heal(_run_stats.wall_regen_amount)


## Constellation regen: RunStats.wall_regen_fraction × max HP per second, in whole points.
func _tick_tree_regen(delta: float) -> void:
	if _run_stats == null or health <= 0 or _run_stats.wall_regen_fraction <= 0.0 			or health >= _run_stats.wall_max_health:
		_tree_regen = 0.0
		return
	_tree_regen += _run_stats.wall_regen_fraction * _run_stats.wall_max_health * delta
	if _tree_regen >= 1.0:
		var whole: int = floori(_tree_regen)
		_tree_regen -= whole
		heal(whole)


func _draw() -> void:
	if _config == null:
		return
	# Draw in art pixels: one texture pixel = pixel_scale screen pixels.
	var scale_factor: float = _config.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale_factor, scale_factor))
	var art_size: Vector2 = _config.field_size / scale_factor
	var top: float = roundf(_config.wall_line_y / scale_factor)
	var tile_width: float = BATTLEMENT_TEXTURE.get_width()
	var tile_height: float = BATTLEMENT_TEXTURE.get_height()
	# Centre the tile row so the cut-off merlons are the same on both sides.
	var row_width: float = ceilf(art_size.x / tile_width) * tile_width
	var left: float = floorf((art_size.x - row_width) * 0.5)
	draw_texture_rect(FLOOR_TEXTURE,
		Rect2(left, top + tile_height, row_width, art_size.y - top - tile_height), true)
	draw_texture_rect(BATTLEMENT_TEXTURE, Rect2(left, top, row_width, tile_height), true)
	for slot: Vector2 in slot_positions:
		draw_texture(PEDESTAL_TEXTURE, (slot / scale_factor).round() - (PEDESTAL_TEXTURE.get_size() * 0.5).floor())
	if is_shielded():
		_draw_shield(Rect2(0.0, top, art_size.x, tile_height))


## BULWARK shimmer over [param band] (art px): a pulsing frost band, a white top
## edge and light stripes sliding along it.
func _draw_shield(band: Rect2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_shield_time * TAU * SHIELD_PULSE_RATE)
	var fill: Color = SHIELD_COLOR
	fill.a = lerpf(SHIELD_ALPHA_MIN, SHIELD_ALPHA_MAX, pulse)
	draw_rect(band, fill)
	draw_rect(Rect2(band.position, Vector2(band.size.x, 1.0)), SHIELD_EDGE_COLOR)
	var stripe: Color = SHIELD_EDGE_COLOR
	stripe.a = fill.a
	var shift: float = fmod(_shield_time * SHIELD_STRIPE_SPEED, SHIELD_STRIPE_SPACING)
	var x: float = band.position.x - SHIELD_STRIPE_SPACING + floorf(shift)
	while x < band.end.x:
		draw_rect(Rect2(x, band.position.y + 1.0, 1.0, band.size.y - 1.0), stripe)
		x += SHIELD_STRIPE_SPACING
