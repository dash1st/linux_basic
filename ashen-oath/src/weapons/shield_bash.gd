class_name ShieldBash
extends Weapon
## 방패 밀치기: 가장 가까운 적 쪽 부채꼴 범위 피해 + 넉백. 최대 레벨이면 사방.
## 0.20.13 (사용자 요청): 바라보는 쪽만 치면 도망치며 싸울 수 없다 → 뒤에서 쫓아오는 적도 돌아서 친다

const HALF_ANGLE := deg_to_rad(70.0)


func fire() -> bool:
	var origin := player.global_position - Vector2(0, 8)
	var r := area()
	var near := enemies.nearest(origin, r * 1.4)
	if near == null:
		return false
	var to := near.body_center() - origin
	var dir := to.normalized() if to.length() > 0.5 else player.facing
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
