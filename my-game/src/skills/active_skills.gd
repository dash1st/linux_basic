class_name ActiveSkills
extends Node2D
## The run's skill bar slots and the strikes on their way down: ticks the cooldowns
## and the METEOR fall delays while the field runs (Main disables this node with the
## field during cards, TECH and game over) and draws a ring where each strike will land.
## Main casts the skills and resolves strike_landed. Recreated by the restart's scene reload.
## Implements: design/combat-v2.md §6 (Active skills), story-015-active-skills.

## Emitted when a queued strike's fall delay ends: [param data]'s blast lands at [param at].
signal strike_landed(data: ActiveSkillData, at: Vector2)

## Ring width in px (one art pixel) and its opacity range while it pulses.
const RING_WIDTH := 4.0
const RING_ALPHA_MIN := 0.35
const RING_ALPHA_MAX := 0.9
## Ring pulses per second.
const RING_PULSE_RATE := 4.0
const RING_SEGMENTS := 48


## A blast falling toward a spot.
class Strike:
	extends RefCounted
	## The skill whose blast this is.
	var data: ActiveSkillData
	## Where it lands (field px).
	var at: Vector2
	## Seconds until it lands.
	var left: float

	func _init(strike_data: ActiveSkillData, strike_at: Vector2) -> void:
		data = strike_data
		at = strike_at
		left = strike_data.fall_delay


## Skill bar slots, left button first.
var slots: Array[ActiveSkill] = []

var _strikes: Array[Strike] = []
var _time: float = 0.0


## Fills the slots from [param loadout] (null entries are skipped).
func setup(loadout: Array[ActiveSkillData]) -> void:
	slots.clear()
	for skill_data: ActiveSkillData in loadout:
		if skill_data != null:
			slots.append(ActiveSkill.new(skill_data))


## Queues [param data]'s blast at [param at]; strike_landed fires after its fall_delay.
func queue_strike(data: ActiveSkillData, at: Vector2) -> void:
	_strikes.append(Strike.new(data, at))
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for skill: ActiveSkill in slots:
		skill.tick(delta)
	if _strikes.is_empty():
		return
	var landed: Array[Strike] = []
	for strike: Strike in _strikes:
		strike.left -= delta
		if strike.left <= 0.0:
			landed.append(strike)
	for strike: Strike in landed:
		_strikes.erase(strike)
		strike_landed.emit(strike.data, strike.at)
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * RING_PULSE_RATE)
	for strike: Strike in _strikes:
		var color: Color = Element.COLORS[strike.data.element]
		color.a = lerpf(RING_ALPHA_MIN, RING_ALPHA_MAX, pulse)
		draw_arc(strike.at, strike.data.radius, 0.0, TAU, RING_SEGMENTS, color, RING_WIDTH)
