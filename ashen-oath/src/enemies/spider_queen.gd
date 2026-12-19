class_name SpiderQueen
extends Boss
## 1층 보스 거미 여왕. 모든 공격은 0.6초 이상 예고한다.
## - 독니 물기 (가까우면): 0.7초 붉게 빛남 → 앞으로 덤벼 문다. **패링하면 1.5초 기절** (딜 타이밍)
## - 거미줄 발사: 흰 선으로 방향 예고 → 3갈래(2위상 5갈래). 맞으면 2초 둔화, 빗나가면 바닥에 거미줄(밟으면 느려짐). 패링하면 반사
## - 알 낳기: 몸을 세워 예고 → 주변에 알 3개(2위상 4개). 6초 안에 못 깨면 새끼 거미 5마리씩 부화
## - 천장 내리찍기: 웅크렸다 사라짐 → 붉은 원이 플레이어를 따라다니다 멈춤(0.75초) → 내리찍기. 패링 불가, 구르기·점멸로 피한다
## 2위상(체력 50%): 빨라지고 간격이 짧아짐, 새끼 거미 6마리 소환.

signal slammed(pos: Vector2)

enum S { CHASE, BITE, BITE_RECOVER, WEB, EGGS, CROUCH, AIR, DROP, LANDED }

const EGG_DEF := preload("res://assets/data/enemies/spider_egg.tres")
const LING_DEF := preload("res://assets/data/enemies/spiderling.tres")
const BITE_WINDUP := 0.7
const WEB_WINDUP := 0.7
const EGG_WINDUP := 0.7
const CROUCH_TIME := 0.4
const SLAM_RADIUS := 34.0
const MAX_EGGS := 6

var state := S.CHASE
var _state_t := 0.0
var _next := 2.0
var _bite_cd := 0.0
var _last := ""
var _forced := ""
var _web_dirs: Array[Vector2] = []
var _mark: Telegraph


func _init() -> void:
	boss_name = "거미 여왕"
	phase2_text = "여왕이 분노했다!"


func bite_range() -> float:
	return radius + 5.0 + 12.0


func _haste() -> float:
	return 1.3 if phase >= 2 else 1.0


## 테스트·디버그: 다음 행동을 정한다 ("bite" / "web" / "eggs" / "slam")
func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0
	_bite_cd = 0.0


func is_airborne() -> bool:
	return state == S.AIR or state == S.DROP


