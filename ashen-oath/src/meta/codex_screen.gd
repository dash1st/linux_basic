class_name CodexScreen
extends Control
## 도감 화면 (타이틀에서 B 또는 버튼). 0.20.2: 글자 목록이 화면 밖으로 넘쳐서 그림 칸으로 바꿈.
##   왼쪽: 적 (처치한 수) · 미니보스·보스 — 적 그림, 모르는 것은 검은 그림자
##   오른쪽: 무기 (진화했으면 진화 아이콘·주황 테두리) · 반지 · 영웅 사연 (0.21.1)
##   칸에 마우스를 올리거나 누르면 아래 줄에 이름·수·종족. 칸마다 tooltip_text = 그 줄 (테스트도 읽음)

signal closed

const CELL := Vector2(18, 20)
const COLS := 12

var _info: Label
var cells: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d0b10")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var pr := Codex.progress()
	var head := UiKit.label("도감  %d / %d" % [pr.x, pr.y], 12, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.wide(head, 4.0, 16.0)

	# 왼쪽: 적 · 미니보스·보스 (이름 색 = 종족 색)
	var y := _title("적 (처치)", -236.0, 22.0)
	y = _grid(Codex.ENEMIES.map(func(e): return _enemy_cell(e)), -236.0, y)
	y = _title("미니보스 · 보스", -236.0, y + 4.0)
	_grid((Codex.MINIBOSSES + Codex.BOSSES).map(func(e): return _enemy_cell(e)), -236.0, y)

	# 오른쪽: 무기 (직업 순서) · 반지
	var wcells := []
	for hero: String in WeaponTree.HERO_WEAPONS:
		var hc: Color = Registry.hero(hero).color
		for id: String in WeaponTree.HERO_WEAPONS[hero]:
			var w: WeaponDef = Registry.WEAPONS[id]
			var evo := Codex.count("evo_" + id) > 0
			var seen := Codex.count("weapon_" + id) > 0 or evo
			var text := ("★" + str(Evolutions.LIST[id][1])) if evo else (w.display_name if seen else "???")
			wcells.append([SpriteAtlas.texture(Evolutions.icon_for(id, w.icon) if evo else w.icon), seen, text, Color("ff9a4d") if evo else hc, evo])
	y = _title("무기 (★진화)", 12.0, 22.0)
	y = _grid(wcells, 12.0, y)
	var rcells := []
	for r: Array in Rings.LIST:
		var seen := Codex.count("ring_" + r[0]) > 0
		rcells.append([ProcArt.ring_texture(r[3]), seen, r[1] if seen else "???", r[3], false])
	y = _title("반지", 12.0, y + 4.0)
	y = _grid(rcells, 12.0, y)
	# 0.21.1 영웅 · 사연 (도감 수에는 안 셈)
	var hcells := []
	for id: String in TitleScreen.HERO_ORDER:
		var h := Registry.hero(id)
		hcells.append([SpriteAtlas.texture(h.sprite + "_idle_anim_f0"), true, "%s — %s" % [h.display_name, Story.BACKSTORY.get(id, "")], h.color, false])
	y = _title("영웅 · 사연", 12.0, y + 4.0)
	_grid(hcells, 12.0, y)

	_info = UiKit.label("칸에 마우스를 올리면 이름", 10, UiKit.DIM)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # 사연·보스 이야기는 두 줄
	add_child(_info)
	UiKit.place(_info, Vector2(0.5, 1), Vector2(-226, -68), Vector2(452, 26))

	# 상성 안내
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 8)
	add_child(legend)
	UiKit.place(legend, Vector2(0.5, 1), Vector2(-226, -40), Vector2(452, 12))
	for ty: String in Affinity.TYPES:
		var race: String = Affinity.TYPES[ty][0]
		var l := UiKit.label("%s→%s" % [Affinity.TYPE_NAMES[ty], Affinity.RACE_NAMES[race]], 10, Affinity.RACE_COLORS[race])
		legend.add_child(l)
	legend.add_child(UiKit.label("(강함 x1.5)", 10, UiKit.DIM))

	var back := Button.new()
	back.text = "닫기" if UiKit.is_touch() else "닫기 (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(back, 10)
	back.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.BORDER))
	back.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	back.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	back.pressed.connect(close)
	add_child(back)
	UiKit.place(back, Vector2(0.5, 1), Vector2(-40, -22), Vector2(80, 18))


