class_name CodexScreen
extends Control
## 도감 화면 (타이틀에서 B 또는 버튼): 적·보스 / 무기·진화 / 반지 세 줄. 모르는 것은 ???.

signal closed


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
	UiKit.wide(head, 6.0, 16.0)

	var enemy_rows := []
	for e: Array in Codex.ENEMIES:
		enemy_rows.append(_row("enemy_" + e[0], e[1], true))
	enemy_rows.append(["", UiKit.DIM])
	for e: Array in Codex.MINIBOSSES:
		enemy_rows.append(_row("enemy_" + e[0], e[1], true, Color("ff9a5a")))
	for e: Array in Codex.BOSSES:
		enemy_rows.append(_row("enemy_" + e[0], e[1], true, Color("e9b6ff")))
	_column("적·보스 (처치)", enemy_rows, -228.0)

	var weapon_rows := []
	for id: String in Evolutions.LIST:
		var w: WeaponDef = Registry.WEAPONS[id]
		weapon_rows.append(_row("weapon_" + id, w.display_name, false))
		var evo_name: String = Evolutions.LIST[id][1]
		var known := Codex.count("evo_" + id) > 0
		weapon_rows.append(["  → " + (evo_name if known else "???"), Color("ff9a4d") if known else UiKit.DIM])
	_column("무기 → 진화", weapon_rows, -72.0)

	var ring_rows := []
	for r: Array in Rings.LIST:
		ring_rows.append(_row("ring_" + r[0], r[1], false, r[3]))
	_column("반지", ring_rows, 84.0)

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


## [글자, 색]
func _row(key: String, name: String, show_count: bool, col: Color = UiKit.TEXT) -> Array:
	var n := Codex.count(key)
	if n <= 0:
		return ["???", UiKit.DIM]
	return [("%s  %d" % [name, n]) if show_count else name, col]


func _column(title: String, rows: Array, x: float) -> void:
	var t := UiKit.label(title, 10, UiKit.GOLD)
	add_child(t)
	UiKit.place(t, Vector2(0.5, 0), Vector2(x, 26))
	for i in rows.size():
		var l := UiKit.label(rows[i][0], 10, rows[i][1])
		add_child(l)
		UiKit.place(l, Vector2(0.5, 0), Vector2(x, 42 + i * 13))


func close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_ESCAPE or k == KEY_B:
			close()
			get_viewport().set_input_as_handled()
