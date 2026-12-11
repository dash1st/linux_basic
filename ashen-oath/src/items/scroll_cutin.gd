class_name ScrollCutin
extends CanvasLayer
## 주문서 컷인 (0.19 Phase 3): 화면이 멈추고 가운데에 띠 + 큰 이름 + 빛줄기가 펼쳐진 뒤 닫힌다.
## 게임이 멈춘 동안에도 돈다 (실제 시간 기준). 다른 사람이 쓴 주문서도 같은 컷인이 뜬다.

signal finished

const TIME := 0.95

static var active := false

var title := ""
var sub := ""
var color := Color.WHITE
var _t := 0.0
var _view: Control
var _label: Label
var _sub: Label


func _ready() -> void:
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = true
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_band)
	add_child(_view)
	_label = UiKit.label(title, 24, color)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view.add_child(_label)
	UiKit.wide(_label, 112.0, 30.0)
	_sub = UiKit.label(sub, 10, Color(1, 1, 1, 0.85))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view.add_child(_sub)
	UiKit.wide(_sub, 144.0, 12.0)
	Sfx.play("evolve")


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.05)
	var k := clampf(_t / 0.18, 0.0, 1.0)
	var out := clampf((_t - (TIME - 0.2)) / 0.2, 0.0, 1.0)
	_label.pivot_offset = _label.size / 2.0
	_label.scale = Vector2.ONE * lerpf(2.4, 1.0, ease(k, 0.4))
	_label.position.x = lerpf(-60.0, 0.0, k) + out * 80.0
	_label.modulate.a = k * (1.0 - out)
	_sub.modulate.a = clampf((_t - 0.15) / 0.15, 0.0, 1.0) * (1.0 - out)
	_view.queue_redraw()
	if _t >= TIME:
		active = false
		finished.emit()
		queue_free()


func _draw_band() -> void:
	var sz := _view.size
	var k := clampf(_t / 0.15, 0.0, 1.0)
	var out := clampf((_t - (TIME - 0.2)) / 0.2, 0.0, 1.0)
	var h := 56.0 * k * (1.0 - out)
	_view.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.35 * (1.0 - out)))
	var c := sz / 2.0
	# 빛줄기
	for i in 14:
		var a := TAU * i / 14.0 + _t * 0.8
		var r1 := 30.0 + _t * 60.0
		var r2 := r1 + 140.0
		_view.draw_line(c + Vector2.from_angle(a) * r1, c + Vector2.from_angle(a) * r2, Color(color.r, color.g, color.b, 0.25 * (1.0 - out)), 3.0)
	_view.draw_rect(Rect2(0, c.y - h / 2.0, sz.x, h), Color(0.05, 0.04, 0.08, 0.9))
	_view.draw_rect(Rect2(0, c.y - h / 2.0, sz.x, 2), color)
	_view.draw_rect(Rect2(0, c.y + h / 2.0 - 2, sz.x, 2), color)
	# 가운데 두루마리 문양
	var rr := 22.0 * k * (1.0 - out)
	_view.draw_arc(Vector2(64, c.y), rr, 0, TAU, 24, color, 2.0)
	_view.draw_arc(Vector2(sz.x - 64, c.y), rr, 0, TAU, 24, color, 2.0)
