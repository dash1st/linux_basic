extends AimedSkill
## 0.20.19 레인저 Q — 관통 저격 (멀티샷을 바꿈, 사용자 요청: 조준해서 강한 적을 노리는 기술)
##  누르고 당겨 조준(AimedSkill) → 떼면 일직선으로 길게 꿰뚫는 화살.
##  짧게: 피해 40%·3명 관통 / 꽉(0.8초): 피해 100%·끝까지 관통·더 멀리·더 세게 밀침
##  묶인 적(그물·덫)이나 표식(약점 노출) 적은 치명타(x1.5)로 꽂힌다. 투사체 개수 보너스만큼 화살이 더 (살짝 벌어져)

const MIN_POWER := 0.4


func _on_setup() -> void:
	aim_range = 320.0


func _fire(aim: Vector2, ratio: float) -> void:
	var full := ratio >= 1.0
	var n := 1 + kit.stats.amount_bonus
	for i in n:
		var a := SnipeArrow.new()
		a.position = origin() + aim * 6.0
		a.velocity = aim.rotated((i - (n - 1) / 2.0) * 0.09) * lerpf(560.0, 820.0, ratio)
		a.damage = dmg() * lerpf(MIN_POWER, 1.0, ratio)
		a.crit = crit
		a.full = full
		a.pierce = 99 if full else 2 + int(ratio * 4.0)
		a.life = lerpf(0.45, 0.68, ratio)
		a.knockback = lerpf(60.0, 200.0, ratio)
		a.enemies = kit.enemies
		kit.world.add_child(a)
	Fx.ring(kit.world, origin() + aim * 8.0, 8.0 + 8.0 * ratio, Color(1.8, 1.7, 1.0), 0.2)
	if full:
		kit.camera.shake(2.5)
		Sfx.play("hit_heavy")
	Sfx.play("swing")


## 저격 화살: 꿰뚫으며 날아가고, 약점 적엔 치명타. 꽉 당긴 화살은 굵고 꼬리가 길다
class SnipeArrow extends Node2D:
	const WEAK_MULT := 1.5  ## 약점 적(묶임·표식)에게 치명타 배율
	var velocity := Vector2.ZERO
	var damage := 20.0
	var knockback := 80.0
	var pierce := 3
	var crit := false
	var full := false
	var life := 0.6
	var enemies: EnemyManager
	var _hit := {}
	var _trail: Array[Vector2] = []

	func _ready() -> void:
		z_index = 13

	func _physics_process(delta: float) -> void:
		life -= delta
		_trail.push_front(global_position)
		if _trail.size() > (10 if full else 5):
			_trail.pop_back()
		global_position += velocity * delta
		if life <= 0.0:
			queue_free()
			return
		if enemies == null:
			return
		for e in enemies.in_radius(global_position, 9.0 if full else 6.0):
			if _hit.has(e) or e.dead:
				continue
			_hit[e] = true
			var weak := AimedSkill.weak(e) and e.def.prop == ""
			RunStats.src = "skill"
			e.take_damage(damage * (WEAK_MULT if weak else 1.0), velocity, knockback, crit or weak)
			if weak:
				Fx.ring(get_parent(), e.body_center(), 10.0, Color(2.2, 0.8, 0.5), 0.18)
			pierce -= 1
			if pierce < 0:
				queue_free()
				return

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var dir := velocity.normalized()
		var w := 2.0 if full else 1.0
		# 꼬리
		for i in _trail.size():
			var a := 1.0 - float(i) / _trail.size()
			var pa := to_local(_trail[i])
			var pb := to_local(_trail[i - 1]) if i > 0 else Vector2.ZERO
			draw_line(pa, pb, Color(1.8, 1.6, 0.9, a * 0.7), w)
		# 화살
		draw_line(-dir * 9.0, dir * 4.0, Color(0.8, 0.6, 0.38), w)
		var tip := dir * (9.0 if full else 7.0)
		var side := dir.orthogonal() * (3.0 if full else 2.0)
		draw_colored_polygon(PackedVector2Array([tip, dir * 3.0 + side, dir * 3.0 - side]),
				Color(2.2, 1.9, 1.0) if full else Color(1.6, 1.5, 1.1))
