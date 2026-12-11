extends Skill
## 원소술사 Q — 순간이동: 이동 방향으로 speed(px)만큼 순간이동, 출발 지점에 현재 원소 폭발.

func _activate() -> void:
	var p := kit.player
	var input := p.read_input()
	var dir := (input if input != Vector2.ZERO else p.facing).normalized()
	var from := p.global_position
	var to := from
	var d := def.speed
	while d > 0.0:
		var cand := from + dir * d
		if kit.dungeon == null or not kit.dungeon.is_blocked(cand, 6.0):
			to = cand
			break
		d -= 4.0
	var col := Elements.color(Enemy.element)
	Fx.afterimage(kit.world, p.sprite, Color(col, 0.7))
	p.global_position = to
	p.grant_iframes(0.2)
	var c := from - Vector2(0, 6)
	for e in kit.enemies.in_radius(c, area()):
		RunStats.src = "skill"
		e.take_damage(dmg(), e.body_center() - c, def.knockback, crit)
	Fx.ring(kit.world, c, area(), col, 0.3)
	Fx.ring(kit.world, to - Vector2(0, 6), 10.0, col, 0.2)
	kit.camera.shake(1.5)
	Sfx.play("explode")
