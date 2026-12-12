class_name LobbyScreen
extends Control
## 함께하기 대기실 (타이틀에서). 열면 바로 중계 서버에 접속하고, 들어온 사람과 직업을 보여 준다.
## 방장(먼저 들어온 사람)이 "시작"을 누르면 둘 다 같은 판으로 들어간다. 직업은 타이틀에서 고른 것.

signal closed

var _status: Label
var _list: Label
var _start: Button
var _addr: Label
var _hero: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d0b10")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var head := UiKit.label("함께하기 (최대 %d명)" % Net.MAX_PLAYERS, 24, Color("8fe3ff"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.wide(head, 12.0, 30.0)
	_status = UiKit.label("", 12, UiKit.TEXT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status)
	UiKit.wide(_status, 50.0, 16.0)
	_list = UiKit.label("", 10, UiKit.GOLD)  # 6명까지 (5명부터는 더 작게 — 아래 직업 고르기와 안 겹치게)
	_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_list)
	UiKit.wide(_list, 74.0, 60.0)
	_addr = UiKit.label("", 10, UiKit.DIM)
	_addr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_addr)
	UiKit.wide(_addr, 168.0, 12.0)
	# 내 직업 바꾸기 (◀ ▶, 열린 직업만)
	var prev := _button("◀", func(): _cycle_hero(-1))
	UiKit.place(prev, Vector2(0.5, 0), Vector2(-110, 140), Vector2(26, 18))
	var next := _button("▶", func(): _cycle_hero(1))
	UiKit.place(next, Vector2(0.5, 0), Vector2(84, 140), Vector2(26, 18))
	_hero = UiKit.label("", 12, UiKit.TEXT)
	_hero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hero)
	UiKit.place(_hero, Vector2(0.5, 0), Vector2(-80, 141), Vector2(160, 16))

	var hint := UiKit.label("같은 주소로 들어온 사람과 함께 합니다. ◀ ▶로 내 직업을 바꿉니다.", 10, UiKit.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	UiKit.wide(hint, 182.0, 12.0)

	_start = _button("시작", func(): Net.inst.request_start())
	UiKit.place(_start, Vector2(0.5, 1), Vector2(-106, -40), Vector2(100, 24))
	var back := _button("나가기", close)
	UiKit.place(back, Vector2(0.5, 1), Vector2(6, -40), Vector2(100, 24))
	var low := Perf.toggle_button()
	low.name = "LowSpecButton"
	add_child(low)
	UiKit.place(low, Vector2(0.5, 1), Vector2(-60, -68), Vector2(120, 20))

	Net.inst.status_changed.connect(_refresh.unbind(1))
	Net.inst.players_changed.connect(_refresh)
	Net.inst.game_started.connect(_on_started)
	var url := Net.default_url()
	_addr.text = "중계 서버: " + url
	Net.inst.join(url, GameState.net_hero())
	_refresh()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(b, 12)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(Color("8fe3ff")))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("disabled", UiKit.panel_style(UiKit.BORDER))
	b.pressed.connect(cb)
	add_child(b)
	return b


func _refresh() -> void:
	match Net.inst.status:
		"connecting": _status.text = "접속 중..."
		"failed": _status.text = "접속 실패 — PC에서 중계 서버가 켜져 있는지 확인하세요"
		"full": _status.text = "방이 가득 찼습니다 (%d명)" % Net.MAX_PLAYERS
		"closed": _status.text = "연결이 끊겼습니다"
		_:
			var n := Net.inst.players.size()
			_status.text = "모였습니다 (%d/%d) — 방장이 시작하면 출발" % [n, Net.MAX_PLAYERS] if n > 1 else "기다리는 중... (1/%d)" % Net.MAX_PLAYERS
	var lines := PackedStringArray()
	var ids: Array = Net.inst.order()
	for i in ids.size():
		var id: int = ids[i]
		var h := GameState.hero_from_net(str(Net.inst.players[id].get("hero", "knight")))
		var tags := ""
		if id == Net.inst.host_id:
			tags += " · 방장 · 난이도 " + Difficulty.label(Difficulty.from_net(str(Net.inst.players[id].get("hero", ""))))
		if id == Net.inst.my_id():
			tags += " · 나"
		lines.append("P%d  %s%s" % [i + 1, h.display_name, tags])
	_list.text = "\n".join(lines)
	UiKit.apply_font(_list, 10 if lines.size() <= 4 else 8)
	_hero.text = "내 직업: " + Registry.hero(GameState.hero_id).display_name
	_start.disabled = not (Net.inst.is_host() and Net.inst.players.size() >= 1)
	_start.text = "시작" if Net.inst.is_host() else "방장이 시작"


func _cycle_hero(step: int) -> void:
	var order: Array = TitleScreen.HERO_ORDER.filter(func(id): return Meta.hero_unlocked(id))
	var i := order.find(GameState.hero_id)
	GameState.hero_id = order[(i + step + order.size()) % order.size()]
	Net.inst.set_hero(GameState.net_hero())
	_refresh()


func _on_started() -> void:
	get_tree().change_scene_to_file("res://src/game/main.tscn")


func close() -> void:
	Net.inst.leave()
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
