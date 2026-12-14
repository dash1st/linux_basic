class_name Blizzard
extends Node2D
## 0.20.11 원소술사 E(얼음) — 블리자드. 화면에 보이는 모든 적을 얼려 멈춘다 (보스는 짧게).
## 피해는 약하다 (멈추는 데 의의). 얼어 있는 동안 적은 얼음빛 (Enemy.freeze_t).
## 이 노드는 화면을 덮는 눈보라 모습만 (LIFE초).

const LIFE := 1.6
const HALF := Vector2(250.0, 145.0)   # 화면 반 크기 + 여유 (뷰포트 480x270)

var _t := 0.0
var _flakes: Array = []


## center를 가운데로 한 화면 안의 적을 얼린다. 얼린 수를 돌려준다
static func cast(enemies: EnemyManager, center: Vector2, secs: float, boss_secs: float, damage: float, crit: bool, floor_num: int) -> int:
	var n := 0
	var rect := Rect2(center - HALF, HALF * 2.0)
	var keep := Enemy.element
	Enemy.element = "ice"
	for e: Enemy in enemies.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.untargetable or not rect.has_point(e.global_position):
			continue
		var s := boss_secs if e.is_boss_unit() else secs
		RunStats.src = "skill"
		e.take_damage(damage * FireField.level_mult(e, floor_num), Vector2.ZERO, 0.0, crit)
		if e.dead:
			continue
		e.stun(s)
		e.freeze_t = maxf(e.freeze_t, s)
		n += 1
	Enemy.element = keep
	RunStats.src = ""
	return n


func _ready() -> void:
	z_index = 30
	for i in 90:
		_flakes.append([Vector2(randf_range(-HALF.x, HALF.x), randf_range(-HALF.y, HALF.y)), randf_range(0.6, 1.4)])


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := clampf(1.0 - _t / LIFE, 0.0, 1.0)
	draw_rect(Rect2(-HALF, HALF * 2.0), Color(0.6, 0.85, 1.2, 0.22 * a))
	var wind := Vector2(-150.0, 90.0)
	for f in _flakes:
		var p: Vector2 = f[0] + wind * _t * float(f[1])
		p.x = fposmod(p.x + HALF.x, HALF.x * 2.0) - HALF.x
		p.y = fposmod(p.y + HALF.y, HALF.y * 2.0) - HALF.y
		var tail := wind.normalized() * 6.0 * float(f[1])
		draw_line(p, p - tail, Color(1.6, 1.9, 2.4, 0.7 * a), 1.0)
		draw_circle(p, 0.9 * float(f[1]), Color(2.0, 2.2, 2.6, 0.9 * a))
