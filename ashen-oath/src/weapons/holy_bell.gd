class_name HolyBell
extends Weapon
## 0.21.2 빛의 종 (성직자 4번째 무기): 종을 울리면 빛의 물결이 area() 반경까지 퍼지며 닿는 적마다 한 번 피해.
## 물결에 맞은 적 하나마다 체력 HEAL_PER (한 번에 HEAL_MAX까지) 회복. 둘레에 적이 없으면 기다린다.
## 갈래: "blessing" 축복의 종(회복 2배) / "stun" 울림(보스가 아닌 적 0.5초 기절)

const SPREAD := 0.35
const HEAL_PER := 1.0
const HEAL_MAX := 6.0


func fire() -> bool:
	if enemies.in_radius(player.global_position, area()).is_empty():
		return false
	var w := Wave.new()
	w.position = player.global_position - Vector2(0, 6)
	w.radius = area()
	w.weapon = self
	world.add_child(w)
	Sfx.play("ring")
	return true


func hit(e: Enemy, from: Vector2) -> void:
	RunStats.src = def.id
	e.take_damage(damage(), e.global_position - from, knockback())
	if has("stun") and not e.is_boss_unit():
		e.stun(0.5)


func heal_for(n: int) -> void:
	if n <= 0 or player == null or player.dead:
		return
	player.heal(minf(n * HEAL_PER, HEAL_MAX) * (2.0 if has("blessing") else 1.0))


class Wave extends Node2D:
	var radius := 40.0
	var weapon: HolyBell  ## null = 협동 상대 화면의 그림만
	var _t := 0.0
	var _hit := {}
	var _healed := false

	func _physics_process(delta: float) -> void:
		_t += delta
		var r := radius * clampf(_t / SPREAD, 0.0, 1.0)
		if weapon != null and is_instance_valid(weapon):
			for e in weapon.enemies.in_radius(global_position, r):
				if not _hit.has(e):
					_hit[e] = true
					weapon.hit(e, global_position)
			if _t >= SPREAD and not _healed:
				_healed = true
				weapon.heal_for(_hit.size())
		if _t >= SPREAD + 0.25:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / SPREAD, 0.0, 1.0)
		var a := clampf(1.0 - (_t - SPREAD) / 0.25, 0.0, 1.0)
		var r := radius * k
		var pts := PackedVector2Array()
		for i in 33:
			var ang := TAU * i / 32.0
			pts.append(Vector2(cos(ang) * r, sin(ang) * r * 0.62))
		draw_polyline(pts, Color(2.0, 1.8, 1.0, 0.8 * a), 2.0)
		# 머리 위 작은 종
		var bell := Vector2(0, -16 - 3.0 * sin(_t * 30.0) * (1.0 - k))
		draw_colored_polygon(PackedVector2Array([bell + Vector2(-3, 3), bell + Vector2(-2, -2), bell + Vector2(0, -4), bell + Vector2(2, -2), bell + Vector2(3, 3)]), Color(1.0, 0.82, 0.3, a))
		draw_circle(bell + Vector2(0, 4), 1.0, Color(1.0, 0.95, 0.7, a))
