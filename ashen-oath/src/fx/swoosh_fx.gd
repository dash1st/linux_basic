class_name SwooshFx
extends Node2D
## 방패 밀치기 연출: 부채꼴로 휩쓰는 빛.

var radius := 30.0
var direction := Vector2.RIGHT
var half_angle := 1.2
var duration := 0.18
var color := Color("ffe8a3")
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
	var base := direction.angle()
	var sweep := lerpf(-half_angle, half_angle, ease(k, 0.5))
	var a0 := base - half_angle
	var c := color
	# 지나간 자리: 옅은 부채꼴
	var pts := PackedVector2Array([Vector2.ZERO])
	var steps := 14
	for i in steps + 1:
		var a := lerpf(a0, base + sweep, float(i) / steps)
		pts.append(Vector2.from_angle(a) * radius)
	c.a = 0.28 * (1.0 - k)
	if pts.size() >= 3:
		draw_colored_polygon(pts, c)
	# 앞쪽 날: 진한 호
	c.a = 1.0 - k * 0.6
	draw_arc(Vector2.ZERO, radius, a0, base + sweep, steps, c, 2.0)
	draw_line(Vector2.ZERO, Vector2.from_angle(base + sweep) * radius, c, 1.0)
