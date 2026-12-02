class_name ArmoryScreen
extends Control
## The armory, the game's entry screen: title, banked gold, the permanent upgrades
## (icon, name, effect, Lv a/b, next price or MAX; tap a row to buy a level), the
## one-time unlocks (tap a locked tile to buy it), the active-skill loadout (tap a
## tile to pick or drop it; locked skills are dimmed) and START. Display and input
## only: it reads MetaProgress and emits buy_requested / skill_toggled /
## start_requested; the App applies them and calls refresh().
## Rows and tiles are rebuilt from the data on every refresh().
## Implements: design/combat-v2.md §7, story-016-gold-armory.

## A row or unlock tile was tapped (the App buys it when affordable).
signal buy_requested(item: ArmoryItemData)
## A skill tile was tapped (the App picks or drops it).
signal skill_toggled(skill: ActiveSkillData)
## START was tapped with a complete loadout.
signal start_requested

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/panel.png")
const COIN_TEXTURE: Texture2D = preload("res://assets/sprites/coin.png")
const LOCK_TEXTURE: Texture2D = preload("res://assets/sprites/badge_lock.png")
const CHECK_TEXTURE: Texture2D = preload("res://assets/sprites/badge_check.png")
## Screen pixels per art pixel of the wooden panels.
const PIXEL_SCALE := 4.0
## Upgrade rows: size and vertical gap (px).
const ROW_SIZE := Vector2(680.0, 88.0)
const ROW_GAP := 8.0
## Unlock tiles: size, gap and tiles per line.
const TILE_SIZE := Vector2(220.0, 120.0)
const TILE_GAP := 10.0
const TILES_PER_LINE := 3
## Skill tiles: size and horizontal gap; width of the gold frame around a picked one.
const SKILL_TILE_SIZE := Vector2(164.0, 130.0)
const SKILL_TILE_GAP := 8.0
const SELECT_FRAME := 4.0
## Badge (lock / check) side in px.
const BADGE_SIZE := 28.0
## Alpha of what cannot be used now (locked skill, unaffordable price, START without a loadout).
const DIM_ALPHA := 0.45
## Palette colours (tools/sprites/make_sprites.py).
const YELLOW := Color(1.0, 0.84, 0.43)
const WHITE := Color(0.96, 0.96, 0.96)
const GREY := Color(0.6, 0.6, 0.66)
const OUTLINE := Color(0.1, 0.11, 0.17)
const SELECT_COLOR := Color8(255, 214, 110)

var _meta: MetaProgress

@onready var _gold_label: Label = $GoldLabel
@onready var _upgrades: Control = $Upgrades
@onready var _unlocks: Control = $Unlocks
@onready var _skills: Control = $Skills
@onready var _skills_title: Label = $SkillsTitle
@onready var _start_button: Button = $StartButton


func _ready() -> void:
	_start_button.pressed.connect(_on_start_pressed)
	if _meta != null:
		refresh()


## Shows [param meta] (read only). Call before or after entering the tree.
func setup(meta: MetaProgress) -> void:
	_meta = meta
	if is_node_ready():
		refresh()


## Redraws gold, rows, tiles and START from the progress.
func refresh() -> void:
	_gold_label.text = str(_meta.total_gold)
	for container: Control in [_upgrades, _unlocks, _skills]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	var upgrade_index: int = 0
	var unlock_index: int = 0
	for item: ArmoryItemData in _meta.get_items():
		if item.is_unlock():
			_add_unlock_tile(item, unlock_index)
			unlock_index += 1
		else:
			_add_upgrade_row(item, upgrade_index)
			upgrade_index += 1
	var skills: Array[ActiveSkillData] = _meta.get_skills()
	for i: int in skills.size():
		_add_skill_tile(skills[i], i)
	_skills_title.text = "%s %d/%d" % [tr("스킬"), _meta.loadout().size(), _meta.loadout_size]
	var ready_to_start: bool = _meta.is_loadout_ready()
	_start_button.disabled = not ready_to_start
	_start_button.modulate.a = 1.0 if ready_to_start else DIM_ALPHA


