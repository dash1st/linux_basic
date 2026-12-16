extends Node
## 기기별 화면 설정 (오토로드).
## PC: 정수 배율(픽셀 또렷). 휴대폰·웹: 정수 배율이면 화면이 작게 박스로 나오므로
## 소수 배율로 바꿔 세로 270을 항상 꽉 채운다. 가로는 expand라 기기 비율만큼 넓어진다.
## 터치 기기를 세로로 들면 "가로로 돌려 주세요" 안내.
## 0.20.15 안드로이드 뒤로 가기: 바로 앱을 끄지 않고 Esc처럼 (판 중엔 일시정지, 창은 닫기). 타이틀 첫 화면에서만 앱 종료.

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


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if back_quits(get_tree().current_scene):
		get_tree().quit()
		return
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ESCAPE
		ev.keycode = KEY_ESCAPE
		ev.pressed = pressed
		Input.parse_input_event(ev)


## 뒤로 가기가 앱을 끄나: 타이틀 첫 화면(대장간·도감·대기실이 안 열림)일 때만
static func back_quits(scene: Node) -> bool:
	return scene is TitleScreen and scene._forge == null and scene._codex == null and scene._lobby == null \
		and scene._credits == null and scene._story == null \
		and not scene._started


func _check_orientation() -> void:
	var s := get_tree().root.size
	var portrait := s.y > s.x
	_rotate_hint.visible = portrait
	# 세로로 들면 게임을 멈춰 둔다 (다시 가로로 하면 일시정지 메뉴에서 계속)
	if portrait:
		var main := get_tree().current_scene as Main
		if main != null and main.pause_menu != null:
			main.pause_menu.open()
