extends AimedSkill
## 0.20.14 연금술사 E — 현자의 돌: 중력 붕괴 (옛 부식 구름을 바꿈).
## 0.20.19 (사용자 요청) 조준해서 던진다: 누르고 있으면 조준선 끝에 떨어질 자리(원)가 보이고, 떼면 던진다.
##   조준선이 적에게 달라붙으면 그 적 둘레에서 가장 몰린 자리로, 아니면 조준선 앞 90~220px (당길수록 멀리).
##   짧게 톡 누르면 예전처럼 적이 가장 많이 모인 쪽(화면 안 radius)으로 바로 던진다.
## 떨어진 자리에서 PULL초 동안 화면 안 적을 모두 한곳으로 빨아들이고(빨리는 동안 굳음) → 임계점에서 압축 폭발 (value 반경, 피해 + 화상).
## 보스·엘리트는 안 빨린다 (폭발 피해는 받음).
## 협동: 던진 사람이 "alch" ["well", 자리, 반경, 시간]을 보냄 → 방장은 자기 화면 적을 빨아들이고, 손님은 모습만.
##       폭발 피해는 던진 사람 화면에서만 (손님 화면이면 피해를 방장에게 보냄).

const PULL := 1.3
const THROW_MAX := 220.0
const THROW_MIN := 90.0
const CLUSTER := 70.0
const TAP := 0.15  ## 이보다 짧게 누르면 알아서 가장 몰린 곳으로


func _on_setup() -> void:
	aim_range = THROW_MAX


## 떨어질 자리
func landing() -> Vector2:
	var p := kit.player
	var to := Vector2.INF
	if target != null and is_instance_valid(target) and not target.dead:
		to = best_spot(kit.enemies, target.global_position, CLUSTER)
		if to == Vector2.INF:
			to = target.global_position
	elif _charge < TAP:
		to = best_spot(kit.enemies, p.global_position, area())
	if to == Vector2.INF:
		to = p.global_position + _dir * lerpf(THROW_MIN, THROW_MAX, charge_ratio())
	var d := to - p.global_position
	if d.length() > THROW_MAX:
		to = p.global_position + d.normalized() * THROW_MAX
	if kit.dungeon != null and kit.dungeon.is_wall(to):
		to = p.global_position + d.normalized() * minf(d.length(), 40.0)
	return to


func preview_point() -> Vector2:
	return landing()


func preview_radius() -> float:
	return def.value * kit.stats.area_mult


func _fire(_aim: Vector2, _ratio: float) -> void:
	var p := kit.player
	var to := landing()
	var f := LobFlask.new()
	f.from = p.body_center()
	f.to = to
	f.time = 0.45
	f.height = 36.0
	f.big = true
	f.tint = Color(1.4, 0.6, 2.4)
	f.land = _land
	kit.world.add_child(f)
	Sfx.play("swing")


func _land(at: Vector2) -> void:
	var w := Well.new()
	w.position = at
	w.radius = area()
	w.blast = def.value * kit.stats.area_mult * (1.3 if crit else 1.0)
	w.damage = dmg()
	w.knock = def.knockback
	w.crit = crit
	w.enemies = kit.enemies
	w.pull = Net.inst == null or not Net.inst.active or Net.inst.is_host()
	w.deal = true
	w.camera = kit.camera
	kit.world.add_child(w)
	if Net.inst != null and Net.inst.active:
		Net.inst.send(0, "alch", ["well", at, w.radius, w.blast])


## 적이 가장 많이 모인 자리 (radius 안 적 중 CLUSTER 둘레에 이웃이 가장 많은 적). 없으면 Vector2.INF
static func best_spot(mgr: EnemyManager, from: Vector2, radius: float) -> Vector2:
	if mgr == null:
		return Vector2.INF
	var pool := mgr.in_radius(from, radius)
	var best := Vector2.INF
	var best_n := -1
	var step := maxi(1, pool.size() / 40)  # 많으면 띄엄띄엄 (가볍게)
	for i in range(0, pool.size(), step):
		var e: Enemy = pool[i]
		var n := 0
		for o in pool:
			if o.global_position.distance_squared_to(e.global_position) < CLUSTER * CLUSTER:
				n += 1
		if n > best_n:
			best_n = n
			best = e.global_position
	return best


