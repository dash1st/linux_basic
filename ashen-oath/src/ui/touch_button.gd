class_name TouchButton
extends Control
## 터치 버튼 하나 (동그라미). TouchControls가 위치·입력을 관리하고, 여기서는 그리기만 한다.

var action := ""
var text := ""
var radius := 18.0
## 남은 대기 비율 (1이면 못 씀, 0이면 사용 가능)
var ratio := 0.0
## 발동 중 / 눌림 / 빛남(분노 가득 등)
var active := false
var pressed := false
var glow := false

var _label: Label
var _t := 0.0


func _init(act: String, txt: String, r: float) -> void:
	action = act
	text = txt
	radius = r
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_label = UiKit.label(text, 12 if text.length() <= 1 else 10, UiKit.TEXT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size = Vector2(radius * 2.0, radius * 2.0)
	add_child(_label)


func set_text(t: String) -> void:
	if t != text and _label != null:
		text = t
		_label.text = t
		UiKit.apply_font(_label, 12 if t.length() <= 1 else 10)


func center() -> Vector2:
	return get_global_rect().get_center()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var fill := Color(0.08, 0.07, 0.1, 0.55)
	var edge := Color(UiKit.BORDER, 0.9)
	if active:
		edge = UiKit.GOLD
	if glow:
		edge = UiKit.GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 8.0))
	if pressed:
		fill = Color(0.4, 0.35, 0.5, 0.7)
	draw_circle(c, radius, fill)
	if ratio > 0.0:
		# 대기 중: 남은 만큼 어두운 부채꼴
		var pts := PackedVector2Array([c])
		var steps := 20
		for i in steps + 1:
			pts.append(c + Vector2.from_angle(-PI / 2.0 + TAU * ratio * i / steps) * radius)
		draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
	draw_arc(c, radius, 0, TAU, 28, edge, 1.5)
	_label.modulate.a = 0.5 if ratio > 0.0 else 1.0
