class_name GameOverScreen
extends CanvasLayer
## 사망 결과 화면. R 또는 버튼으로 다시 시작.

signal restart_requested

var _root: Control


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func open(time_survived: float, kills: int, level: int) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var lines := [
		["쓰러졌다...", 24, Color("ff6b6b"), 60],
		["버틴 시간  %02d:%02d" % [int(time_survived) / 60, int(time_survived) % 60], 12, UiKit.TEXT, 110],
		["처치  %d" % kills, 12, UiKit.TEXT, 128],
		["도달 레벨  %d" % level, 12, UiKit.TEXT, 146],
	]
	for l: Array in lines:
		var lab := UiKit.label(l[0], l[1], l[2])
		lab.position = Vector2(0, l[3])
		lab.size = Vector2(480, 20)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(lab)

	var b := Button.new()
	b.text = "다시 도전 (R)"
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("focus", UiKit.panel_style(Color.WHITE))
	b.position = Vector2(190, 185)
	b.size = Vector2(100, 24)
	b.pressed.connect(func(): restart_requested.emit())
	_root.add_child(b)
	visible = true
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		restart_requested.emit()