func think(delta: float) -> void:
	if dead or player == null:
		return
	var to := player.global_position - global_position
	var dist := to.length()
	if is_airborne():
		stun_t = 0.0
	elif stun_t > 0.0:
		if state != S.CHASE:
			_to_chase(0.6)
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	var desired := Vector2.ZERO
	match state:
		S.CHASE:
			_next -= delta
			_bite_cd -= delta
			if dist > radius + 8.0:
				desired = to.normalized() * def.speed * speed_mult() * _haste()
			if _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif dist <= bite_range() and _bite_cd <= 0.0:
				_start("bite")
			elif _next <= 0.0 and not player.dead:
				_start(_pick())
		S.BITE:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				knock += to.normalized() * 160.0
				if dist <= bite_range() + 10.0 and not player.dead:
					player.hurt(def.damage * damage_mult, global_position, self)
				Sfx.play("swing")
				_bite_cd = 1.4 / _haste()
				state = S.BITE_RECOVER
				_state_t = 0.45
		S.BITE_RECOVER:
			if _state_t <= 0.0:
				_to_chase(0.8)
		S.WEB:
			windup_t = maxf(_state_t * BITE_WINDUP / WEB_WINDUP, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				_fire_webs()
				_to_chase()
		S.EGGS:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				_lay_eggs()
				_to_chase()
		S.CROUCH:
			if _state_t <= 0.0:
				_jump()
		S.AIR:
			if _state_t <= 0.0:
				state = S.DROP
				_state_t = 0.75 if phase == 1 else 0.6
				if is_instance_valid(_mark):
					_mark.lock(_state_t)
		S.DROP:
			if _state_t <= 0.0:
				_land()
		S.LANDED:
			if _state_t <= 0.0:
				_to_chase()
	if is_airborne():
		return
	step(delta, desired)
	if state == S.CROUCH:
		var k := 1.0 - _state_t / CROUCH_TIME
		sprite.scale = Vector2(1.0 + 0.25 * k, 1.0 - 0.3 * k)
	elif state == S.LANDED:
		sprite.modulate = sprite.modulate * Color(0.75, 0.75, 0.9)


func _pick() -> String:
	var w := {"web": 3.0, "slam": 3.0, "eggs": 0.0}
	if _egg_count() < 3:
		w["eggs"] = 2.5
	if w.has(_last):
		w[_last] *= 0.35
	var total := 0.0
	for k in w:
		total += w[k]
	var r := randf() * total
	for k: String in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return "web"


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"bite":
			state = S.BITE
			_state_t = BITE_WINDUP if phase == 1 else 0.6
		"web":
			state = S.WEB
			_state_t = WEB_WINDUP
			_web_dirs.clear()
			var n := 3 if phase == 1 else 5
			var aim := (player.body_center() - body_center()).normalized()
			for i in n:
				var d := aim.rotated(deg_to_rad(16.0) * (i - (n - 1) / 2.0))
				_web_dirs.append(d)
				Telegraph.line(floor_layer, body_center(), d, 150.0, WEB_WINDUP)
		"eggs":
			state = S.EGGS
			_state_t = EGG_WINDUP
		"slam":
			state = S.CROUCH
			_state_t = CROUCH_TIME
		_:
			_to_chase()


func _to_chase(delay: float = -1.0) -> void:
	state = S.CHASE
	windup_t = 0.0
	sprite.scale = Vector2.ONE * _base_scale
	_next = delay if delay >= 0.0 else (1.6 if phase == 1 else 1.0)


func _fire_webs() -> void:
	for d in _web_dirs:
		var b := EnemyProjectile.new()
		b.position = body_center()
		b.velocity = d * def.projectile_speed
		b.damage = def.damage * 0.5 * damage_mult
		b.kind = "web"
		b.lifetime = 1.3
		b.player = player
		b.enemies = manager
		b.dungeon = dungeon
		b.floor_layer = floor_layer
		world.add_child(b)
	Sfx.play("fireball")


func _egg_count() -> int:
	var n := 0
	if manager != null:
		for e in manager.enemies:
			if e.def == EGG_DEF:
				n += 1
	return n


func _lay_eggs() -> void:
	var n := mini(3 if phase == 1 else 4, MAX_EGGS - _egg_count())
	for i in n:
		var pos := _free_near(global_position, 34.0, 80.0)
		var egg := manager.spawn(EGG_DEF, pos)
		Fx.ring(world, egg.body_center(), 10.0, Color(1.6, 1.6, 1.3), 0.25)
	Sfx.play("enemy_die")


func _jump() -> void:
	state = S.AIR
	_state_t = 1.3 if phase == 1 else 1.0
	untargetable = true
	sprite.visible = false
	_shadow.visible = false
	windup_t = 0.0
	Fx.ring(world, body_center(), 18.0, Color(1.2, 1.0, 1.4), 0.3)
	_mark = Telegraph.circle(floor_layer, player.global_position, SLAM_RADIUS, 99.0)
	_mark.tracking = true
	_mark.follow = player
	_mark.follow_speed = 5.0 if phase == 1 else 7.0


func _land() -> void:
	var pos := global_position
	if is_instance_valid(_mark):
		pos = _mark.global_position
		_mark.queue_free()
	global_position = _free_near(pos, 0.0, 30.0)
	untargetable = false
	sprite.visible = true
	_shadow.visible = true
	sprite.scale = Vector2(1.3, 0.7) * _base_scale
	for t in targets():
		if t.global_position.distance_to(global_position) <= SLAM_RADIUS:
			t.hurt(def.damage * 1.5 * damage_mult, global_position)
	for e in manager.in_radius(global_position, SLAM_RADIUS):
		if e != self:
			e.knock += (e.global_position - global_position).normalized() * 160.0
	Fx.ring(world, global_position - Vector2(0, 2), SLAM_RADIUS, Color(1.8, 1.2, 1.0), 0.35)
	Sfx.play("hit_heavy")
	slammed.emit(global_position)
	shake_requested.emit(5.0)
	state = S.LANDED
	_state_t = 1.0


func _on_phase2() -> void:
	for i in 6:
		var s := manager.spawn(LING_DEF, body_center() + Vector2.from_angle(TAU * i / 6.0) * 10.0)
		s.knock = Vector2.from_angle(TAU * i / 6.0) * 120.0


## center에서 min_r~max_r 떨어진, 막히지 않은 바닥 점
func _free_near(center: Vector2, min_r: float, max_r: float) -> Vector2:
	var r := dungeon.floor_rect().grow(-20.0) if dungeon != null else Rect2(center - Vector2(999, 999), Vector2(1998, 1998))
	for i in 30:
		var p := center + Vector2.from_angle(randf() * TAU) * randf_range(min_r, max_r)
		p.x = clampf(p.x, r.position.x, r.end.x)
		p.y = clampf(p.y, r.position.y, r.end.y)
		if dungeon == null or not dungeon.is_blocked(p, radius):
			return p
	return Vector2(clampf(center.x, r.position.x, r.end.x), clampf(center.y, r.position.y, r.end.y))


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["snare", "hunt", "summon"], "flavor": "독거미", "color": Color(1.3, 2.0, 0.6), "summon": LING_DEF}
