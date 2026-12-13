class_name LanPanel
extends Control
## 0.20.5 같은 와이파이 고르기 (협동 대기실 위에 뜸): 방 만들기(이 기기가 서버 — 앱·PC만) 또는 초대 코드로 참가.
## 코드는 숫자판으로 넣는다 (휴대폰 글자판 없이도).

signal hosted
signal joined(url: String)
signal back

var _code := ""
var _shown: Label
var _note: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.06, 1.0)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := UiKit.label("같은 와이파이 (중계 서버 없이)", 16, Color("7dffa0"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.wide(head, 8.0, 20.0)

	# 왼쪽: 방 만들기
	var can_host := not OS.has_feature("web")
	var host := _button("방 만들기", _host)
	UiKit.place(host, Vector2(0.5, 0), Vector2(-200, 50), Vector2(150, 26))
	host.disabled = not can_host
	var host_hint := UiKit.label("이 기기가 서버가 됩니다.\n초대 코드를 친구에게 알려 주세요." if can_host
		else "브라우저는 방을 만들 수 없습니다.\nPC·앱에서 만든 방에 참가하세요.", 9, UiKit.DIM)
	host_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(host_hint)
	UiKit.place(host_hint, Vector2(0.5, 0), Vector2(-210, 82), Vector2(170, 40))

	# 오른쪽: 코드 넣기 숫자판
	_shown = UiKit.label("", 14, UiKit.GOLD)
	_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_shown)
	UiKit.place(_shown, Vector2(0.5, 0), Vector2(20, 34), Vector2(180, 18))
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "←"]
	for i in keys.size():
		var k: String = keys[i]
		var b := _button(k, func(): _press(k))
		UiKit.place(b, Vector2(0.5, 0), Vector2(50 + (i % 3) * 42, 56 + (i / 3) * 24), Vector2(38, 20))
	var go := _button("참가", _join)
	UiKit.place(go, Vector2(0.5, 0), Vector2(50, 156), Vector2(122, 22))

	_note = UiKit.label("", 9, Color("ffb36b"))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	UiKit.wide(_note, 184.0, 24.0)
	if LanCode.web_blocked():
		_note.text = "https 주소에서는 같은 와이파이 방에 붙을 수 없습니다 — PC 주소(http://…:8060)로 여세요"
	var ret := _button("돌아가기", func(): back.emit())
	UiKit.place(ret, Vector2(0.5, 1), Vector2(-50, -30), Vector2(100, 22))
	_refresh()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(b, 12)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(Color("7dffa0")))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("disabled", UiKit.panel_style(UiKit.BORDER))
	b.pressed.connect(cb)
	add_child(b)
	return b


func _press(k: String) -> void:
	if k == "←":
		_code = _code.left(-1)
	elif _code.length() < 15:
		_code += k
	_refresh()


func _refresh() -> void:
	_shown.text = "초대 코드: " + (_code if _code != "" else "_")


func set_code(c: String) -> void:
	_code = c
	_refresh()


func _host() -> void:
	hosted.emit()


func _join() -> void:
	var url := LanCode.url_for(_code)
	if url == "":
		_note.text = "코드가 잘못됐습니다 (숫자, 또는 192.168.0.12 같은 주소)"
		return
	joined.emit(url)
