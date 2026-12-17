class_name TreePanel
extends Control
## 0.22 일시정지 → 「무기 트리」: 지금 가진 무기마다 1차 갈래(Lv3)·2차 갈래(Lv5)·진화가 어떻게 갈리는지,
## 고른 길(금색)과 아직 열린 길(흰색)·막힌 길(흐림), 그리고 직업 공명 두 개의 진행 상황.

signal closed

const W := 440.0
const H := 230.0

var text: RichTextLabel


static func open_on(parent: Node, l: Loadout) -> TreePanel:
	var p := TreePanel.new()
	parent.add_child(p)
	p.build(l)
	return p


func build(l: Loadout) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UiKit.panel_style())
	add_child(bg)
	UiKit.place(bg, Vector2(0.5, 0.5), Vector2(-W / 2, -H / 2), Vector2(W, H))
	var head := UiKit.label("무기 트리", 12, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.place(head, Vector2(0.5, 0.5), Vector2(-W / 2, -H / 2 + 3), Vector2(W, 14))
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = true
	text.fit_content = false
	text.add_theme_font_override("normal_font", UiKit.FONT_7)
	text.add_theme_font_size_override("normal_font_size", 8)
	text.add_theme_color_override("default_color", UiKit.TEXT)
	text.add_theme_constant_override("line_separation", 1)
	add_child(text)
	UiKit.place(text, Vector2(0.5, 0.5), Vector2(-W / 2 + 8, -H / 2 + 20), Vector2(W - 16, H - 46))
	text.text = describe(l)
	var b := Button.new()
	b.text = "닫기"
	UiKit.apply_font(b, 10)
	b.add_theme_stylebox_override("normal", UiKit.panel_style())
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("focus", UiKit.panel_style(UiKit.GOLD))
	b.pressed.connect(close)
	add_child(b)
	UiKit.place(b, Vector2(0.5, 0.5), Vector2(-30, H / 2 - 22), Vector2(60, 18))
	b.grab_focus()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif ev.is_action_pressed("ui_down"):
		text.get_v_scroll_bar().value += 30
	elif ev.is_action_pressed("ui_up"):
		text.get_v_scroll_bar().value -= 30


func close() -> void:
	closed.emit()
	queue_free()


static func _c(s: String, col: String) -> String:
	return "[color=%s]%s[/color]" % [col, s]


## 글로 된 트리 (테스트도 이걸 읽는다)
static func describe(l: Loadout) -> String:
	const PICK := "#ffd36b"
	const OPEN := "#f4eee0"
	const SHUT := "#6c6478"
	var out := []
	if l == null or l.weapons.is_empty():
		return "무기가 없습니다."
	for id: String in l.weapons:
		var w: Weapon = l.weapons[id]
		var line := _c("■ %s" % w.def.display_name, PICK) + "  Lv %d/%d" % [w.level, w.def.max_level]
		if w.evolved:
			line += "  " + _c("★ " + w.evo_name, "#ff9a4d")
		out.append(line)
		if not WeaponTree.LIST.has(id):
			continue
		# 1차 갈래
		var row1 := []
		for bi in 2:
			var nm: String = WeaponTree.LIST[id][bi][0]
			var col := PICK if w.branch == bi else (SHUT if w.branch >= 0 else OPEN)
			row1.append(_c(("▶ " if w.branch == bi else "") + nm, col))
		out.append("   Lv%d 갈래: %s" % [WeaponTree.BRANCH_LEVEL, "  /  ".join(row1)])
		# 2차 갈래: 고른 1차 갈래 아래 둘 (아직이면 네 가지 모두 흐리게)
		if DeepTree.LIST.has(id):
			var row2 := []
			for bi in 2:
				if w.branch >= 0 and bi != w.branch:
					continue
				for di in 2:
					var d: Array = DeepTree.options(id, bi)[di]
					var col := PICK if (w.deep == di and w.branch == bi) else (SHUT if w.branch < 0 or w.deep >= 0 else OPEN)
					row2.append(_c(("▶ " if w.deep == di and w.branch == bi else "") + d[0], col))
			out.append("   Lv%d 2차: %s" % [DeepTree.LEVEL, "  /  ".join(row2)])
			if w.deep >= 0 and w.branch >= 0:
				out.append(_c("      %s" % DeepTree.options(id, w.branch)[w.deep][1], "#b9b0c6"))
		if Evolutions.LIST.has(id) and not w.evolved:
			var pd: PassiveDef = Registry.PASSIVES[Evolutions.passive_for(id)]
			var ev := []
			for bi in 2:
				var v := DeepTree.evo_variant(id, bi)
				if v.is_empty():
					continue
				ev.append(_c(v[0], PICK if w.branch == bi else (SHUT if w.branch >= 0 else OPEN)))
			out.append("   진화 (최대 + %s): %s" % [pd.display_name, "  /  ".join(ev)])
	var hero := l.player.hero.id if l.player != null and l.player.hero != null else ""
	var rs := Resonance.for_hero(hero)
	if not rs.is_empty():
		out.append("")
		out.append(_c("◆ 직업 공명 (조건 중 %d개 맞추면)" % Resonance.NEED_COUNT, "#c9a2ff"))
		for r: Dictionary in rs:
			var n := Resonance.matched(r, l.weapons)
			var on := n >= Resonance.NEED_COUNT
			out.append("   %s %s — %s" % [_c(("● " if on else "○ ") + r.name, "#c9a2ff" if on else OPEN), _c("%d/%d" % [mini(n, Resonance.NEED_COUNT), Resonance.NEED_COUNT], PICK if on else OPEN), r.desc])
			out.append(_c("      조건: " + Resonance.need_text(r), "#b9b0c6"))
	return "\n".join(out)
