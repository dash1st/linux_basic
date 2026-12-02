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
## story-016-gold-armory (run gold counter; a coin flies from each paying kill to it).

## Emitted when the player taps the speaker button, with the new mute state.
signal mute_toggled(muted: bool)

const HEART_FULL_TEXTURE: Texture2D = preload("res://assets/sprites/heart_full.png")
const HEART_EMPTY_TEXTURE: Texture2D = preload("res://assets/sprites/heart_empty.png")
const SPEAKER_ON_TEXTURE: Texture2D = preload("res://assets/sprites/speaker_on.png")
const SPEAKER_OFF_TEXTURE: Texture2D = preload("res://assets/sprites/speaker_off.png")
const COIN_TEXTURE: Texture2D = preload("res://assets/sprites/coin.png")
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

var _health: int = 0
var _max_health: int = 0
var _muted: bool = false
var _banner_hold_left: float = 0.0
var _banner_fade_time: float = 0.0
var _banner_fade_left: float = 0.0
var _passives: Array[PassiveData] = []
var _passive_levels: Array[int] = []

@onready var _hearts: Control = $Hearts
@onready var _wave_label: Label = $WaveLabel
@onready var _score_label: Label = $ScoreLabel
@onready var _mute_button: TextureButton = $MuteButton
@onready var _stage_label: Label = $StageLabel
@onready var _passive_row: Control = $Passives
@onready var _gold_label: Label = $GoldLabel
@onready var _gold_icon: TextureRect = $GoldIcon


func _ready() -> void:
	_hearts.draw.connect(_on_hearts_draw)
	_passive_row.draw.connect(_on_passive_row_draw)
	_mute_button.pressed.connect(_on_mute_button_pressed)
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


## Subscribes to [param spawner]'s wave signals. Call before the spawner starts.
func bind_waves(spawner: WaveSpawner) -> void:
	spawner.wave_started.connect(_on_wave_started)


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
	coin.scale = Vector2(COIN_SCALE, COIN_SCALE)
	coin.position = from
	add_child(coin)
	var target: Vector2 = _gold_icon.position + _gold_icon.size * 0.5
	var tween: Tween = coin.create_tween()
	tween.tween_property(coin, "position", target, maxf(duration, 0.0)) 		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(coin.queue_free)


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


func _process(delta: float) -> void:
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
	_wave_label.text = "%s %d" % [tr("웨이브"), wave_number]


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
			_passive_row.draw_texture(passive.icon, origin + Vector2.ONE)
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
	var step: float = HEART_FULL_TEXTURE.get_width() + HEART_GAP
	for i: int in _max_health:
		var texture: Texture2D = HEART_FULL_TEXTURE if i < _health else HEART_EMPTY_TEXTURE
		_hearts.draw_texture(texture, Vector2(i * step, 0.0))


## Largest whole-number scale (at most HEART_SCALE) at which [param count] hearts
## fit the Hearts area, so MAX WALL upgrades never push hearts off screen.
func _heart_scale(count: int) -> float:
	var row_width: float = count * (HEART_FULL_TEXTURE.get_width() + HEART_GAP)
	if row_width <= 0.0:
		return HEART_SCALE
	return clampf(floorf(_hearts.size.x / row_width), 1.0, HEART_SCALE)
