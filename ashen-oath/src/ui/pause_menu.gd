class_name PauseMenu
extends CanvasLayer
## 일시정지 (Esc / 터치 II 버튼 / 앱이 백그라운드로 갈 때). 계속하기·설정(소리·화면 흔들림·피해 숫자)·처음으로.

const TITLE_SCENE := "res://src/game/title.tscn"

var _root: Control
## 설정 버튼: [버튼, 키, 이름]
var _toggles: Array = []
## 0.22 열려 있는 무기 트리 창
var tree_panel: TreePanel


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func is_open() -> bool:
	return visible


## 다른 화면(레벨업·결과)으로 이미 멈춰 있으면 열지 않는다
func open() -> void:
	if visible or get_tree().paused:
		return
	# 협동 중엔 세상을 멈추지 않는다 (상대 화면과 어긋나므로) — 메뉴만 띄운다
	if not Net.inst.active:
		get_tree().paused = true
	_build()
	visible = true


func close() -> void:
	if not visible:
		return
	tree_panel = null
	visible = false
	if _root:
		_root.queue_free()
		_root = null
	if not Net.inst.active:
		get_tree().paused = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		if tree_panel != null and is_instance_valid(tree_panel):
			return  # 무기 트리 창이 먼저 닫힌다
		if get_tree().get_first_node_in_group(StoryScreen.GROUP) != null:
			return  # 엔딩 보는 중 Esc·Ⓑ는 이야기 건너뛰기 (일시정지 창이 같이 뜨지 않게)
		if visible:
			close()
		else:
			open()


func _build() -> void:
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := UiKit.label("일시정지", 24, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(title)
	UiKit.wide(title, 28.0, 30.0)  # 0.22 9칸이라 조금 위로

	_toggles.clear()
	var items := [["계속하기", close], ["무기 트리", open_tree], ["sound", "소리"], ["music", "음악"], ["sfx", "효과음"], ["shake", "화면 흔들림"], ["numbers", "피해 숫자"], ["low", "저사양 모드"], ["처음으로", _to_title]]
	var first: Button = null
	for i in items.size():
		var b := Button.new()
		b.text = items[i][0]
		UiKit.apply_font(b, 12)
		b.add_theme_stylebox_override("normal", UiKit.panel_style())
		b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
		b.add_theme_stylebox_override("focus", UiKit.panel_style(UiKit.GOLD))
		b.add_theme_stylebox_override("pressed", UiKit.panel_style(UiKit.GOLD))
		if items[i][1] is Callable:
			b.pressed.connect(items[i][1])
		else:
			_toggles.append([b, items[i][0], items[i][1]])
			b.pressed.connect(toggle.bind(items[i][0]))
		_root.add_child(b)
		UiKit.place(b, Vector2(0.5, 0), Vector2(-70, 62 + i * 22), Vector2(140, 20))  # 0.22 9칸: 간격 22
		if first == null:
			first = b
	_update_texts()
	first.grab_focus()


## 0.22 무기 트리 창 (닫으면 메뉴로 돌아와 「무기 트리」 단추에 초점)
func open_tree() -> void:
	var m: Node = Weapon.main_ref
	var l: Loadout = m.loadout if m != null and is_instance_valid(m) and m.get("loadout") != null else null
	tree_panel = TreePanel.open_on(_root, l)
	tree_panel.closed.connect(func():
		tree_panel = null
		if _root != null:
			for c in _root.get_children():
				if c is Button and c.text == "무기 트리":
					c.grab_focus.call_deferred())


func toggle(key: String) -> void:
	if key == "music" or key == "sfx":
		Settings.cycle(key)
	else:
		Settings.toggle(key)
	_update_texts()


func _update_texts() -> void:
	for t: Array in _toggles:
		var v: String
		match t[1]:
			"music": v = Settings.level_text(Settings.music)
			"sfx": v = Settings.level_text(Settings.sfx)
			_: v = "켬" if Settings.get_value(t[1]) else "끔"
		(t[0] as Button).text = "%s: %s" % [t[2], v]


func _to_title() -> void:
	Net.inst.leave()
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)
