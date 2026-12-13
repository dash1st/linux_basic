class_name Hud
extends CanvasLayer
## Top HUD bar, two rows: wall HP as a row of pixel hearts on top; score, wave
## number and the mute toggle below. Under the bar, a compact row of the owned
## passives (icon + one pip per level). Only listens to Wall, WaveSpawner, Score
## RunStats and Score signals; the mute button only reports through mute_toggled (Main applies it).
## Implements: story-002-wall-hp-game-over (wall HP visible), story-003-lane-waves (wave number),
## story-005-upgrade-cards (heart row shrinks to fit a raised max HP),
## story-006-score-high-score (score), story-007-juice (mute toggle),
## story-010-random-map-themes (stage banner "STAGE n · THEME" at each stage start),
## story-014-passives (owned passive icons and levels),
## story-016-gold-armory (run gold counter; a coin flies from each paying kill to it),
## story-019-stages-service-screen (wave progress: "스테이지 S · 웨이브 W/N" and a bar
## filling with the share of this wave's monsters killed; design/combat-v3.md §2),
## story-028-hero-skill-control (a button per deployed hero under the cannon: portrait,
## energy bar, cooldown sweep, grey when dead; tapping one only reports hero_pressed,
## Main arms the skill and calls set_hero_armed, which tints the field and shows the
## hint "스킬 위치를 탭"; design/combat-v4.md §2).

## Emitted when the player taps the speaker button, with the new mute state.
signal mute_toggled(muted: bool)
## Emitted when the player taps the pause button (story-025-flow-polish).
signal pause_requested
## Emitted when the player taps the button of [param hero] (story-028-hero-skill-control).
signal hero_pressed(hero: Hero)
## An item bar button was tapped (story-029-shop-items; Main uses the item).
signal item_pressed(item: ItemData)

