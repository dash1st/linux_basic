class_name PlagueGiant
extends Boss
## 5층 보스 역병 거인. 느리지만 바닥을 차지한다.
## - 독 토하기: 0.8초 예고 → 떨어질 자리에 초록 원 0.9초 → 독 웅덩이 3개(2위상 5개, 8초). 위에 있으면 초당 피해
## - 땅 울리기: 0.8초 웅크림 → 거인을 중심으로 퍼지는 충격파 고리. **고리가 지나갈 때 구르기(무적)로 넘거나** 멀리 있기 (2위상 두 겹)
## - 시체 부르기: 썩은 시체 6마리 (2위상 9마리)
## - 가까우면 내려치기 (0.8초 예고, 패링 가능)

enum S { CHASE, SLAM, VOMIT, STOMP, CALL }

const ZOMBIE := preload("res://assets/data/enemies/rot_zombie.tres")
const RING_MAX := 150.0
const RING_TIME := 1.1

var state := S.CHASE
var _state_t := 0.0
var _next := 2.0
var _slam_cd := 0.0
var _forced := ""
var _last := ""
var _spots: Array[Vector2] = []
var _rings_left := 0


func _init() -> void:
	boss_name = "역병 거인"
	phase2_text = "역병이 퍼진다!"


func slam_range() -> float:
	return radius + 5.0 + 14.0


func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0
	_slam_cd = 0.0


