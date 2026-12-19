class_name Lich
extends Boss
## 3층 보스 리치. **성물함이 하나라도 남아 있으면 무적** (보라 줄로 이어져 보인다) → 성물함부터 부순다.
## - 마법탄 탄막: 0.7초 예고 → 사방으로 10발(2위상 14발). 패링하면 반사
## - 해골 소환: 바닥 원 예고 0.8초 → 플레이어 주변에 해골 병사 3마리
## - 거리 두기: 가까이 붙으면 순간이동으로 물러난다 (4초마다)
## - 2위상(체력 50%): 성물함 2개 다시 생김 + **죽음의 장판**: 넓은 보라 원 안에 빛나는 안전지대 3곳 → 2.4초 안에 들어가야 함

enum S { FLOAT, VOLLEY, SUMMON }

const PHYLACTERY_DEF := preload("res://assets/data/enemies/phylactery.tres")
const SKELETON_DEF := preload("res://assets/data/enemies/skeleton.tres")
const VOLLEY_WINDUP := 0.7
const SUMMON_WINDUP := 0.8
const DEATH_EVERY := 12.0

var state := S.FLOAT
var phylacteries: Array[Enemy] = []
var _state_t := 0.0
var _next := 2.0
var _blink_cd := 2.0
var _death_t := -1.0
var _last := ""
var _forced := ""
var _summon_spots: Array[Vector2] = []
var _beams: BeamLines


func _init() -> void:
	boss_name = "리치"
	phase2_text = "리치의 저주!"


func setup_boss(m: EnemyManager, p: Player, w: Node2D, fl: Node2D, d: DungeonFloor) -> void:
	super.setup_boss(m, p, w, fl, d)
	_beams = BeamLines.new()
	_beams.lich = self
	add_child(_beams)
	_spawn_phylacteries(3)


func shielded() -> bool:
	return not alive_phylacteries().is_empty()


func alive_phylacteries() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in phylacteries:
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out


func damage_scale() -> float:
	return 0.0 if shielded() else 1.0


func armor_hint() -> String:
	return "무적 — 성물함을 부숴라!"


func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0


