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
## charge ring over charge_time, and releasing on a full ring fires one charged ball; barrel recoil),
## design/combat-v5-constellation.md §1 (the picked MainWeaponData: its barrel, cooldown and speed;
## a mortar emits shell_fired with a landing point instead of shot_fired; a crystal beams while
## held, heats up and overheats, and its charged shot is lance_fired).

## Emitted once per ball when a shot leaves the muzzle (several times for a multi-ball shot). [param origin] is in field coordinates.
## [param charged] is true for the charged ball released on a full charge ring.
signal shot_fired(origin: Vector2, velocity: Vector2, charged: bool)
## Emitted once when the charge ring fills while holding.
signal charge_full
## Mortar: one shell leaves the muzzle for [param target] (field coordinates).
signal shell_fired(origin: Vector2, target: Vector2, charged: bool)
## Crystal: the charged lance goes off along [param direction] from [param origin].
signal lance_fired(origin: Vector2, direction: Vector2)
## Crystal: the beam overheated (locked for MainWeaponData.overheat_lock s).
signal overheated

const BASE_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/cannon_base.svg")
const BARREL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/cannon_barrel.svg")
const HUB_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/cannon_hub.svg")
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
const HEAT_COLOR := Color(1.0, 0.45, 0.2, 0.95)
const BEAM_CORE := Color(1.0, 1.0, 1.0, 0.95)
## Aim dot side and spacing, in art pixels.
const AIM_DOT_PIXELS := 2.0
const AIM_DOT_SPACING_PIXELS := 6.0

var _config: GameConfig
var _run_stats: RunStats
## Parent of the shots in flight (One Shot keystone reads it; Main sets it).
var projectiles: Node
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
## The picked main weapon (null = plain cannon behaviour with the cannon sprites).
var _main: MainWeaponData
## Crystal heat (0..1) and the seconds the overheat lock has left.
var _heat: float = 0.0
var _overheat_left: float = 0.0
## Crystal: how far (px from the muzzle) the beam reaches this frame; Main sets it.
var beam_reach: float = 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


## Injects the config, the run stats and the picked [param main] weapon, and places the
## cannon at its configured position.
func setup(config: GameConfig, run_stats: RunStats, main: MainWeaponData = null) -> void:
	_config = config
	_run_stats = run_stats
	_main = main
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
			_charge = minf(_charge + delta / maxf(_config.charge_time * _run_stats.charge_time_scale, 0.01), 1.0)
			if _charge >= 1.0:
				charge_full.emit()
		if not _is_beam() and not _run_stats.no_auto_fire and _hold_time >= _config.hold_fire_delay \
				and _can_fire():
			_fire(_config.hold_fire_cooldown_scale)
		queue_redraw()
	if _is_beam():
		_tick_heat(delta)


## True while the crystal beam is on: aiming, not frozen, not overheated.
func is_beaming() -> bool:
	return _is_beam() and _is_aiming and not is_frozen() and _overheat_left <= 0.0


## Crystal heat 0..1 (1 while overheated).
func get_heat() -> float:
	return _heat


## Muzzle position and aim direction (field coordinates), for the beam.
func muzzle() -> Vector2:
	return global_position + _aim_direction * _config.cannon_barrel_length


func aim_direction() -> Vector2:
	return _aim_direction


func _is_beam() -> bool:
	return _main != null and _main.is_beam()


func _tick_heat(delta: float) -> void:
	if _overheat_left > 0.0:
		_overheat_left = maxf(_overheat_left - delta, 0.0)
		if _overheat_left <= 0.0:
			_heat = 0.0
		queue_redraw()
	elif is_beaming():
		_heat = minf(_heat + delta / maxf(_main.overheat_time, 0.01), 1.0)
		if _heat >= 1.0:
			_overheat_left = _main.overheat_lock
			overheated.emit()
		queue_redraw()
	elif _heat > 0.0:
		_heat = maxf(_heat - delta / maxf(_main.cool_time, 0.01), 0.0)
		queue_redraw()


## Crystal: clears the heat and any overheat lock at once (Resonance).
func cool_down() -> void:
	_heat = 0.0
	_overheat_left = 0.0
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
		if _charge >= 1.0 and not (_is_beam() and _overheat_left > 0.0) and _field_clear():
			_fire_charged()
		elif _cooldown_left <= 0.0 and not _is_beam() and _field_clear():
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
	return _is_aiming and _cooldown_left <= 0.0 and not is_frozen() and _field_clear()


## One Shot keystone: true when none of your shots is still on the field.
func _field_clear() -> bool:
	return not _run_stats.one_shot or projectiles == null or projectiles.get_child_count() == 0


## RunStats.balls_per_shot balls fanned out evenly around the aim direction, then the
## cooldown times [param cooldown_factor].
func _fire(cooldown_factor: float) -> void:
	_start_cooldown(cooldown_factor)
	var count: int = maxi(_run_stats.balls_per_shot, 1)
	var spread: float = deg_to_rad(_config.multishot_spread_degrees)
	for i: int in count:
		var direction: Vector2 = _aim_direction.rotated((i - (count - 1) * 0.5) * spread)
		_emit_shot(direction, _shot_speed(), false)
	_recoil = 1.0