func think(delta: float) -> void:
	if dead or player == null:
		return
	var to := player.global_position - global_position
	var dist := to.length()
	if stun_t > 0.0:
		if state != S.CHASE:
			_to_chase(0.6)
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	var desired := Vector2.ZERO
	match state:
		S.CHASE:
			_next -= delta
			_slam_cd -= delta
			if dist > radius + 10.0:
				desired = to.normalized() * def.speed * speed_mult() * (1.3 if phase >= 2 else 1.0)
			if _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif dist <= slam_range() and _slam_cd <= 0.0:
				_start("slam")
			elif _next <= 0.0 and not player.dead:
				_start(_pick())
		S.SLAM:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				if dist <= slam_range() + 8.0 and not player.dead:
					player.hurt(def.damage * damage_mult, global_position, self)
				Fx.ring(world, global_position - Vector2(0, 2), slam_range(), Color(1.0, 1.6, 0.6), 0.25)
				Sfx.play("hit_heavy")
				_slam_cd = 1.8
				_to_chase(0.7)
		S.VOMIT:
			windup_t = maxf(_state_t * def.windup / 1.7, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				for p in _spots:
					var pool := PoisonPool.new()
					pool.position = p
					pool.player = local_player()
					pool.dps = def.damage * 0.5 * damage_mult
					floor_layer.add_child(pool)
					Fx.ring(world, p, 18.0, Color(0.9, 1.8, 0.5), 0.3)
				Sfx.play("explode")
				_to_chase()
		S.STOMP:
			var k := clampf(1.0 - _state_t / 0.8, 0.0, 1.0)
			sprite.scale = Vector2(1.0 + 0.2 * k, 1.0 - 0.2 * k) * _base_scale
			if _state_t <= 0.0:
				_ring()
				_rings_left -= 1
				if _rings_left > 0:
					_state_t = 0.55
				else:
					_to_chase(1.2)
		S.CALL:
			windup_t = maxf(_state_t * def.windup / 0.9, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				var n := 6 if phase == 1 else 9
				for i in n:
					var z := manager.spawn(ZOMBIE, free_spot(global_position, 20.0, 50.0, 4.0))
					Fx.death_puff(get_parent(), z.body_center())
				Sfx.play("shout")
				_to_chase()
	step(delta, desired)
	if state == S.STOMP:
		var k := clampf(1.0 - _state_t / 0.8, 0.0, 1.0)
		sprite.scale = Vector2(1.0 + 0.2 * k, 1.0 - 0.2 * k) * _base_scale


func _pick() -> String:
	var w := {"vomit": 3.0, "stomp": 3.0, "call": 1.5}
	if w.has(_last):
		w[_last] *= 0.3
	var total := 0.0
	for k in w:
		total += w[k]
	var r := randf() * total
	for k: String in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return "stomp"


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"slam":
			state = S.SLAM
			_state_t = def.windup
		"vomit":
			state = S.VOMIT
			_state_t = 1.7  # 토하는 몸짓 0.8 + 떨어질 자리 예고 0.9
			_spots.clear()
			var n := 3 if phase == 1 else 5
			for i in n:
				var p := free_spot(player.global_position, 0.0 if i == 0 else 30.0, 70.0)
				_spots.append(p)
				Telegraph.circle(floor_layer, p, PoisonPool.RADIUS, 1.7, Color(0.9, 1.9, 0.5))
		"stomp":
			state = S.STOMP
			_state_t = 0.8
			_rings_left = 1 if phase == 1 else 2
		"call":
			state = S.CALL
			_state_t = 0.9
		_:
			_to_chase()


func _ring() -> void:
	var r := ShockRing.new()
	r.position = global_position
	r.player = local_player()
	r.max_radius = RING_MAX
	r.time = RING_TIME
	r.damage = def.damage * 1.2 * damage_mult
	floor_layer.add_child(r)
	sprite.scale = Vector2.ONE * _base_scale
	Sfx.play("wall")
	shake_requested.emit(3.0)


func _to_chase(delay: float = -1.0) -> void:
	state = S.CHASE
	windup_t = 0.0
	sprite.scale = Vector2.ONE * _base_scale
	_next = delay if delay >= 0.0 else (2.0 if phase == 1 else 1.3)


func _on_phase2() -> void:
	_next = minf(_next, 0.8)


## 독 웅덩이: 위에 있으면 0.5초마다 피해. LIFETIME 뒤 사라짐
class PoisonPool extends Node2D:
	const RADIUS := 20.0
	const LIFETIME := 8.0
	var player: Player
	var dps := 10.0
	var _life := LIFETIME
	var _tick := 0.0

	func _physics_process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		if player != null and not player.dead:
			var rel := player.global_position - global_position
			if Vector2(rel.x, rel.y / 0.62).length() <= RADIUS:
				_tick -= delta
				if _tick <= 0.0:
					_tick = 0.5
					player.hurt(dps * 0.5, Vector2.INF)
		modulate.a = clampf(_life, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var wob := sin(Time.get_ticks_msec() * 0.004) * 1.5
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, RADIUS + wob, Color(0.35, 0.8, 0.2, 0.45))
		draw_circle(Vector2(-5, -3), RADIUS * 0.35, Color(0.6, 1.2, 0.3, 0.5))
		draw_arc(Vector2.ZERO, RADIUS + wob, 0.0, TAU, 28, Color(0.6, 1.4, 0.4, 0.7), 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 충격파 고리: time 동안 max_radius까지 퍼진다. 고리(두께 THICK)가 플레이어를 지날 때 한 번 피해 (구르기 무적이면 넘어감)
class ShockRing extends Node2D:
	const THICK := 7.0
	var player: Player
	var max_radius := 150.0
	var time := 1.1
	var damage := 20.0
	var _t := 0.0
	var _done := false

	func radius() -> float:
		return max_radius * clampf(_t / time, 0.0, 1.0)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not _done and player != null and not player.dead:
			var rel := player.global_position - global_position
			var d := Vector2(rel.x, rel.y / 0.62).length()
			if absf(d - radius()) <= THICK:
				_done = true
				player.hurt(damage, global_position)
		if _t >= time:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var r := radius()
		var a := 1.0 - clampf(_t / time, 0.0, 1.0) * 0.6
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.9, 1.6, 0.6, 0.35 * a), THICK * 2.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.4, 2.0, 0.9, a), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["rain", "nova", "summon"], "flavor": "역병", "color": Color(0.8, 2.0, 0.5), "summon": ZOMBIE}
