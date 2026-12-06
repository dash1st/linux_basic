class_name ConstellationScreen
extends CanvasLayer
## Between-wave tree screen (design/combat-v5-constellation.md §5), replacing the old
## TECH screen: the constellation map (drag to pan, wheel or pinch or the +/− buttons
## to zoom), the TP counter, a TP → gold button, an info panel for the tapped star
## with "찍기" (buy) and 완료 / 건너뛰기. Display only: it reads the injected
## Constellation and asks Main to buy through buy_requested; Main buys, rebuilds the
## RunStats and calls refresh(). Taps are ignored for a short delay after it opens.

## The player asked to buy [param node] (Main checks and buys).
signal buy_requested(node: ConstellationNodeData)
## The player asked to trade one TP for gold.
signal exchange_requested
## The player closed the screen (unspent TP carry over).
signal closed

const GOLD := Color(1.0, 0.84, 0.43)
const OUTLINE := Color(0.1, 0.11, 0.17)
const LOCKED_MODULATE := Color(0.55, 0.55, 0.55)
## Kind line in the info panel.
const KIND_NAMES: Dictionary[ConstellationNodeData.Kind, String] = {
	ConstellationNodeData.Kind.START: "시작점",
	ConstellationNodeData.Kind.SMALL: "작은 별",
	ConstellationNodeData.Kind.NOTABLE: "핵심 별",
	ConstellationNodeData.Kind.KEYSTONE: "키스톤",
}

var _tree: Constellation
var _selected: ConstellationNodeData
var _bought_this_visit: bool = false
var _lock_left: float = 0.0
var _gold_rate: int = 0
var _map := ConstellationMap.new()
var _tp_label := Label.new()
var _exchange_button := Button.new()
var _info_name := Label.new()
var _info_kind := Label.new()
var _info_description := Label.new()
var _buy_button := Button.new()
var _done_button := Button.new()
var _zoom_buttons: Array[Button] = []


