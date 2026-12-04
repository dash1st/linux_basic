class_name TechScreen
extends CanvasLayer
## Between-wave TECH screen (opens after the card pick while TP > 0): a portrait
## pixel tree with the CORE column and the FIRE / FROST / SHOCK / HEAVY columns
## (tier 1, tier-2 A "or" B, tier 3) joined by rail lines, a TP counter, an info
## panel for the tapped node with a BUY button, and SKIP / DONE. Display only:
## it reads the injected TechTree and asks Main to buy through buy_requested;
## Main buys, rebuilds the RunStats and calls refresh(). Taps are ignored for a
## short delay after it opens (the release that picked the card cannot buy).
## Maxed nodes show and sell their endless ranks, and a TP → gold button trades
## one TP for GameConfig.tp_gold_rate gold per tap (exchange_requested).
## Implements: story-012-cannon-tech-tree (TECH screen; design/combat-v2.md §4),
## story-018-endless-tech (design/combat-v3.md §1).

## The player asked to buy one level of [param node] (Main checks and buys).
signal buy_requested(node: TechNodeData)
## The player asked to trade one TP for gold (Main spends it and adds the gold).
signal exchange_requested
## The player closed the screen (unspent TP carry over).
signal closed

const NODE_SCENE: PackedScene = preload("res://src/ui/tech_node_button.tscn")
## Column header per branch (English; story 017 switches to Korean).
const BRANCH_TITLES: Dictionary[TechNodeData.Branch, String] = {
	TechNodeData.Branch.CORE: "기본",
	TechNodeData.Branch.FIRE: "화염",
	TechNodeData.Branch.FROST: "냉기",
	TechNodeData.Branch.SHOCK: "전격",
	TechNodeData.Branch.HEAVY: "중포",
}
## Column header colour per branch (element colours; CORE in gold).
const BRANCH_COLORS: Dictionary[TechNodeData.Branch, Color] = {
	TechNodeData.Branch.CORE: Color(1.0, 0.84, 0.43, 1.0),
	TechNodeData.Branch.FIRE: Color8(240, 124, 44),
	TechNodeData.Branch.FROST: Color8(160, 230, 255),
	TechNodeData.Branch.SHOCK: Color8(255, 214, 110),
	TechNodeData.Branch.HEAVY: Color8(160, 172, 190),
}
## Rail colours: owned path, open (buyable) path, closed path, path excluded this run.
const LINE_OWNED := Color(1.0, 0.84, 0.43, 1.0)
const LINE_OPEN := Color(0.96, 0.96, 0.96, 0.85)
const LINE_CLOSED := Color(0.45, 0.47, 0.56, 0.85)
const LINE_EXCLUDED := Color(0.25, 0.26, 0.32, 0.85)
const OUTLINE_COLOR := Color(0.1, 0.11, 0.17, 1.0)
const LOCKED_MODULATE := Color(0.55, 0.55, 0.55, 1.0)

## Top-left of the first column, first row (screen px).
@export var tree_origin: Vector2 = Vector2(10.0, 236.0)
## Horizontal distance between columns and vertical distance between rows (px).
@export var cell_pitch: Vector2 = Vector2(140.0, 146.0)
## Size of a node button (px); it is centred in its column.
@export var node_size: Vector2 = Vector2(112.0, 128.0)
## Distance of the rail lines from the column edge (px).
@export var rail_inset: float = 5.0
## Rail line width (px).
@export var line_width: float = 4.0
## Height of the column header row above the first node row (px).
@export var header_height: float = 36.0

var _tree: TechTree
var _buttons: Dictionary[StringName, TechNodeButton] = {}
var _selected: TechNodeData
var _bought_this_visit: bool = false
var _lock_left: float = 0.0
var _gold_rate: int = 0
var _tree_rank_bonus: float = 0.0
## TP → gold button (built in setup, top right beside the TP counter).
var _exchange_button := Button.new()

@onready var _tree_view: Control = $TreeView
@onready var _tp_label: Label = $TPLabel
@onready var _info_name: Label = $InfoName
@onready var _info_cost: Label = $InfoCost
@onready var _info_description: Label = $InfoDescription
@onready var _buy_button: Button = $BuyButton
@onready var _done_button: Button = $DoneButton
@onready var _done_label: Label = $DoneButton/Label


func _ready() -> void:
	visible = false
	set_process(false)
	_tree_view.draw.connect(_on_tree_view_draw)
	_buy_button.pressed.connect(_on_buy_pressed)
	_done_button.pressed.connect(_on_done_pressed)


