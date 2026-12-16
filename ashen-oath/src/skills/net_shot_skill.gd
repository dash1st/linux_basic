extends AimedSkill
## 0.20.19 레인저 E — 그물 화살 (그물 던지기를 바꿈, 사용자 요청):
##  누르고 당겨 조준(AimedSkill) → 떼면 그물 화살을 쏘고 반동으로 뒤로 뛴다 (거리 벌리기).
##  화살은 달라붙은 적(없으면 조준선 앞 130~240px, 당길수록 멀리)에 닿거나 가는 길에 적에 닿으면 펼쳐진다.
##  펼쳐진 그물(NetZone)은 duration초 동안 바닥에 남아, 안에 있거나 나중에 들어온(끌려 온) 적을 붙잡는다.
##  붙잡힌 적은 빠져나오는 데 stun초 (정예 x0.6, 보스 x0.25) — 그동안 못 움직이고 받는 피해 +25%(약점 노출).
##  연계: 한 그물에 많이 걸릴수록 서로 엉켜 오래 걸린다 (1마리당 +12%, 최대 +96%).
##   → 연금술사 현자의 돌(중력 붕괴)·기사 밀치기로 모은 뒤 쏘거나, 펼쳐진 그물로 끌어 오면 오래 묶인다.

const RECOIL_SPEED := 330.0
const RECOIL_TIME := 0.16
const MIN_RANGE := 130.0
const MAX_RANGE := 240.0


func _on_setup() -> void:
	aim_range = 260.0


func _fire(aim: Vector2, ratio: float) -> void:
	var p := kit.player
	var from := origin()
	var to := from + aim * lerpf(MIN_RANGE, MAX_RANGE, ratio)
	if target != null and is_instance_valid(target) and not target.dead:
		to = target.body_center()
	var b := NetBolt.new()
	b.position = from + aim * 6.0
	b.to = to
	b.skill = self
	b.ratio = ratio
	kit.world.add_child(b)
	# 반동으로 뒤로 도약 (그동안 무적) — 바라보는 방향은 그대로
	p.start_dash(-aim, RECOIL_SPEED, RECOIL_TIME)
	p.facing = aim
	Sfx.play("swing")


## 그물이 펼쳐진다 (NetBolt가 부름)
func burst(at: Vector2, ratio: float) -> NetZone:
	var z := NetZone.new()
	z.position = at
	z.radius = area() * lerpf(1.0, 1.3, ratio)
	z.life = def.duration
	z.hold = def.stun
	z.damage = dmg()
	z.crit = crit
	z.enemies = kit.enemies
	kit.world.add_child(z)
	Sfx.play("parry_thump")
	return z


## 날아가는 그물 화살
class NetBolt extends Node2D:
	const FLY_SPEED := 470.0
	var to := Vector2.ZERO
	var skill
	var ratio := 0.0
	var _done := false

	func _ready() -> void:
		z_index = 13

	func _physics_process(delta: float) -> void:
		if _done:
			return
		var step := FLY_SPEED * delta
		var d := global_position.distance_to(to)
		var hit_early := false
		if skill != null and skill.kit != null:
			for e in skill.kit.enemies.in_radius(global_position, 6.0):
				if not e.dead and e.def.prop == "":
					hit_early = true
					break
		if hit_early or d <= step:
			if not hit_early:
				global_position = to
			_done = true
			if skill != null and is_instance_valid(skill):
				skill.burst(global_position, ratio)
			queue_free()
			return
		global_position += global_position.direction_to(to) * step
		queue_redraw()

	func _draw() -> void:
		var dir := global_position.direction_to(to)
		draw_line(-dir * 8.0, dir * 3.0, Color(0.8, 0.6, 0.38), 1.0)
		# 접힌 그물 뭉치
		draw_circle(dir * 4.0, 2.5, Color(0.95, 0.9, 0.7))
		draw_arc(dir * 4.0, 3.5, 0, TAU, 8, Color(0.7, 0.65, 0.5), 1.0)