const HEART_FULL_TEXTURE: Texture2D = preload("res://assets/sprites/grok/heart_full.png")
const HEART_EMPTY_TEXTURE: Texture2D = preload("res://assets/sprites/grok/heart_empty.png")
const SPEAKER_ON_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/speaker_on.svg")
const SPEAKER_OFF_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/speaker_off.svg")
const COIN_TEXTURE: Texture2D = preload("res://assets/sprites/grok/coin.png")
## Screen pixels per art pixel of a flying coin.
const COIN_SCALE := 4.0
## Screen pixels per art pixel for the hearts (matches the bar's 4x scale in hud.tscn).
const HEART_SCALE := 4.0
## Gap between hearts, in art pixels.
const HEART_GAP := 1.0
## Screen pixels per art pixel for the passive row.
const PASSIVE_SCALE := 3.0
## One passive slot in art pixels: backing panel holding the 16x16 icon and the pip column.
const PASSIVE_SLOT_SIZE := Vector2(24.0, 18.0)
## Gap between passive slots, in art pixels.
const PASSIVE_SLOT_GAP := 2.0
## Side of one level pip and the gap between pips, in art pixels.
const PASSIVE_PIP_SIZE := 3.0
const PASSIVE_PIP_GAP := 1.0
## Palette colours (tools/sprites/make_sprites.py): slot backing, rim, filled and empty pips.
const PASSIVE_BACK_COLOR := Color(0.1, 0.11, 0.17, 0.7)
const PASSIVE_RIM_COLOR := Color8(104, 116, 140)
const PASSIVE_PIP_COLOR := Color8(255, 214, 110)
const PASSIVE_PIP_EMPTY_COLOR := Color8(58, 64, 88)
## Wave progress bar: screen rect, frame, empty track and fill colours.
const PROGRESS_RECT := Rect2(404.0, 94.0, 208.0, 14.0)
const PROGRESS_FRAME_COLOR := Color(0.1, 0.11, 0.17, 1.0)
const PROGRESS_TRACK_COLOR := Color8(58, 64, 88)
const PROGRESS_FILL_COLOR := Color8(255, 214, 110)
## Pause button: icon and its top-left (px); drawn at 4x like the mute button.
const PAUSE_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/pause.svg")
const PAUSE_POSITION := Vector2(20.0, 128.0)
## Hero buttons: size, gap, top edge (under the cannon, between the skill buttons) and
## the screen centre they are spread around.
const HERO_BUTTON_SIZE := Vector2(96.0, 116.0)
## Tallest hero portrait (px) drawn on a hero button.
const HERO_PORTRAIT_MAX_HEIGHT := 72.0
const HERO_BUTTON_GAP := 12.0
const HERO_BUTTON_TOP := 1152.0
const HERO_BUTTON_CENTER_X := 360.0
## Item bar (story-029): owned items fill 4 slots left of the cannon, then 4 right of it,
## between the wall line and the skill/hero buttons.
const ITEM_BUTTON_SIZE := Vector2(60.0, 60.0)
const ITEM_BUTTON_GAP := 6.0
const ITEM_BAR_TOP := 1064.0
const ITEM_BAR_LEFT := 20.0
const ITEM_BAR_RIGHT := 700.0
const ITEM_BAR_PER_SIDE := 4
const ITEM_ART_SCALE := 3.0
const ITEM_COUNT_COLOR := Color(0.96, 0.96, 0.96)
var _item_buttons: Array[Button] = []
var _item_bar := Control.new()
const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/panel.svg")
## Screen pixels per art pixel of the panel and the portrait.
const HERO_ART_SCALE := 4.0
## Energy bar inside a hero button (palette colours of the field bar).
const HERO_BAR_RECT := Rect2(12.0, 94.0, 72.0, 10.0)
const HERO_BAR_BACK := Color8(26, 28, 44)
const HERO_BAR_FILL := Color8(130, 190, 80)
const HERO_BAR_LOW := Color8(240, 124, 44)
const HERO_BAR_LOW_SHARE := 0.35
## Cooldown sweep over the portrait (as on the skill bar).
const HERO_SWEEP_COLOR := Color(0.1, 0.11, 0.17, 0.72)
const HERO_SWEEP_SEGMENTS := 40
const HERO_SWEEP_RADIUS := 38.0
const HERO_PORTRAIT_CENTER := Vector2(48.0, 50.0)
## Dead hero: grey; skill not learned yet: faded.
const HERO_DEAD_MODULATE := Color(0.4, 0.4, 0.45, 1.0)
const HERO_NO_SKILL_MODULATE := Color(1.0, 1.0, 1.0, 0.55)
## Armed rim: palette yellow, width and pulses per second.
const HERO_RIM_COLOR := Color8(255, 214, 110)
const HERO_RIM_WIDTH := 6.0
const HERO_RIM_PULSE_RATE := 3.0
## Field tint while a hero skill is armed (over the field, under the bar).
const ARM_TINT_COLOR := Color(1.0, 0.84, 0.43, 0.14)
const ARM_HINT_RECT := Rect2(0.0, 920.0, 720.0, 60.0)
const HINT_COLOR := Color(1.0, 0.84, 0.43)
const OUTLINE_COLOR := Color(0.1, 0.11, 0.17)

var _health: int = 0
var _max_health: int = 0
var _muted: bool = false
var _banner_hold_left: float = 0.0
var _banner_fade_time: float = 0.0
var _banner_fade_left: float = 0.0
var _passives: Array[PassiveData] = []
var _passive_levels: Array[int] = []
var _config: GameConfig
var _wave: int = 0
var _progress: float = 0.0
## Draws the wave progress bar (built in _ready).
var _progress_bar := Control.new()
## Pause button (built in _ready).
var _pause_button := TextureButton.new()
## Hero buttons, one per bound hero (rebuilt by bind_heroes).
var _hero_buttons: Array[Control] = []
var _bound_heroes: Array[Hero] = []
var _armed_hero: Hero
var _time: float = 0.0
## Field tint and hint while a hero skill is armed (created in _ready).
var _arm_tint := ColorRect.new()
var _arm_hint: Label

@onready var _hearts: Control = $Hearts
@onready var _wave_label: Label = $WaveLabel
@onready var _score_label: Label = $ScoreLabel
@onready var _mute_button: TextureButton = $MuteButton
@onready var _stage_label: Label = $StageLabel
@onready var _passive_row: Control = $Passives
@onready var _gold_label: Label = $GoldLabel
@onready var _gold_icon: TextureRect = $GoldIcon