func _ready() -> void:
	layer = 9
	visible = false
	set_process(false)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.11, 0.17, 1.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_label(Label.new(), "성좌", Rect2(20, 14, 680, 64), 48, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_tp_label, "", Rect2(20, 86, 400, 54), 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_button(_exchange_button, Rect2(440, 86, 260, 54), 22)
	_exchange_button.pressed.connect(_on_exchange_pressed)
	_map.position = Vector2(10, 150)
	_map.size = Vector2(700, 790)
	_map.node_tapped.connect(_on_node_tapped)
	add_child(_map)
	var zooms: Array = [["+", 1.25], ["−", 0.8], ["전체", 0.0]]
	for i: int in zooms.size():
		var zoom_button := Button.new()
		_button(zoom_button, Rect2(612, 160 + i * 62, 88, 54), 26 if i < 2 else 20)
		zoom_button.text = zooms[i][0]
		zoom_button.pressed.connect(_on_zoom_pressed.bind(zooms[i][1]))
		_zoom_buttons.append(zoom_button)
	_label(_info_name, "", Rect2(20, 948, 680, 46), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_info_kind, "", Rect2(20, 994, 680, 32), 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_info_description, "", Rect2(20, 1028, 680, 84), 22, Color(0.9, 0.9, 0.94),
		HORIZONTAL_ALIGNMENT_LEFT)
	_info_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(_buy_button, Rect2(20, 1124, 330, 84), 32)
	_buy_button.text = "찍기"
	_buy_button.pressed.connect(_on_buy_pressed)
	_button(_done_button, Rect2(370, 1124, 330, 84), 30)
	_done_button.pressed.connect(_on_done_pressed)


## Injects the config and the run's [param tree]. Call once, after _ready.
func setup(config: GameConfig, tree: Constellation) -> void:
	_tree = tree
	_gold_rate = config.tp_gold_rate
	_map.set_nodes(tree.get_nodes())


## The map control (capture checks).
func get_map() -> ConstellationMap:
	return _map


## Opens the screen on the owned path with nothing selected; taps count after
## [param input_delay] s.
func open(input_delay: float) -> void:
	_selected = null
	_bought_this_visit = false
	_lock_left = input_delay
	_set_locked(true)
	set_process(true)
	visible = true
	_center_on_owned()
	refresh()


## Redraws the map, the TP counter and the info panel from the tree.
func refresh() -> void:
	_tp_label.text = "TP %d" % _tree.points
	var owned: Dictionary[StringName, bool] = {}
	for node: ConstellationNodeData in _tree.owned():
		owned[node.id] = true
	var buyable: Dictionary[StringName, bool] = {}
	for node: ConstellationNodeData in _tree.get_nodes():
		if _tree.can_buy(node):
			buyable[node.id] = true
	_map.owned_ids = owned
	_map.buyable_ids = buyable
	_map.selected_id = _selected.id if _selected != null else &""
	_map.queue_redraw()
	_exchange_button.text = "1 TP → %d 골드" % _gold_rate
	_exchange_button.disabled = _lock_left > 0.0 or _tree.points <= 0
	_done_button.text = "완료" if _bought_this_visit else "건너뛰기"
	if _selected == null:
		_info_name.text = "별을 탭하세요"
		_info_kind.text = "밝게 깜빡이는 별을 찍을 수 있어요"
		_info_description.text = "끌어서 이동, 휠·두 손가락·+/− 로 확대. 남은 TP는 다음 웨이브로 넘어갑니다."
		_buy_button.visible = false
		return
	_info_name.text = _selected.display_name
	var state: String
	if _tree.is_owned(_selected):
		state = "보유"
	elif not _tree.is_reachable(_selected):
		state = "연결된 별이 없음"
	elif _tree.points < _selected.cost:
		state = "TP 부족"
	else:
		state = "찍을 수 있음"
	var cost_text: String = "" if _selected.kind == ConstellationNodeData.Kind.START \
		else "  ·  %d TP" % _selected.cost
	_info_kind.text = "%s%s  ·  %s" % [KIND_NAMES[_selected.kind], cost_text, state]
	_info_description.text = _selected.description
	var can_buy: bool = _tree.can_buy(_selected)
	_buy_button.visible = not _tree.is_owned(_selected)
	_buy_button.disabled = _lock_left > 0.0 or not can_buy
	_buy_button.modulate = Color.WHITE if can_buy else LOCKED_MODULATE


func _process(delta: float) -> void:
	_lock_left -= delta
	if _lock_left <= 0.0:
		_set_locked(false)
		set_process(false)
		refresh()


func _set_locked(locked: bool) -> void:
	_map.interactive = not locked
	_done_button.disabled = locked
	_exchange_button.disabled = locked or (_tree != null and _tree.points <= 0)
	_buy_button.disabled = locked


## Centres the view on the middle of the owned stars, zoomed in enough to read names.
func _center_on_owned() -> void:
	var sum := Vector2.ZERO
	var owned: Array[ConstellationNodeData] = _tree.owned()
	for node: ConstellationNodeData in owned:
		sum += node.position
	var middle: Vector2 = sum / owned.size() if not owned.is_empty() else Vector2.ZERO
	_map.look_at_point(middle.lerp(Vector2.ZERO, 0.25), 0.62)


func _on_node_tapped(node: ConstellationNodeData) -> void:
	if _lock_left > 0.0:
		return
	_selected = node
	refresh()


func _on_zoom_pressed(factor: float) -> void:
	if factor <= 0.0:
		_map.fit()
	else:
		_map.zoom_by(factor)


func _on_buy_pressed() -> void:
	if _selected == null or not _tree.can_buy(_selected):
		return
	_bought_this_visit = true
	buy_requested.emit(_selected)


func _on_exchange_pressed() -> void:
	if _lock_left > 0.0 or _tree.points <= 0:
		return
	exchange_requested.emit()


func _on_done_pressed() -> void:
	_set_locked(true)
	set_process(false)
	visible = false
	closed.emit()


func _label(label: Label, text: String, rect: Rect2, font_size: int, color: Color,
		align: HorizontalAlignment) -> void:
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", OUTLINE)
	label.add_theme_constant_override(&"outline_size", maxi(font_size / 4, 2))
	add_child(label)


func _button(button: Button, rect: Rect2, font_size: int) -> void:
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override(&"font_size", font_size)
	button.add_theme_color_override(&"font_outline_color", OUTLINE)
	button.add_theme_constant_override(&"outline_size", 6)
	add_child(button)
