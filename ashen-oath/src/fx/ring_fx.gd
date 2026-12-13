class_name RingFx
extends Node2D
## 퍼져 나가며 사라지는 원 + 안쪽 채움.

var max_radius := 20.0
var color := Color.WHITE
var duration := 0.25
var _t := 0.0


func _ready() -> void:
	z_index = 15


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / duration
	var r := max_radius * (0.35 + 0.65 * ease(k, 0.4))
	var c := color
	c.a = (1.0 - k) * 0.35
	draw_circle(Vector2.ZERO, r, c)
	c.a = 1.0 - k
	draw_arc(Vector2.ZERO, r, 0, TAU, 24, c, 1.5)
