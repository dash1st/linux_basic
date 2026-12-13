class_name ShieldFx
extends Node2D
## 신성한 방패를 두른 캐릭터 주위의 빛나는 육각 고리 (부모 = 캐릭터, 원점 = 발).

var _t := 0.0


func _ready() -> void:
	z_index = 6
	position = Vector2(0, -9)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := 0.55 + 0.25 * sin(_t * 6.0)
	var pts := PackedVector2Array()
	for i in 7:
		pts.append(Vector2.from_angle(_t * 0.8 + TAU * i / 6.0) * 13.0)
	draw_colored_polygon(pts.slice(0, 6), Color(1.2, 1.8, 1.4, 0.12))
	draw_polyline(pts, Color(1.6, 2.2, 1.7, a), 1.0)
