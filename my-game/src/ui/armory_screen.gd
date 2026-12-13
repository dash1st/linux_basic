class_name ArmoryScreen
extends Control
## The armory, the game's entry screen: title, banked gold, the permanent upgrades
## (icon, name, effect, Lv a/b, next price or MAX; tap a row to buy a level), the
## one-time unlocks (tap a locked tile to buy it), the active-skill loadout (tap a
## tile to pick or drop it; locked skills are dimmed) and START. Display and input
## only: it reads MetaProgress and emits buy_requested / skill_toggled /
## start_requested; the App applies them and calls refresh().
## Rows and tiles are rebuilt from the data on every refresh().
## Implements: design/combat-v2.md §7, story-016-gold-armory; story-024-heroes;
## story-027-hero-energy (design/combat-v4.md §1: a hero not alive can always be hired
## again); design/combat-v4.md §5: pages 무기고 / 영웅 / 상점, the 영웅 page lists every
## hero with portrait, energy bar and "고용 <price>" or its energy.
## design/combat-v5-constellation.md §1: START opens the main-weapon pick (four cards;
## a locked one shows its price and buys it on tap), then 출발 starts the run.

## A row, unlock tile or hero card was tapped (the App buys it when affordable).
signal buy_requested(item: ArmoryItemData)
## A skill tile was tapped (the App picks or drops it).
signal skill_toggled(skill: ActiveSkillData)
## 출발 was tapped on the weapon pick with a complete loadout.
signal start_requested
## A main weapon card was tapped (unlocked: the App picks it; locked: buy_requested instead).
signal main_selected(main: MainWeaponData)
## A shop item's buy button was tapped (the App buys it when allowed; story-029-shop-items).
signal item_buy_requested(item: ItemData)

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/panel.svg")
const COIN_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/coin.svg")
const LOCK_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/badge_lock.svg")
const CHECK_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/badge_check.svg")
## Screen pixels per art pixel of the wooden panels.
const PIXEL_SCALE := 4.0
## Shop tab toggle (right of the gold) and the area of the shop rows.
const TAB_RECT := Rect2(548.0, 110.0, 152.0, 56.0)
const SHOP_RECT := Rect2(20.0, 212.0, 680.0, 780.0)
## Upgrade rows: size and vertical gap (px).
const ROW_SIZE := Vector2(680.0, 88.0)
const ROW_GAP := 8.0
## Height of a 영웅 page row (seven fit in SHOP_RECT).
const HERO_ROW_HEIGHT := 100.0
## Unlock tiles: size, gap and tiles per line.
const TILE_SIZE := Vector2(128.0, 120.0)
const TILE_GAP := 10.0
const TILES_PER_LINE := 5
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
## Hero card energy bar (palette colours of the field bar).
const HERO_BAR_BACK := Color8(26, 28, 44)
const HERO_BAR_FILL := Color8(130, 190, 80)
const HERO_BAR_LOW := Color8(240, 124, 44)
const HERO_BAR_LOW_SHARE := 0.35
## Weapon pick: card size and gap (2 x 2 grid), top of the grid.
const MAIN_CARD_SIZE := Vector2(330.0, 330.0)
const MAIN_CARD_GAP := 20.0
const MAIN_GRID_TOP := 230.0
const MAIN_DIM := Color(0.04, 0.04, 0.07, 0.96)

var _meta: MetaProgress
## Pages: the armory sections, the heroes or the shop (design/combat-v4.md §3, §5).
enum Page { ARMORY, HEROES, SHOP }
var _page: Page = Page.ARMORY
var _shop := Control.new()
var _heroes := Control.new()
var _hero_tab_label: Label
var _tab_label: Label
## Weapon pick overlay (rebuilt on refresh while open).
var _pick := Control.new()
## "빌드 보기": paste a build code and see that constellation (view only).
var _viewer := Control.new()
var _viewer_map := ConstellationMap.new()
var _viewer_input := LineEdit.new()
var _viewer_info: Label

@onready var _gold_label: Label = $GoldLabel
@onready var _upgrades: Control = $Upgrades
@onready var _unlocks: Control = $Unlocks
@onready var _skills: Control = $Skills
@onready var _skills_title: Label = $SkillsTitle
@onready var _start_button: Button = $StartButton


