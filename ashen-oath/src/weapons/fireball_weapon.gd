class_name FireballWeapon
extends Weapon
## 화염구: 가까운 적에게 날아가 닿으면 폭발 (범위 피해).

const RANGE := 220.0


func fire() -> bool:
	var origin := player.global_position - Vector2(0, 12)
	var first := enemies.nearest(origin, RANGE)
	if first == null:
		return false
	var n := amount()
	var base_dir := (first.body_center() - origin).normalized()
	aim = base_dir
	for i in n:
		# 여러 발이면 부채꼴로 퍼뜨린다
		var spread := 0.0 if n == 1 else lerpf(-0.25, 0.25, float(i) / (n - 1))
		var fb := Fireball.new()
		fb.position = origin
		fb.velocity = base_dir.rotated(spread) * def.stat("speed", level)
		fb.damage = damage()
		fb.radius = area()
		fb.knockback = knockback()
		fb.enemies = enemies
		fb.leave_pool = has("pool")
		world.add_child(fb)
	Sfx.play("fireball")
	return true
