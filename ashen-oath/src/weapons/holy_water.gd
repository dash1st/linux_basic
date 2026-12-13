class_name HolyWater
extends Weapon
## 성수 (성직자): 주변 적 무리에 성수병을 던져 3초 웅덩이 — 0.5초마다 안의 적에게 피해, 안에 선 나는 회복.
## 갈래: 성역(범위·회복 두 배) / 정화의 불(피해).

const RANGE := 150.0


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	var at: Vector2 = pool[randi() % pool.size()].global_position
	act_pts.append(at)
	var p := Pool.new()
	p.position = at
	p.radius = area()
	p.damage = damage()
	p.heal = 1.5 * (2.0 if has("sanctuary") else 1.0)
	p.enemies = enemies
	p.player = player
	world.add_child(p)
	Sfx.play("swing")
	return true


## 성수 웅덩이. ghost = 상대 화면용 (그림만)
class Pool extends Node2D:
	var radius := 24.0
	var damage := 5.0
	var heal := 1.5
	var ghost := false
	var life := 3.0
	var tint := Color(0.6, 1.2, 1.6)
	## 통계 이름 (연금술사 부식 장판도 이 웅덩이를 씀)
	var src := "holy_water"
	var enemies: EnemyManager
	var player: Player
	var _t := 0.0
	var _tick := 0.0
	## 0.20.5 장판 중첩 제한 (피드백: 태양 화구 같은 장판이 한 적에게 계속 겹쳐 색이 짙어지며 적이 안 보였다)
	## 같은 무기 장판이 한 자리에 MAX_OVERLAP개까지만 — 더 오면 새로 깔지 않고 있던 것을 새로 고친다
	const MAX_OVERLAP := 2
	## 한 적이 한 번(0.45초)에 피해를 받는 장판 수 (종류 상관없이)
	const MAX_STACK := 3
	const STACK_FRAMES := 27
	static var live: Array = []

	func _ready() -> void:
		z_index = 2
		var near: Pool = null
		var count := 0
		for p in live:
			if is_instance_valid(p) and p.src == src and p.ghost == ghost and p.global_position.distance_to(global_position) < radius * 0.6:
				count += 1
				if near == null or p.global_position.distance_to(global_position) < near.global_position.distance_to(global_position):
					near = p
		if count >= MAX_OVERLAP and near != null:
			near._t = minf(near._t, 0.2)
			near.life = maxf(near.life, life)
			near.damage = maxf(near.damage, damage)
			queue_free()
			set_physics_process(false)
			visible = false
			return
		live.append(self)

	func _exit_tree() -> void:
		live.erase(self)

	## 이 적이 이번에 장판 피해를 더 받을 수 있나 (MAX_STACK개까지)
	static func can_hit(e: Node) -> bool:
		var now := Engine.get_physics_frames()
		var hits: Array = e.get_meta("_pool_hits", [])
		var keep := []
		for f in hits:
			if now - int(f) < STACK_FRAMES:
				keep.append(f)
		if keep.size() >= MAX_STACK:
			e.set_meta("_pool_hits", keep)
			return false
		keep.append(now)
		e.set_meta("_pool_hits", keep)
		return true

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()
		if ghost:
			return
		_tick -= delta
		if _tick > 0.0:
			return
		_tick = 0.5
		for e in enemies.in_radius(global_position, radius):
			if not Pool.can_hit(e):
				continue
			RunStats.src = src
			e.take_damage(damage, Vector2.ZERO, 0.0)
		if heal > 0.0 and player != null and not player.dead and player.global_position.distance_to(global_position) <= radius:
			player.heal(heal)

	func _draw() -> void:
		var grow := minf(1.0, _t * 6.0)
		var fade := clampf((life - _t) / 0.4, 0.0, 1.0)
		var r := radius * grow
		# 채우기는 옅고 밝기를 눌러서 (겹쳐도 적이 보이게)
		draw_circle(Vector2.ZERO, r, Color(minf(tint.r, 1.0), minf(tint.g, 1.0), minf(tint.b, 1.0), 0.14 * fade))
		draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(tint.r * 1.5, tint.g * 1.5, tint.b * 1.5, 0.7 * fade), 1.0)
		for i in 5:
			var a := _t * 1.5 + TAU * i / 5.0
			draw_circle(Vector2.from_angle(a) * r * 0.6, 1.0, Color(tint.r * 1.8, tint.g * 1.8, tint.b * 1.8, 0.8 * fade))