func _ready() -> void:
	UiKit.densify_tree(self)
	_start_button.pressed.connect(_on_start_pressed)
	_shop.position = SHOP_RECT.position
	_shop.size = SHOP_RECT.size
	_shop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shop)
	_heroes.position = SHOP_RECT.position
	_heroes.size = SHOP_RECT.size
	_heroes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_heroes)
	var tab: Button = _add_tile(self, TAB_RECT)
	_tab_label = _add_label(tab, "", Rect2(Vector2.ZERO, TAB_RECT.size), 32, YELLOW,
		HORIZONTAL_ALIGNMENT_CENTER)
	tab.pressed.connect(_on_tab_pressed.bind(Page.SHOP))
	var hero_rect := Rect2(20.0, TAB_RECT.position.y, TAB_RECT.size.x, TAB_RECT.size.y)
	var hero_tab: Button = _add_tile(self, hero_rect)
	_hero_tab_label = _add_label(hero_tab, "", Rect2(Vector2.ZERO, hero_rect.size), 32, YELLOW,
		HORIZONTAL_ALIGNMENT_CENTER)
	hero_tab.pressed.connect(_on_tab_pressed.bind(Page.HEROES))
	_apply_tab()
	_pick.size = Vector2(720.0, 1280.0)
	_pick.visible = false
	add_child(_pick)
	_build_viewer()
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
	for container: Control in [_upgrades, _unlocks, _skills, _shop, _heroes, _pick]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	var upgrade_index: int = 0
	var unlock_index: int = 0
	var hires: Array[ArmoryItemData] = []
	for item: ArmoryItemData in _meta.get_items():
		if item.is_hire():
			hires.append(item)
		elif item.is_unlock() and _is_main_unlock(item):
			continue
		elif item.is_unlock():
			_add_unlock_tile(item, unlock_index)
			unlock_index += 1
		else:
			_add_upgrade_row(item, upgrade_index)
			upgrade_index += 1
	for i: int in hires.size():
		_add_hero_row(hires[i], i)
	var shop_items: Array[ItemData] = _meta.get_shop_items()
	for i: int in shop_items.size():
		_add_shop_row(shop_items[i], i)
	var skills: Array[ActiveSkillData] = _meta.get_skills()
	for i: int in skills.size():
		_add_skill_tile(skills[i], i)
	_skills_title.text = "%s %d/%d" % [tr("스킬"), _meta.loadout().size(), _meta.loadout_size]
	var ready_to_start: bool = _meta.is_loadout_ready()
	_start_button.disabled = not ready_to_start
	_start_button.modulate.a = 1.0 if ready_to_start else DIM_ALPHA
	if _pick.visible:
		_build_pick()


## True when [param item] unlocks a main weapon (shown on the weapon pick, not the tiles).
func _is_main_unlock(item: ArmoryItemData) -> bool:
	for main: MainWeaponData in _meta.get_mains():
		if main.id == item.unlock_id:
			return true
	return false


## Opens (or closes) the weapon pick over the armory.
func show_main_pick(shown: bool) -> void:
	_pick.visible = shown
	refresh()


