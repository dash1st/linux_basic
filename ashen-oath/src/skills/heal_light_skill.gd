extends Skill
## 성직자 Q — 치유의 빛: 나를 value만큼 치료하고, radius 안의 동료도 같은 만큼 치료한다.
## 가까운 적(반경 절반)은 빛에 밀려나며 작은 피해.
## 0.20.19 빛에 닿은(radius 안) 적은 심판의 낙인 MARK초 — 약점 노출(받는 피해 +25%, 동료 공격 포함·레인저 저격 치명타).

const MARK := 4.0


func _activate() -> void:
	var p := kit.player
	var c := p.body_center()
	var amount := def.value * (1.5 if crit else 1.0)
	p.heal(amount)
	Fx.text(kit.world, c - Vector2(0, 20), "+%d" % roundi(amount), Color("7dffa0"), 10)
	for e in kit.enemies.in_radius(c, area() * 0.5):
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	var marked := 0
	for e in kit.enemies.in_radius(c, area()):
		if e.dead or e.def.prop != "":
			continue
		e.expose(MARK)
		Fx.ring(kit.world, e.body_center(), e.radius + 4.0, Color(2.4, 2.2, 1.0), 0.3)
		marked += 1
	if marked > 0:
		Fx.text(kit.world, c - Vector2(0, 32), "심판의 낙인 x%d" % marked, Color("ffe98a"), 9)
	Fx.ring(kit.world, c, area(), Color(1.0, 2.2, 1.2), 0.4)
	Fx.ring(kit.world, c, area() * 0.5, Color(1.8, 2.2, 1.4), 0.25)
	if kit.main != null and kit.main.has_method("heal_partner"):
		kit.main.heal_partner(amount, area())
	Sfx.play("levelup")
