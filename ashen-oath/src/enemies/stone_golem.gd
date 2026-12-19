class_name StoneGolem
extends Boss
## 2층 보스 석상 골렘. 몸이 단단해 평소엔 피해 90% 감소 — **기절한 동안만 등의 룬이 빛나며 제대로 맞는다.**
## - 휘두르기 (가까우면): 0.7초 예고 → **패링하면 1.5초 기절 + 룬 노출**
## - 바위 던지기: 0.8초 예고 → 느린 바위(2위상 3개). **패링하면 석상에게 되돌아가 3초 기절 + 룬 노출 + 큰 피해**
## - 내리찍기: 0.9초 동안 바닥 균열 띠 예고(2위상 3줄) → 띠 위면 큰 피해 (패링 불가, 띠 밖으로 피하기). 뒤 1.4초 룬 노출
## 돌진(Q)·함성(E)으로 기절시켜도 룬이 드러난다.

enum S { CHASE, SWIPE, SWIPE_RECOVER, THROW, SLAM, SLAM_RECOVER }

const SWIPE_WINDUP := 0.7
const THROW_WINDUP := 0.8
const SLAM_WINDUP := 0.9
const SLAM_LENGTH := 170.0
const SLAM_WIDTH := 18.0
const ROCK_STUN := 3.0
## 룬이 안 드러났을 때 받는 피해 비율
const ARMOR := 0.1

var state := S.CHASE
## 룬 노출 남은 시간 (>0이면 정상 피해)
var exposed_t := 0.0
var _state_t := 0.0
var _next := 2.0
var _swipe_cd := 0.0
var _last := ""
var _forced := ""
var _slam_dirs: Array[Vector2] = []
var _rune: RuneMark


func _init() -> void:
	boss_name = "석상 골렘"
	phase2_text = "석상이 깨어났다!"


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	super.setup_boss(m, p, w, fl, d)
	_rune = RuneMark.new()
	_rune.golem = self
	_rune.position = Vector2(0, -radius * 2.0 - 14.0)
	add_child(_rune)


func damage_scale() -> float:
	return 1.0 if exposed_t > 0.0 else ARMOR


func armor_hint() -> String:
	return "단단하다 — 패링으로 기절시켜라"


func is_exposed() -> bool:
	return exposed_t > 0.0


## 기절하면 룬이 드러난다 (패링·돌진·함성·되돌아온 바위)
func stun(seconds: float) -> void:
	super.stun(seconds)
	exposed_t = maxf(exposed_t, seconds)
	if state != S.CHASE:
		_to_chase(0.8)


func on_rock_returned() -> void:
	stun(ROCK_STUN)
	Fx.text(get_parent(), body_center() - Vector2(0, 26), "룬 노출!", Color("8fe3ff"))
	shake_requested.emit(4.0)


func swipe_range() -> float:
	return radius + 5.0 + 14.0


func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0
	_swipe_cd = 0.0


