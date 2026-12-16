class_name GameOverScreen
extends CanvasLayer
## 결과 화면 (사망·승리 공통). R = 같은 직업으로 다시, T = 직업 선택(타이틀).

signal restart_requested
## 정복 뒤 계속 내려가기 (무한 모드)
signal continue_requested
## 이번 판 통계 보기 (받은 능력·무기별 피해·동료 비교)
signal stats_requested
## 잿불 부활 (0.20.8, 쓰러졌을 때만)
signal revive_requested

const TITLE_SCENE := "res://src/game/title.tscn"

var victory := false
var _root: Control
var _reviving := false


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## r: Main._result() — victory, hero, hero_color, floor, time, kills, level, parries, elites, bosses
func open(r: Dictionary) -> void:
	victory = r.get("victory", false)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.75) if victory else Color(0.05, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var endless: bool = r.get("endless", false)
	var head_text := "맹세를 지켰다!" if victory and not endless else ("더 깊은 곳에서 쓰러졌다" if endless else "쓰러졌다...")
	var head := UiKit.label(head_text, 24, UiKit.GOLD if victory or endless else Color("ff6b6b"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(head)
	UiKit.wide(head, 34.0, 30.0)
	var dl := int(r.get("difficulty", Difficulty.active))
	var sub := UiKit.label("%s · %s%d층%s" % [r.get("hero", ""), "" if dl == Difficulty.OATH else Difficulty.label(dl) + " · ", r.get("floor", 1), " 정복" if victory else "에서"], 12, r.get("hero_color", UiKit.TEXT))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(sub)
	UiKit.wide(sub, 66.0, 16.0)
	if not victory and not endless:  # 0.21 이야기: 쓰러져도 맹세는 남는다
		var lore := UiKit.label(Story.DEFEAT_LINE, 8, UiKit.DIM)
		lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(lore)
		UiKit.wide(lore, 256.0, 10.0)

	var oath := OathTrial.result_line(r)  # 0.21.1 혼자 진엔딩까지 남은 맹세
	if oath != "":
		var ol := UiKit.label(oath, 8, Color("ffe98a"))
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(ol)
		UiKit.wide(ol, 256.0, 10.0)

	if r.get("diff_opened", false):
		var lv := int(r.get("difficulty", 0)) + 1
		var op := UiKit.label("새 난이도 열림: %s" % Difficulty.label(lv), 12, Difficulty.info(lv)["color"])
		op.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(op)
		UiKit.wide(op, 4.0, 14.0)
	if r.get("new_record", false):
		var nr := UiKit.label("새 기록!", 12, Color("8fe3ff"))
		nr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(nr)
		UiKit.wide(nr, 18.0, 14.0)

	var t: float = r.get("time", 0.0)
	var rows := [
		["버틴 시간", "%02d:%02d" % [int(t) / 60, int(t) % 60]],
		["처치", str(r.get("kills", 0))],
		["도달 레벨", str(r.get("level", 1))],
		["패링", str(r.get("parries", 0))],
		["엘리트 처치", str(r.get("elites", 0))],
		["보스 처치", str(r.get("bosses", 0))],
	]
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style())
	_root.add_child(panel)
	UiKit.place(panel, Vector2(0.5, 0), Vector2(-80, 84), Vector2(160, 12 + rows.size() * 14))
	for i in rows.size():
		var k := UiKit.label(rows[i][0], 10, UiKit.DIM)
		panel.add_child(k)
		k.position = Vector2(12, 5 + i * 14)
		var v := UiKit.label(rows[i][1], 10, UiKit.TEXT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		panel.add_child(v)
		v.position = Vector2(80, 5 + i * 14)
		v.size = Vector2(68, 12)

	if r.has("embers"):
		var em := UiKit.label("잿불 +%d  (보유 %d)" % [r["embers"], r.get("embers_total", 0)], 10, Color("ff9a4d"))
		em.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(em)
		UiKit.wide(em, 184.0, 12.0)

	var touch := UiKit.is_touch()
	var again: Button
	_reviving = not victory and get_parent() is Main
	if _reviving:
		# 0.20.8: 쓰러지면 "다시 도전" 대신 잿불 부활 (혼자는 "처음부터"를 작게 남김)
		var st_r: Array = PaidRevive.button_state(get_parent())
		again = _button(st_r[0] + ("" if touch or not st_r[1] else " (R)"), func(): revive_requested.emit())
		again.disabled = not st_r[1]
		again.add_theme_color_override("font_color", Color("ff9a4d"))
		UiKit.apply_font(again, 10)
		if not Net.inst.active:
			var fresh := _button("처음부터", func(): restart_requested.emit())
			UiKit.apply_font(fresh, 10)
			UiKit.place(fresh, Vector2(0.5, 0), Vector2(-50, 232), Vector2(100, 20))
	else:
		again = _button("다시 도전" if touch else "다시 도전 (R)", func(): restart_requested.emit())
	if _reviving:
		UiKit.place(again, Vector2(0.5, 0), Vector2(-146, 202), Vector2(140, 24))
	else:
		UiKit.place(again, Vector2(0.5, 0), Vector2(-106, 202), Vector2(100, 24))
	var title := _button("직업 선택" if touch else "직업 선택 (T)", _to_title)
	UiKit.place(title, Vector2(0.5, 0), Vector2(6, 202), Vector2(100, 24))
	if victory and not endless and not (Net.inst.active and not Net.inst.is_host()):  # 협동 손님은 방장이 정한다
		var cont := _button("더 깊이 내려가기" if touch else "더 깊이 (C)", func(): continue_requested.emit())
		cont.add_theme_color_override("font_color", Color("ff9a4d"))
		UiKit.place(cont, Vector2(0.5, 0), Vector2(-50, 232), Vector2(100, 22))
	var st := _button("통계" if touch else "통계 (S)", func(): stats_requested.emit())
	UiKit.place(st, Vector2(1, 0), Vector2(-78, 8), Vector2(70, 20))
	visible = true
	again.grab_focus()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	UiKit.apply_font(b, 12)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("focus", UiKit.panel_style(Color.WHITE))
	b.pressed.connect(cb)
	_root.add_child(b)
	return b


func close() -> void:
	visible = false
	victory = false
	if _root:
		_root.queue_free()
		_root = null


func _to_title() -> void:
	Net.inst.leave()
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_R:
			if _reviving:
				revive_requested.emit()
			else:
				restart_requested.emit()
		KEY_S:
			stats_requested.emit()
		KEY_T:
			_to_title()
		KEY_C:
			if victory:
				continue_requested.emit()
