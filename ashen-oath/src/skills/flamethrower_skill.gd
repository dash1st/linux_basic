extends Skill
## 0.20.14 연금술사 Q — 연금술 화염방사기 (옛 대형 폭탄을 바꿈).
## duration초 동안 등에 멘 가압 탱크에서 앞쪽 부채꼴(radius 길이, CONE_DEG)으로 녹·청 화학 불꽃을 뿜는다.
## 방향은 이동 방향(바라보는 쪽)을 따라 돈다 — 걸으며 휩쓸기. TICK초마다 부채꼴 안 적: 피해 + 화상 + 뒤로 밀림.
## 밀림: 불꽃보다 조금 먼 곳(PUSH_REACH배)까지 PUSH 속도로 꾸준히 밀어 몰아간다. 처음 맞으면 PUSH_BURST로 확 밀림.
##   엘리트는 절반, 보스는 안 밀린다. 손님 화면 적은 shove로 방장에게 보낸다 (0.2초마다).
## 0.20.18: 다 쓴 뒤에도 불꽃이 조금씩 계속 나오던 것 고침 (Flame이 멈춘 뒤 다시 뿜던 버그), 밀림을 세게.
## 뿜는 동안 이동 -SLOW.

const TICK := 0.1
const CONE_DEG := 32.0
const PUSH := 230.0
const PUSH_BURST := 340.0
const PUSH_REACH := 1.35
const SLOW := 0.2

var _timer := 0.0
var _fx: Flame
var _hit_once := {}
var _ticks := 0


func _activate() -> void:
	_timer = 0.0
	_hit_once.clear()
	_ticks = 0
	kit.player.stats.move_mult -= SLOW
	_fx = Flame.new()
	_fx.follow = kit.player
	_fx.length = area()
	_fx.life = def.duration
	kit.world.add_child(_fx)
	Sfx.play("charge")


func _tick(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer += TICK
	var p := kit.player
	var aim := aim_of(p)
	var from := p.body_center()
	_ticks += 1
	var reach := area() * PUSH_REACH
	for e in kit.enemies.in_radius(from, reach):
		if e.dead or not in_cone(from, aim, e.body_center(), reach):
			continue
		if kit.dungeon != null and _blocked(from, e.body_center()):
			continue
		var boss := e.is_boss_unit()
		# 불꽃이 닿는 곳(area)만 피해, 그 바깥 조금(reach)은 밀기만
		if in_cone(from, aim, e.body_center(), area()):
			RunStats.src = "skill"
			Enemy.element = "fire"
			e.take_damage(dmg(), aim, 0.0, crit)
			Enemy.element = ""
		if boss or e.dead:
			continue
		var first := not _hit_once.has(e.get_instance_id())
		_hit_once[e.get_instance_id()] = true
		var want := aim * (PUSH_BURST if first else PUSH) * (0.5 if e.elite else 1.0)
		if e.puppet:
			if first or _ticks % 2 == 0:  # 손님: 방장에게 밀치기 보내기 (너무 자주 보내지 않게)
				e.shove(want, 0.0, from)
		elif e.knock.dot(aim) < want.length():
			e.knock = want
			e.windup_t = 0.0
	if Engine.get_physics_frames() % 6 == 0:
		Sfx.play("swing")
	kit.camera.shake(0.5)


func _finish() -> void:
	kit.player.stats.move_mult += SLOW
	if is_instance_valid(_fx):
		_fx.stop()


func _blocked(a: Vector2, b: Vector2) -> bool:
	# 벽 너머는 안 탄다 (중간 두 점만 본다 — 가볍게)
	return kit.dungeon.is_wall(a.lerp(b, 0.5)) or kit.dungeon.is_wall(a.lerp(b, 0.8))


static func aim_of(who: Node2D) -> Vector2:
	var f: Vector2 = who.facing
	return f.normalized() if f != Vector2.ZERO else Vector2.RIGHT


static func in_cone(from: Vector2, aim: Vector2, at: Vector2, length: float) -> bool:
	var d := at - from
	if d.length_squared() > length * length:
		return false
	if d.length_squared() < 64.0:
		return true  # 몸에 붙은 적
	return absf(aim.angle_to(d)) <= deg_to_rad(CONE_DEG)


## 불꽃 그림: follow를 따라가며 바라보는 쪽으로 부채꼴 불꽃 알갱이. 동료 화면에서도 쓴다 (모습만)
class Flame extends Node2D:
	var follow: Node2D
	var length := 80.0
	var life := 2.5
	var _t := 0.0
	var _stopped := false  ## 한 번 멈추면 다시 뿜지 않는다 (0.20.18)
	var _parts: Array = []   # [나이, 각도 치우침, 속도 비율]

	func _ready() -> void:
		z_index = 11

	func stop() -> void:
		_stopped = true

	func is_stopped() -> bool:
		return _stopped

	func _process(delta: float) -> void:
		_t += delta
		if follow == null or not is_instance_valid(follow) or ("dead" in follow and follow.dead):
			stop()
		if _t >= life:
			stop()
		if follow != null and is_instance_valid(follow):
			global_position = follow.global_position - Vector2(0, 8)
			rotation = _aim(follow).angle()
		if not _stopped:
			for i in 6:
				_parts.append([0.0, randf_range(-1.0, 1.0), randf_range(0.8, 1.15)])
		var keep: Array = []
		for pt in _parts:
			pt[0] += delta
			if pt[0] < 0.42:
				keep.append(pt)
		_parts = keep
		if _stopped and _parts.is_empty():
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var spread := deg_to_rad(28.0)
		# 노즐 (멈추면 바로 안 보임 — 남은 알갱이만 0.4초 안에 사그라짐)
		if not _stopped:
			draw_rect(Rect2(Vector2(2, -1.5), Vector2(6, 3)), Color(0.45, 0.4, 0.35))
		for pt in _parts:
			var k: float = pt[0] / 0.42
			var dist: float = 8.0 + length * k * pt[2]
			var a: float = pt[1] * spread * minf(1.0, k * 1.6)
			var pos := Vector2.from_angle(a) * dist
			var r := 3.0 + 9.0 * k
			# 안쪽은 하얀 청록, 바깥은 녹색 → 끝에서 사그라짐
			var c := Color(0.6, 2.6, 2.2, 1.0 - k * 0.6).lerp(Color(0.2, 1.8, 0.4, 0.75 * (1.0 - k)), k)
			draw_circle(pos, r, c)
			draw_circle(pos, r * 0.5, Color(1.8, 2.8, 2.6, 0.9 * (1.0 - k)))

	static func _aim(who: Node2D) -> Vector2:
		var f: Vector2 = who.facing if "facing" in who else Vector2.RIGHT
		return f.normalized() if f != Vector2.ZERO else Vector2.RIGHT
