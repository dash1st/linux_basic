class_name SnareTrap
extends Weapon
## 사냥 덫 (레인저): 가까운 적 발밑에 덫을 놓는다. 적이 밟으면 탁 — 피해 + 묶임(기절, 보스는 짧게). 8초 동안 남음.
## 한꺼번에 깔린 덫은 개수 x3까지 (오래된 것부터 사라짐).
## 갈래: 가시 덫(터지며 둘레를 모두 묶음, 스킬 쓰면 즉시 설치) / 독 덫(피해 x1.5 + 4초 약점 노출).

const RANGE := 150.0
const LIFE := 8.0
const STUN := 1.2


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	pool = pool.filter(func(e): return e.def.prop == "")
	if pool.is_empty():
		return false
	var mine := world.get_children().filter(func(c): return c is Trap and not c.ghost)
	for i in amount():
		var at: Vector2 = pool[randi() % pool.size()].global_position
		act_pts.append(at)
		var tr := Trap.new()
		tr.position = at
		tr.damage = damage()
		tr.radius = area()
		tr.burst = has("skill_fire")
		tr.poison = has("mark")
		tr.enemies = enemies
		world.add_child(tr)
		mine.append(tr)
	while mine.size() > amount() * 3:
		mine.pop_front().queue_free()
	Sfx.play("charge")
	return true


## 바닥의 덫. ghost = 상대 화면용 (그림만, 밟혀도 안 터짐 — 상대 화면에서 터진 건 피해 쪽에서 정해짐)
class Trap extends Node2D:
	var damage := 20.0
	var radius := 18.0
	var burst := false
	var poison := false
	var ghost := false
	var enemies: EnemyManager
	var _t := 0.0
	var _snap := -1.0

	func _ready() -> void:
		z_index = 2

	func _physics_process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _snap >= 0.0:
			_snap += delta
			if _snap > 0.35:
				queue_free()
			return
		if _t > SnareTrap.LIFE:
			queue_free()
			return
		if ghost or _t < 0.3 or enemies == null:
			return
		var hits := enemies.in_radius(global_position, 8.0).filter(func(e): return e.def.prop == "" and not e.def.hover)
		if hits.is_empty():
			return
		_snap = 0.0
		var targets: Array = enemies.in_radius(global_position, radius * 1.6) if burst else hits.slice(0, 1)
		for e: Enemy in targets:
			if e.dead or e.def.prop != "":
				continue
			e.stun(SnareTrap.STUN * (0.3 if e is Boss else 1.0))
			if poison:
				e.expose(4.0)
			RunStats.src = "snare"
			e.take_damage(damage * (1.5 if poison else 1.0), Vector2.ZERO, 0.0)
		Fx.ring(get_parent(), global_position, radius * (1.6 if burst else 0.8), Color(1.6, 1.4, 0.8), 0.25)
		Sfx.play("parry_thump")

	func _draw() -> void:
		var shut := _snap >= 0.0
		var a := 1.0 if not shut else clampf(1.0 - _snap / 0.35, 0.0, 1.0)
		var jaw := 2.0 if shut else 6.0
		var col := Color(0.55, 0.55, 0.6, a) if not poison else Color(0.5, 0.75, 0.4, a)
		draw_arc(Vector2.ZERO, 6.0, 0, TAU, 14, Color(0.3, 0.28, 0.25, 0.8 * a), 1.5)
		for k in 5:
			var x := -6.0 + k * 3.0
			draw_line(Vector2(x, -jaw * 0.5), Vector2(x + 1.5, -jaw * 0.5 - 2.0), col, 1.0)
			draw_line(Vector2(x, jaw * 0.5), Vector2(x + 1.5, jaw * 0.5 + 2.0), col, 1.0)
		if not shut and _t > 0.3:
			draw_circle(Vector2.ZERO, 1.2, Color(1.4, 0.6, 0.3, 0.6 + 0.4 * sin(_t * 6.0)))
