class_name Hud
extends CanvasLayer
## 전투 HUD: 위 경험치 막대·레벨, 왼쪽 위 체력, 가운데 위 시간, 오른쪽 위 처치 수, 아래 무기 칸.
## F3: 디버그 정보.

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


func setup(p: Player) -> void:
	player = p
	xp_bar = UiKit.bar(Color("4fb8ff"), Vector2(480, 5))
	xp_bar.position = Vector2(0, 0)
	add_child(xp_bar)

	level_label = UiKit.label("Lv 1", 12, UiKit.GOLD)
	level_label.position = Vector2(440, 4)
	add_child(level_label)

	hp_bar = UiKit.bar(Color("d94a4a"), Vector2(80, 7))
	hp_bar.position = Vector2(6, 10)
	add_child(hp_bar)
	hp_label = UiKit.label("", 8)
	hp_label.position = Vector2(90, 7)
	add_child(hp_label)

	time_label = UiKit.label("00:00", 12)
	time_label.position = Vector2(222, 4)
	add_child(time_label)

	kill_label = UiKit.label("처치 0", 8, UiKit.DIM)
	kill_label.position = Vector2(6, 19)
	add_child(kill_label)

	_slots = HBoxContainer.new()
	_slots.position = Vector2(6, 244)
	_slots.add_theme_constant_override("separation", 2)
	add_child(_slots)

	_debug = UiKit.label("", 8, UiKit.DIM)
	_debug.position = Vector2(330, 252)
	_debug.visible = false
	add_child(_debug)

	p.hp_changed.connect(set_hp)
	set_hp(p.hp, p.max_hp())


func set_hp(hp: float, max_hp: float) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_label.text = "%d/%d" % [ceili(hp), roundi(max_hp)]


func set_xp(xp: float, need: float, level: int) -> void:
	xp_bar.max_value = need
	xp_bar.value = xp
	level_label.text = "Lv %d" % level


func set_time(t: float) -> void:
	time_label.text = "%02d:%02d" % [int(t) / 60, int(t) % 60]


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
		box.add_theme_stylebox_override("panel", UiKit.panel_style())
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = SpriteAtlas.texture(w.def.icon)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(10, 18)
		row.add_child(icon)
		row.add_child(UiKit.label(str(w.level), 8, UiKit.GOLD))
		box.add_child(row)
		_slots.add_child(box)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_debug.visible = not _debug.visible


func _process(_delta: float) -> void:
	if player == null or not _debug.visible:
		return
	_debug.text = "적 %d  fps %d" % [_enemy_count, int(Engine.get_frames_per_second())]
