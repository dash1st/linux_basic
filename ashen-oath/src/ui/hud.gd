class_name Hud
extends CanvasLayer
## 전투 HUD: 위 경험치 막대·레벨, 왼쪽 위 체력, 가운데 위 시간, 오른쪽 위 처치 수, 아래 무기 칸.
## 오른쪽 아래: 분노 게이지 + 액션 칸(구르기·패링·Q·E·R)과 재사용 대기.
## F3: 디버그 정보.

## 액션 칸: [키, 이름]
## 한글은 10px(갈무리9) 이상 — 8px(갈무리7)은 복잡한 글자가 뭉개진다
const ACTION_SLOTS := [["SPC", "회피"], ["SHF", "패링"], ["Q", ""], ["E", ""], ["R", ""]]
const SLOT_SIZE := Vector2(28, 26)

var player: Player
var xp_bar: ProgressBar
var hp_bar: ProgressBar
var level_label: Label
var time_label: Label
var kill_label: Label
var hp_label: Label
var _debug: Label
var _slots: HBoxContainer
var _enemy_count := 0
var skills: SkillSet
var rage_bar: ProgressBar
var _rage_fill: StyleBoxFlat
var _rage_label: Label
var _stack_label: Label
## 칸마다 [패널, 어둡게 덮는 사각형, 이름 라벨]
var _action: Array = []
var _t := 0.0
var _br: Control
var _br_size := Vector2.ZERO
var _slot_root: Control
## 층·보스
var floor_label: Label
var boss_timer_label: Label
var _boss: Boss
var _boss_root: Control
var _boss_bar: ProgressBar
var _boss_name: Label
## 화면 밖 화살표
var markers: EdgeMarkers
var _ring_row: HBoxContainer
## 소리 켜기·끄기 버튼 (마우스용, 터치 모드에선 터치 버튼이 대신)
var sound_btn: Button


func setup(p: Player, sk: SkillSet = null) -> void:
	player = p
	skills = sk
	xp_bar = UiKit.bar(Color("4fb8ff"), Vector2(480, 5))
	add_child(xp_bar)
	UiKit.wide(xp_bar, 0.0, 5.0)

	level_label = UiKit.label("Lv 1", 12, UiKit.GOLD)
	add_child(level_label)
	UiKit.place(level_label, Vector2(1, 0), Vector2(-40, 4))

	sound_btn = Button.new()
	sound_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(sound_btn, 8)
	sound_btn.add_theme_stylebox_override("normal", UiKit.panel_style())
	sound_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	sound_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	sound_btn.pressed.connect(func(): Settings.toggle("sound"))
	add_child(sound_btn)
	UiKit.place(sound_btn, Vector2(1, 0), Vector2(-70, 4), Vector2(26, 13))

	hp_bar = UiKit.bar(Color("d94a4a"), Vector2(80, 7))
	hp_bar.position = Vector2(6, 10)
	add_child(hp_bar)
	hp_label = UiKit.label("", 8)
	hp_label.position = Vector2(90, 7)
	add_child(hp_label)

	time_label = UiKit.label("00:00", 12)
	add_child(time_label)
	UiKit.place(time_label, Vector2(0.5, 0), Vector2(-18, 4))

	floor_label = UiKit.label("1층", 10, UiKit.GOLD)
	add_child(floor_label)
	floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT  # "1층 · 악몽"처럼 길어지면 왼쪽으로 (시계와 안 겹치게)
	UiKit.place(floor_label, Vector2(0.5, 0), Vector2(-124, 6), Vector2(102, 12))
	# 보스까지 남은 시간: 시계 오른쪽 (가운데 아래는 보스 이름 자리)
	boss_timer_label = UiKit.label("", 10, Color("d99bff"))
	add_child(boss_timer_label)
	UiKit.place(boss_timer_label, Vector2(0.5, 0), Vector2(24, 6))

	# 보스 체력 (보스전 중에만)
	_boss_root = Control.new()
	_boss_root.visible = false
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_root)
	UiKit.place(_boss_root, Vector2(0.5, 0), Vector2(-90, 20), Vector2(180, 20))
	_boss_name = UiKit.label("", 10, Color("e9b6ff"))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_root.add_child(_boss_name)
	_boss_name.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_boss_name.offset_bottom = 12
	_boss_bar = UiKit.bar(Color("b23ad9"), Vector2(180, 6))
	_boss_root.add_child(_boss_bar)
	_boss_bar.position = Vector2(0, 13)

	_ring_row = HBoxContainer.new()
	_ring_row.add_theme_constant_override("separation", 1)
	_ring_row.position = Vector2(6, 30)
	add_child(_ring_row)

	markers = EdgeMarkers.new()
	add_child(markers)
	move_child(markers, 0)

	kill_label = UiKit.label("처치 0", 10, UiKit.DIM)
	kill_label.position = Vector2(6, 17)
	add_child(kill_label)

	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", 2)
	add_child(_slots)
	UiKit.place(_slots, Vector2(0, 1), Vector2(6, -26))

	_debug = UiKit.label("", 10, UiKit.DIM)
	_debug.visible = false
	add_child(_debug)
	UiKit.place(_debug, Vector2(1, 0), Vector2(-90, 18))

	if skills != null:
		_build_action_bar()
		skills.rage_changed.connect(set_rage)
		set_rage(skills.rage, skills.config.rage_max)

	p.hp_changed.connect(set_hp)
	set_hp(p.hp, p.max_hp())


