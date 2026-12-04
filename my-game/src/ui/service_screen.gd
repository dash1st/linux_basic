class_name ServiceScreen
extends CanvasLayer
## The service screen shown after each boss (end of a stage): title, TP counter,
## the TP → gold exchange, two tabs and NEXT STAGE. Tab 무기고 (Armory) lists the
## wall slots and the sub-weapons; tab 영웅 (Heroes) the heroes. Display and input
## only: it reads the injected run state and emits requests; Main applies them
## and calls refresh(). Rows are rebuilt from the data on every refresh().
## Taps are ignored for input_delay s after it opens.
## Implements: story-019-stages-service-screen (design/combat-v3.md §2),
## story-020-sub-weapon-slots-levels (armory rows: equip / level / endless rank for TP; §3),
## story-024-heroes (heroes tab: deploy, level and skill for TP; §7).

## The player asked to trade one TP for gold.
signal exchange_requested
## A sub-weapon row was tapped: buy its next step (equip, level, rank) with TP.
signal sub_weapon_requested(weapon: SubWeaponData)
## A hero row was tapped: deploy it for the next stage or send it back.
signal hero_deploy_requested(hero: HeroData)
## A hero's level-up button was tapped (buy its next level with TP).
signal hero_level_requested(hero: HeroData)
## A hero's skill-up button was tapped (buy its next skill level with TP).
signal hero_skill_requested(hero: HeroData)
## NEXT STAGE was tapped.
signal continue_requested

## Tabs of the screen.
enum Tab {
	ARMORY, ## Sub-weapons on the wall slots.
	HEROES, ## Deployed heroes.
}

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/panel.png")
## Screen pixels per art pixel of the wooden panels.
const PIXEL_SCALE := 4.0
## Content rows: top-left of the first row, size and gap (px).
const CONTENT_ORIGIN := Vector2(20.0, 330.0)
const ROW_SIZE := Vector2(680.0, 96.0)
const ROW_GAP := 8.0
## Heroes tab row size (px).
const HERO_ROW_SIZE := Vector2(680.0, 236.0)
## Alpha of what cannot be used now.
const DIM_ALPHA := 0.45
## Palette colours (tools/sprites/make_sprites.py).
const YELLOW := Color(1.0, 0.84, 0.43)
const WHITE := Color(0.96, 0.96, 0.96)
const GREY := Color(0.6, 0.6, 0.66)
const OUTLINE := Color(0.1, 0.11, 0.17)
const DIM_COLOR := Color(0.05, 0.06, 0.1, 0.95)

var _config: GameConfig
var _tree: TechTree
var _loadout: SubWeaponLoadout
var _weapons: Array[SubWeaponData] = []
var _roster: HeroRoster
var _tab: Tab = Tab.ARMORY
var _stage: int = 0
var _lock_left: float = 0.0

var _root := Control.new()
var _title: Label
var _tp_label: Label
var _exchange_button: Button
var _tab_buttons: Array[Button] = []
var _content := Control.new()
var _continue_button: Button


