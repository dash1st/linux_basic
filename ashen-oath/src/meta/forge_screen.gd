class_name ForgeScreen
extends Control
## 맹세의 화로: 잿불로 영구 강화를 사는 화면 (타이틀에서 U 또는 버튼).
## 키보드: ↑/↓ 고르기, Enter/Space 사기, Esc/U 닫기. 마우스·터치: 줄을 누르면 사기.

signal closed

const ROW_H := 20.0

var selected := 0
var _rows: Array[Button] = []
var _embers: Label
var _note: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color("0d0b10")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var head := UiKit.label("맹세의 화로", 24, Color("ff9a4d"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.wide(head, 8.0, 30.0)
	_embers = UiKit.label("", 12, Color("ffb36b"))
	_embers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_embers)
	UiKit.wide(_embers, 38.0, 14.0)

	for i in Meta.UPGRADES.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiKit.apply_font(b, 10)
		b.pressed.connect(_buy_at.bind(i))
		b.mouse_entered.connect(func(): _select(i))
		add_child(b)
		UiKit.place(b, Vector2(0.5, 0), Vector2(-170, 58 + i * ROW_H), Vector2(340, ROW_H - 2))
		_rows.append(b)

	_note = UiKit.label("", 10, UiKit.DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	UiKit.wide(_note, 58 + Meta.UPGRADES.size() * ROW_H + 4, 12.0)

	var back := Button.new()
	back.text = "닫기" if UiKit.is_touch() else "닫기 (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(back, 10)
	back.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.BORDER))
	back.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	back.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	back.pressed.connect(close)
	add_child(back)
	UiKit.place(back, Vector2(0.5, 1), Vector2(-40, -24), Vector2(80, 18))
	refresh()


func refresh() -> void:
	_embers.text = "잿불 %d" % Meta.embers()
	for i in _rows.size():
		var u: Array = Meta.UPGRADES[i]
		var lv := Meta.level(u[0])
		var pips := ""
		for k in u[4]:
			pips += "■" if k < lv else "□"
		var c := Meta.cost(u[0])
		var price := "완료" if c < 0 else "%d" % c
		_rows[i].text = "  %s  %s   %s   — %s" % [u[1], pips, Meta.describe(u[0]), price]
		var can := c >= 0 and Meta.embers() >= c
		var on := i == selected
		var style := UiKit.panel_style(Color("ff9a4d") if on else UiKit.BORDER)
		if on:
			style.bg_color = Color(0.18, 0.11, 0.08, 0.95)
		for s in ["normal", "hover", "pressed"]:
			_rows[i].add_theme_stylebox_override(s, style)
		var col := UiKit.TEXT if can else (UiKit.GOLD if c < 0 else UiKit.DIM)
		for s in ["font_color", "font_hover_color", "font_pressed_color"]:
			_rows[i].add_theme_color_override(s, col)


func _select(i: int) -> void:
	selected = clampi(i, 0, _rows.size() - 1)
	refresh()


func _buy_at(i: int) -> void:
	_select(i)
	buy_selected()


func buy_selected() -> bool:
	var u: Array = Meta.UPGRADES[selected]
	if Meta.buy(u[0]):
		Sfx.play("levelup")
		_note.text = "%s → %d단계" % [u[1], Meta.level(u[0])]
		refresh()
		return true
	_note.text = "이미 최대 단계" if Meta.cost(u[0]) < 0 else "잿불이 모자라다 (판을 끝내면 얻는다)"
	return false


func close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_UP, KEY_W:
			_select(selected - 1)
		KEY_DOWN, KEY_S:
			_select(selected + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			buy_selected()
		KEY_ESCAPE, KEY_U:
			close()
		_:
			return
	get_viewport().set_input_as_handled()