func think(delta: float) -> void:
	if dead or player == null:
		return
	if _death_t >= 0.0:
		_death_t -= delta
		if _death_t <= 0.0:
			death_zone()
			_death_t = DEATH_EVERY
	var to := player.global_position - global_position
	var dist := to.length()
	if stun_t > 0.0:
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	_blink_cd -= delta
	var desired := Vector2.ZERO
	match state:
		S.FLOAT:
			_next -= delta
			if dist > def.keep_distance + 15.0:
				desired = to.normalized() * def.speed * speed_mult()
			elif dist < def.keep_distance - 15.0:
				desired = -to.normalized() * def.speed * 0.8
			if dist < 55.0 and _blink_cd <= 0.0:
				_blink_away()
			elif _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif _next <= 0.0 and not player.dead:
				_start("summon" if _last == "volley" and randf() < 0.6 else "volley")
		S.VOLLEY:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				_volley()
				_to_float()
		S.SUMMON:
			windup_t = maxf(_state_t * VOLLEY_WINDUP / SUMMON_WINDUP, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				for p in _summon_spots:
					manager.spawn(SKELETON_DEF, p)
					Fx.death_puff(get_parent(), p - Vector2(0, 6))
				_to_float()
	step(delta, desired)
	# 떠 있는 느낌
	sprite.position.y = _sprite_y - 2.0 + sin(life_t * 3.0) * 1.5


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"volley":
			state = S.VOLLEY
			_state_t = VOLLEY_WINDUP
		"summon":
			state = S.SUMMON
			_state_t = SUMMON_WINDUP
			_summon_spots.clear()
			for i in 3:
				var p := _free_near(player.global_position, 45.0, 80.0)
				_summon_spots.append(p)
				Telegraph.circle(floor_layer, p, 10.0, SUMMON_WINDUP, Color(1.2, 0.6, 2.0))
		"death":
			death_zone()
		_:
			_to_float()


func _to_float() -> void:
	state = S.FLOAT
	windup_t = 0.0
	_next = 2.2 if phase == 1 else 1.5


func _volley() -> void:
	var n := 10 if phase == 1 else 14
	var off := randf() * TAU
	for i in n:
		var b := EnemyProjectile.new()
		b.position = body_center()
		b.velocity = Vector2.from_angle(off + TAU * i / n) * def.projectile_speed
		b.damage = def.damage * 0.6 * damage_mult
		b.player = player
		b.enemies = manager
		b.dungeon = dungeon
		world.add_child(b)
	Sfx.play("fireball")


func _blink_away() -> void:
	_blink_cd = 4.0
	Fx.ring(world, body_center(), 12.0, Color(1.2, 0.6, 2.0), 0.3)
	var away := (global_position - player.global_position).normalized()
	var target := global_position
	for i in 12:
		var p := player.global_position + away.rotated(randf_range(-1.2, 1.2)) * randf_range(120.0, 150.0)
		if dungeon == null or not dungeon.is_blocked(p, radius + 4.0):
			target = p
			break
	global_position = target
	Fx.ring(world, body_center(), 12.0, Color(1.2, 0.6, 2.0), 0.3)
	Sfx.play("swing")


func _spawn_phylacteries(n: int) -> void:
	for i in n:
		var p := _free_near(global_position, 70.0, 140.0)
		var ph := manager.spawn(PHYLACTERY_DEF, p)
		phylacteries.append(ph)
		Fx.ring(world, ph.body_center(), 12.0, Color(1.2, 0.6, 2.0), 0.3)


## 죽음의 장판: 플레이어 둘레 넓은 원 + 안전지대 3곳
func death_zone() -> DeathZone:
	var z := DeathZone.new()
	z.position = player.global_position
	z.player = local_player()
	z.damage = def.damage * 1.8 * damage_mult
	for i in 3:
		var s := _free_near(player.global_position, 55.0, 115.0) - player.global_position
		if DeathZone._flat(s).length() < DeathZone.SAFE_RADIUS * 2.0:  # 벽에 막혀 제자리로 돌아오면 서 있기만 해도 안전했다
			s = Vector2.from_angle(TAU * i / 3.0 + randf()) * 80.0
		z.safe.append(s)
	floor_layer.add_child(z)
	Sfx.play("thunder")
	return z


func _on_phase2() -> void:
	_spawn_phylacteries(2)
	_death_t = 1.5


func _free_near(center: Vector2, min_r: float, max_r: float) -> Vector2:
	var r := dungeon.floor_rect().grow(-20.0)
	for i in 30:
		var p := center + Vector2.from_angle(randf() * TAU) * randf_range(min_r, max_r)
		p.x = clampf(p.x, r.position.x, r.end.x)
		p.y = clampf(p.y, r.position.y, r.end.y)
		if not dungeon.is_blocked(p, 10.0):
			return p
	return Vector2(clampf(center.x, r.position.x, r.end.x), clampf(center.y, r.position.y, r.end.y))


## 리치와 성물함을 잇는 보라 줄
class BeamLines extends Node2D:
	var lich: Lich

	func _ready() -> void:
		show_behind_parent = true

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if lich == null:
			return
		var a := 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.008)
		for ph in lich.alive_phylacteries():
			var to := ph.body_center() - lich.global_position
			draw_line(Vector2(0, -lich.radius), to, Color(1.2, 0.5, 2.0, a), 1.0)
		if lich.shielded():
			draw_arc(Vector2(0, -lich.radius - 4.0), lich.radius + 7.0, 0.0, TAU, 24, Color(1.2, 0.6, 2.0, a + 0.2), 1.0)


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["orbs", "cross", "summon"], "flavor": "망령", "color": Color(1.3, 0.6, 2.0), "summon": SKELETON_DEF}