func _add_upgrade_row(item: ArmoryItemData, index: int) -> void:
	var row: Button = _add_tile(_upgrades, Rect2(Vector2(0.0, index * (ROW_SIZE.y + ROW_GAP)), ROW_SIZE))
	_add_texture(row, item.icon, Rect2(16.0, 12.0, 64.0, 64.0))
	_add_label(row, tr(item.display_name), Rect2(96.0, 4.0, 300.0, 42.0), 36, YELLOW)
	_add_label(row, "%s  Lv %d/%d" % [tr(item.description), _meta.level_of(item), item.max_level()],
		Rect2(96.0, 44.0, 400.0, 36.0), 24, WHITE)
	if _meta.is_maxed(item):
		_add_label(row, tr("최대"), Rect2(500.0, 0.0, 164.0, ROW_SIZE.y), 36, YELLOW,
			HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_add_price(row, _meta.next_cost(item), Rect2(512.0, 24.0, 40.0, 40.0), 36)
	row.disabled = not _meta.can_buy(item)
	row.pressed.connect(buy_requested.emit.bind(item))


func _add_unlock_tile(item: ArmoryItemData, index: int) -> void:
	var cell := Vector2(index % TILES_PER_LINE, index / TILES_PER_LINE)
	var tile: Button = _add_tile(_unlocks, Rect2(cell * (TILE_SIZE + Vector2(TILE_GAP, TILE_GAP)), TILE_SIZE))
	var owned: bool = _meta.is_maxed(item)
	_add_texture(tile, item.icon, Rect2((TILE_SIZE.x - 56.0) * 0.5, 8.0, 56.0, 56.0))
	_add_texture(tile, CHECK_TEXTURE if owned else LOCK_TEXTURE,
		Rect2(TILE_SIZE.x * 0.5 + 18.0, 4.0, BADGE_SIZE, BADGE_SIZE))
	_add_label(tile, tr(item.display_name), Rect2(0.0, 62.0, TILE_SIZE.x, 28.0), 24,
		YELLOW if owned else WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if owned:
		_add_label(tile, tr("보유"), Rect2(0.0, 88.0, TILE_SIZE.x, 28.0), 24, GREY,
			HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_add_price(tile, _meta.next_cost(item), Rect2(64.0, 90.0, 24.0, 24.0), 24)
	tile.disabled = not _meta.can_buy(item)
	tile.pressed.connect(buy_requested.emit.bind(item))


func _add_skill_tile(skill: ActiveSkillData, index: int) -> void:
	var origin := Vector2(index * (SKILL_TILE_SIZE.x + SKILL_TILE_GAP), 0.0)
	var picked: bool = _meta.is_in_loadout(skill)
	var unlocked: bool = _meta.is_unlocked(skill.id)
	if picked:
		var frame := ColorRect.new()
		frame.color = SELECT_COLOR
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.position = origin - Vector2(SELECT_FRAME, SELECT_FRAME)
		frame.size = SKILL_TILE_SIZE + Vector2(SELECT_FRAME, SELECT_FRAME) * 2.0
		_skills.add_child(frame)
	var tile: Button = _add_tile(_skills, Rect2(origin, SKILL_TILE_SIZE))
	_add_texture(tile, skill.icon, Rect2((SKILL_TILE_SIZE.x - 64.0) * 0.5, 14.0, 64.0, 64.0))
	_add_label(tile, tr(skill.display_name), Rect2(0.0, 84.0, SKILL_TILE_SIZE.x, 32.0), 24,
		YELLOW if picked else WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if picked or not unlocked:
		_add_texture(tile, CHECK_TEXTURE if picked else LOCK_TEXTURE,
			Rect2(SKILL_TILE_SIZE.x - BADGE_SIZE - 10.0, 8.0, BADGE_SIZE, BADGE_SIZE))
	if not unlocked:
		tile.disabled = true
		tile.modulate.a = DIM_ALPHA
	tile.pressed.connect(skill_toggled.emit.bind(skill))


## A flat button at [param rect] in [param container] with a wooden panel behind its content.
func _add_tile(container: Control, rect: Rect2) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.position = rect.position
	button.size = rect.size
	var panel := NinePatchRect.new()
	panel.texture = PANEL_TEXTURE
	panel.patch_margin_left = 3
	panel.patch_margin_top = 3
	panel.patch_margin_right = 3
	panel.patch_margin_bottom = 3
	panel.size = rect.size / PIXEL_SCALE
	panel.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(panel)
	container.add_child(button)
	return button


## A coin icon at [param icon_rect] followed by [param cost], dimmed when unaffordable.
func _add_price(parent: Control, cost: int, icon_rect: Rect2, font_size: int) -> void:
	var affordable: bool = _meta.total_gold >= cost
	var icon: TextureRect = _add_texture(parent, COIN_TEXTURE, icon_rect)
	var label: Label = _add_label(parent, str(cost),
		Rect2(icon_rect.end.x + 6.0, icon_rect.position.y - 8.0, 110.0, icon_rect.size.y + 16.0),
		font_size, WHITE if affordable else GREY)
	if not affordable:
		icon.modulate.a = DIM_ALPHA
		label.modulate.a = DIM_ALPHA


func _add_texture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.position = rect.position
	view.size = rect.size
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
	return view


func _add_label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", OUTLINE)
	label.add_theme_constant_override(&"outline_size", maxi(font_size / 4, 1))
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label


func _on_start_pressed() -> void:
	if _meta != null and _meta.is_loadout_ready():
		start_requested.emit()
