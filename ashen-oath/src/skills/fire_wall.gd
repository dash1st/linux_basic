class_name FireWall
extends Node2D
## 0.20.11 원소술사 Q — 파이어월이 남기는 불길. 술사가 지나간 자리에 SPACING마다 불꽃 한 점이 생겨
## seg_life초 동안 타오른다 (점마다 따로 — 먼저 생긴 쪽부터 꺼짐). 불길을 지나는 적은 TICK마다 계속 피해 + 화상.
## visual_only = 동료 화면 모습 (피해 없음, 동료 화면의 피해는 주인이 보낸다)

const SPACING := 7.0
const TICK := 0.35

var follow: Node2D
## 점을 까는 남은 시간 (>0이면 follow 자리를 따라 깐다)
var lay_t := 0.0
var seg_life := 9.0
var width := 11.0
var damage := 9.0
var crit := false
var visual_only := false
var enemies: EnemyManager

## [자리, 남은 시간]
var points: Array = []
var _hit := {}
var _tick := 0.0
var _t := 0.0


func _ready() -> void:
	z_index = 0


func lay(p: Vector2) -> void:
	if points.is_empty() or (points[-1][0] as Vector2).distance_to(p) >= SPACING:
		points.append([p, seg_life])


func _physics_process(delta: float) -> void:
	_t += delta
	if lay_t > 0.0:
		lay_t -= delta
		if is_instance_valid(follow):
			lay(follow.global_position)
	for pt in points:
		pt[1] -= delta
	while not points.is_empty() and points[0][1] <= 0.0:
		points.pop_front()
	if points.is_empty() and lay_t <= 0.0:
		queue_free()
		return
	queue_redraw()
	if visual_only or enemies == null:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	var now := Time.get_ticks_msec()
	var seen := {}
	for pt in points:
		for e in enemies.in_radius(pt[0] - Vector2(0, 4), width):
			var id := e.get_instance_id()
			if seen.has(id) or int(_hit.get(id, 0)) > now:
				continue
			seen[id] = true
			_hit[id] = now + int(TICK * 1000.0) - 20
			RunStats.src = "skill"
			var keep := Enemy.element
			Enemy.element = "fire"
			e.take_damage(damage, Vector2.ZERO, 0.0, crit)
			Enemy.element = keep
	RunStats.src = ""


func _draw() -> void:
	var n := points.size()
	for i in n:
		var pt: Array = points[i]
		var p: Vector2 = pt[0] - global_position
		var left: float = pt[1]
		var k := clampf(left / 1.2, 0.0, 1.0)           # 꺼질 때 작아짐
		var born := clampf((seg_life - left) / 0.15, 0.0, 1.0)  # 생길 때 솟음
		var s := k * born
		if s <= 0.01:
			continue
		var fl := 0.75 + 0.25 * sin(_t * 17.0 + i * 1.7)
		# 바닥 불빛
		draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, width * 0.95 * s, Color(1.9, 0.6, 0.15, 0.32))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 불꽃 혀 (바깥 주황 → 안 노랑)
		var h := (13.0 + 5.0 * sin(_t * 11.0 + i * 2.3)) * s * fl
		var w := 5.0 * s
		if h < 1.5 or w < 0.8:
			continue  # 너무 작으면 삼각형이 깨진다
		draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, -h), p + Vector2(w, 0)]), Color(2.0, 0.65, 0.15, 0.85))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.5, 0), p + Vector2(0, -h * 0.6), p + Vector2(w * 0.5, 0)]), Color(2.4, 1.8, 0.6, 0.9))
		if i % 3 == 0:
			var ey := fmod(_t * 30.0 + i * 7.0, 22.0)
			draw_circle(p + Vector2(sin(_t * 5.0 + i) * 3.0, -h - ey * 0.6), 0.8, Color(2.2, 1.2, 0.4, 1.0 - ey / 22.0))
