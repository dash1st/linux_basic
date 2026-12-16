class_name PoisonCloud
extends Weapon
## 0.21.2 독 연기 (그림자 사냥꾼 4번째 무기): 가까운 적 발밑에 독 연기를 터뜨린다 (amount개, 서로 다른 적).
## 연기는 LIFE초 동안 TICK마다 안의 적에게 피해(damage()) + 둔화. 크기 = area().
## 갈래: "venom" 맹독(연기 안 적 약점 노출: 받는 피해 +25%) / "fog" 짙은 안개(연기가 1.5배 오래)

const LIFE := 3.0
const TICK := 0.5
const RANGE := 170.0


func fire() -> bool:
	var c := player.global_position
	var picks: Array[Enemy] = []
	for e in enemies.in_radius(c, RANGE):
		if picks.size() >= amount():
			break
		if picks.all(func(p): return p.global_position.distance_to(e.global_position) > area()):
			picks.append(e)
	if picks.is_empty():
		return false
	act_pts = []
	for e in picks:
		spawn_cloud(world, e.global_position, area(), LIFE * (1.5 if has("fog") else 1.0), self)
		act_pts.append(e.global_position)
	return true


static func spawn_cloud(parent: Node, at: Vector2, radius: float, life: float, w: PoisonCloud) -> void:
	if parent == null:
		return
	var cl := Cloud.new()
	cl.position = at
	cl.radius = radius
	cl.life = life
	cl.weapon = w
	parent.add_child(cl)


func tick(at: Vector2, radius: float) -> void:
	for e in enemies.in_radius(at, radius):
		RunStats.src = def.id
		e.take_damage(damage(), Vector2.ZERO, 0.0, false, false)
		e.slow_t = maxf(e.slow_t, 0.6)
		if has("venom"):
			e.expose(1.0)


class Cloud extends Node2D:
	var radius := 24.0
	var life := 3.0
	var weapon: PoisonCloud  ## null = 협동 상대 화면의 그림만
	var _t := 0.0
	var _tick := 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = TICK
			if weapon != null and is_instance_valid(weapon):
				weapon.tick(global_position, radius)
		if _t >= life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(minf(_t / 0.3, (life - _t) / 0.5), 0.0, 1.0)
		for i in 7:
			var ang := TAU * i / 7.0 + _t * 0.6
			var p := Vector2(cos(ang) * radius * 0.55, sin(ang) * radius * 0.35)
			draw_circle(p, radius * (0.42 + 0.08 * sin(_t * 3.0 + i)), Color(0.45, 0.85, 0.3, 0.22 * a))
		draw_circle(Vector2.ZERO, radius * 0.5, Color(0.55, 1.0, 0.35, 0.18 * a))
