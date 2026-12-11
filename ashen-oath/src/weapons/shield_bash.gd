class_name ShieldBash
extends Weapon
## 방패 밀치기: 바라보는 방향 부채꼴 범위 피해 + 넉백. 최대 레벨이면 사방.

const HALF_ANGLE := deg_to_rad(70.0)


func fire() -> bool:
	var origin := player.global_position - Vector2(0, 8)
	var r := area()
	if enemies.nearest(origin, r * 1.4) == null:
		return false
	var dir := player.facing
	aim = dir
	var half := PI if is_max() or has("full") else HALF_ANGLE
	for e in enemies.in_arc(origin, dir, r, half):
		RunStats.src = "shield_bash"
		e.take_damage(damage(), e.body_center() - origin, knockback())
		if has("stun") and not e.is_boss_unit():  # 자동 무기 기절은 보스 제외
			e.stun(0.6)
	var fx := SwooshFx.new()
	fx.position = origin
	fx.radius = r
	fx.direction = dir
	fx.half_angle = half
	world.add_child(fx)
	Sfx.play("swing")
	return true
