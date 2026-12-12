class_name DifficultyPicker
extends Control
## 타이틀 왼쪽 위 난이도 고르기: 버튼을 누르거나 ↑↓(W·S)로 열린 난이도를 돌아가며 고른다.
## 아래 한 줄: 배율 요약 (다 열리지 않았으면 다음 단계 여는 법)

signal changed(level: int)

var _btn: Button
var _tag: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn = Button.new()
	_btn.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(_btn, 10)
	_btn.pressed.connect(func(): step(1))
	add_child(_btn)
	UiKit.place(_btn, Vector2.ZERO, Vector2.ZERO, Vector2(104, 18))
	_tag = UiKit.label("", 8, UiKit.DIM)
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag)
	UiKit.place(_tag, Vector2.ZERO, Vector2(1, 19), Vector2(104, 10))
	_tag.clip_text = true
	refresh()


## 열린 단계 안에서 돌아가며 (끝에서 처음으로)
func step(dir: int) -> void:
	var n := Difficulty.opened() + 1
	var lv := (Difficulty.selected() + dir + n) % n
	Difficulty.select(lv)
	Sfx.play("ping")
	refresh()
	changed.emit(lv)


func refresh() -> void:
	var lv := Difficulty.selected()
	var d := Difficulty.info(lv)
	var c: Color = d["color"]
	_btn.text = "난이도 ◀ %s ▶" % d["name"]
	_btn.add_theme_color_override("font_color", c)
	_btn.add_theme_color_override("font_hover_color", c.lightened(0.3))
	_btn.add_theme_stylebox_override("normal", UiKit.panel_style(c.darkened(0.3)))
	_btn.add_theme_stylebox_override("hover", UiKit.panel_style(c))
	_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	_btn.tooltip_text = str(d["desc"])
	var t := "↑↓ 바꾸기 · 잿불 %s배" % _num(d["ember"])
	_btn.tooltip_text += "\n적 체력 %s배 · 공격 %s배" % [_num(d["hp"]), _num(d["dmg"])]
	if lv == Difficulty.opened() and lv < Difficulty.count() - 1:
		_btn.tooltip_text += "\n정복하면 %s 열림" % Difficulty.label(lv + 1)
	_tag.text = t
	_tag.add_theme_color_override("font_color", c.darkened(0.1))


static func _num(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")
