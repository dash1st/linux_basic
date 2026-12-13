extends Node
## 기기별 화면 설정 (오토로드).
## PC: 정수 배율(픽셀 또렷). 휴대폰·웹: 정수 배율이면 화면이 작게 박스로 나오므로
## 소수 배율로 바꿔 세로 270을 항상 꽉 채운다. 가로는 expand라 기기 비율만큼 넓어진다.
## 터치 기기를 세로로 들면 "가로로 돌려 주세요" 안내.

var _rotate_hint: CanvasLayer


func _enter_tree() -> void:
	if UiKit.is_touch() or OS.has_feature("web"):
		get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.load_and_apply()
	if not UiKit.is_touch():
		return
	_rotate_hint = CanvasLayer.new()
	_rotate_hint.layer = 100
	add_child(_rotate_hint)
	var bg := ColorRect.new()
	bg.color = Color("0d0b10")
	_rotate_hint.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l := UiKit.label("화면을 가로로 돌려 주세요", 24, UiKit.GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bg.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.size_changed.connect(_check_orientation)
	_check_orientation()


func _check_orientation() -> void:
	var s := get_tree().root.size
	var portrait := s.y > s.x
	_rotate_hint.visible = portrait
	# 세로로 들면 게임을 멈춰 둔다 (다시 가로로 하면 일시정지 메뉴에서 계속)
	if portrait:
		var main := get_tree().current_scene as Main
		if main != null and main.pause_menu != null:
			main.pause_menu.open()
