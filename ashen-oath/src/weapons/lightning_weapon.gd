class_name LightningWeapon
extends Weapon
## 낙뢰: 주변 적 amount명에게 하늘에서 번개. 맞은 자리 작은 범위 피해.

const RANGE := 170.0


func fire() -> bool:
	var pool := enemies.in_radius(player.global_position, RANGE)
	if pool.is_empty():
		return false
	pool.shuffle()
	for i in mini(amount(), pool.size()):
		var e: Enemy = pool[i]
		var at := e.body_center()
		act_pts.append(at)
		Fx.bolt(world, at + Vector2(randf_range(-10, 10), -90), at, Color(1.8, 1.8, 2.6))
		for o in enemies.in_radius(at, area()):
			RunStats.src = "lightning"
			o.take_damage(damage(), o.body_center() - at, knockback())
		Fx.ring(world, at, area(), Color(1.6, 1.7, 2.4), 0.15)
		if has("chain"):
			var jumps := 0
			for o in enemies.in_radius(at, 70.0):
				if o == e or o.dead or jumps >= 2:
					continue
				jumps += 1
				Fx.bolt(world, at, o.body_center(), Color(1.6, 1.8, 2.6))
				RunStats.src = "lightning"
				o.take_damage(damage() * 0.6, o.body_center() - at, 0.0)
	Sfx.play("thunder")
	return true
