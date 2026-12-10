class_name ConstellationScreen
extends CanvasLayer
## Between-wave skill-tree screen (design/combat-v6-skill-trees.md §2; v5 showed the
## constellation): the picked main's tree map (drag to pan, wheel or pinch or the +/− buttons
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
## Painting behind the tree.
const BACKGROUND: Texture2D = preload("res://assets/sprites/gemini/bg_meadow.png")
## Kind line in the info panel.
const KIND_NAMES: Dictionary[ConstellationNodeData.Kind, String] = {
	ConstellationNodeData.Kind.START: "시작 스킬",
	ConstellationNodeData.Kind.SMALL: "스킬",
	ConstellationNodeData.Kind.NOTABLE: "강화·변형",
	ConstellationNodeData.Kind.KEYSTONE: "궁극 (하나만)",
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
var _title := Label.new()
## Opened from the service screen: the close button says 닫기.
var _from_service: bool = false


func _ready() -> void:
	layer = 9
	visible = false
	set_process(false)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.11, 0.17, 1.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_label(_title, "스킬 트리", Rect2(20, 14, 680, 64), 44, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_tp_label, "", Rect2(20, 86, 400, 54), 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_button(_exchange_button, Rect2(440, 86, 260, 54), 22)
	_exchange_button.pressed.connect(_on_exchange_pressed)
	_map.position = Vector2(10, 150)
	_map.size = Vector2(700, 790)
	_map.node_tapped.connect(_on_node_tapped)
	_map.background = BACKGROUND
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
	_map.tier_points = tree.tier_points
	var start: ConstellationNodeData = tree.start_node()
	_title.text = "%s 스킬 트리" % start.display_name if start != null else "스킬 트리"


## The map control (capture checks).
func get_map() -> ConstellationMap:
	return _map


## Opens the screen on the owned path with nothing selected; taps count after
## [param input_delay] s.
func open(input_delay: float, from_service: bool = false) -> void:
	_from_service = from_service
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
	var ranks: Dictionary[StringName, int] = _tree.ranks()
	for id: StringName in ranks:
		owned[id] = true
	_map.ranks = ranks
	_map.spent = _tree.spent()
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
	if _from_service:
		_done_button.text = "닫기"
	else:
		_done_button.text = "완료" if _bought_this_visit else "건너뛰기"
	if _selected == null:
		_info_name.text = "스킬을 탭하세요"
		_info_kind.text = "트리에 찍은 포인트 %d  ·  밝게 깜빡이는 스킬을 찍을 수 있어요" % _tree.spent()
		_info_description.text = "포인트를 더 찍을수록 아래 단이 열려요. 변형과 궁극은 하나만 고를 수 있어요. 남은 TP는 다음 웨이브로 넘어갑니다."
		_buy_button.visible = false
		return
	_info_name.text = _selected.display_name
	var rank: int = _tree.rank_of(_selected)
	var reason: String = _tree.lock_reason(_selected)
	var state: String = "찍을 수 있음" if reason == "" else reason
	var cost_text: String = "" if _selected.kind == ConstellationNodeData.Kind.START \
		else "  ·  %d TP" % _selected.cost
	var rank_text: String = "  ·  랭크 %d/%d" % [rank, _selected.max_rank] if _selected.max_rank > 1 else ""
	_info_kind.text = "%s%s%s  ·  %s" % [KIND_NAMES[_selected.kind], cost_text, rank_text, state]
	_info_description.text = _selected.description
	var can_buy: bool = reason == ""
	_buy_button.text = "찍기" if rank == 0 else "랭크 올리기"
	_buy_button.visible = rank < _selected.max_rank and _selected.kind != ConstellationNodeData.Kind.START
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


## Centres the view on the deepest open tier, zoomed in enough to read names.
func _center_on_owned() -> void:
	var deepest: float = -INF
	for node: ConstellationNodeData in _tree.get_nodes():
		if node.kind != ConstellationNodeData.Kind.START and _tree.is_tier_open(node.tier):
			deepest = maxf(deepest, node.position.y)
	var y: float = deepest - 200.0 if deepest > -INF else 0.0
	_map.look_at_point(Vector2(0.0, maxf(y, 60.0)), 0.72)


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