func set_hp(hp: float, max_hp: float) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_label.text = "%d/%d" % [ceili(hp), roundi(max_hp)]


func set_xp(xp: float, need: float, level: int) -> void:
	xp_bar.max_value = need
	xp_bar.value = need if LevelCap.reached(level) and not LevelCap.filling else xp
	level_label.text = ("Lv %d 만렙" % level) if LevelCap.reached(level) else "Lv %d" % level


func set_time(t: float) -> void:
	time_label.text = "%02d:%02d" % [int(t) / 60, int(t) % 60]


## 가진 반지 아이콘
func set_rings(r: Rings) -> void:
	for c in _ring_row.get_children():
		c.queue_free()
	for id in r.owned:
		var t := TextureRect.new()
		t.texture = ProcArt.ring_texture(Rings.info(id)[3])
		t.tooltip_text = Rings.info(id)[1]
		_ring_row.add_child(t)


## 협동 손님: 방장이 보낸 보스 정보로 막대 (ratio < 0이면 숨김)
func show_boss_remote(boss_name: String, ratio: float, phase: int) -> void:
	_boss = null
	_boss_root.visible = ratio >= 0.0
	if ratio >= 0.0:
		_boss_name.text = boss_name + ("  (분노)" if phase >= 2 else "")
		_boss_bar.max_value = 1.0
		_boss_bar.step = 0.001
		_boss_bar.value = ratio


func set_floor(n: int) -> void:
	floor_label.text = "%d층" % n + ("" if Difficulty.active == Difficulty.OATH else " · " + Difficulty.label())
	floor_label.add_theme_color_override("font_color", UiKit.GOLD if Difficulty.active == Difficulty.OATH else Difficulty.info()["color"])


## 보스까지 남은 시간 (음수면 숨김)
func set_boss_timer(t: float) -> void:
	if t < 0.0:
		boss_timer_label.text = ""
		return
	var s := ceili(t)
	boss_timer_label.text = "보스 %d:%02d" % [s / 60, s % 60]


## 보스 체력 막대 (null이면 숨김)
func show_boss(b: Boss) -> void:
	_boss = b
	_boss_root.visible = b != null
	if b != null:
		_boss_name.text = b.boss_name
		_boss_bar.max_value = 1.0
		_boss_bar.step = 0.001
		_boss_bar.value = 1.0


func set_kills(n: int) -> void:
	kill_label.text = "처치 %d" % n


func set_enemy_count(n: int) -> void:
	_enemy_count = n


## 무기 칸: 아이콘 + 레벨
func set_loadout(loadout: Loadout) -> void:
	for c in _slots.get_children():
		c.queue_free()
	for id: String in loadout.weapons:
		var w: Weapon = loadout.weapons[id]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UiKit.panel_style(Color("ff7a3d") if w.evolved else UiKit.BORDER))
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = SpriteAtlas.texture(Evolutions.icon_of(w))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(10, 18)
		row.add_child(icon)
		row.add_child(UiKit.label("★" if w.evolved else str(w.level), 8, Color("ff9a4d") if w.evolved else UiKit.GOLD))
		box.add_child(row)
		_slots.add_child(box)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_debug.visible = not _debug.visible


