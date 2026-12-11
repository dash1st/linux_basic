extends Skill
## 레인저 Q — 멀티샷: 바라보는 쪽으로 화살 value발(+투사체 개수 보너스) 부채꼴. 한 발당 적 2명 관통.

func _activate() -> void:
	var p := kit.player
	var n := int(def.value) + kit.stats.amount_bonus
	var dir := p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	for i in n:
		var a := Arrow.new()
		a.position = p.body_center()
		a.velocity = dir.rotated(lerpf(-0.5, 0.5, float(i) / maxf(n - 1, 1))) * def.speed
		a.damage = dmg()
		a.crit = crit
		a.knockback = def.knockback
		a.pierce = 2
		a.src = "skill"
		a.enemies = kit.enemies
		kit.world.add_child(a)
	Fx.ring(kit.world, p.body_center() + dir * 8.0, 10.0, Color(1.6, 1.8, 1.2), 0.2)
	Sfx.play("swing")
