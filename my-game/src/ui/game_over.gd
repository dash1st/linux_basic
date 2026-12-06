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
## story-025-flow-polish (result: stage, waves, kills, gold earned, best; design/combat-v3.md §8),
## design/combat-v5-constellation.md §4 (the run's constellation map above the panel, its
## keystones, and the build code with a copy button below it).

## RETRY was tapped.
signal retry_pressed
## ARMORY was tapped.
signal armory_pressed

## Seconds after show_result before the buttons take taps (GameConfig.game_over_restart_delay).
var input_delay: float = 0.0

var _wait_left: float = 0.0
var _map := ConstellationMap.new()
var _build_label := Label.new()
var _code_label := Label.new()
var _copy_button := Button.new()
var _code: String = ""

@onready var _score_label: Label = $ScoreLabel
@onready var _waves_label: Label = $WavesLabel
@onready var _kills_label: Label = $KillsLabel
@onready var _best_label: Label = $BestLabel
@onready var _new_best_label: Label = $NewBestLabel
@onready var _gold_label: Label = $GoldLabel
@onready var _retry_button: Button = $RetryButton
@onready var _armory_button: Button = $ArmoryButton


func _ready() -> void:
	UiKit.densify_tree(self)
	visible = false
	_retry_button.pressed.connect(retry_pressed.emit)
	_armory_button.pressed.connect(armory_pressed.emit)
	_map.interactive = false
	_map.position = Vector2(20, 116)
	_map.size = Vector2(680, 216)
	add_child(_map)
	_style_label(_build_label, Rect2(20, 332, 680, 40), 22, Color(1.0, 0.84, 0.43))
	_style_label(_code_label, Rect2(20, 900, 470, 64), 22, Color.WHITE)
	_code_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy_button.position = Vector2(500, 902)
	_copy_button.size = Vector2(200, 60)
	_copy_button.add_theme_font_size_override(&"font_size", 24)
	_copy_button.pressed.connect(_on_copy_pressed)
	add_child(_copy_button)


## Shows this run's skill tree: [param nodes] with [param node_ranks] lit (rank per
## owned id), a line with [param main_name], the TP spent and the ultimate, and the
## build [param code].
func show_build(nodes: Array[ConstellationNodeData], node_ranks: Dictionary[StringName, int],
		main_name: String, keystone_names: PackedStringArray, code: String) -> void:
	var owned: Dictionary[StringName, bool] = {}
	var spent: int = 0
	for node: ConstellationNodeData in nodes:
		if node_ranks.has(node.id):
			owned[node.id] = true
			if node.kind != ConstellationNodeData.Kind.START:
				spent += node.cost * node_ranks[node.id]
	_map.set_nodes(nodes)
	_map.owned_ids = owned
	_map.ranks = node_ranks
	_map.fit()
	var keys: String = ", ".join(keystone_names) if not keystone_names.is_empty() else "없음"
	_build_label.text = "%s · %d포인트 · 궁극: %s" % [main_name, spent, keys]
	_code = code
	_code_label.text = "빌드 코드  " + "%s" % code
	_copy_button.text = "복사"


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


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(_code)
	_copy_button.text = "복사됨"


func _style_label(label: Label, rect: Rect2, font_size: int, color: Color) -> void:
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.1, 0.11, 0.17))
	label.add_theme_constant_override(&"outline_size", maxi(font_size / 4, 2))
	add_child(label)