func think(delta: float) -> void:
	if dead or player == null:
		return
	exposed_t = maxf(0.0, exposed_t - delta)
	var to := player.global_position - global_position
	var dist := to.length()
	if stun_t > 0.0:
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	var desired := Vector2.ZERO
	var fast := phase >= 2
	match state:
		S.CHASE:
			_next -= delta
			_swipe_cd -= delta
			if dist > radius + 10.0:
				desired = to.normalized() * def.speed * speed_mult() * (1.25 if fast else 1.0)
			if _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif dist <= swipe_range() and _swipe_cd <= 0.0:
				_start("swipe")
			elif _next <= 0.0 and not player.dead:
				_start(_pick())
		S.SWIPE:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				knock += to.normalized() * 120.0
				if dist <= swipe_range() + 10.0 and not player.dead:
					player.hurt(def.damage * damage_mult, global_position, self)
				Sfx.play("swing")
				_swipe_cd = 1.6
				state = S.SWIPE_RECOVER
				_state_t = 0.5
		S.SWIPE_RECOVER:
			if _state_t <= 0.0:
				_to_chase(0.8)
		S.THROW:
			windup_t = maxf(_state_t * SWIPE_WINDUP / THROW_WINDUP, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				_throw()
				_to_chase()
		S.SLAM:
			windup_t = maxf(_state_t * SWIPE_WINDUP / SLAM_WINDUP, 0.0)
			var k := 1.0 - _state_t / SLAM_WINDUP
			sprite.scale = Vector2(1.0 + 0.15 * k, 1.0 - 0.15 * k)
			if _state_t <= 0.0:
				windup_t = 0.0
				_slam()
		S.SLAM_RECOVER:
			if _state_t <= 0.0:
				_to_chase()
	step(delta, desired)
	if state == S.SLAM:
		var k := clampf(1.0 - _state_t / SLAM_WINDUP, 0.0, 1.0)
		sprite.scale = Vector2(1.0 + 0.15 * k, 1.0 - 0.15 * k)


func _pick() -> String:
	var w := {"throw": 1.0, "slam": 1.2}
	if w.has(_last):
		w[_last] *= 0.4
	var r: float = randf() * (w["throw"] + w["slam"])
	return "throw" if r < w["throw"] else "slam"


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"swipe":
			state = S.SWIPE
			_state_t = SWIPE_WINDUP
		"throw":
			state = S.THROW
			_state_t = THROW_WINDUP
		"slam":
			state = S.SLAM
			_state_t = SLAM_WINDUP
			_slam_dirs.clear()
			var aim := (player.global_position - global_position).normalized()
			var angles := [0.0] if phase == 1 else [-30.0, 0.0, 30.0]
			for a: float in angles:
				var d := aim.rotated(deg_to_rad(a))
				_slam_dirs.append(d)
				var t := Telegraph.line(floor_layer, global_position, d, SLAM_LENGTH, SLAM_WINDUP, Color(2.0, 0.5, 0.3))
				t.width = SLAM_WIDTH
		_:
			_to_chase()


func _to_chase(delay: float = -1.0) -> void:
	state = S.CHASE
	windup_t = 0.0
	sprite.scale = Vector2.ONE * _base_scale
	_next = delay if delay >= 0.0 else (2.0 if phase == 1 else 1.3)


func _throw() -> void:
	var aim := (player.body_center() - body_center()).normalized()
	var angles := [0.0] if phase == 1 else [-20.0, 0.0, 20.0]
	for a: float in angles:
		var b := EnemyProjectile.new()
		b.kind = "rock"
		b.source = self
		b.position = body_center()
		b.velocity = aim.rotated(deg_to_rad(a)) * def.projectile_speed
		b.damage = def.damage * 0.8 * damage_mult
		b.hit_radius = 8.0
		b.lifetime = 3.5
		b.player = player
		b.enemies = manager
		b.dungeon = dungeon
		world.add_child(b)
	Sfx.play("swing")


## 띠 위에 있으면 피해 (구르기 무적이면 회피)
func _slam() -> void:
	for d in _slam_dirs:
		for i in 6:
			Fx.ring(world, global_position + d * (20.0 + i * 28.0), 9.0, Color(1.6, 1.1, 0.8), 0.3)
	for t in targets():
		var pp: Vector2 = t.global_position
		for d in _slam_dirs:
			var along := (pp - global_position).dot(d)
			var side := absf((pp - global_position).dot(d.orthogonal()))
			if along >= -radius and along <= SLAM_LENGTH and side <= SLAM_WIDTH / 2.0 + 4.0:
				t.hurt(def.damage * 1.5 * damage_mult, global_position)
				break
	Sfx.play("hit_heavy")
	shake_requested.emit(5.0)
	state = S.SLAM_RECOVER
	_state_t = 1.4
	exposed_t = maxf(exposed_t, 1.4)


func _on_phase2() -> void:
	_next = minf(_next, 1.0)


## 머리 위 룬: 노출되면 밝게 빛나고, 평소엔 희미하다
class RuneMark extends Node2D:
	var golem: StoneGolem
	var _t := 0.0

	func _ready() -> void:
		z_index = 20

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if golem == null or golem.untargetable:
			return
		var on := golem.is_exposed()
		var a := (0.75 + 0.25 * sin(_t * 10.0)) if on else 0.25
		var c := Color(0.6, 1.6, 2.2, a) if on else Color(0.6, 0.7, 0.9, a)
		var r := 5.0 if on else 3.5
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, c, 1.0)
		draw_line(Vector2(0, -r + 1), Vector2(0, r - 1), c, 1.0)
		draw_line(Vector2(-r + 1.5, -1), Vector2(r - 1.5, -1), c, 1.0)
		if on:
			draw_circle(Vector2.ZERO, r + 3.0, Color(c, 0.15))


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["rain", "lanes"], "flavor": "낙석", "color": Color(1.7, 1.3, 0.8), "summon": null}
