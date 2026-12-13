class_name SkillBar
extends CanvasLayer
## The two active skill buttons in the bottom corners (thumb reach, beside the cannon
## and under the turret slots, clear of the cannon's centre where aims usually start):
## pixel button face, the skill icon, a radial cooldown sweep and the seconds left,
## a greyed look while cooling or while the field is frozen, a pulsing rim and a hint
## while a targeted skill waits for its field tap. Only reports taps (skill_pressed);
## Main casts. Reads the ActiveSkill slots it was bound to.
## A button reacts to the left mouse press only: a real touch arrives as an emulated
## mouse click (emulate_mouse_from_touch) and a desktop click as itself, so each tap
## presses once. Main also ignores any screen touch that starts over covers().
## Implements: design/combat-v2.md §6 (Active skills), story-015-active-skills.

## Emitted when the player taps the button of [param slot] (0 = left).
signal skill_pressed(slot: int)

const BUTTON_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/skill_button.svg")
## Screen pixels per art pixel (button face and icon).
const ART_SCALE := 4.0
## Cooldown sweep: dark wedge over the remaining fraction, starting at 12 o'clock.
const SWEEP_COLOR := Color(0.1, 0.11, 0.17, 0.72)
const SWEEP_SEGMENTS := 48
## Remaining fraction from which the sweep is drawn as a whole disc.
const FULL_SWEEP := 0.995
## Sweep radius as a fraction of half the button side (stays inside the bevel).
const SWEEP_RADIUS_RATIO := 0.8
## Greyed look: while cooling or while the field is frozen.
const DISABLED_MODULATE := Color(0.55, 0.55, 0.62, 1.0)
## Targeting rim (palette yellow), its width (2 art px) and pulse rate per second.
const TARGET_RIM_COLOR := Color8(255, 214, 110)
const TARGET_RIM_WIDTH := 8.0
const TARGET_PULSE_RATE := 3.0

## Slot index meaning "no slot".
const NO_SLOT := -1

var _skills: Array[ActiveSkill] = []
var _targeting_slot: int = NO_SLOT
var _frozen: bool = false
var _time: float = 0.0

@onready var _buttons: Array[Control] = [$Slot0, $Slot1]
@onready var _hint: Label = $Hint


func _ready() -> void:
	for i: int in _buttons.size():
		var button: Control = _buttons[i]
		button.gui_input.connect(_on_button_gui_input.bind(i))
		button.draw.connect(_on_button_draw.bind(i))
	_hint.visible = false
	_refresh()


## Shows [param skills] on the buttons, left first (a button without a skill hides).
func bind_skills(skills: Array[ActiveSkill]) -> void:
	_skills = skills
	_refresh()


## Marks [param slot] as waiting for its field tap (NO_SLOT clears it): pulsing rim and hint.
func set_targeting(slot: int) -> void:
	_targeting_slot = slot
	_hint.visible = slot != NO_SLOT
	_refresh()


## Greys the buttons out while the field is frozen (cards, TECH, game over).
func set_frozen(frozen: bool) -> void:
	_frozen = frozen
	_refresh()


## True when [param screen_position] lies on a shown skill button.
func covers(screen_position: Vector2) -> bool:
	for button: Control in _buttons:
		if button.visible and button.get_global_rect().has_point(screen_position):
			return true
	return false


func _process(delta: float) -> void:
	_time += delta
	_refresh()


func _refresh() -> void:
	if _buttons.is_empty():
		return
	for i: int in _buttons.size():
		var button: Control = _buttons[i]
		button.visible = i < _skills.size()
		var seconds: Label = button.get_node("Seconds")
		if not button.visible:
			continue
		var skill: ActiveSkill = _skills[i]
		seconds.visible = not skill.is_ready()
		seconds.text = str(ceili(skill.cooldown_left))
		button.modulate = DISABLED_MODULATE if _frozen or not skill.is_ready() else Color.WHITE
		button.queue_redraw()


func _on_button_gui_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_buttons[slot].accept_event()
			skill_pressed.emit(slot)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		# The emulated twin of the same tap: consumed, the mouse press already counts.
		_buttons[slot].accept_event()


func _on_button_draw(slot: int) -> void:
	if slot >= _skills.size():
		return
	var button: Control = _buttons[slot]
	var skill: ActiveSkill = _skills[slot]
	var side: Vector2 = button.size
	button.draw_texture_rect(BUTTON_TEXTURE, Rect2(Vector2.ZERO, side), false)
	var icon: Texture2D = skill.data.icon
	if icon != null:
		var icon_size: Vector2 = Art.size(icon) * ART_SCALE
		button.draw_texture_rect(icon, Rect2(((side - icon_size) * 0.5).floor(), icon_size), false)
	var fraction: float = skill.cooldown_fraction()
	if fraction > 0.0:
		var centre: Vector2 = side * 0.5
		var radius: float = minf(side.x, side.y) * 0.5 * SWEEP_RADIUS_RATIO
		if fraction >= FULL_SWEEP:
			# A whole disc: the wedge polygon would close on itself and fail to triangulate.
			button.draw_circle(centre, radius, SWEEP_COLOR)
		else:
			var points := PackedVector2Array([centre])
			var steps: int = maxi(ceili(SWEEP_SEGMENTS * fraction), 1)
			for step: int in steps + 1:
				# Clockwise from 12 o'clock over the part still cooling.
				var angle: float = -PI * 0.5 + TAU * (1.0 - fraction) + TAU * fraction * step / steps
				points.append(centre + Vector2.from_angle(angle) * radius)
			button.draw_colored_polygon(points, SWEEP_COLOR)
	if slot == _targeting_slot:
		var rim: Color = TARGET_RIM_COLOR
		rim.a = 0.5 + 0.5 * sin(_time * TAU * TARGET_PULSE_RATE)
		var half: float = TARGET_RIM_WIDTH * 0.5
		button.draw_rect(Rect2(Vector2(half, half), side - Vector2(TARGET_RIM_WIDTH, TARGET_RIM_WIDTH)),
			rim, false, TARGET_RIM_WIDTH)
