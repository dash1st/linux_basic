extends Skill
## 성직자 E — 신성한 방패: duration초 동안 나와 radius 안 동료가 받는 피해 × value.
## 펼치는 순간 주변 적을 밀쳐내고 잠깐 기절.


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	p.give_shield(def.duration, def.value)
	for e in kit.enemies.in_radius(c, area() * 0.6):
		e.stun(def.stun)
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	Fx.ring(kit.world, c, area(), Color(1.4, 2.2, 1.6), 0.35)
	kit.camera.shake(1.5)
	if kit.main != null and kit.main.has_method("shield_partner"):
		kit.main.shield_partner(def.duration, def.value, area())
	Sfx.play("shout")
