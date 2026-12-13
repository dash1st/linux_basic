extends Skill
## 그림자 사냥꾼 E — 그림자 걸음: duration초 은신(일반 적이 공격을 시작하지 못함·이동 +value),
## 끝날 때 그림자 폭발(주변 피해 + 기절). 보스는 은신을 꿰뚫어 본다.

func _activate() -> void:
	var p := kit.player
	p.stealth = true
	p.speed_bonus = 1.0 + def.value
	# 이미 예고 중이던 근접 공격은 놓친다
	for e in kit.enemies.in_radius(p.body_center(), 40.0):
		if not (e is Boss):
			e.windup_t = 0.0
	Fx.ring(kit.world, p.body_center(), 14.0, Color(0.5, 0.4, 0.9), 0.3)
	Sfx.play("swing")


func _tick(_delta: float) -> void:
	var p := kit.player
	p.sprite.modulate.a = 0.35 + 0.1 * sin(Time.get_ticks_msec() * 0.02)
	if Engine.get_physics_frames() % 6 == 0:
		Fx.afterimage(kit.world, p.sprite, Color(0.4, 0.3, 0.9, 0.35))


func _finish() -> void:
	var p := kit.player
	p.stealth = false
	p.speed_bonus = 1.0
	p.sprite.modulate.a = 1.0
	if p.dead:
		return
	var c := p.body_center()
	for e in kit.enemies.in_radius(c, area()):
		e.stun(def.stun)
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	Fx.ring(kit.world, c, area(), Color(0.7, 0.5, 1.8), 0.35)
	Fx.text(kit.world, c - Vector2(0, 18), "기습!", Color("b9a2ff"))
	kit.camera.shake(2.0)
	Sfx.play("explode")
