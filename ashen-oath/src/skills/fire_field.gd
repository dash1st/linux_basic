class_name FireField
extends Node2D
## 0.20.11 원소술사 E(불) — 화염 장판. 화면 가운데(쓴 자리)에 화면을 거의 채우는 타원 불바다.
## 처음 FULL_T초는 꽉 찬 크기, 그 뒤 끝날 때까지 점점 작아져 사라진다.
## TICK마다 안의 적에게 피해 — 몬스터 레벨(층 + 엘리트 2 + 보스 3)마다 +LEVEL_BONUS (센 놈일수록 더 아프게) + 화상.

const TICK := 0.5
const FULL_T := 2.5
const LEVEL_BONUS := 0.4

var rx := 210.0
var ry := 120.0
var life := 9.0
var damage := 8.0
var crit := false
var floor_num := 1
var visual_only := false
var enemies: EnemyManager

var _t := 0.0
var _tick := 0.2
var _tongues: Array = []


func _ready() -> void:
	z_index = 0
	for i in 70:
		# 타원 안 고른 자리 (반지름 비율, 각도, 위상)
		_tongues.append([sqrt(randf()) * 0.95, randf() * TAU, randf() * TAU, randf_range(0.7, 1.3)])


## 지금 크기 비율 (1 → 0)
func scale_k() -> float:
	if _t <= FULL_T:
		return 1.0
	return clampf(1.0 - (_t - FULL_T) / maxf(life - FULL_T, 0.1), 0.0, 1.0)


func contains(p: Vector2) -> bool:
	var k := scale_k()
	if k <= 0.0:
		return false
	var d := p - global_position
	return pow(d.x / (rx * k), 2.0) + pow(d.y / (ry * k), 2.0) <= 1.0


static func level_mult(e: Enemy, floor_n: int) -> float:
	return 1.0 + LEVEL_BONUS * (Elements.monster_level(e, floor_n) - 1)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()
	if visual_only or enemies == null:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	var keep := Enemy.element
	Enemy.element = "fire"
	for e: Enemy in enemies.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.untargetable or not contains(e.global_position):
			continue
		RunStats.src = "skill"
		e.take_damage(damage * level_mult(e, floor_num), Vector2.ZERO, 0.0, crit)
	Enemy.element = keep
	RunStats.src = ""


func _draw() -> void:
	var k := scale_k()
	if k <= 0.0:
		return
	var grow := clampf(_t / 0.25, 0.0, 1.0)
	var a := rx * k * grow
	var b := ry * k * grow
	var fade := clampf((life - _t) / 0.6, 0.0, 1.0)
	# 겹친 타원 (바깥 붉음 → 안 노랑)
	for layer in [[1.0, Color(1.6, 0.35, 0.1, 0.22)], [0.8, Color(1.9, 0.6, 0.15, 0.22)], [0.55, Color(2.2, 1.1, 0.3, 0.22)], [0.3, Color(2.4, 1.7, 0.6, 0.2)]]:
		var r: float = layer[0]
		var c: Color = layer[1]
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, b / maxf(a, 0.1)))
		draw_circle(Vector2.ZERO, a * r, Color(c, c.a * fade))
	draw_arc(Vector2.ZERO, a, 0, TAU, 64, Color(2.2, 0.9, 0.3, 0.7 * fade), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 일렁이는 불꽃 혀들
	for tg in _tongues:
		var pos := Vector2(cos(tg[1]) * a, sin(tg[1]) * b) * float(tg[0])
		var h := (10.0 + 7.0 * sin(_t * 9.0 + float(tg[2]))) * float(tg[3]) * (0.5 + 0.5 * k)
		var w := 4.0 * float(tg[3])
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-w, 0), pos + Vector2(0, -h), pos + Vector2(w, 0)]), Color(2.1, 0.7, 0.15, 0.75 * fade))
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-w * 0.45, 0), pos + Vector2(0, -h * 0.55), pos + Vector2(w * 0.45, 0)]), Color(2.4, 1.8, 0.6, 0.85 * fade))