## 바닥에 펼쳐진 그물: 안의 적을 한 번씩 붙잡는다 (붙잡힌 적엔 그물이 씌워져 버둥댄다)
class NetZone extends Node2D:
	const CLUMP := 0.12  ## 같이 걸린 1마리당 빠져나오기 +12%
	const CLUMP_MAX := 8
	var radius := 56.0
	var life := 4.0
	var hold := 3.0
	var damage := 12.0
	var crit := false
	var enemies: EnemyManager
	## 붙잡은 적 → 붙잡힌 때(_t)
	var caught := {}
	var _t := 0.0
	var _announced := false

	func _ready() -> void:
		z_index = 3

	## 같이 걸린 수만큼 늘어나는 배율
	func clump_mult() -> float:
		return 1.0 + CLUMP * mini(maxi(caught.size() - 1, 0), CLUMP_MAX)

	## 이 적이 빠져나오는 데 걸리는 시간
	func hold_for(e: Enemy) -> float:
		var t := hold * clump_mult()
		if e.is_boss_unit():
			return t * 0.25
		if e.elite:
			return t * 0.6
		return t

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t > life + 0.4:
			queue_free()
			return
		if _t > life or enemies == null:
			return
		var fresh: Array[Enemy] = []
		for e in enemies.in_radius(global_position, radius):
			if caught.has(e) or e.dead or e.def.prop != "":
				continue
			caught[e] = _t
			fresh.append(e)
		if fresh.is_empty():
			return
		# 다 세고 나서 묶는다 (한꺼번에 걸린 적은 모두 같은 "엉킴" 배율)
		for e in fresh:
			var t := hold_for(e)
			e.stun(t)
			e.expose(t + 1.0)
			RunStats.src = "skill"
			e.take_damage(damage, Vector2.ZERO, 0.0, crit)
		# 이미 걸려 있던 적도 엉킴이 늘어난 만큼 더 오래 묶인다 (붙잡힌 때부터 센다)
		for e in caught:
			if is_instance_valid(e) and not e.dead and not fresh.has(e) and e.stun_t > 0.0:
				var left := hold_for(e) - (_t - float(caught[e]))
				if left > e.stun_t:
					e.stun(left)
		if caught.size() >= 5 and not _announced:
			_announced = true
			Fx.text(get_parent(), global_position - Vector2(0, radius * 0.6), "일망타진! x%d" % caught.size(), Color("ffd34d"), 12)

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var a := clampf((life + 0.4 - _t) / 0.4, 0.0, 1.0) * 0.75
		var r := radius * minf(1.0, _t * 9.0)
		var col := Color(0.95, 0.88, 0.62, a)
		# 바닥 그물: 테두리 + 격자 (펼쳐지며 커진다)
		draw_arc(Vector2.ZERO, r, 0, TAU, 28, col, 1.0)
		for k in 8:
			var ang := TAU * k / 8.0
			draw_line(Vector2.ZERO, Vector2.from_angle(ang) * r, Color(col, a * 0.55), 1.0)
		draw_arc(Vector2.ZERO, r * 0.66, 0, TAU, 22, Color(col, a * 0.55), 1.0)
		draw_arc(Vector2.ZERO, r * 0.33, 0, TAU, 14, Color(col, a * 0.55), 1.0)
		# 붙잡힌 적: 몸에 그물이 씌워져 버둥댄다
		for e in caught:
			if not is_instance_valid(e) or e.dead or e.stun_t <= 0.0:
				continue
			var c: Vector2 = to_local(e.body_center()) + Vector2(sin(_t * 23.0 + e.get_instance_id()) * 1.0, 0)
			var rr: float = e.radius + 3.0
			var nc := Color(1.0, 0.92, 0.65, 0.85)
			draw_arc(c, rr, 0, TAU, 14, nc, 1.0)
			draw_line(c + Vector2(-rr, -rr * 0.4), c + Vector2(rr, rr * 0.4), nc, 1.0)
			draw_line(c + Vector2(-rr, rr * 0.4), c + Vector2(rr, -rr * 0.4), nc, 1.0)
			draw_line(c + Vector2(0, -rr), c + Vector2(0, rr), nc, 1.0)