## The weapon pick: title, four weapon cards, 출발 and 뒤로.
func _build_pick() -> void:
	var dim := ColorRect.new()
	dim.color = MAIN_DIM
	dim.size = _pick.size
	_pick.add_child(dim)
	_add_label(_pick, tr("무기 선택"), Rect2(0.0, 40.0, 720.0, 90.0), 64, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_add_texture(_pick, COIN_TEXTURE, Rect2(272.0, 146.0, 40.0, 40.0))
	_add_label(_pick, str(_meta.total_gold), Rect2(322.0, 136.0, 200.0, 60.0), 44, YELLOW)
	var mains: Array[MainWeaponData] = _meta.get_mains()
	for i: int in mains.size():
		_add_main_card(mains[i], i)
	var start: Button = _add_tile(_pick, Rect2(200.0, 1000.0, 320.0, 110.0))
	_add_label(start, tr("출발"), Rect2(Vector2.ZERO, start.size), 56, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	start.pressed.connect(_on_go_pressed)
	var back: Button = _add_tile(_pick, Rect2(260.0, 1140.0, 200.0, 80.0))
	_add_label(back, tr("뒤로"), Rect2(Vector2.ZERO, back.size), 36, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	back.pressed.connect(show_main_pick.bind(false))
	var view: Button = _add_tile(_pick, Rect2(20.0, 1140.0, 220.0, 80.0))
	_add_label(view, tr("빌드 보기"), Rect2(Vector2.ZERO, view.size), 30, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	view.pressed.connect(_show_viewer.bind(true))


## Builds the "빌드 보기" overlay once: code field, paste button, the map and an info line.
func _build_viewer() -> void:
	_viewer.size = Vector2(720.0, 1280.0)
	_viewer.visible = false
	add_child(_viewer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.11, 0.17, 1.0)
	dim.size = _viewer.size
	_viewer.add_child(dim)
	_add_label(_viewer, tr("빌드 보기"), Rect2(0.0, 30.0, 720.0, 80.0), 56, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_viewer_input.position = Vector2(20.0, 124.0)
	_viewer_input.size = Vector2(470.0, 72.0)
	_viewer_input.placeholder_text = tr("빌드 코드를 붙여 넣으세요")
	_viewer_input.add_theme_font_size_override(&"font_size", 26)
	_viewer_input.text_changed.connect(_on_viewer_code_changed)
	_viewer.add_child(_viewer_input)
	var paste: Button = _add_tile(_viewer, Rect2(500.0, 124.0, 200.0, 72.0))
	_add_label(paste, tr("붙여넣기"), Rect2(Vector2.ZERO, paste.size), 28, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	paste.pressed.connect(_on_viewer_paste_pressed)
	_viewer_map.position = Vector2(20.0, 214.0)
	_viewer_map.size = Vector2(680.0, 760.0)
	_viewer_map.node_tapped.connect(_on_viewer_node_tapped)
	_viewer.add_child(_viewer_map)
	_viewer_info = _add_label(_viewer, "", Rect2(20.0, 984.0, 680.0, 140.0), 24, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_viewer_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close: Button = _add_tile(_viewer, Rect2(260.0, 1140.0, 200.0, 80.0))
	_add_label(close, tr("닫기"), Rect2(Vector2.ZERO, close.size), 36, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	close.pressed.connect(_show_viewer.bind(false))


## Opens or closes the build viewer.
func _show_viewer(shown: bool) -> void:
	_viewer.visible = shown
	if shown and _meta != null and _meta.get_constellation() != null:
		_on_viewer_code_changed(_viewer_input.text)


func _on_viewer_paste_pressed() -> void:
	_viewer_input.text = DisplayServer.clipboard_get().strip_edges()
	_on_viewer_code_changed(_viewer_input.text)


## Decodes the typed code and shows that main's skill tree with its ranks (a wrong code
## shows the first main's tree with nothing lit).
func _on_viewer_code_changed(code: String) -> void:
	if _meta == null or _meta.get_constellation() == null:
		return
	var mains: Array[MainWeaponData] = _meta.get_mains()
	var index: int = Constellation.decode_main(code)
	var main_id: StringName = mains[index].id if index >= 0 and index < mains.size() 		else (mains[0].id if not mains.is_empty() else &"")
	var nodes: Array[ConstellationNodeData] = Constellation.tree_nodes(_meta.get_constellation(), main_id)
	var decoded: Dictionary = Constellation.decode(nodes, code) if index >= 0 and index < mains.size() else {}
	var owned: Dictionary[StringName, bool] = {}
	var node_ranks: Dictionary[StringName, int] = {}
	if decoded.is_empty():
		_viewer_info.text = tr("빌드 코드를 붙여 넣으면 그 스킬 트리가 보여요") if code.strip_edges().is_empty() 			else tr("알 수 없는 코드예요")
	else:
		node_ranks = decoded["ranks"]
		var keystones := PackedStringArray()
		var spent: int = 0
		for node: ConstellationNodeData in nodes:
			if node_ranks.has(node.id):
				owned[node.id] = true
				if node.kind == ConstellationNodeData.Kind.KEYSTONE:
					keystones.append(node.display_name)
				if node.kind != ConstellationNodeData.Kind.START:
					spent += node.cost * node_ranks[node.id]
		_viewer_info.text = "%s · %d포인트 · 궁극: %s" % [mains[index].display_name, spent,
			", ".join(keystones) if not keystones.is_empty() else "없음"]
	_viewer_map.set_nodes(nodes)
	_viewer_map.fit()
	_viewer_map.owned_ids = owned
	_viewer_map.ranks = node_ranks
	_viewer_map.selected_id = &""
	_viewer_map.queue_redraw()


func _on_viewer_node_tapped(node: ConstellationNodeData) -> void:
	_viewer_map.selected_id = node.id
	_viewer_map.queue_redraw()
	_viewer_info.text = "%s — %s" % [node.display_name, node.description]


## One weapon card: barrel, name, play style, strong / weak points; the picked one has a
## gold frame, a locked one a lock badge and its price.
func _add_main_card(main: MainWeaponData, index: int) -> void:
	var cell := Vector2(index % 2, index / 2)
	var origin := Vector2(20.0, MAIN_GRID_TOP) + cell * (MAIN_CARD_SIZE + Vector2(MAIN_CARD_GAP, MAIN_CARD_GAP))
	var picked: bool = _meta.selected_main() == main
	var item: ArmoryItemData = _meta.main_unlock_item(main)
	var unlocked: bool = _meta.is_unlocked(main.id)
	if picked:
		var frame := ColorRect.new()
		frame.color = SELECT_COLOR
		frame.position = origin - Vector2(SELECT_FRAME, SELECT_FRAME)
		frame.size = MAIN_CARD_SIZE + Vector2(SELECT_FRAME, SELECT_FRAME) * 2.0
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pick.add_child(frame)
	var card: Button = _add_tile(_pick, Rect2(origin, MAIN_CARD_SIZE))
	_add_texture(card, main.barrel, Rect2((MAIN_CARD_SIZE.x - 48.0) * 0.5, 16.0, 48.0, 132.0))
	_add_label(card, tr(main.display_name), Rect2(0.0, 152.0, MAIN_CARD_SIZE.x, 48.0), 40,
		YELLOW if picked else WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(card, tr(main.description), Rect2(10.0, 198.0, MAIN_CARD_SIZE.x - 20.0, 34.0), 20, WHITE,
		HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_label(card, tr(main.traits), Rect2(10.0, 232.0, MAIN_CARD_SIZE.x - 20.0, 52.0), 17, GREY,
		HORIZONTAL_ALIGNMENT_CENTER, true)
	if unlocked:
		if picked:
			_add_texture(card, CHECK_TEXTURE, Rect2(MAIN_CARD_SIZE.x - BADGE_SIZE - 12.0, 10.0, BADGE_SIZE, BADGE_SIZE))
		card.pressed.connect(main_selected.emit.bind(main))
	elif item != null:
		_add_texture(card, LOCK_TEXTURE, Rect2(MAIN_CARD_SIZE.x - BADGE_SIZE - 12.0, 10.0, BADGE_SIZE, BADGE_SIZE))
		_add_price(card, _meta.next_cost(item), Rect2(MAIN_CARD_SIZE.x * 0.5 - 60.0, 284.0, 32.0, 32.0), 28)
		card.disabled = not _meta.can_buy(item)
		card.modulate.a = 1.0 if _meta.can_buy(item) else DIM_ALPHA + 0.2
		card.pressed.connect(buy_requested.emit.bind(item))


func _on_go_pressed() -> void:
	if _meta != null and _meta.is_loadout_ready():
		start_requested.emit()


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


## One shop row: icon, name, effect line with owned x/max, price and a 구매 button
## (dimmed and disabled at the stack limit or without enough gold).
func _add_shop_row(item: ItemData, index: int) -> void:
	var row: Button = _add_tile(_shop, Rect2(Vector2(0.0, index * (ROW_SIZE.y + ROW_GAP)), ROW_SIZE))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_texture(row, item.icon, Rect2(16.0, 12.0, 64.0, 64.0))
	_add_label(row, tr(item.display_name), Rect2(96.0, 4.0, 300.0, 42.0), 32, YELLOW)
	var owned: int = _meta.item_count(item)
	_add_label(row, "%s  %s %d/%d" % [tr(item.description), tr("보유"), owned, _meta.item_max_stack],
		Rect2(96.0, 44.0, 300.0, 36.0), 20, WHITE)
	_add_price(row, item.price, Rect2(404.0, 24.0, 40.0, 40.0), 32)
	var can_buy: bool = _meta.can_buy_item(item)
	var buy: Button = _add_tile(row, Rect2(556.0, 12.0, 112.0, 64.0))
	_add_label(buy, tr("최대") if owned >= _meta.item_max_stack else tr("구매"),
		Rect2(Vector2.ZERO, buy.size), 30, YELLOW if can_buy else GREY, HORIZONTAL_ALIGNMENT_CENTER)
	buy.disabled = not can_buy
	buy.modulate.a = 1.0 if can_buy else DIM_ALPHA
	buy.pressed.connect(item_buy_requested.emit.bind(item))


## A page button: opens [param page], or goes back to the armory when it is already shown.
func _on_tab_pressed(page: Page) -> void:
	_page = Page.ARMORY if _page == page else page
	_apply_tab()


## Shows the current page and names each page button after where it leads.
func _apply_tab() -> void:
	for path: String in ["UpgradesTitle", "Upgrades", "UnlocksTitle", "Unlocks", "SkillsTitle", "Skills"]:
		(get_node(path) as CanvasItem).visible = _page == Page.ARMORY
	_shop.visible = _page == Page.SHOP
	_heroes.visible = _page == Page.HEROES
	var titles: Array[String] = [tr("무기고"), tr("영웅"), tr("상점")]
	($TitleLabel as Label).text = titles[_page]
	_tab_label.text = tr("무기고") if _page == Page.SHOP else tr("상점")
	_hero_tab_label.text = tr("무기고") if _page == Page.HEROES else tr("영웅")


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
		_add_price(tile, _meta.next_cost(item), Rect2((TILE_SIZE.x - 92.0) * 0.5, 90.0, 24.0, 24.0), 24)
	tile.disabled = not _meta.can_buy(item)
	tile.pressed.connect(buy_requested.emit.bind(item))


## One row of the 영웅 page: portrait, name, energy bar and energy a/b when hired, or
## "고용 <price>" (tap to hire; a hero not alive can always be hired again).
func _add_hero_row(item: ArmoryItemData, index: int) -> void:
	var rect := Rect2(Vector2(0.0, index * (HERO_ROW_HEIGHT + ROW_GAP)), Vector2(ROW_SIZE.x, HERO_ROW_HEIGHT))
	var row: Button = _add_tile(_heroes, rect)
	var hired: bool = _meta.is_hired(item.unlock_id)
	var hero: HeroData = _meta.hero_data(item.unlock_id)
	_add_texture(row, item.icon, Rect2(12.0, 10.0, 80.0, 80.0))
	_add_label(row, tr(item.display_name), Rect2(108.0, 4.0, 216.0, 44.0), 32, YELLOW if hired else WHITE)
	if hero != null:
		_add_label(row, "%s  ·  %s" % [tr(hero.role), hero.matchup_text()],
			Rect2(108.0, 44.0, 420.0, 26.0), 17, YELLOW)
		_add_label(row, "%s · %s" % [tr(hero.skill_name), tr(hero.skill_description)],
			Rect2(108.0, 68.0, 420.0, 26.0), 16, GREY)
	var share: float = _meta.hero_energy(item.unlock_id)
	if hired:
		var bar := Rect2(330.0, 20.0, 200.0, 12.0)
		var back := ColorRect.new()
		back.color = HERO_BAR_BACK
		back.position = bar.position - Vector2(2.0, 2.0)
		back.size = bar.size + Vector2(4.0, 4.0)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(back)
		var fill := ColorRect.new()
		fill.color = HERO_BAR_FILL if share > HERO_BAR_LOW_SHARE else HERO_BAR_LOW
		fill.position = bar.position
		fill.size = Vector2(bar.size.x * share, bar.size.y)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(fill)
		var max_energy: float = hero.hp_at(1) if hero != null else 0.0
		_add_label(row, "%d/%d" % [roundi(share * max_energy), roundi(max_energy)],
			Rect2(540.0, 4.0, 128.0, 44.0), 24, WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_add_label(row, tr("고용"), Rect2(536.0, 8.0, 136.0, 36.0), 26, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_add_price(row, _meta.next_cost(item), Rect2(556.0, 52.0, 32.0, 32.0), 26)
	row.disabled = not _meta.can_buy(item)
	row.pressed.connect(buy_requested.emit.bind(item))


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
	UiKit.densify_panel(panel)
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
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var label := Label.new()
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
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
		show_main_pick(true)