## 다른 사람이 던진 코어 (CoopSync "alch")
static func remote(world: Node2D, mgr: EnemyManager, at: Vector2, radius: float, blast: float, is_host: bool) -> void:
	var w := Well.new()
	w.position = at
	w.radius = radius
	w.blast = blast
	w.enemies = mgr
	w.pull = is_host
	w.deal = false
	world.add_child(w)


class Well extends Node2D:
	var radius := 260.0
	var blast := 70.0
	var damage := 40.0
	var knock := 140.0
	var crit := false
	var enemies: EnemyManager
	var camera: Node
	## 이 화면의 적을 빨아들이나 (방장·혼자)
	var pull := true
	## 폭발 피해를 넣나 (던진 사람)
	var deal := true
	var _t := 0.0
	var _scan := 0.0
	var _caught: Array[Enemy] = []
	var _done := false

	func _ready() -> void:
		z_index = 9
		Sfx.play("charge")
		Fx.ring(get_parent(), global_position, 18.0, Color(1.8, 0.8, 2.6), 0.3)

	func _physics_process(delta: float) -> void:
		if _done:
			return
		_t += delta
		if pull and enemies != null:
			_scan -= delta
			if _scan <= 0.0:
				_scan = 0.1
				for e in enemies.in_radius(global_position, radius):
					if e.dead or e.is_boss_unit() or e.elite or e.puppet or _caught.has(e):
						continue
					_caught.append(e)
			var left := maxf(PULL - _t, 0.12)
			var keep: Array[Enemy] = []
			for e in _caught:
				if not is_instance_valid(e) or e.dead:
					continue
				keep.append(e)
				var to := global_position - e.global_position
				var dist := to.length()
				e.stun_t = maxf(e.stun_t, 0.25)
				e.windup_t = 0.0
				if dist < 6.0:
					e.knock = Vector2.ZERO
				else:
					e.knock = to / dist * clampf(dist / left * 1.4, 90.0, 560.0)
			_caught = keep
		queue_redraw()
		if _t >= PULL:
			_explode()

	func _explode() -> void:
		_done = true
		var w := get_parent()
		Fx.ring(w, global_position, blast, Color(2.2, 1.0, 2.8), 0.45)
		Fx.ring(w, global_position, blast * 0.55, Color(2.6, 2.2, 2.8), 0.3)
		Fx.death_puff(w, global_position)
		Sfx.play("explode")
		if camera != null and is_instance_valid(camera):
			camera.shake(6.0)
		for e in _caught:
			if is_instance_valid(e) and not e.dead:
				e.knock = Vector2.ZERO
		if deal and enemies != null:
			for e in enemies.in_radius(global_position, blast):
				RunStats.src = "skill"
				Enemy.element = "fire"
				e.take_damage(damage, e.body_center() - global_position, knock, crit)
				Enemy.element = ""
		queue_free()

	func _draw() -> void:
		var k := clampf(_t / PULL, 0.0, 1.0)
		# 빨아들이는 소용돌이: 바깥 테두리가 안으로 줄어든다
		var r := lerpf(radius, blast * 0.6, k)
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1.2, 0.6, 2.0, 0.25 + 0.3 * k), 1.5)
		for i in 10:
			var a := TAU * i / 10.0 - _t * 6.0
			var rr := r * fmod(1.0 - _t * 1.8 + i * 0.1, 1.0)
			var p1 := Vector2.from_angle(a) * rr
			var p2 := Vector2.from_angle(a + 0.5) * rr * 0.7
			draw_line(p1, p2, Color(1.6, 0.9, 2.4, 0.5), 1.0)
		# 코어: 커지며 떨림 → 임계점
		var core := 4.0 + 5.0 * k + sin(_t * 40.0) * 1.2 * k
		draw_circle(Vector2.ZERO, core + 3.0, Color(1.2, 0.4, 2.2, 0.35))
		draw_circle(Vector2.ZERO, core, Color(2.0 + k, 1.4 + k, 2.6, 0.95))
		draw_circle(Vector2.ZERO, core * 0.45, Color(2.8, 2.8, 2.8))
