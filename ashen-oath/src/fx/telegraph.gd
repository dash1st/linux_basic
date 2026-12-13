class_name Telegraph
extends Node2D
## 보스 공격 예고: 바닥에 붉은 원(안쪽이 차오름) 또는 직선. duration 뒤 사라진다.
## 바닥 층(Main.floor_layer)에 붙인다 — 바닥 위, 캐릭터 아래.
## follow를 주면 그 노드를 따라다니다가 lock()하면 그 자리에 고정된다.

var radius := 30.0
var duration := 1.0
var color := Color(2.0, 0.35, 0.3)
## 직선 예고: dir·length가 있으면 원 대신 선
var dir := Vector2.ZERO
var length := 0.0
## 직선 폭 (0이면 가는 조준선, >0이면 그 폭의 피해 띠)
var width := 0.0
var follow: Node2D
var follow_speed := 6.0
## 차오름을 멈추고 테두리만 (따라다니는 중)
var tracking := false
## 협동: 번호(방장이 붙임)와 고정될 때 알릴 곳
var net_id := 0
static var on_lock: Callable
var _t := 0.0


static func circle(parent: Node, pos: Vector2, r: float, time: float, col: Color = Color(2.0, 0.35, 0.3)) -> Telegraph:
	var t := Telegraph.new()
	t.position = pos
	t.radius = r
	t.duration = time
	t.color = col
	parent.add_child(t)
	return t


static func line(parent: Node, from: Vector2, direction: Vector2, len: float, time: float, col: Color = Color(1.8, 1.8, 1.8)) -> Telegraph:
	var t := Telegraph.new()
	t.position = from
	t.dir = direction.normalized()
	t.length = len
	t.duration = time
	t.color = col
	parent.add_child(t)
	return t


## 따라다니기를 멈추고 seconds 동안 차오른 뒤 사라진다
func lock(seconds: float) -> void:
	if net_id != 0 and on_lock.is_valid():
		on_lock.call(net_id, global_position, seconds)
	tracking = false
	follow = null
	_t = 0.0
	duration = seconds


func progress() -> float:
	return clampf(_t / maxf(duration, 0.01), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if tracking:
		if is_instance_valid(follow):
			global_position = global_position.lerp(follow.global_position, clampf(follow_speed * delta, 0.0, 1.0))
	else:
		_t += delta
		if _t >= duration:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var blink := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
	if length > 0.0 and width > 0.0:
		var n := dir.orthogonal() * width / 2.0
		var end2 := dir * length
		var band := PackedVector2Array([n, end2 + n, end2 - n, -n])
		draw_colored_polygon(band, Color(color, 0.12))
		var fill := dir * length * progress()
		draw_colored_polygon(PackedVector2Array([n, fill + n, fill - n, -n]), Color(color, 0.3))
		draw_polyline(PackedVector2Array([n, end2 + n, end2 - n, -n, n]), Color(color, 0.8 * blink), 1.0)
		return
	if length > 0.0:
		var end := dir * length
		var w := 2.0 + 3.0 * progress()
		draw_line(Vector2.ZERO, end, Color(color, 0.25 * blink), w + 2.0)
		draw_line(Vector2.ZERO, end, Color(color, 0.6 * blink), 1.0)
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, radius, Color(color, 0.12))
	if not tracking:
		draw_circle(Vector2.ZERO, radius * progress(), Color(color, 0.3))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, 0.8 * blink), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
