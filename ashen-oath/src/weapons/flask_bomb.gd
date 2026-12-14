class_name FlaskBomb
extends Weapon
## 화염 플라스크 (연금술사 시작 무기): 가까운 적에게 플라스크를 던져 터뜨린다 — 둘레 피해 + 화상.
## 갈래: 대폭발(피해 x1.5, 폭발 x1.3) / 연쇄 플라스크(+2개, 스킬 쓰면 즉시 투척).

const RANGE := 170.0

## 0.20.14 만능 영약(궁극기)을 마신 뒤 남은 시간 — 그동안 플라스크 2배
var frenzy_t := 0.0


func _physics_process(delta: float) -> void:
	frenzy_t = maxf(0.0, frenzy_t - delta)
	super(delta)


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	for i in amount() * (2 if frenzy_t > 0.0 else 1):
		var tgt: Enemy = pool[randi() % pool.size()]
		# 날아가는 0.5초 동안 적이 갈 자리를 겨냥 (폭발이 작아져서)
		var at: Vector2 = tgt.global_position + tgt.velocity * 0.45 + Vector2(randf_range(-5, 5), randf_range(-5, 5))
		act_pts.append(at)
		throw(world, player.body_center(), at, area(), damage(), knockback(), enemies, has("big"))
	Sfx.play("swing")
	return true


static func throw(w: Node2D, from: Vector2, to: Vector2, r: float, dmg: float, knock: float, en: EnemyManager, big := false, ghost := false) -> void:
	var f := LobFlask.new()
	f.from = from
	f.to = to
	f.big = big
	f.tint = Color(2.0, 0.8, 0.3)
	f.land = func(at: Vector2) -> void:
		Fx.ring(w, at, r, Color(2.4, 1.1, 0.4), 0.3)
		Fx.death_puff(w, at)
		if ghost or en == null:
			return
		Sfx.play("explode")
		for e in en.in_radius(at, r):
			RunStats.src = "flask_bomb"
			Enemy.element = "fire"
			e.take_damage(dmg, e.body_center() - at, knock)
			Enemy.element = ""
	w.add_child(f)