func _ready() -> void:
	UiKit.densify_tree(self)
	_hearts.draw.connect(_on_hearts_draw)
	_passive_row.draw.connect(_on_passive_row_draw)
	_progress_bar.position = PROGRESS_RECT.position
	_progress_bar.size = PROGRESS_RECT.size
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_bar.draw.connect(_on_progress_bar_draw)
	add_child(_progress_bar)
	_mute_button.pressed.connect(_on_mute_button_pressed)
	_pause_button.texture_normal = PAUSE_TEXTURE
	_pause_button.position = PAUSE_POSITION
	_pause_button.scale = Vector2(4.0, 4.0) / Art.density(PAUSE_TEXTURE)
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(pause_requested.emit)
	add_child(_pause_button)
	_arm_tint.color = ARM_TINT_COLOR
	_arm_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arm_tint.visible = false
	add_child(_arm_tint)
	move_child(_arm_tint, 0)
	var hint_parent := Control.new()
	hint_parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_parent)
	_arm_hint = UiKit.add_label(hint_parent, tr("스킬 위치를 탭"), ARM_HINT_RECT, 36, HINT_COLOR,
		OUTLINE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_arm_hint.visible = false
	_show_score(0)
	_show_gold(0)
	set_muted(false)


## Subscribes to [param wall]'s HP signals. Call before the wall's setup() so the
## starting HP arrives through health_changed.
func bind_wall(wall: Wall) -> void:
	wall.health_changed.connect(_on_wall_health_changed)


## Subscribes to [param stats]' passive changes (the row starts empty: a run owns none).
func bind_passives(stats: RunStats) -> void:
	stats.passives_changed.connect(_on_passives_changed)


## Subscribes to [param spawner]'s wave and progress signals; [param config]
## gives the waves per stage. Call before the spawner starts.
func bind_waves(spawner: WaveSpawner, config: GameConfig) -> void:
	_config = config
	spawner.wave_started.connect(_on_wave_started)
	spawner.wave_progress_changed.connect(_on_wave_progress_changed)


## Subscribes to [param score]'s changes and shows its current value.
func bind_score(score: Score) -> void:
	score.score_changed.connect(_show_score)
	_show_score(score.score)


## Subscribes to [param score]'s run gold and shows its current value.
func bind_gold(score: Score) -> void:
	score.gold_changed.connect(_show_gold)
	_show_gold(score.gold)


## Flies a coin from [param from] (screen px) to the gold counter in
## [param duration] s; it disappears on arrival. Purely visual.
func fly_coin(from: Vector2, duration: float) -> void:
	var coin := Sprite2D.new()
	coin.texture = COIN_TEXTURE
	coin.scale = Vector2(COIN_SCALE, COIN_SCALE) / Art.density(COIN_TEXTURE)
	coin.position = from
	add_child(coin)
	var target: Vector2 = _gold_icon.position + _gold_icon.size * 0.5
	var tween: Tween = coin.create_tween()
	tween.tween_property(coin, "position", target, maxf(duration, 0.0)) 		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(coin.queue_free)


## Shows or hides the pause button (hidden while an overlay owns the screen).
func set_pause_visible(shown: bool) -> void:
	_pause_button.visible = shown


## Shows the speaker icon for [param muted] (does not emit mute_toggled).
func set_muted(muted: bool) -> void:
	_muted = muted
	_mute_button.texture_normal = SPEAKER_OFF_TEXTURE if muted else SPEAKER_ON_TEXTURE


## Shows "STAGE [param stage] · [param theme_name]" for [param hold_time] s,
## then fades it out over [param fade_time] s.
func show_stage(stage: int, theme_name: String, hold_time: float, fade_time: float) -> void:
	_stage_label.text = "%s %d · %s" % [tr("스테이지"), stage, tr(theme_name)]
	_stage_label.modulate.a = 1.0
	_stage_label.visible = true
	_banner_hold_left = hold_time
	_banner_fade_time = fade_time
	_banner_fade_left = fade_time


## Shows one button per hero in [param heroes] (deployed ones, then any that died this
## stage), spread under the cannon. Replaces the previous buttons.
func bind_heroes(heroes: Array[Hero]) -> void:
	for button: Control in _hero_buttons:
		remove_child(button)
		button.queue_free()
	_hero_buttons.clear()
	_bound_heroes = heroes.duplicate()
	var count: int = _bound_heroes.size()
	var width: float = count * HERO_BUTTON_SIZE.x + maxi(count - 1, 0) * HERO_BUTTON_GAP
	for i: int in count:
		var button := Control.new()
		button.position = Vector2(HERO_BUTTON_CENTER_X - width * 0.5 + i * (HERO_BUTTON_SIZE.x + HERO_BUTTON_GAP),
			HERO_BUTTON_TOP)
		button.size = HERO_BUTTON_SIZE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UiKit.add_panel(button, PANEL_TEXTURE, Rect2(Vector2.ZERO, HERO_BUTTON_SIZE), HERO_ART_SCALE)
		# The panel is a child: keep it behind the portrait, sweep and bar the button draws itself.
		(button.get_child(button.get_child_count() - 1) as CanvasItem).show_behind_parent = true
		button.gui_input.connect(_on_hero_button_gui_input.bind(i))
		button.draw.connect(_on_hero_button_draw.bind(i))
		add_child(button)
		_hero_buttons.append(button)
	_refresh_heroes()


## Marks [param hero] as armed (null = none): field tint, hint and a pulsing rim.
## [param skill] true: the next field tap casts its skill; false: it moves its post there.
func set_hero_armed(hero: Hero, skill: bool = false) -> void:
	_armed_hero = hero
	_arm_hint.text = tr("스킬 쓸 곳을 탭  (버튼: 취소)") if skill else tr("영웅이 지킬 곳을 탭  (버튼: 스킬)")
	_arm_tint.size = Vector2(_config.field_size.x, _config.wall_line_y) if _config != null else Vector2.ZERO
	_arm_tint.visible = hero != null
	_arm_hint.visible = hero != null
	_refresh_heroes()


## True when [param screen_position] lies on a hero button.
## Rebuilds the item bar: one button per item in [param items] with a count above 0 in
## [param counts] (item id -> owned), showing its icon and "xN".
func set_items(items: Array[ItemData], counts: Dictionary[StringName, int]) -> void:
	for button: Button in _item_buttons:
		button.queue_free()
	_item_buttons.clear()
	if _item_bar.get_parent() == null:
		_item_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_item_bar)
	for item: ItemData in items:
		if item == null or counts.get(item.id, 0) <= 0 or _item_buttons.size() >= ITEM_BAR_PER_SIDE * 2:
			continue
		var slot: int = _item_buttons.size()
		var column: int = slot % ITEM_BAR_PER_SIDE
		var x: float = ITEM_BAR_LEFT + column * (ITEM_BUTTON_SIZE.x + ITEM_BUTTON_GAP)
		if slot >= ITEM_BAR_PER_SIDE:
			x = ITEM_BAR_RIGHT - (ITEM_BAR_PER_SIDE - column) * (ITEM_BUTTON_SIZE.x + ITEM_BUTTON_GAP) \
					+ ITEM_BUTTON_GAP
		var button: Button = UiKit.add_tile(_item_bar, PANEL_TEXTURE, Rect2(Vector2(x, ITEM_BAR_TOP),
			ITEM_BUTTON_SIZE), 4.0)
		if item.icon != null:
			var icon := TextureRect.new()
			icon.texture = item.icon
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.size = Art.size(item.icon) * ITEM_ART_SCALE
			icon.position = ((ITEM_BUTTON_SIZE - icon.size) * 0.5).floor()
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(icon)
		UiKit.add_label(button, "x%d" % counts[item.id], Rect2(0.0, 34.0, ITEM_BUTTON_SIZE.x - 4.0, 26.0),
			20, ITEM_COUNT_COLOR, OUTLINE_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
		button.pressed.connect(item_pressed.emit.bind(item))
		_item_buttons.append(button)


## True when [param screen_position] lies on a shown item bar button.
func covers_item_buttons(screen_position: Vector2) -> bool:
	for button: Button in _item_buttons:
		if button.visible and button.get_global_rect().has_point(screen_position):
			return true
	return false


func covers_hero_buttons(screen_position: Vector2) -> bool:
	for button: Control in _hero_buttons:
		if button.visible and button.get_global_rect().has_point(screen_position):
			return true
	return false


func _refresh_heroes() -> void:
	for i: int in _hero_buttons.size():
		var button: Control = _hero_buttons[i]
		var entry: Variant = _bound_heroes[i]
		var hero: Hero = entry as Hero if is_instance_valid(entry) else null
		if hero == null or hero.is_dead():
			button.modulate = HERO_DEAD_MODULATE
		elif hero.skill_level <= 0:
			button.modulate = HERO_NO_SKILL_MODULATE
		else:
			button.modulate = Color.WHITE
		button.queue_redraw()


func _on_hero_button_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_hero_buttons[index].accept_event()
			var entry: Variant = _bound_heroes[index]
			if is_instance_valid(entry):
				hero_pressed.emit(entry as Hero)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		# The emulated twin of the same tap: consumed, the mouse press already counts.
		_hero_buttons[index].accept_event()


func _on_hero_button_draw(index: int) -> void:
	var button: Control = _hero_buttons[index]
	var entry: Variant = _bound_heroes[index]
	if not is_instance_valid(entry):
		return
	var hero: Hero = entry
	if hero.data == null:
		return
	if not hero.data.frames.is_empty():
		var portrait: Texture2D = hero.data.frames[0]
		var size: Vector2 = Art.size(portrait) * HERO_ART_SCALE
		# Bigger hero art (AI sprites are 1.5x) still fits the button.
		size *= minf(1.0, HERO_PORTRAIT_MAX_HEIGHT / size.y)
		button.draw_texture_rect(portrait, Rect2((HERO_PORTRAIT_CENTER - size * 0.5).floor(), size), false)
	var fraction: float = 0.0 if hero.is_dead() or hero.skill_level <= 0 else hero.skill_cooldown_share()
	if fraction > 0.0:
		var points := PackedVector2Array([HERO_PORTRAIT_CENTER])
		var steps: int = maxi(ceili(HERO_SWEEP_SEGMENTS * fraction), 2)
		for step: int in steps + 1:
			# Clockwise from 12 o'clock over the part still cooling.
			var angle: float = -PI * 0.5 + TAU * (1.0 - fraction) + TAU * fraction * step / steps
			points.append(HERO_PORTRAIT_CENTER + Vector2.from_angle(angle) * HERO_SWEEP_RADIUS)
		if fraction >= 0.995:
			button.draw_circle(HERO_PORTRAIT_CENTER, HERO_SWEEP_RADIUS, HERO_SWEEP_COLOR)
		else:
			button.draw_colored_polygon(points, HERO_SWEEP_COLOR)
	button.draw_rect(HERO_BAR_RECT.grow(2.0), HERO_BAR_BACK)
	var share: float = hero.energy_share()
	button.draw_rect(Rect2(HERO_BAR_RECT.position, Vector2(HERO_BAR_RECT.size.x * share, HERO_BAR_RECT.size.y)),
		HERO_BAR_FILL if share > HERO_BAR_LOW_SHARE else HERO_BAR_LOW)
	if hero == _armed_hero:
		var rim: Color = HERO_RIM_COLOR
		rim.a = 0.5 + 0.5 * sin(_time * TAU * HERO_RIM_PULSE_RATE)
		var half: float = HERO_RIM_WIDTH * 0.5
		button.draw_rect(Rect2(Vector2(half, half), HERO_BUTTON_SIZE - Vector2(HERO_RIM_WIDTH, HERO_RIM_WIDTH)),
			rim, false, HERO_RIM_WIDTH)


func _process(delta: float) -> void:
	_time += delta
	if not _hero_buttons.is_empty():
		_refresh_heroes()
	if not _stage_label.visible:
		return
	if _banner_hold_left > 0.0:
		_banner_hold_left -= delta
		return
	_banner_fade_left -= delta
	if _banner_fade_left <= 0.0:
		_stage_label.visible = false
	else:
		_stage_label.modulate.a = _banner_fade_left / _banner_fade_time


func _show_score(score: int) -> void:
	_score_label.text = "%s %d" % [tr("점수"), score]


func _show_gold(gold: int) -> void:
	_gold_label.text = str(gold)


func _on_mute_button_pressed() -> void:
	set_muted(not _muted)
	mute_toggled.emit(_muted)


func _on_wave_started(wave_number: int) -> void:
	_wave = wave_number
	_progress = 0.0
	var per_stage: int = _config.boss_wave_interval if _config != null else 0
	if per_stage > 0:
		_wave_label.text = "%s %d · %s %d/%d" % [tr("스테이지"),
			StageSequence.stage_for_wave(wave_number, _config), tr("웨이브"),
			(wave_number - 1) % per_stage + 1, per_stage]
	else:
		_wave_label.text = "%s %d" % [tr("웨이브"), wave_number]
	_progress_bar.queue_redraw()


func _on_wave_progress_changed(killed: int, total: int) -> void:
	_progress = clampf(float(killed) / total, 0.0, 1.0) if total > 0 else 0.0
	_progress_bar.queue_redraw()


func _on_progress_bar_draw() -> void:
	var rect := Rect2(Vector2.ZERO, _progress_bar.size)
	_progress_bar.draw_rect(rect, PROGRESS_FRAME_COLOR)
	var inner: Rect2 = rect.grow(-2.0)
	_progress_bar.draw_rect(inner, PROGRESS_TRACK_COLOR)
	if _progress > 0.0:
		_progress_bar.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _progress, inner.size.y)),
			PROGRESS_FILL_COLOR)


