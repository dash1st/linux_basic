class_name Elixir
extends Weapon
## 치유 영약 (연금술사): 발밑에 영약을 깨뜨린다 — 나와 곁(90px)의 동료 회복, 둘레 적에게 피해 + 밀침.
## 회복량 = 피해의 60%. 갈래: 대영약(회복 두 배, 범위 x1.3) / 폭발 영약(피해 x2, 스킬 쓰면 즉시).

const ALLY_RANGE := 90.0


func fire() -> bool:
	var at := player.global_position
	aim = Vector2.ZERO
	var heal := damage() * 0.6 * (2.0 if has("big_heal") else 1.0)
	if has("skill_fire"):
		heal = def.stat("damage", level) * stats.damage_mult * 0.6  # 폭발 영약은 회복은 그대로
	player.heal(heal)
	if main_ref != null:
		main_ref.heal_partner(heal, ALLY_RANGE * (1.3 if has("big_heal") else 1.0), true)
	burst(world, at, area(), Color(2.0, 1.8, 0.6))
	for e in enemies.in_radius(at, area()):
		RunStats.src = "elixir"
		e.take_damage(damage(), e.body_center() - at, knockback())
	Sfx.play("gem")
	return true


static func burst(w: Node2D, at: Vector2, r: float, col: Color) -> void:
	Fx.ring(w, at - Vector2(0, 4), r, col, 0.35)
	Fx.ring(w, at - Vector2(0, 4), ALLY_RANGE, Color(col.r * 0.6, col.g, col.b * 0.6, 0.5), 0.45)
