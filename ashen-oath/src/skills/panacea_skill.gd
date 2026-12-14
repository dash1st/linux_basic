extends Skill
## 연금술사 R(궁극기) — 만능 영약: 나와 곁(radius)의 동료 체력 value(50%) 회복 + 4초 방패(받는 피해 -40%),
## 둘레 적은 폭발에 크게 날아간다. 0.20.14: 마신 뒤 FRENZY초 동안 기본 플라스크가 2배로 나간다 (마시고 바로 반격).

const FRENZY := 8.0

func _activate() -> void:
	var p := kit.player
	p.heal(p.max_hp() * def.value)
	p.give_shield(4.0, 0.6)
	if kit.main != null:
		kit.main.heal_partner(p.max_hp() * def.value, area())
		kit.main.shield_partner(4.0, 0.6, area())
	var lo = kit.main.loadout if kit.main != null and "loadout" in kit.main else null
	if lo != null:
		for w in lo.weapons.values():
			if is_instance_valid(w) and w is FlaskBomb:
				w.frenzy_t = FRENZY
				w._timer = minf(w._timer, 0.05)
	kit.time_fx.hitstop(0.08)
	kit.screen_fx.flash(Color(1.0, 0.85, 0.4, 0.5), 0.25)
	kit.screen_fx.cutin("만능 영약", Color("ffb347"))
	kit.camera.shake(5.0)
	var c := p.body_center()
	Fx.ring(kit.world, c, area(), Color(2.2, 1.8, 0.7), 0.5)
	Fx.ring(kit.world, c, area() * 0.6, Color(2.4, 2.2, 1.0), 0.35)
	Sfx.play("evolve")
	for e in kit.enemies.in_radius(c, area() * 0.75):
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
