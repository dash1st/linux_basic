class_name LevelUpScreen
extends CanvasLayer
## 레벨업 카드 3장. 게임이 멈춘 동안에도 동작 (PROCESS_MODE_ALWAYS).
## 마우스 클릭 또는 1/2/3 키, 패드는 좌우 + A.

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

	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## 같은 제목으로 카드만 새로
func reopen(choices: Array[Dictionary]) -> void:
	open(choices, _level, _title)


func _make_card(i: int, c: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 136)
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
	var head := UiKit.label("%d  %s" % [i + 1, tag], 10, Color("ff9a4d") if c.kind == "evolve" else (UiKit.GOLD if c.kind == "weapon_new" else UiKit.DIM))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)

	var icon := TextureRect.new()
	icon.texture = c["texture"] if c.has("texture") else SpriteAtlas.texture(c.icon)
	icon.custom_minimum_size = Vector2(0, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)

	var name_l := UiKit.label(c.title, 12)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)

	var desc := UiKit.label(c.desc, 10, UiKit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(116, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc)

	_buttons.append(b)
	return b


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
