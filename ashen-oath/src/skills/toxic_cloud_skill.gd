extends Skill
## 연금술사 E — 부식 구름: 앞쪽에 value초 독구름. 0.5초마다 안의 적 피해 + 느리게 + 약점 노출(받는 피해 +25%).

func _activate() -> void:
	var p := kit.player
	var dir := p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
	var c := Cloud.new()
	c.position = p.global_position + dir * 40.0
	c.radius = area()
	c.damage = dmg()
	c.life = def.value
	c.enemies = kit.enemies
	kit.world.add_child(c)
	Sfx.play("charge")


class Cloud extends HolyWater.Pool:
	func _init() -> void:
		heal = 0.0
		src = "skill"
		tint = Color(0.7, 1.3, 0.5)

	func _physics_process(delta: float) -> void:
		if enemies != null and _tick - delta <= 0.0 and _t + delta < life:
			for e in enemies.in_radius(global_position, radius):
				e.expose(1.0)
				e.slow_t = maxf(e.slow_t, 0.7)
		super(delta)

	func _draw() -> void:
		super()
		var fade := clampf((life - _t) / 0.4, 0.0, 1.0)
		for i in 7:
			var a := _t * 0.7 + TAU * i / 7.0
			draw_circle(Vector2.from_angle(a) * radius * 0.55, radius * 0.3, Color(0.5, 0.9, 0.35, 0.12 * fade))
