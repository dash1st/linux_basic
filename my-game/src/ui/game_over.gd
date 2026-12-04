class_name GameOverScreen
extends CanvasLayer
## Game-over overlay: dimmed field, wooden pixel panel with this run's score, the
## waves survived, the best score ("NEW BEST!" when it was just beaten), the gold
## earned this run ("GOLD +N", already banked) and two buttons: RETRY (a fresh run
## with the same armory setup) and ARMORY (back to the entry screen). The buttons
## ignore taps for input_delay s after the overlay appears. Display only: it emits
## retry_pressed / armory_pressed and Main acts on them.
## Implements: story-002-wall-hp-game-over (game-over screen),
## story-006-score-high-score (score, best, new best),
## story-016-gold-armory (run gold, then back to the armory; design/combat-v2.md §7),
## story-025-flow-polish (result: stage, waves, kills, gold earned, best; design/combat-v3.md §8).

## RETRY was tapped.
signal retry_pressed
## ARMORY was tapped.
signal armory_pressed

## Seconds after show_result before the buttons take taps (GameConfig.game_over_restart_delay).
var input_delay: float = 0.0

var _wait_left: float = 0.0

@onready var _score_label: Label = $ScoreLabel
@onready var _waves_label: Label = $WavesLabel
@onready var _kills_label: Label = $KillsLabel
@onready var _best_label: Label = $BestLabel
@onready var _new_best_label: Label = $NewBestLabel
@onready var _gold_label: Label = $GoldLabel
@onready var _retry_button: Button = $RetryButton
@onready var _armory_button: Button = $ArmoryButton


func _ready() -> void:
	visible = false
	_retry_button.pressed.connect(retry_pressed.emit)
	_armory_button.pressed.connect(armory_pressed.emit)


## Shows the result: the run's [param score], the [param stage] reached and the
## [param waves_survived], the [param kills], the [param gold] earned (already banked),
## the best score and best stage, and the NEW BEST line when [param is_new_best].
func show_result(stage: int, waves_survived: int, kills: int, score: int, best_score: int,
		best_stage: int, is_new_best: bool, gold: int) -> void:
	_score_label.text = "%s %d" % [tr("점수"), score]
	_waves_label.text = "%s %d · %s %d" % [tr("스테이지"), stage, tr("웨이브"), waves_survived]
	_kills_label.text = "%s %d" % [tr("처치"), kills]
	_best_label.text = "%s %d · %s %d" % [tr("최고"), best_score, tr("스테이지"), best_stage]
	_gold_label.text = "%s +%d" % [tr("번 골드"), gold]
	_new_best_label.visible = is_new_best
	_wait_left = input_delay
	_set_buttons_enabled(_wait_left <= 0.0)
	visible = true


func _process(delta: float) -> void:
	if not visible or _wait_left <= 0.0:
		return
	_wait_left -= delta
	if _wait_left <= 0.0:
		_set_buttons_enabled(true)


func _set_buttons_enabled(enabled: bool) -> void:
	_retry_button.disabled = not enabled
	_armory_button.disabled = not enabled
