class_name AcidFlask
extends Weapon
## 부식 장판 (연금술사): 적 무리에 산 플라스크 → 4초 녹색 장판. 0.5초마다 안의 적에게 피해 + 약점 노출(받는 피해 +25%).
## 갈래: 독무(범위 x1.4, 안의 적 느리게) / 강산(피해 x1.8, 패링 성공 시 즉시).

const RANGE := 160.0


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	for i in amount():
		var at: Vector2 = pool[randi() % pool.size()].global_position
		act_pts.append(at)
		throw(world, player.body_center(), at, area(), damage(), enemies, has("slow"))
	Sfx.play("swing")
	return true


static func throw(w: Node2D, from: Vector2, to: Vector2, r: float, dmg: float, en: EnemyManager, slow := false, ghost := false) -> void:
	var f := LobFlask.new()
	f.from = from
	f.to = to
	f.tint = Color(0.6, 1.8, 0.5)
	f.land = func(at: Vector2) -> void:
		var p := Acid.new()
		p.position = at
		p.radius = r
		p.damage = dmg
		p.slow = slow
		p.ghost = ghost
		p.enemies = en
		w.add_child(p)
	w.add_child(f)


## 산성 장판 (성수 웅덩이를 바탕으로, 회복 없이 약점 노출)
class Acid extends HolyWater.Pool:
	var slow := false

	func _init() -> void:
		life = 4.0
		heal = 0.0
		src = "acid_flask"
		tint = Color(0.5, 1.4, 0.4)

	func _physics_process(delta: float) -> void:
		if not ghost and enemies != null and _tick - delta <= 0.0 and _t + delta < life:
			for e in enemies.in_radius(global_position, radius):
				e.expose(1.0)
				if slow:
					e.slow_t = maxf(e.slow_t, 0.6)
		super(delta)
