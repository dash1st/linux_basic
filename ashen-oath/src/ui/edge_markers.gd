class_name EdgeMarkers
extends Control
## 화면 밖 중요한 것(보스·성물함·계단)을 화면 가장자리 화살표로 가리킨다.
## source: () -> Array of [월드 좌표 Vector2, 색 Color]

const INSET := 10.0

var source: Callable
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 지금 화면 밖이라 화살표로 그릴 것들 (테스트용) — [화면 좌표, 색]
func offscreen() -> Array:
	var out := []
	if not source.is_valid():
		return out
	var xf := get_viewport().get_canvas_transform()
	var rect := Rect2(Vector2.ZERO, size)
	for item: Array in source.call():
		var sp: Vector2 = xf * (item[0] as Vector2)
		if not rect.grow(-4.0).has_point(sp):
			out.append([sp, item[1]])
	return out


func _draw() -> void:
	var c := size / 2.0
	var inner := Rect2(Vector2(INSET, INSET + 14.0), size - Vector2(INSET * 2.0, INSET * 2.0 + 30.0))
	for item: Array in offscreen():
		var sp: Vector2 = item[0]
		var dir := (sp - c).normalized()
		# 화면 가운데에서 그 방향으로 나가다 안쪽 사각형 테두리에 닿는 점
		var tx := (inner.size.x / 2.0) / maxf(absf(dir.x), 0.001)
		var ty := (inner.size.y / 2.0) / maxf(absf(dir.y), 0.001)
		var p := c + dir * minf(tx, ty)
		var col: Color = item[1]
		col.a = 0.75 + 0.25 * sin(_t * 6.0)
		var n := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([p + dir * 6.0, p - dir * 3.0 + n * 4.0, p - dir * 3.0 - n * 4.0]), col)