## Injects the config and the run's [param tree] and builds one button per node
## plus the column headers. Call once, after the screen is in the tree.
func setup(config: GameConfig, tree: TechTree) -> void:
	_tree = tree
	_gold_rate = config.tp_gold_rate
	_tree_rank_bonus = config.tech_endless_rank_bonus
	_exchange_button.position = Vector2(470.0, 104.0)
	_exchange_button.size = Vector2(230.0, 56.0)
	_exchange_button.add_theme_font_size_override(&"font_size", 22)
	_exchange_button.add_theme_color_override(&"font_outline_color", OUTLINE_COLOR)
	_exchange_button.add_theme_constant_override(&"outline_size", 6)
	_exchange_button.pressed.connect(_on_exchange_pressed)
	add_child(_exchange_button)
	for branch: TechNodeData.Branch in BRANCH_TITLES.keys():
		var header := Label.new()
		header.text = tr(BRANCH_TITLES[branch])
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header.position = tree_origin + Vector2(cell_pitch.x * branch, -header_height)
		header.size = Vector2(cell_pitch.x, header_height)
		header.add_theme_font_size_override(&"font_size", 24)
		header.add_theme_color_override(&"font_color", BRANCH_COLORS[branch])
		header.add_theme_color_override(&"font_outline_color", OUTLINE_COLOR)
		header.add_theme_constant_override(&"outline_size", 8)
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree_view.add_child(header)
		if branch != TechNodeData.Branch.CORE:
			var choice := Label.new()
			choice.text = tr("또는")
			choice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			choice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			choice.position = tree_origin + Vector2(cell_pitch.x * branch, cell_pitch.y * 2 - (cell_pitch.y - node_size.y))
			choice.size = Vector2(cell_pitch.x, cell_pitch.y - node_size.y)
			choice.add_theme_font_size_override(&"font_size", 12)
			choice.add_theme_color_override(&"font_outline_color", OUTLINE_COLOR)
			choice.add_theme_constant_override(&"outline_size", 6)
			choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_tree_view.add_child(choice)
	for node: TechNodeData in tree.get_nodes():
		var button: TechNodeButton = NODE_SCENE.instantiate()
		_tree_view.add_child(button)
		button.position = _node_rect(node).position
		button.pressed.connect(_on_node_pressed.bind(node))
		_buttons[node.id] = button


## Opens the screen with nothing selected; taps count after [param input_delay] s.
func open(input_delay: float) -> void:
	_selected = null
	_bought_this_visit = false
	_lock_left = input_delay
	_set_locked(true)
	set_process(true)
	visible = true
	refresh()


## Redraws every node, the rails, the TP counter and the info panel from the tree.
func refresh() -> void:
	_tp_label.text = "%s %d" % [tr("TP"), _tree.points]
	for node: TechNodeData in _tree.get_nodes():
		_buttons[node.id].show_node(node, _tree.state(node), _tree.level_of(node),
			_tree.points >= _tree.cost_of(node), node == _selected, _tree.rank_of(node),
			_tree.cost_of(node))
	_exchange_button.text = "%s → %d %s" % [tr("1 TP"), _gold_rate, tr("골드")]
	_exchange_button.disabled = _lock_left > 0.0 or _tree.points <= 0
	_done_label.text = tr("완료") if _bought_this_visit else tr("건너뛰기")
	if _selected == null:
		_info_name.text = tr("노드를 탭하세요")
		_info_cost.text = ""
		_info_description.text = tr("TP로 대포를 강화하세요. 남은 TP는 이월됩니다.")
		_buy_button.visible = false
	else:
		var level: int = _tree.level_of(_selected)
		var cost: int = _tree.cost_of(_selected)
		_info_name.text = _selected.display_name
		_info_description.text = _selected.description
		if level >= _selected.max_level:
			var stat: String = tr("공격 속도") if _selected.endless_stat == TechNodeData.EndlessStat.FIRE_RATE \
				else tr("피해")
			_info_cost.text = "%s %d   %d %s" % [tr("∞ 랭크"), _tree.rank_of(_selected), cost, tr("TP")]
			_info_description.text = "%s\n%s" % [_selected.description,
				tr("무한 강화: 랭크당 %s +%d%%") % [stat, roundi(_tree_rank_bonus * 100.0)]]
		else:
			_info_cost.text = "%s %d/%d   %d %s" % [tr("Lv"), level, _selected.max_level, cost, tr("TP")]
		_buy_button.visible = true
		_buy_button.disabled = _lock_left > 0.0 or not _tree.can_buy(_selected)
		_buy_button.modulate = Color.WHITE if _tree.can_buy(_selected) else LOCKED_MODULATE
	_tree_view.queue_redraw()