func _ready() -> void:
	layer = 9
	visible = false
	set_process(false)
	_root.size = Vector2(720.0, 1280.0)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.size = _root.size
	_root.add_child(dim)
	_title = _add_label(_root, "", Rect2(20.0, 24.0, 680.0, 80.0), 44, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_tp_label = _add_label(_root, "", Rect2(30.0, 116.0, 300.0, 56.0), 36, WHITE)
	_exchange_button = Button.new()
	_exchange_button.position = Vector2(440.0, 116.0)
	_exchange_button.size = Vector2(260.0, 56.0)
	_exchange_button.focus_mode = Control.FOCUS_NONE
	_exchange_button.add_theme_font_size_override(&"font_size", 22)
	_exchange_button.pressed.connect(_on_exchange_pressed)
	_root.add_child(_exchange_button)
	var titles: Array[String] = [tr("무기고"), tr("영웅")]
	for i: int in titles.size():
		var tab: Button = _add_tile(_root, Rect2(20.0 + i * 344.0, 200.0, 336.0, 96.0))
		_add_label(tab, titles[i], Rect2(Vector2.ZERO, tab.size), 40, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		tab.pressed.connect(_on_tab_pressed.bind(i))
		_tab_buttons.append(tab)
	_root.add_child(_content)
	_continue_button = _add_tile(_root, Rect2(160.0, 1160.0, 400.0, 92.0))
	_add_label(_continue_button, tr("다음 스테이지"), Rect2(Vector2.ZERO, _continue_button.size), 40, YELLOW,
		HORIZONTAL_ALIGNMENT_CENTER)
	_continue_button.pressed.connect(_on_continue_pressed)


## Injects the config, the run's tech tree (TP) and sub-weapon loadout, and the
## sub-weapons the armory tab offers.
func setup(config: GameConfig, tree: TechTree, loadout: SubWeaponLoadout,
		weapons: Array[SubWeaponData]) -> void:
	_config = config
	_tree = tree
	_loadout = loadout
	_weapons = weapons


## Injects the run's hero roster shown on the Heroes tab.
func setup_heroes(roster: HeroRoster) -> void:
	_roster = roster


## Opens the screen for the end of [param stage] on the Armory tab; taps count
## after [param input_delay] s.
func open(stage: int, input_delay: float) -> void:
	_stage = stage
	_tab = Tab.ARMORY
	_lock_left = input_delay
	set_process(input_delay > 0.0)
	visible = true
	refresh()


## True while the screen is up.
func is_open() -> bool:
	return visible


## Redraws the header, the tabs and the current tab's rows from the run state.
func refresh() -> void:
	if _tree == null:
		return
	var locked: bool = _lock_left > 0.0
	_title.text = "%s %d %s · %s" % [tr("스테이지"), _stage, tr("클리어"), tr("정비")]
	_tp_label.text = "%s %d" % [tr("TP"), _tree.points]
	_exchange_button.text = "%s → %d %s" % [tr("1 TP"), _config.tp_gold_rate, tr("골드")]
	_exchange_button.disabled = locked or _tree.points <= 0
	for i: int in _tab_buttons.size():
		_tab_buttons[i].modulate = Color.WHITE if i == _tab else Color(1.0, 1.0, 1.0, DIM_ALPHA)
		_tab_buttons[i].disabled = locked
	_continue_button.disabled = locked
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match _tab:
		Tab.ARMORY:
			_build_armory()
		Tab.HEROES:
			_build_heroes()


func _process(delta: float) -> void:
	_lock_left -= delta
	if _lock_left <= 0.0:
		set_process(false)
		refresh()


## Armory tab: the slot count, then one row per sub-weapon: icon, name, level
## (or endless rank) and the TP price of its next step (장착 / 강화); tap to buy.
func _build_armory() -> void:
	var used: int = _loadout.slots.size() - _loadout.slots.count(null)
	_add_label(_content, "%s %d/%d  (%s %d)" % [tr("성벽 칸"), used, _loadout.slots.size(), tr("최대"),
		_config.max_sub_slots], Rect2(CONTENT_ORIGIN + Vector2(10.0, -12.0), Vector2(ROW_SIZE.x, 40.0)), 26, WHITE)
	for i: int in _weapons.size():
		var weapon: SubWeaponData = _weapons[i]
		var row: Button = _add_tile(_content, Rect2(CONTENT_ORIGIN + Vector2(0.0, 40.0 + i * (ROW_SIZE.y + ROW_GAP)),
			ROW_SIZE))
		var level: int = _loadout.level_of(weapon)
		_add_texture(row, weapon.turret_texture, Rect2(16.0, 12.0, 72.0, 72.0))
		_add_label(row, tr(weapon.display_name), Rect2(104.0, 6.0, 300.0, 44.0), 32, YELLOW if level > 0 else WHITE)
		var status: String = tr("미장착")
		if level >= weapon.max_level:
			status = "%s %d" % [tr("∞ 랭크"), _loadout.rank_of(weapon)]
		elif level > 0:
			status = "%s %d/%d" % [tr("Lv"), level, weapon.max_level]
		_add_label(row, status, Rect2(104.0, 48.0, 300.0, 40.0), 24, WHITE if level > 0 else GREY)
		var action: String = tr("장착") if level <= 0 else tr("강화")
		var cost: int = _loadout.next_cost(weapon)
		var can_buy: bool = _loadout.can_buy(weapon, _tree.points)
		if level <= 0 and not _loadout.has_free_slot():
			action = tr("칸 없음")
		_add_label(row, action, Rect2(430.0, 6.0, 230.0, 44.0), 30, YELLOW if can_buy else GREY,
			HORIZONTAL_ALIGNMENT_RIGHT)
		_add_label(row, "%d %s" % [cost, tr("TP")], Rect2(430.0, 48.0, 230.0, 40.0), 26, WHITE if can_buy else GREY,
			HORIZONTAL_ALIGNMENT_RIGHT)
		row.disabled = _lock_left > 0.0 or not can_buy
		if not can_buy:
			row.modulate.a = 0.75
		row.pressed.connect(sub_weapon_requested.emit.bind(weapon))


## Heroes tab: the deploy slots of the next stage, then one row per hero: sprite,
## name, deploy state, level / HP / attack, the skill and two buttons buying the next
## level or skill level with TP. Tapping a hired hero's row deploys it or sends it back.
func _build_heroes() -> void:
	if _roster == null:
		return
	var next_stage: int = _stage + 1
	var slots: int = _roster.slot_count(next_stage)
	var locked: bool = _lock_left > 0.0
	_add_label(_content, "%s %d/%d  (%s %d)" % [tr("출전 칸"), _roster.deployed.size(), slots,
		tr("최대"), _config.hero_slots_max], Rect2(CONTENT_ORIGIN + Vector2(10.0, -12.0),
		Vector2(ROW_SIZE.x, 40.0)), 26, WHITE)
	var heroes: Array[HeroData] = _roster.get_heroes()
	for i: int in heroes.size():
		var hero: HeroData = heroes[i]
		var hired: bool = _roster.is_hired(hero)
		var deployed: bool = _roster.is_deployed(hero)
		var row: Button = _add_tile(_content, Rect2(CONTENT_ORIGIN + Vector2(0.0, 40.0 + i * (HERO_ROW_SIZE.y
			+ ROW_GAP)), HERO_ROW_SIZE))
		if not hero.frames.is_empty():
			_add_texture(row, hero.frames[0], Rect2(16.0, 20.0, 96.0, 96.0))
		_add_label(row, tr(hero.display_name), Rect2(128.0, 8.0, 260.0, 44.0), 32, YELLOW if deployed else WHITE)
		var state: String = tr("미고용 · 무기고에서 고용")
		var state_color: Color = GREY
		if deployed:
			state = tr("출전 중")
			state_color = YELLOW
		elif hired:
			state = tr("대기 · 눌러서 출전") if _roster.deployed.size() < slots else tr("대기 · 칸 없음")
			state_color = WHITE
		_add_label(row, state, Rect2(128.0, 52.0, 540.0, 36.0), 24, state_color)
		var level: int = _roster.level_of(hero)
		_add_label(row, "%s %d/%d   %s %d   %s %d" % [tr("Lv"), level, _config.hero_max_level, tr("체력"),
			roundi(hero.hp_at(level)), tr("공격"), roundi(hero.damage_at(level))],
			Rect2(128.0, 90.0, 540.0, 36.0), 24, WHITE if hired else GREY)
		var skill: int = _roster.skill_level_of(hero)
		_add_label(row, "%s %s %d/%d · %s" % [tr("스킬"), tr(hero.skill_name), skill, _config.hero_skill_max_level,
			tr(hero.skill_description)], Rect2(16.0, 130.0, 650.0, 36.0), 22, YELLOW if skill > 0 else GREY)
		_add_hero_button(row, Rect2(16.0, 174.0, 318.0, 52.0), tr("레벨 업"), _roster.level_cost(hero),
			_roster.can_level(hero, _tree.points), level >= _config.hero_max_level, locked,
			hero_level_requested.emit.bind(hero))
		_add_hero_button(row, Rect2(346.0, 174.0, 318.0, 52.0), tr("스킬 업"), _roster.skill_cost(hero),
			_roster.can_skill(hero, _tree.points), skill >= _config.hero_skill_max_level, locked,
			hero_skill_requested.emit.bind(hero))
		row.disabled = locked or not hired or (not deployed and _roster.deployed.size() >= slots)
		if not hired:
			row.modulate.a = 0.75
		row.pressed.connect(hero_deploy_requested.emit.bind(hero))


## A buy button inside a hero row: "[param action] · N TP", or 최대 at the cap.
func _add_hero_button(row: Control, rect: Rect2, action: String, cost: int, can_buy: bool, maxed: bool,
		locked: bool, on_pressed: Callable) -> void:
	var button: Button = _add_tile(row, rect)
	var text: String = tr("최대") if maxed else "%s · %d %s" % [action, cost, tr("TP")]
	_add_label(button, text, Rect2(Vector2.ZERO, rect.size), 24, YELLOW if can_buy else GREY,
		HORIZONTAL_ALIGNMENT_CENTER)
	button.disabled = locked or not can_buy
	button.pressed.connect(on_pressed)


## Row [param index] of the content list (a flat button on a wooden panel).
func _add_row(index: int) -> Button:
	return _add_tile(_content, Rect2(CONTENT_ORIGIN + Vector2(0.0, index * (ROW_SIZE.y + ROW_GAP)), ROW_SIZE))


## A flat button at [param rect] in [param parent] with a wooden panel behind its content.
func _add_tile(parent: Control, rect: Rect2) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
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
	parent.add_child(button)
	return button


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


func _on_tab_pressed(tab: int) -> void:
	_tab = tab as Tab
	refresh()


func _on_exchange_pressed() -> void:
	if _lock_left <= 0.0 and _tree.points > 0:
		exchange_requested.emit()


func _on_continue_pressed() -> void:
	if _lock_left > 0.0:
		return
	visible = false
	continue_requested.emit()
