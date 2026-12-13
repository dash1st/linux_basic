extends Skill
## 연금술사 Q — 대형 폭탄: 앞쪽 90px로 큰 폭탄 → 넓은 폭발(radius) + 화상 + 크게 밀침.

func _activate() -> void:
	var p := kit.player
	var dir := p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	var to := p.global_position + dir * 90.0
	if kit.main != null and kit.main.dungeon.is_wall(to):
		to = p.global_position + dir * 30.0
	var f := LobFlask.new()
	f.from = p.body_center()
	f.to = to
	f.time = 0.55
	f.height = 40.0
	f.big = true
	f.tint = Color(2.2, 0.7, 0.2)
	f.land = _land
	kit.world.add_child(f)
	Sfx.play("swing")


func _land(at: Vector2) -> void:
	Fx.ring(kit.world, at, area(), Color(2.4, 1.1, 0.4), 0.4)
	Fx.ring(kit.world, at, area() * 0.55, Color(2.6, 2.0, 0.8), 0.3)
	Fx.death_puff(kit.world, at)
	kit.camera.shake(5.0)
	Sfx.play("explode")
	for e in kit.enemies.in_radius(at, area()):
		RunStats.src = "skill"
		Enemy.element = "fire"
		e.take_damage(dmg(), e.body_center() - at, def.knockback, crit)
		Enemy.element = ""