func _process(delta: float) -> void:
	_lock_left -= delta
	if _lock_left <= 0.0:
		_set_locked(false)
		set_process(false)
		refresh()


func _set_locked(locked: bool) -> void:
	for button: TechNodeButton in _buttons.values():
		button.disabled = locked
	_done_button.disabled = locked
	_exchange_button.disabled = locked or (_tree != null and _tree.points <= 0)
	_buy_button.disabled = locked


## Screen rect of [param node]'s button: core nodes go down the first column by
## order; element nodes go in their branch column at row 0 (tier 1), 1 (tier 2 A),
## 2 (tier 2 B) or 3 (tier 3).
func _node_rect(node: TechNodeData) -> Rect2:
	var row: int = node.order
	if node.branch != TechNodeData.Branch.CORE:
		match node.tier:
			1:
				row = 0
			2:
				row = 2 if node.slot == TechNodeData.Slot.B else 1
			_:
				row = 3
	var cell: Vector2 = tree_origin + Vector2(cell_pitch.x * node.branch, cell_pitch.y * row)
	return Rect2(cell + Vector2((cell_pitch.x - node_size.x) * 0.5, 0.0), node_size)


## Rails of every element branch: tier 1 to both tier-2 options down the left
## rail, both options to tier 3 down the right rail. Each edge is coloured by
## its child node (owned / open / closed / excluded).
func _on_tree_view_draw() -> void:
	var parents: Dictionary[TechNodeData.Branch, Dictionary] = {}
	for node: TechNodeData in _tree.get_nodes():
		if node.branch == TechNodeData.Branch.CORE:
			continue
		if not parents.has(node.branch):
			parents[node.branch] = {}
		parents[node.branch][node.tier * 10 + node.slot] = node
	for branch: TechNodeData.Branch in parents.keys():
		var nodes: Dictionary = parents[branch]
		var tier_one: TechNodeData = nodes.get(10 + TechNodeData.Slot.MAIN)
		var option_a: TechNodeData = nodes.get(20 + TechNodeData.Slot.A)
		var option_b: TechNodeData = nodes.get(20 + TechNodeData.Slot.B)
		var tier_three: TechNodeData = nodes.get(30 + TechNodeData.Slot.MAIN)
		# Draw dim edges first so lit ones stay on top where rails overlap.
		var edges: Array[Array] = [[tier_one, option_a, true], [tier_one, option_b, true],
			[option_a, tier_three, false], [option_b, tier_three, false]]
		edges.sort_custom(func(x: Array, y: Array) -> bool:
			return _edge_rank(x[1]) < _edge_rank(y[1]))
		for edge: Array in edges:
			_draw_edge(edge[0], edge[1], edge[2])


## Draw order of an edge into [param child]: higher ranks are drawn later (on top).
func _edge_rank(child: TechNodeData) -> int:
	if child == null:
		return 0
	if _tree.level_of(child) > 0:
		return 3
	match _tree.state(child):
		TechTree.State.AVAILABLE:
			return 2
		TechTree.State.LOCKED:
			return 1
	return 0


## One rail edge from [param parent] to [param child] along the left
## ([param left_rail]) or right rail of their column.
func _draw_edge(parent: TechNodeData, child: TechNodeData, left_rail: bool) -> void:
	if parent == null or child == null:
		return
	var from: Rect2 = _node_rect(parent)
	var to: Rect2 = _node_rect(child)
	var column_left: float = from.position.x - (cell_pitch.x - node_size.x) * 0.5
	var rail_x: float = column_left + rail_inset if left_rail else column_left + cell_pitch.x - rail_inset
	var edge_x: float = from.position.x if left_rail else from.end.x
	var color: Color = LINE_EXCLUDED
	match _edge_rank(child):
		3:
			color = LINE_OWNED
		2:
			color = LINE_OPEN
		1:
			color = LINE_CLOSED
	var points := PackedVector2Array([
		Vector2(edge_x, from.get_center().y), Vector2(rail_x, from.get_center().y),
		Vector2(rail_x, to.get_center().y), Vector2(edge_x, to.get_center().y)])
	_tree_view.draw_polyline(points, color, line_width)


func _on_node_pressed(node: TechNodeData) -> void:
	_selected = node
	refresh()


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
