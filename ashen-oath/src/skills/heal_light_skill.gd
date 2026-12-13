extends Skill
## 성직자 Q — 치유의 빛: 나를 value만큼 치료하고, radius 안의 동료도 같은 만큼 치료한다.
## 가까운 적(반경 절반)은 빛에 밀려나며 작은 피해.


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	var amount := def.value * (1.5 if crit else 1.0)
	p.heal(amount)
	Fx.text(kit.world, c - Vector2(0, 20), "+%d" % roundi(amount), Color("7dffa0"), 10)
	for e in kit.enemies.in_radius(c, area() * 0.5):
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	Fx.ring(kit.world, c, area(), Color(1.0, 2.2, 1.2), 0.4)
	Fx.ring(kit.world, c, area() * 0.5, Color(1.8, 2.2, 1.4), 0.25)
	if kit.main != null and kit.main.has_method("heal_partner"):
		kit.main.heal_partner(amount, area())
	Sfx.play("levelup")