## 적 칸: [그림, 본 적 있나, 설명 줄, 색, 강조]
func _enemy_cell(e: Array) -> Array:
	var n := Codex.count("enemy_" + e[0])
	var race := Affinity.race_of(e[0])
	var text := "%s  %d · %s" % [e[1], n, Affinity.RACE_NAMES.get(race, "")] if n > 0 else "???"
	if n > 0 and Story.BOSS_FLOOR.has(e[0]):  # 0.21.1 보스: 지키던 봉인과 한 마디
		var info := Story.floor_info(Story.BOSS_FLOOR[e[0]])
		text += " — %s「%s」" % [info[0], info[2]]
	return [enemy_texture(e[0]), n > 0, text, _race_col(e[0]), false]


## 적 id → 첫 프레임 그림 (코드로 그린 것·보스 그림·0x72·확장 묶음)
static func enemy_texture(id: String) -> Texture2D:
	var path := "res://assets/data/enemies/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null
	var d: EnemyDef = load(path)
	if ProcArt.has(d.sprite):
		return ProcArt.frames(d.sprite).get_frame_texture("run", 0)
	if BossArt.has(d.sprite):
		return BossArt.frames(d.sprite).get_frame_texture("run", 0)
	for suffix in ["_idle_anim_f0", "_run_anim_f0", "_anim_f0"]:
		if SpriteAtlas.has(d.sprite + suffix):
			return SpriteAtlas.texture(d.sprite + suffix)
	return null


func _title(text: String, x: float, y: float) -> float:
	var t := UiKit.label(text, 10, UiKit.GOLD)
	add_child(t)
	UiKit.place(t, Vector2(0.5, 0), Vector2(x, y))
	return y + 13.0


## 칸들을 COLS개씩 줄 지어 놓고, 다음 y를 돌려준다
func _grid(items: Array, x: float, y: float) -> float:
	for i in items.size():
		var it: Array = items[i]
		var cell := Panel.new()
		var style := UiKit.panel_style(Color("ff7a3d") if it[4] else (Color(it[3], 0.55) if it[1] else UiKit.BORDER))
		style.bg_color = Color(0.1, 0.08, 0.13, 0.9)
		cell.add_theme_stylebox_override("panel", style)
		cell.tooltip_text = it[2]
		add_child(cell)
		UiKit.place(cell, Vector2(0.5, 0), Vector2(x + (i % COLS) * CELL.x, y + (i / COLS) * CELL.y), CELL - Vector2(1, 1))
		var pic := TextureRect.new()
		pic.texture = it[0]
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.modulate = Color.WHITE if it[1] else Color(0, 0, 0, 0.75)  # 모르는 것은 그림자만
		cell.add_child(pic)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 1
		pic.offset_top = 1
		pic.offset_right = -1
		pic.offset_bottom = -1
		var text: String = it[2]
		var col: Color = it[3] if it[1] else UiKit.DIM
		cell.mouse_entered.connect(func(): _show(text, col))
		cell.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.pressed):
				_show(text, col))
		cells.append(cell)
	return y + ceili(items.size() / float(COLS)) * CELL.y


func _show(text: String, col: Color) -> void:
	_info.text = text
	_info.add_theme_color_override("font_color", col)


func _race_col(enemy_id: String) -> Color:
	return Affinity.RACE_COLORS.get(Affinity.race_of(enemy_id), Color("e9b6ff"))


func close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_ESCAPE or k == KEY_B:
			close()
			get_viewport().set_input_as_handled()
