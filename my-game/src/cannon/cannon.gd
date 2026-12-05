class_name Cannon
extends Node2D
## Pull-to-shoot cannon: tracks the aim, draws itself and the aim line, enforces
## the minimum pull and the shot cooldown. Drawn from pixel sprites; the barrel
## rotates toward the aim, the aim line is a dotted line of pixel squares.
## Cooldown and balls per shot come from the injected RunStats (upgradable).
## Implements: design/game-brief.md (Controls, Look and references), story-001-pull-and-shoot,
## story-005-upgrade-cards, story-009-new-monsters-bosses (frozen by ice wisps: cannot fire,
## frost tint; GameConfig.cannon_freeze_tint_strength), story-030-siege-zombies (poisoned by
## spitter zombies: slower reload for a while, poison tint; joins group GROUP so enemy shots find it),
## design/combat-v4.md §6 (holding a valid aim auto-fires after hold_fire_delay; holding also fills a
## charge ring over charge_time, and releasing on a full ring fires one charged ball; barrel recoil).

## Emitted once per ball when a shot leaves the muzzle (several times for a multi-ball shot). [param origin] is in field coordinates.
## [param charged] is true for the charged ball released on a full charge ring.
signal shot_fired(origin: Vector2, velocity: Vector2, charged: bool)
## Emitted once when the charge ring fills while holding.
signal charge_full

const BASE_TEXTURE: Texture2D = preload("res://assets/sprites/cannon_base.png")
const BARREL_TEXTURE: Texture2D = preload("res://assets/sprites/cannon_barrel.png")
const HUB_TEXTURE: Texture2D = preload("res://assets/sprites/cannon_hub.png")
## Pivot inside cannon_barrel.png (art pixels); the sprite points up from it.
const BARREL_PIVOT := Vector2(4.0, 18.0)
## Group the cannon joins so enemy shots can poison it without a reference from Main.
const GROUP := &"cannon"
## Palette poison green (tools/sprites/make_sprites.py "P") for the poisoned tint.
const POISON_COLOR := Color8(170, 232, 70)
const AIM_READY_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const AIM_COOLDOWN_COLOR := Color(1.0, 1.0, 1.0, 0.3)
const CHARGE_RING_BACK := Color(0.0, 0.0, 0.0, 0.35)
const CHARGE_RING_COLOR := Color(1.0, 0.86, 0.4, 0.9)
const CHARGE_FULL_COLOR := Color(1.0, 0.97, 0.75, 1.0)
## Aim dot side and spacing, in art pixels.
const AIM_DOT_PIXELS := 2.0
const AIM_DOT_SPACING_PIXELS := 6.0

var _config: GameConfig
var _run_stats: RunStats
var _aim_direction: Vector2 = Vector2.UP
var _pull_ratio: float = 0.0
var _is_aiming: bool = false
var _cooldown_left: float = 0.0
## Shot cooldown factor (BARRAGE shop item sets it below 1; story-029-shop-items).
var cooldown_scale: float = 1.0
var _frozen_left: float = 0.0
## Reload time multiplier while poisoned and the seconds it lasts.
var _poison_multiplier: float = 1.0
var _poison_left: float = 0.0
## Seconds the current valid aim has been held, the charge ring fill (0..1) and the
## barrel kick (1 right after a shot, back to 0 over cannon_recoil_time).
var _hold_time: float = 0.0
var _charge: float = 0.0
var _recoil: float = 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


## Injects the config and the run stats, and places the cannon at its configured position.
func setup(config: GameConfig, run_stats: RunStats) -> void:
	_config = config
	_run_stats = run_stats
	position = config.cannon_position
	queue_redraw()


func _process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _frozen_left > 0.0:
		_frozen_left = maxf(_frozen_left - delta, 0.0)
		queue_redraw()
	if _poison_left > 0.0:
		_poison_left = maxf(_poison_left - delta, 0.0)
		if _poison_left <= 0.0:
			_poison_multiplier = 1.0
		queue_redraw()
	if _recoil > 0.0:
		_recoil = maxf(_recoil - delta / maxf(_config.cannon_recoil_time, 0.01), 0.0)
		queue_redraw()
	if _is_aiming:
		_hold_time += delta
		if _charge < 1.0:
			_charge = minf(_charge + delta / maxf(_config.charge_time, 0.01), 1.0)
			if _charge >= 1.0:
				charge_full.emit()
		if _hold_time >= _config.hold_fire_delay and _can_fire():
			_fire(_config.hold_fire_cooldown_scale)
		queue_redraw()


## Fill of the charge ring (0..1); 1 means the next release fires a charged ball.
func get_charge() -> float:
	return _charge


## Poisons the reload: shots fired in the next [param duration] s cool down
## [param multiplier] times longer. A new poison restarts the time and keeps the
## stronger multiplier. Multipliers of 1 or less, or no duration, do nothing.
func poison_reload(multiplier: float, duration: float) -> void:
	if multiplier <= 1.0 or duration <= 0.0:
		return
	_poison_multiplier = maxf(_poison_multiplier, multiplier) if _poison_left > 0.0 else multiplier
	_poison_left = duration
	queue_redraw()


## True while the reload is poisoned.
func is_poisoned() -> bool:
	return _poison_left > 0.0


## Freezes the cannon for [param duration] s (an overlapping freeze keeps the
## longer remaining time): it cannot fire and is tinted frost blue.
func freeze(duration: float) -> void:
	_frozen_left = maxf(_frozen_left, duration)
	queue_redraw()


