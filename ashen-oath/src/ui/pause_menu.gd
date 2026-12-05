class_name PauseMenu
extends CanvasLayer
## 일시정지 (Esc / 터치 II 버튼 / 앱이 백그라운드로 갈 때). 계속하기·소리·처음으로.

const TITLE_SCENE := "res://src/game/title.tscn"

var _root: Control
var _sound_btn: Button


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
	get_tree().paused = true
	_build()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	if _root:
		_root.queue_free()
		_root = null
	get_tree().paused = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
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
	UiKit.wide(title, 60.0, 30.0)

	var items := [["계속하기", close], ["", _toggle_sound], ["처음으로", _to_title]]
	var first: Button = null
	for i in items.size():
		var b := Button.new()
		b.text = items[i][0]
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_stylebox_override("normal", UiKit.panel_style())
		b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
		b.add_theme_stylebox_override("focus", UiKit.panel_style(UiKit.GOLD))
		b.add_theme_stylebox_override("pressed", UiKit.panel_style(UiKit.GOLD))
		b.pressed.connect(items[i][1])
		_root.add_child(b)
		UiKit.place(b, Vector2(0.5, 0), Vector2(-60, 110 + i * 32), Vector2(120, 26))
		if i == 1:
			_sound_btn = b
		if first == null:
			first = b
	_update_sound_text()
	first.grab_focus()


func _toggle_sound() -> void:
	Sfx.muted = not Sfx.muted
	_update_sound_text()


func _update_sound_text() -> void:
	if _sound_btn:
		_sound_btn.text = "소리: 끔" if Sfx.muted else "소리: 켬"


func _to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)
