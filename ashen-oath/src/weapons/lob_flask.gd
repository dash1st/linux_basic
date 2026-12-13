class_name LobFlask
extends Node2D
## 연금술사 플라스크 (0.19 Phase 4): from → to로 포물선을 그리며 날아가 떨어지면 land(위치)를 부른다.
## 그림자에 떨어질 자리 표시. ghost여도 그림은 같다 (land는 부르는 쪽에서 비워 둠).

var from := Vector2.ZERO
var to := Vector2.ZERO
var time := 0.5
var height := 30.0
var tint := Color(1.6, 0.7, 0.3)
var big := false
var land: Callable
var _t := 0.0


func _ready() -> void:
	z_index = 12
	position = from


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / time, 0.0, 1.0)
	position = from.lerp(to, k) - Vector2(0, sin(k * PI) * height)
	rotation = _t * 12.0
	queue_redraw()
	if k >= 1.0:
		if land.is_valid():
			land.call(to)
		queue_free()


func _draw() -> void:
	var s := 1.6 if big else 1.0
	# 떨어질 자리 (월드 좌표 → 내 좌표)
	var mark := (to - position).rotated(-rotation)
	draw_arc(mark, 6.0 * s, 0, TAU, 12, Color(tint.r, tint.g, tint.b, 0.35), 1.0)
	draw_rect(Rect2(Vector2(-2, -4) * s, Vector2(4, 6) * s), Color(tint.r * 0.6, tint.g * 0.6, tint.b * 0.6, 0.95))
	draw_rect(Rect2(Vector2(-1, -6) * s, Vector2(2, 2) * s), Color(0.7, 0.6, 0.5))
	draw_circle(Vector2(0, -1) * s, 1.2 * s, tint)