func _on_wall_health_changed(current: int, maximum: int) -> void:
	_health = current
	_max_health = maximum
	_hearts.queue_redraw()


func _on_passives_changed(passives: Array[PassiveData], levels: Array[int]) -> void:
	_passives = passives
	_passive_levels = levels
	_passive_row.queue_redraw()


func _on_passive_row_draw() -> void:
	_passive_row.draw_set_transform(Vector2.ZERO, 0.0, Vector2(PASSIVE_SCALE, PASSIVE_SCALE))
	for i: int in _passives.size():
		var passive: PassiveData = _passives[i]
		var origin := Vector2(i * (PASSIVE_SLOT_SIZE.x + PASSIVE_SLOT_GAP), 0.0)
		_passive_row.draw_rect(Rect2(origin, PASSIVE_SLOT_SIZE), PASSIVE_BACK_COLOR)
		_passive_row.draw_rect(Rect2(origin, PASSIVE_SLOT_SIZE), PASSIVE_RIM_COLOR, false, 1.0)
		if passive.icon != null:
			Art.draw_at(_passive_row, passive.icon, origin + Vector2.ONE)
		# Pips fill bottom-up, one per level, to the right of the icon.
		var pip_x: float = origin.x + PASSIVE_SLOT_SIZE.x - PASSIVE_PIP_GAP - PASSIVE_PIP_SIZE
		var bottom: float = origin.y + PASSIVE_SLOT_SIZE.y - PASSIVE_PIP_GAP - PASSIVE_PIP_SIZE
		for pip: int in passive.max_level():
			var color: Color = PASSIVE_PIP_COLOR if pip < _passive_levels[i] else PASSIVE_PIP_EMPTY_COLOR
			_passive_row.draw_rect(Rect2(pip_x, bottom - pip * (PASSIVE_PIP_SIZE + PASSIVE_PIP_GAP),
				PASSIVE_PIP_SIZE, PASSIVE_PIP_SIZE), color)


func _on_hearts_draw() -> void:
	var heart_scale: float = _heart_scale(_max_health)
	_hearts.draw_set_transform(Vector2.ZERO, 0.0, Vector2(heart_scale, heart_scale))
	var step: float = Art.size(HEART_FULL_TEXTURE).x + HEART_GAP
	for i: int in _max_health:
		var texture: Texture2D = HEART_FULL_TEXTURE if i < _health else HEART_EMPTY_TEXTURE
		Art.draw_at(_hearts, texture, Vector2(i * step, 0.0))


## Largest whole-number scale (at most HEART_SCALE) at which [param count] hearts
## fit the Hearts area, so MAX WALL upgrades never push hearts off screen.
func _heart_scale(count: int) -> float:
	var row_width: float = count * (Art.size(HEART_FULL_TEXTURE).x + HEART_GAP)
	if row_width <= 0.0:
		return HEART_SCALE
	return clampf(floorf(_hearts.size.x / row_width), 1.0, HEART_SCALE)
