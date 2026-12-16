class_name StoryScreen
extends CanvasLayer
## 0.21 이야기 화면 (인트로·엔딩): 그림(StoryArt) + 아래 글 상자(한 글자씩), 장마다 어둡게 넘김.
## Space·Enter·클릭 = 글을 다 보이기 → 다음 장 / Esc = 건너뛰기. 멈춘 판 위에서도 돈다 (PROCESS_MODE_ALWAYS).
## 다 보면 finished.

signal finished

const CPS := 28.0  ## 초당 글자
const GROUP := "story_screen"
const FADE := 0.35

## [[장면, 글], ...]
var pages: Array = []
var heroes: Array = []
var _i := -1
var _art: StoryArt
var _text: Label
var _hint: Label
var _shade: ColorRect
var _shown := 0.0
var _busy := false
var _done := false


## 바로 띄우기. 끝나면 스스로 사라진다
static func play(parent: Node, list: Array, hero_sprites: Array = []) -> StoryScreen:
	var s := StoryScreen.new()
	s.pages = list
	s.heroes = hero_sprites
	parent.add_child(s)
	return s


func _ready() -> void:
	add_to_group(GROUP)
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.gui_input.connect(_on_gui)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	_art = StoryArt.new()
	_art.heroes = heroes
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.offset_bottom = -56.0
	root.add_child(_art)
	# 글 상자
	var box := ColorRect.new()
	box.color = Color(0.03, 0.025, 0.04, 0.96)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -56.0
	root.add_child(box)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.7, 0.35, 0.6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.anchor_right = 1.0
	line.offset_bottom = 1.0
	box.add_child(line)
	_text = UiKit.label("", 11, UiKit.TEXT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 16.0
	_text.offset_right = -16.0
	_text.offset_bottom = -9.0
	box.add_child(_text)
	_hint = UiKit.label("", 8, UiKit.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -11.0
	_hint.offset_right = -6.0
	box.add_child(_hint)
	_hint.text = "눌러서 다음" if UiKit.is_touch() else "Space·Ⓐ 다음 · Esc·Ⓑ 건너뛰기"
	# 건너뛰기 단추 (휴대폰엔 Esc가 없다 — 점검 2번)
	var skip_btn := Button.new()
	skip_btn.name = "SkipButton"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.text = "건너뛰기 ▶▶"
	UiKit.apply_font(skip_btn, 9)
	skip_btn.add_theme_stylebox_override("normal", UiKit.panel_style(Color(1, 1, 1, 0.35)))
	skip_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	skip_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	skip_btn.add_theme_color_override("font_color", UiKit.DIM)
	skip_btn.pressed.connect(skip)
	root.add_child(skip_btn)
	UiKit.place(skip_btn, Vector2(1, 0), Vector2(-70, 6), Vector2(64, 18))
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_shade)
	_next()


func _process(delta: float) -> void:
	if _i < 0 or _i >= pages.size():
		return
	var full: String = pages[_i][1]
	if _shown < full.length():
		_shown = minf(_shown + delta * CPS, full.length())
		_text.visible_characters = int(_shown)


func _on_gui(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		advance()
	elif e is InputEventScreenTouch and e.pressed:
		advance()


func _unhandled_input(e: InputEvent) -> void:
	# 게임패드 (점검 1번: 패드만 쓰면 인트로에 갇혔다) — Ⓐ·Ⓧ 다음, Ⓑ·뒤로·시작 건너뛰기
	if e is InputEventJoypadButton and e.pressed:
		var jb := (e as InputEventJoypadButton).button_index
		if jb in [JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START]:
			skip()
		else:
			advance()
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.keycode == KEY_ESCAPE:
		skip()
	elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F, KEY_E]:
		advance()
	get_viewport().set_input_as_handled()


## 글이 덜 나왔으면 다 보이고, 다 나왔으면 다음 장
func advance() -> void:
	if _busy or _done:
		return
	var full: String = pages[_i][1]
	if _shown < full.length():
		_shown = full.length()
		_text.visible_characters = -1
		return
	_next()


func skip() -> void:
	if _done:
		return
	_end()


func page() -> int:
	return _i


func _next() -> void:
	_busy = true
	if _i >= 0:
		var tw := create_tween().set_ignore_time_scale()
		tw.tween_property(_shade, "color:a", 1.0, FADE)
		await tw.finished
	_i += 1
	if _i >= pages.size():
		_busy = false
		_end()
		return
	_art.set_scene(pages[_i][0])
	_text.text = pages[_i][1]
	_text.visible_characters = 0
	_shown = 0.0
	var tw2 := create_tween().set_ignore_time_scale()
	tw2.tween_property(_shade, "color:a", 0.0, FADE)
	await tw2.finished
	_busy = false


func _end() -> void:
	_done = true
	finished.emit()
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(_shade, "color:a", 1.0, 0.25)
	tw.tween_callback(queue_free)
