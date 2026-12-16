class_name TeslaCoil
extends Weapon
## 0.21.2 번개 코일 (드워프 연금술사 4번째 무기): 발밑에 번개 코일을 세운다. 코일은 LIFE초 동안 ZAP초마다
## area() 반경 안 가까운 적 amount마리에게 번개를 쏜다. 둘레에 적이 없으면 세우지 않는다.
## 갈래: "overcharge" 과충전(사라질 때 폭발, 반경 안 피해 x3) / "chain" 연쇄(번개가 옆 적 하나로 튐, 피해 70%)

const LIFE := 5.0
const ZAP := 0.6


func fire() -> bool:
	if enemies.in_radius(player.global_position, area()).is_empty():
		return false
	spawn_coil(world, player.global_position, area(), self)
	return true


static func spawn_coil(parent: Node, at: Vector2, radius: float, w: TeslaCoil) -> void:
	if parent == null:
		return
	var c := Coil.new()
	c.position = at
	c.radius = radius
	c.weapon = w
	parent.add_child(c)


func zap(at: Vector2, radius: float) -> void:
	var src := at - Vector2(0, 14)
	var near := enemies.in_radius(at, radius)
	near.sort_custom(func(a, b): return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for i in mini(amount(), near.size()):
		var e: Enemy = near[i]
		RunStats.src = def.id
		e.take_damage(damage(), e.global_position - at, knockback())
		Fx.bolt(world, src, e.body_center(), Color(1.4, 1.8, 2.6))
		if has("chain"):
			var next: Enemy = null
			for cand in enemies.in_radius(e.global_position, 50.0):
				if cand != e and not cand.dead:
					next = cand
					break
			if next != null:
				next.take_damage(damage() * 0.7, Vector2.ZERO, 0.0)
				Fx.bolt(world, e.body_center(), next.body_center(), Color(1.2, 1.6, 2.4))
	if not near.is_empty():
		Sfx.play("thunder")


func burst(at: Vector2, radius: float) -> void:
	for e in enemies.in_radius(at, radius):
		RunStats.src = def.id
		e.take_damage(damage() * 3.0, e.global_position - at, knockback() * 2.0)
	Fx.ring(world, at, radius, Color(1.4, 1.8, 2.6), 0.3)
	Sfx.play("explode")


class Coil extends Node2D:
	var radius := 60.0
	var weapon: TeslaCoil  ## null = 협동 상대 화면의 그림만
	var _t := 0.0
	var _zap := 0.2

	func _physics_process(delta: float) -> void:
		_t += delta
		_zap -= delta
		var alive := weapon != null and is_instance_valid(weapon)
		if _zap <= 0.0:
			_zap = ZAP
			if alive:
				weapon.zap(global_position, radius)
		if _t >= LIFE:
			if alive and weapon.has("overcharge"):
				weapon.burst(global_position, radius)
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a := clampf((LIFE - _t) / 0.4, 0.0, 1.0)
		draw_rect(Rect2(-3, -4, 6, 4), Color(0.35, 0.3, 0.3, a))
		draw_rect(Rect2(-1, -14, 2, 10), Color(0.75, 0.55, 0.3, a))
		for i in 3:
			draw_line(Vector2(-3, -6 - i * 3), Vector2(3, -7 - i * 3), Color(0.95, 0.7, 0.35, a), 1.0)
		draw_circle(Vector2(0, -15), 2.0 + 0.5 * sin(_t * 20.0), Color(1.4, 1.8, 2.6, a))
		var pts := PackedVector2Array()
		for i in 33:
			var ang := TAU * i / 32.0
			pts.append(Vector2(cos(ang) * radius, sin(ang) * radius * 0.62))
		draw_polyline(pts, Color(0.6, 0.8, 1.4, 0.18 * a), 1.0)