func _build_action_bar() -> void:
	# 오른쪽 아래 묶음: 분노 게이지 + 액션 칸 (터치 모드에선 칸을 숨기고 게이지만 오른쪽 위로)
	var bar_w := ACTION_SLOTS.size() * (SLOT_SIZE.x + 2.0) - 2.0
	_br = Control.new()
	_br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_br)
	_br_size = Vector2(bar_w, SLOT_SIZE.y + 24.0)
	UiKit.place(_br, Vector2(1, 1), Vector2(-bar_w - 6.0, -_br_size.y - 6.0), _br_size)
	_slot_root = Control.new()
	_slot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_br.add_child(_slot_root)
	var x0 := 0.0
	var y0 := 24.0
	for i in ACTION_SLOTS.size():
		var spec: Array = ACTION_SLOTS[i]
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", UiKit.panel_style())
		box.position = Vector2(x0 + i * (SLOT_SIZE.x + 2.0), y0)
		box.size = SLOT_SIZE
		_slot_root.add_child(box)
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.65)
		shade.position = Vector2(1, 1)
		shade.size = SLOT_SIZE - Vector2(2, 2)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(shade)  # 글자보다 먼저 → 글자가 위에 보인다
		var key := UiKit.label(spec[0], 8, UiKit.GOLD)
		key.position = Vector2(2, -1)
		box.add_child(key)
		var title: String = spec[1]
		if i >= 2:
			title = skills.skills[i - 2].def.short_name
		var nm := UiKit.label(title, 10)
		nm.size = Vector2(SLOT_SIZE.x, 12)
		nm.position = Vector2(0, 11)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(nm)
		_action.append([box, shade, nm])

	rage_bar = UiKit.bar(Color("e0662f"), Vector2(bar_w, 5))
	rage_bar.position = Vector2(x0, y0 - 8)
	_rage_fill = rage_bar.get_theme_stylebox("fill") as StyleBoxFlat
	_br.add_child(rage_bar)
	_rage_label = UiKit.label("분노", 10, Color("ff9a5a"))
	_rage_label.position = Vector2(x0 - 23, y0 - 13)
	_br.add_child(_rage_label)
	_stack_label = UiKit.label("", 10, UiKit.DIM)
	_stack_label.position = Vector2(x0, y0 - 22)
	_br.add_child(_stack_label)


## 터치 모드: 액션 칸은 터치 버튼이 대신하므로 숨기고, 분노 게이지는 오른쪽 위로
func set_touch_mode(on: bool) -> void:
	if _br == null:
		return
	_slot_root.visible = not on
	if sound_btn:
		sound_btn.visible = not on  # 터치 모드는 터치 버튼(♪)이 대신
	if on:
		UiKit.place(_br, Vector2(1, 0), Vector2(-_br_size.x - 6.0, 6.0), _br_size)
	else:
		UiKit.place(_br, Vector2(1, 1), Vector2(-_br_size.x - 6.0, -_br_size.y - 6.0), _br_size)


func set_rage(rage: float, max_rage: float) -> void:
	if rage_bar == null:
		return
	rage_bar.max_value = max_rage
	rage_bar.value = rage


func set_roll_stack(n: int, need: int) -> void:
	if _stack_label:
		# 회피로 적을 뚫고 지나간 횟수 — 다 차면 무기 하나 즉시 재발동 (0.20.20 무슨 뜻인지 알게 "회피 통과"로)
		_stack_label.text = "회피 통과 %d/%d" % [n, need] if n > 0 else ""


## 칸 하나 갱신: ratio = 남은 대기 비율(0이면 사용 가능), active = 발동 중
func _set_slot(i: int, ratio: float, active: bool) -> void:
	var box: Panel = _action[i][0]
	var shade: ColorRect = _action[i][1]
	var full_h := SLOT_SIZE.y - 2.0
	shade.size.y = full_h * ratio
	shade.position.y = 1.0 + full_h * (1.0 - ratio)
	box.modulate = Color(1.6, 1.4, 0.9) if active else Color.WHITE


func _update_action_bar() -> void:
	_set_slot(0, 1.0 - player.roll_ready_ratio(), player.is_rolling())
	var lock := 0.0
	if player.parry_lock > 0.0 and player.parry_window <= 0.0:
		lock = clampf(player.parry_lock / player.config.parry_whiff_lock, 0.0, 1.0)
	_set_slot(1, lock, player.parry_window > 0.0 or player.blocking)
	for k in 2:
		var sk := skills.skills[k]
		_set_slot(2 + k, sk.cd_ratio(), sk.is_active())
		if sk.has_method("current_name"):
			(_action[2 + k][2] as Label).text = sk.current_name()
	var ult := skills.skills[SkillSet.ULT]
	var full := skills.rage_full()
	_set_slot(4, 0.0 if full or ult.is_active() else 1.0, ult.is_active())
	# 분노 가득: 깜빡이며 알림
	if full:
		var pulse := 0.5 + 0.5 * sin(_t * 8.0)
		_rage_fill.bg_color = Color("e0662f").lerp(Color("ffe08a"), pulse)
		(_action[4][0] as Panel).modulate = Color(1, 1, 1).lerp(Color(2.0, 1.5, 0.7), pulse)
	else:
		_rage_fill.bg_color = Color("e0662f")


func _process(delta: float) -> void:
	_t += delta
	if player == null:
		return
	if skills != null:
		_update_action_bar()
	if sound_btn:
		sound_btn.text = "소리" if Settings.sound else "음소거"
		sound_btn.modulate = Color.WHITE if Settings.sound else Color(1.0, 0.55, 0.5)
	if _boss != null:
		if is_instance_valid(_boss):
			_boss_bar.value = _boss.hp_ratio()
			_boss_name.text = _boss.boss_name + ("  (분노)" if _boss.phase >= 2 else "")
		else:
			show_boss(null)
	if not _debug.visible:
		return
	_debug.text = "적 %d  fps %d" % [_enemy_count, int(Engine.get_frames_per_second())]