## True while frozen (release() fires nothing).
func is_frozen() -> bool:
	return _frozen_left > 0.0


## Updates the aim. [param pull] is the vector from the finger back to where the
## drag started (the opposite of the drag); the shot goes in its direction.
## Pulls shorter than the minimum pull distance hide the aim line.
func aim(pull: Vector2) -> void:
	var pull_length: float = pull.length()
	_is_aiming = pull_length >= _config.min_pull_distance
	if not _is_aiming:
		_reset_hold()
	else:
		_aim_direction = pull / pull_length
		_pull_ratio = clampf(
			inverse_lerp(_config.min_pull_distance, _config.max_pull_distance, pull_length),
			0.0, 1.0)
	queue_redraw()


## Ends the aim. On a full charge ring fires one charged ball (whatever the cooldown);
## otherwise fires a normal shot if the pull was long enough and the cooldown is over.
## Nothing fires while frozen.
func release() -> void:
	if _is_aiming and not is_frozen():
		if _charge >= 1.0:
			_fire_charged()
		elif _cooldown_left <= 0.0:
			_fire(1.0)
	_is_aiming = false
	_reset_hold()
	queue_redraw()


## Drops the current aim without firing (cancelled touch, focus loss).
func cancel_aim() -> void:
	_is_aiming = false
	_reset_hold()
	queue_redraw()


func _can_fire() -> bool:
	return _is_aiming and _cooldown_left <= 0.0 and not is_frozen()


## RunStats.balls_per_shot balls fanned out evenly around the aim direction, then the
## cooldown times [param cooldown_factor].
func _fire(cooldown_factor: float) -> void:
	var speed: float = lerpf(_config.min_shot_speed, _config.max_shot_speed, _pull_ratio)
	_start_cooldown(cooldown_factor)
	var count: int = maxi(_run_stats.balls_per_shot, 1)
	var spread: float = deg_to_rad(_config.multishot_spread_degrees)
	for i: int in count:
		var direction: Vector2 = _aim_direction.rotated((i - (count - 1) * 0.5) * spread)
		shot_fired.emit(
			global_position + direction * _config.cannon_barrel_length, direction * speed, false)
	_recoil = 1.0


## One big ball at full speed along the aim.
func _fire_charged() -> void:
	_start_cooldown(1.0)
	shot_fired.emit(global_position + _aim_direction * _config.cannon_barrel_length,
		_aim_direction * _config.max_shot_speed, true)
	_recoil = 1.0


func _start_cooldown(factor: float) -> void:
	_cooldown_left = _run_stats.shot_cooldown * _poison_multiplier * cooldown_scale * factor


func _reset_hold() -> void:
	_hold_time = 0.0
	_charge = 0.0


func _draw() -> void:
	if _config == null:
		return
	var pixel: float = _config.pixel_scale
	var art_scale := Vector2(pixel, pixel)
	draw_set_transform(Vector2.ZERO, 0.0, art_scale)
	var tint := Color.WHITE
	if is_frozen():
		tint = tint.lerp(Element.COLORS[Element.Type.FROST], _config.cannon_freeze_tint_strength)
	elif is_poisoned():
		tint = tint.lerp(POISON_COLOR, _config.status_tint_strength)
	draw_texture(BASE_TEXTURE, -(BASE_TEXTURE.get_size() * 0.5).floor(), tint)
	# The barrel sprite points up (-Y); the aim angle is measured from +X.
	var kick: Vector2 = -_aim_direction * (_recoil * _config.cannon_recoil_pixels * pixel)
	draw_set_transform(kick.snapped(art_scale), _aim_direction.angle() + PI * 0.5, art_scale)
	draw_texture(BARREL_TEXTURE, -BARREL_PIVOT, tint)
	draw_set_transform(Vector2.ZERO, 0.0, art_scale)
	draw_texture(HUB_TEXTURE, -(HUB_TEXTURE.get_size() * 0.5).floor(), tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_charge_ring(pixel)
	# Aim line: pixel squares from the muzzle, snapped to the art-pixel grid;
	# faded while the cooldown is running.
	if _is_aiming:
		var barrel_length: float = _config.cannon_barrel_length
		var line_length: float = lerpf(
			_config.aim_line_min_length, _config.aim_line_max_length, _pull_ratio)
		var color: Color = AIM_READY_COLOR if _cooldown_left <= 0.0 and not is_frozen() else AIM_COOLDOWN_COLOR
		var dot_side: float = AIM_DOT_PIXELS * pixel
		var spacing: float = AIM_DOT_SPACING_PIXELS * pixel
		var distance: float = barrel_length + spacing
		while distance <= barrel_length + line_length:
			var corner: Vector2 = (_aim_direction * distance - Vector2(dot_side, dot_side) * 0.5).snapped(art_scale)
			draw_rect(Rect2(corner, Vector2(dot_side, dot_side)), color)
			distance += spacing


## Charge ring around the cannon while holding: fills clockwise from the top,
## pulses brighter and thicker when full.
func _draw_charge_ring(pixel: float) -> void:
	if not _is_aiming or _charge <= 0.0:
		return
	var radius: float = _config.charge_ring_radius
	var width: float = pixel * 2.0
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, CHARGE_RING_BACK, width)
	var start: float = -PI * 0.5
	if _charge >= 1.0:
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48,
			CHARGE_RING_COLOR.lerp(CHARGE_FULL_COLOR, pulse), width + pixel * pulse)
	else:
		draw_arc(Vector2.ZERO, radius, start, start + TAU * _charge, 48, CHARGE_RING_COLOR, width)
