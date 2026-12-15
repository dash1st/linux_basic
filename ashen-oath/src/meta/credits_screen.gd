class_name CreditsScreen
extends Control
## 크레딧·라이선스 화면 (타이틀 오른쪽 위 i 아이콘 또는 I 키). 0.20.16 — 글은 모두 영어, 작은 글씨(제목 10·본문 8)
##   그림·글꼴을 만든 사람과 라이선스, 그리고 오픈소스 라이선스가 요구하는 전문을 보여 준다:
##   - Galmuri 글꼴: SIL OFL 1.1 전문 (assets/fonts/galmuri/OFL.txt — 내보내기 include_filter로 함께 넣음)
##   - Godot 엔진과 그 안의 서드파티 구성요소: Engine이 들고 있는 저작권·라이선스 글을 그대로
##   길어서 ScrollContainer(터치로 끌어 넘김)에 넣고 몇 덩어리 Label로 나눈다.

signal closed

const OFL_PATH := "res://assets/fonts/galmuri/OFL.txt"

## [이름, 만든 이, 라이선스, 주소, 어디에 썼나]
const ART := [
	["16x16 DungeonTileset II", "0x72 (Robert)", "CC0 1.0", "https://0x72.itch.io/dungeontileset-ii", "floors, walls, heroes, monsters, weapons, items"],
	["16x16 Enchanted Forest Characters", "Superdark", "free for commercial use", "https://superdark.itch.io/enchanted-forest-characters", "forest monsters, golem, troll, mercenaries"],
	["16x16 Free NPC Pack", "Superdark", "free for commercial use", "https://superdark.itch.io/16x16-free-npc-pack", "merchant, captives, blacksmith"],
	["CR+ TileSet", "AnriTool", "CC0", "https://anritool.itch.io/cr-tileset", "characters (via Dajeki's sheets)"],
	["Size-sorted character sheets", "Dajeki", "compilation of the above", "https://itch.io/post/7382123", "plague doctor, ghost, werewolf and more"],
	["Red demon attack frames", "gelezo43", "used with permission", "https://itch.io/post/14696304", "Ashen Lord attack poses"],
]

var _scroll: ScrollContainer
var _body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d0b10")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var head := UiKit.label("Credits & Licenses", 10, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(head)
	UiKit.wide(head, 4.0, 16.0)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 16
	_scroll.offset_right = -16
	_scroll.offset_top = 24
	_scroll.offset_bottom = -28
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 2)
	_scroll.add_child(_body)

	_section("Ashen Oath v%s" % ProjectSettings.get_setting("application/config/version", ""))
	_text("Game design, code, music and sound effects by the developer. All music and sound effects are synthesized in code.", UiKit.DIM)

	_section("Art")
	for a: Array in ART:
		_text("%s by %s  [%s]" % [a[0], a[1], a[2]])
		_text("    Used for: %s — %s" % [a[4], a[3]], UiKit.DIM)

	_section("Font")
	_text("Galmuri — Lee Minseo (quiple)  [SIL Open Font License 1.1]")
	_text("    https://github.com/quiple/galmuri", UiKit.DIM)
	_long(ofl_text())

	_section("Engine")
	_text("Made with Godot Engine — https://godotengine.org/license", UiKit.DIM)
	_long(godot_text())

	var back := Button.new()
	back.text = "Close" if UiKit.is_touch() else "Close (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(back, 10)
	back.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.BORDER))
	back.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	back.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	back.pressed.connect(close)
	add_child(back)
	UiKit.place(back, Vector2(0.5, 1), Vector2(-40, -22), Vector2(80, 18))


## OFL 전문 (파일이 없으면 빈 글 — 테스트가 잡는다)
static func ofl_text() -> String:
	var f := FileAccess.open(OFL_PATH, FileAccess.READ)
	return f.get_as_text() if f != null else ""


## Godot 엔진 라이선스 + 들어 있는 서드파티 구성요소의 저작권과 라이선스 전문
static func godot_text() -> String:
	var out := PackedStringArray()
	out.append(Engine.get_license_text())
	out.append("— Third-party components —")
	for c: Dictionary in Engine.get_copyright_info():
		out.append("■ " + str(c.get("name", "")))
		for part: Dictionary in c.get("parts", []):
			for line in part.get("copyright", []):
				out.append("  © " + str(line))
			var lic := str(part.get("license", ""))
			out.append("  License: " + lic)
	out.append("— License texts —")
	var info := Engine.get_license_info()
	for key: String in info:
		out.append("■ " + key)
		out.append(str(info[key]))
	return "\n".join(out)


func _section(t: String) -> void:
	var l := UiKit.label(t, 10, UiKit.GOLD)
	_body.add_child(l)


func _text(t: String, col: Color = Color("e8e0d0")) -> void:
	var l := UiKit.label(t, 8, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 10
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(l)


## 긴 글: 한 Label이 너무 커지지 않게 문단 묶음으로 나눔
func _long(t: String) -> void:
	var chunk := PackedStringArray()
	var n := 0
	for line in t.split("\n"):
		chunk.append(line)
		n += line.length()
		if n > 3000:
			_text("\n".join(chunk), UiKit.DIM)
			chunk.clear()
			n = 0
	if chunk.size() > 0:
		_text("\n".join(chunk), UiKit.DIM)


func close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_ESCAPE or k == KEY_I:
			close()
			get_viewport().set_input_as_handled()
		elif k == KEY_DOWN or k == KEY_S:
			_scroll.scroll_vertical += 40
		elif k == KEY_UP or k == KEY_W:
			_scroll.scroll_vertical -= 40
		elif k == KEY_PAGEDOWN:
			_scroll.scroll_vertical += 200
		elif k == KEY_PAGEUP:
			_scroll.scroll_vertical -= 200
