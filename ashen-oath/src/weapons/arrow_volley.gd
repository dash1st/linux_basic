class_name ArrowVolley
extends Weapon
## 화살비 (레인저): 가까운 적 무리 위에 붉은 원 예고 → 0.5초 뒤 화살이 세 번 쏟아짐 (안의 적 모두).
## 갈래: 폭풍비(범위 x1.4, 패링 성공 시 즉시) / 불화살비(피해 x1.5 + 화상).

const RANGE := 210.0


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	for i in amount():
		var at: Vector2 = pool[randi() % pool.size()].global_position
		act_pts.append(at)
		var r := Rain.new()
		r.position = at
		r.radius = area()
		r.damage = damage()
		r.fire = has("fire")
		r.enemies = enemies
		world.add_child(r)
	return true


## 화살비 한 자리. ghost = 그림만
class Rain extends Node2D:
	var radius := 34.0
	var damage := 10.0
	var fire := false
	var ghost := false
	var enemies: EnemyManager
	var _t := 0.0
	var _waves := 0
	var _drops: Array = []

	func _ready() -> void:
		z_index = 3

	func _physics_process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 1.25:
			queue_free()
			return
		if _t >= 0.5 + _waves * 0.2 and _waves < 3:
			_waves += 1
			for k in 6:
				_drops.append([Vector2.from_angle(randf() * TAU) * randf() * radius, _t])
			if _waves == 1:
				Sfx.play("swing")
			if not ghost and enemies != null:
				for e in enemies.in_radius(global_position, radius):
					RunStats.src = "volley"
					Enemy.element = "fire" if fire else ""
					e.take_damage(damage, Vector2.ZERO, 0.0)
					Enemy.element = ""

	func _draw() -> void:
		if _t < 0.5:
			var k := _t / 0.5
			draw_arc(Vector2.ZERO, radius, 0, TAU, 28, Color(1.6, 0.5, 0.3, 0.5), 1.0)
			draw_circle(Vector2.ZERO, radius * k, Color(1.0, 0.3, 0.2, 0.12))
			return
		var tip := Color(2.0, 1.0, 0.4) if fire else Color(1.6, 1.5, 1.1)
		for d in _drops:
			var age: float = _t - d[1]
			if age > 0.25:
				continue
			var p: Vector2 = d[0]
			var y := -40.0 * (1.0 - age / 0.12) if age < 0.12 else 0.0
			draw_line(p + Vector2(-2, y - 8), p + Vector2(0, y), Color(0.75, 0.55, 0.35), 1.0)
			draw_circle(p + Vector2(0, y), 1.0, tip)
			if age >= 0.12:
				draw_arc(p, 3.0, 0, TAU, 8, Color(tip.r, tip.g, tip.b, 0.5), 1.0)
