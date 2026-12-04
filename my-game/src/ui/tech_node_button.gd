class_name TechNodeButton
extends Button
## One tappable node of the TECH screen: wooden pixel panel tinted by its state,
## icon, state badge (lock / plus / check / cross), name and level-or-cost line,
## and a white frame while selected. Display only; TechScreen listens to pressed.
## Implements: story-012-cannon-tech-tree (tree node UI; design/combat-v2.md §4).

const BADGE_LOCK: Texture2D = preload("res://assets/sprites/badge_lock.png")
const BADGE_PLUS: Texture2D = preload("res://assets/sprites/badge_plus.png")
const BADGE_CHECK: Texture2D = preload("res://assets/sprites/badge_check.png")
const BADGE_CROSS: Texture2D = preload("res://assets/sprites/badge_cross.png")
## Panel tint per TechTree.State.
const PANEL_TINTS: Dictionary[TechTree.State, Color] = {
	TechTree.State.LOCKED: Color(0.42, 0.42, 0.5, 1.0),
	TechTree.State.AVAILABLE: Color(1.0, 1.0, 1.0, 1.0),
	TechTree.State.OWNED: Color(0.62, 1.0, 0.62, 1.0),
	TechTree.State.MAXED: Color(1.0, 0.86, 0.4, 1.0),
	TechTree.State.BRANCH_LOCKED: Color(0.22, 0.22, 0.28, 1.0),
}
## Icon tint per TechTree.State (dimmed while it cannot be bought).
const ICON_TINTS: Dictionary[TechTree.State, Color] = {
	TechTree.State.LOCKED: Color(0.55, 0.55, 0.6, 1.0),
	TechTree.State.AVAILABLE: Color(1.0, 1.0, 1.0, 1.0),
	TechTree.State.OWNED: Color(1.0, 1.0, 1.0, 1.0),
	TechTree.State.MAXED: Color(1.0, 1.0, 1.0, 1.0),
	TechTree.State.BRANCH_LOCKED: Color(0.3, 0.3, 0.34, 1.0),
}
const TEXT_COLOR := Color(0.96, 0.96, 0.96, 1.0)
const DIM_TEXT_COLOR := Color(0.6, 0.6, 0.66, 1.0)
const GOLD_TEXT_COLOR := Color(1.0, 0.84, 0.43, 1.0)
const SHORT_TEXT_COLOR := Color(1.0, 0.45, 0.45, 1.0)

@onready var _panel: NinePatchRect = $Panel
@onready var _icon: TextureRect = $Icon
@onready var _badge: TextureRect = $Badge
@onready var _name_label: Label = $NameLabel
@onready var _info_label: Label = $InfoLabel
@onready var _selection: ReferenceRect = $Selection


## Shows [param node] in [param state] at [param level]; [param affordable] is
## whether the TP cover its cost, [param selected] draws the selection frame,
## [param rank] is its endless rank and [param cost] the TP its next purchase
## costs (node.cost while levelling, the rank cost once maxed; -1 = node.cost).
## Call after the button is in the tree.
func show_node(node: TechNodeData, state: TechTree.State, level: int, affordable: bool,
		selected: bool, rank: int = 0, cost: int = -1) -> void:
	_icon.texture = node.icon
	_name_label.text = node.display_name
	_panel.modulate = PANEL_TINTS[state]
	_icon.modulate = ICON_TINTS[state]
	_selection.visible = selected
	var buyable: bool = state == TechTree.State.AVAILABLE or state == TechTree.State.OWNED
	var cost_text: String = "%d %s" % [node.cost if cost < 0 else cost, tr("TP")]
	match state:
		TechTree.State.MAXED:
			# Maxed nodes sell endless ranks (story-018-endless-tech).
			_badge.texture = BADGE_PLUS if affordable else BADGE_CHECK
			_info_label.text = "∞%d  %s" % [rank, cost_text]
		TechTree.State.LOCKED:
			_badge.texture = BADGE_LOCK
			_info_label.text = cost_text
		TechTree.State.BRANCH_LOCKED:
			_badge.texture = BADGE_CROSS
			_info_label.text = tr("잠김")
		_:
			_badge.texture = BADGE_PLUS if affordable else (BADGE_CHECK if level > 0 else null)
			_info_label.text = cost_text
	if node.max_level > 1 and state != TechTree.State.MAXED:
		_info_label.text = "%s %d/%d  %s" % [tr("Lv"), level, node.max_level, cost_text]
	var info_color: Color = TEXT_COLOR
	if state == TechTree.State.MAXED:
		info_color = GOLD_TEXT_COLOR
	elif buyable and not affordable:
		info_color = SHORT_TEXT_COLOR
	elif not buyable:
		info_color = DIM_TEXT_COLOR
	_info_label.add_theme_color_override(&"font_color", info_color)
	_name_label.add_theme_color_override(&"font_color",
		DIM_TEXT_COLOR if state == TechTree.State.BRANCH_LOCKED else GOLD_TEXT_COLOR)