## The charged volley: MainWeaponData.charge_count shots charge_spread_degrees apart at
## full speed (mortar: shells around the landing point; crystal: the lance).
func _fire_charged() -> void:
	_start_cooldown(1.0)
	_recoil = 1.0
	if _is_beam():
		lance_fired.emit(muzzle(), _aim_direction)
		return
	var count: int = maxi(_main.charge_count, 1) if _main != null else 1
	var spread: float = deg_to_rad(_main.charge_spread_degrees) if _main != null else 0.0
	if _main != null and _main.is_lobbed():
		var target: Vector2 = _landing_point()
		for i: int in count:
			var offset := Vector2.ZERO
			if count > 1:
				offset = Vector2.UP.rotated(TAU * i / count) * _main.blast_radius
			shell_fired.emit(muzzle(), target + offset, true)
		return
	for i: int in count:
		var direction: Vector2 = _aim_direction.rotated((i - (count - 1) * 0.5) * spread)
		_emit_shot(direction, _config.max_shot_speed * _speed_scale(), true)


## One ball (or, for the mortar, one shell to the landing point) along [param direction].
func _emit_shot(direction: Vector2, speed: float, charged: bool) -> void:
	var origin: Vector2 = global_position + direction * _config.cannon_barrel_length
	if _main != null and _main.is_lobbed():
		var distance: float = lerpf(_main.range_min, _main.range_max, _pull_ratio)
		shell_fired.emit(origin, global_position + direction * distance, charged)
	else:
		shot_fired.emit(origin, direction * speed, charged)


## Where a mortar shell aimed now lands.
func _landing_point() -> Vector2:
	return global_position + _aim_direction * lerpf(_main.range_min, _main.range_max, _pull_ratio)


func _shot_speed() -> float:
	return lerpf(_config.min_shot_speed, _config.max_shot_speed, _pull_ratio) * _speed_scale()


func _speed_scale() -> float:
	return _main.speed_scale if _main != null else 1.0


func _start_cooldown(factor: float) -> void:
	var weapon_scale: float = _main.cooldown_scale if _main != null else 1.0
	_cooldown_left = _run_stats.shot_cooldown * _poison_multiplier * cooldown_scale * factor * weapon_scale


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
	Art.draw_centered(self, BASE_TEXTURE, Vector2.ZERO, tint)
	# The barrel sprite points up (-Y); the aim angle is measured from +X.
	var kick: Vector2 = -_aim_direction * (_recoil * _config.cannon_recoil_pixels * pixel)
	draw_set_transform(kick.snapped(art_scale), _aim_direction.angle() + PI * 0.5, art_scale)
	Art.draw_at(self, _main.barrel if _main != null and _main.barrel != null else BARREL_TEXTURE, -BARREL_PIVOT, tint)
	draw_set_transform(Vector2.ZERO, 0.0, art_scale)
	Art.draw_centered(self, HUB_TEXTURE, Vector2.ZERO, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_charge_ring(pixel)
	if _is_beam():
		_draw_heat(pixel)
	# Aim line: pixel squares from the muzzle, snapped to the art-pixel grid;
	# faded while the cooldown is running.
	if _is_aiming:
		var barrel_length: float = _config.cannon_barrel_length
		var line_length: float = lerpf(
			_config.aim_line_min_length, _config.aim_line_max_length, _pull_ratio)
		if _main != null and _main.is_lobbed():
			line_length = lerpf(_main.range_min, _main.range_max, _pull_ratio) - barrel_length
			draw_arc(_aim_direction * (barrel_length + line_length), _main.blast_radius, 0.0, TAU, 32,
				AIM_READY_COLOR if _cooldown_left <= 0.0 else AIM_COOLDOWN_COLOR, pixel)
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


## Crystal: the heat arc inside the charge ring and, while beaming, the beam itself
## from the muzzle to beam_reach.
func _draw_heat(pixel: float) -> void:
	if _heat > 0.0:
		var radius: float = _config.charge_ring_radius - pixel * 3.0
		var color := HEAT_COLOR
		if _overheat_left > 0.0:
			color.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() * 0.015))
		draw_arc(Vector2.ZERO, radius, PI * 0.5, PI * 0.5 + TAU * _heat, 40, color, pixel * 2.0)
	if is_beaming() and beam_reach > 0.0:
		var start: Vector2 = _aim_direction * _config.cannon_barrel_length
		var end: Vector2 = start + _aim_direction * beam_reach
		var width: float = _main.beam_width
		var flicker: float = 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.05)
		draw_line(start, end, Color(Element.COLORS[_run_stats.ball_element], 0.55), width * flicker)
		draw_line(start, end, BEAM_CORE, maxf(width * 0.35, pixel))
