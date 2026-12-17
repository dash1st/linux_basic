class_name LevelUpScreen
extends CanvasLayer
## 레벨업 카드 3장. 게임이 멈춘 동안에도 동작 (PROCESS_MODE_ALWAYS).
## 마우스 클릭 또는 1/2/3 키, 패드는 좌우 + A.
## 0.20.9: AUTO_SECS 동안 고르지 않으면 아무 카드나 저절로 고른다 (막대가 줄어든다)

signal chosen(choice: Dictionary)
## 다시 뽑기 (메타 강화). Main이 새 카드로 reopen()
signal reroll_requested

## 남은 다시 뽑기 횟수 (0이면 버튼 없음)
var rerolls := 0
var _level := 1
var _title := ""

var _choices: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _root: Control
## 이만큼 지나면 저절로 고름 (0 이하면 끔 — 테스트용)
static var auto_secs := 10.0
var _left := 0.0
var _deadline := 0
var _bar: ColorRect
var _count: Label
var _hint_text := ""


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## title이 있으면 "레벨 업!" 대신 (보물 상자 등)
func open(choices: Array[Dictionary], level: int, title_text: String = "") -> void:
	_level = level
	_title = title_text
	_choices = choices
	if _root:
		_root.queue_free()
	_buttons.clear()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var title := UiKit.label(title_text if title_text != "" else "레벨 업!  Lv %d" % level, 24, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(title)
	UiKit.wide(title, 30.0, 30.0)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(row)
	UiKit.place(row, Vector2(0.5, 0), Vector2(-210, 70), Vector2(420, 140))

	for i in choices.size():
		row.add_child(_make_card(i, choices[i]))

	var hint := UiKit.label("클릭 또는 1 · 2 · 3", 10, UiKit.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(hint)
	UiKit.wide(hint, 222.0, 12.0)
	if UiKit.is_touch():
		hint.text = "카드를 누르세요"

	if rerolls > 0:
		var rb := Button.new()
		rb.text = ("다시 뽑기 (%d)" if UiKit.is_touch() else "다시 뽑기 R (%d)") % rerolls
		UiKit.apply_font(rb, 10)
		rb.focus_mode = Control.FOCUS_NONE
		rb.add_theme_stylebox_override("normal", UiKit.panel_style(Color("8fe3ff")))
		rb.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
		rb.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
		rb.pressed.connect(func(): reroll_requested.emit())
		_root.add_child(rb)
		UiKit.place(rb, Vector2(0.5, 0), Vector2(-45, 238), Vector2(90, 18))

	_left = auto_secs
	_deadline = Time.get_ticks_msec() + int(auto_secs * 1000.0)
	_bar = null
	_count = null
	if auto_secs > 0.0:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.6)
		_root.add_child(back)
		UiKit.place(back, Vector2(0.5, 0), Vector2(-100, 214), Vector2(200, 3))
		_bar = ColorRect.new()
		_bar.color = UiKit.GOLD
		_root.add_child(_bar)
		UiKit.place(_bar, Vector2(0.5, 0), Vector2(-100, 214), Vector2(200, 3))
		_count = hint
		_hint_text = hint.text
	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## 같은 제목으로 카드만 새로
func reopen(choices: Array[Dictionary]) -> void:
	open(choices, _level, _title)


const CARD := Vector2(128, 136)
const TEXT_W := 116.0
const SEP := 4.0


## 글 높이 (자동 줄바꿈 TEXT_W 기준)
static func text_h(text: String, size: int) -> float:
	var f: Font = UiKit.font_for(size)
	if f == null:
		f = ThemeDB.fallback_font if ThemeDB.get_project_theme() == null or ThemeDB.get_project_theme().default_font == null \
			else ThemeDB.get_project_theme().default_font
	var lines := 0
	for para in text.split("\n"):
		var w := f.get_string_size(para, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		lines += maxi(1, ceili(w / (TEXT_W - 4.0)))  # 단어 단위 줄바꿈 여유
	return lines * (f.get_height(size) + 1.0)


## 카드에 들어가게 글 크기·그림 높이 고르기: {title, desc, icon}
static func fit_sizes(title: String, desc: String) -> Dictionary:
	var out := {"title": 12, "desc": 10, "icon": 40.0}
	var tf: Font = UiKit.font_for(12)
	if tf == null:
		tf = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null and ThemeDB.get_project_theme().default_font != null else ThemeDB.fallback_font
	if tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > TEXT_W:
		out.title = 10
	var room := CARD.y - 6.0 - 4.0 - text_h("1", 10) - SEP * 3.0
	for step in [[10, 40.0], [8, 40.0], [8, 30.0], [8, 22.0]]:
		out.desc = step[0]
		out.icon = step[1]
		if out.icon + text_h(title, out.title) + text_h(desc, out.desc) <= room:
			break
	return out


func _make_card(i: int, c: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_ALL
	var border := Color("c84a3a") if c.kind == "oath" else Color("ff7a3d") if c.kind == "evolve" else (UiKit.GOLD if c.kind == "weapon_new" else UiKit.BORDER)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(border))
	var hover := UiKit.panel_style(Color.WHITE)
	hover.bg_color = Color(0.16, 0.13, 0.2, 0.95)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(_pick.bind(i))

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)

	var tag := "서약" if c.kind == "oath" else "★ 진화" if c.kind == "evolve" else "반지" if c.kind == "ring" else "새 무기" if c.kind == "weapon_new" else ("무기 Lv %d" % c.level if c.kind == "weapon_up" else ("패시브 Lv %d" % c.level if c.kind == "passive" else ""))
	# 갈래 카드: 위 작은 줄에 무기 이름, 큰 제목엔 갈래 이름만 (긴 "무기: 갈래" 제목이 넘치던 것)
	var title_text: String = c.title
	if c.kind == "weapon_branch" and title_text.contains(": "):
		tag = ("%s ◆2차" if int(c.get("tier", 1)) == 2 else "%s 갈래") % title_text.get_slice(": ", 0)
		title_text = title_text.get_slice(": ", 1)
	var head := UiKit.label("%d  %s" % [i + 1, tag], 10, Color("ff9a4d") if c.kind == "evolve" else (UiKit.GOLD if c.kind == "weapon_new" else UiKit.DIM))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)

	# 0.20.18 글자 맞추기: 긴 제목(갈래 카드 "무기: 갈래")은 작게 → 그래도 길면 두 줄, 설명이 넘치면 작은 글씨 → 그래도 넘치면 그림을 줄임
	var fit := fit_sizes(title_text, c.desc)
	var icon := TextureRect.new()
	icon.texture = c["texture"] if c.has("texture") else SpriteAtlas.texture(c.icon)
	icon.custom_minimum_size = Vector2(0, fit.icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)

	var name_l := UiKit.label(title_text, fit.title)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.custom_minimum_size = Vector2(TEXT_W, 0)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)

	var desc := UiKit.label(c.desc, fit.desc, UiKit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(TEXT_W, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc)

	_buttons.append(b)
	return b


func _process(delta: float) -> void:
	if not visible or _bar == null or _choices.is_empty():
		return
	_left = (_deadline - Time.get_ticks_msec()) / 1000.0  # 실제 시간 (멈춤·느려짐과 상관없이)
	var f := clampf(_left / auto_secs, 0.0, 1.0)
	_bar.size.x = 200.0 * f
	_bar.color = UiKit.GOLD if _left > 3.0 else Color(1.0, 0.35, 0.25)
	_count.text = "%s   ·   %d초 뒤 아무거나" % [_hint_text, ceili(maxf(_left, 0.0))]
	if _left <= 0.0:
		_pick(randi() % _choices.size())


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_R and rerolls > 0:
			reroll_requested.emit()
			get_viewport().set_input_as_handled()
			return
		var idx: int = (event as InputEventKey).physical_keycode - KEY_1
		if idx >= 0 and idx < _choices.size():
			_pick(idx)
			get_viewport().set_input_as_handled()


func _pick(i: int) -> void:
	if not visible:
		return
	visible = false
	var c := _choices[i]
	_root.queue_free()
	_root = null
	chosen.emit(c)
