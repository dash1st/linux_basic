class_name EnemyManager
extends Node
## 살아 있는 적 전체를 관리: 이동(추적 + 서로 밀어내기), 공격(예고 → 타격), 범위 검색.
## 적 노드는 y 정렬을 위해 actors 아래에 붙는다.

signal enemy_killed(enemy: Enemy)

## 밀어내기용 격자 칸 크기 (밀어내기 거리와 비슷하게 — 크면 떼가 몰릴 때 비교가 n²로 늘어난다)
const CELL := 12.0
## 한 적이 밀어내기를 계산할 이웃 수 상한 (빽빽할 때 비용 상한)
const MAX_NEIGHBORS := 10
## 가장 큰 몸 반경 여유 (보스 반경 ~20, 몸통 가운데 = 발 - 반경)
const MAX_BODY := 24.0

var config: GameConfig
var player: Player
## 적이 노리는 플레이어들 (협동이면 방장 + 손님 대역). 비면 player만
var targets: Array[Player] = []
## 손님 화면: 적을 움직이지 않고 받은 자리만 따라감
var puppet := false
## 번호 → 적 (협동)
var by_id := {}
var _next_id := 1
var actors: Node2D
var enemies: Array[Enemy] = []
## 투사체를 붙일 곳·벽 판정 (Main이 넣어줌, 없으면 원거리 공격 안 함)
var world: Node2D
## 바닥 예고를 그릴 곳 (폭탄병)
var floor_layer: Node2D
var dungeon: DungeonFloor

## 층 배율 (Main이 층마다 바꾼다): 새로 생기는 적의 체력·피해
var hp_mult := 1.0
var dmg_mult := 1.0

var _grid := {}
## 성능 측정 (마이크로초, 마지막 프레임): [격자, 밀어내기, 이동(step), 공격]
var prof := [0, 0, 0, 0]
## 성능 측정 켜기 (perf_test만)
## 벽이 많은 층의 길 찾기 (Terrain이 넣음, 넓은 홀이면 null)
var flow: FlowField
var profiling := false
var _frame := 0


func setup(cfg: GameConfig, p: Player, parent: Node2D) -> void:
	config = cfg
	player = p
	actors = parent
	Enemy.manager = self
	shadows = EnemyShadows.new()
	shadows.name = "EnemyShadows"
	shadows.manager = self
	if parent.get_parent() != null:
		parent.get_parent().add_child.call_deferred(shadows)
		parent.get_parent().move_child.call_deferred(shadows, parent.get_index())
	else:
		add_child(shadows)
	Enemy.element = ""
	Enemy.crit_chance = 0.0


func spawn(def: EnemyDef, pos: Vector2, e: Enemy = null) -> Enemy:
	if e == null:
		e = Enemy.new()
	e.setup(def)
	e.hp *= hp_mult
	e.damage_mult = dmg_mult
	if e is Boss:  # 0.23 전투력 연동: 보스는 등장 때 체력만
		e.hp *= PowerScale.boss_mult()
	elif def.prop == "":
		PowerScale.on_spawn(e.hp)
		e.hp *= PowerScale.hp_mult()
		e.damage_mult *= PowerScale.dmg_mult()
	e.spawn_hp = e.hp
	e.xp_mult = Enemy.diff_xp
	e.position = pos
	e.died.connect(_on_died)
	actors.add_child(e)
	enemies.append(e)
	if e.net_id == 0:
		e.net_id = _next_id
		_next_id += 1
	by_id[e.net_id] = e
	# 이번 프레임의 범위 검색에도 잡히게 바로 격자에 (격자는 다음 물리 프레임에 다시 만든다)
	if not _grid.is_empty():
		var k := _key(e.global_position)
		if _grid.has(k):
			_grid[k].append(e)
		else:
			_grid[k] = [e]
	return e


## 가장 가까운 살아 있는 플레이어 (협동)
func target_for(pos: Vector2) -> Player:
	var best: Player = player
	var best_d := INF
	for t in targets:
		if t == null or not is_instance_valid(t) or t.dead or t.stealth:  # 0.20.12 투명한 사람은 못 본다
			continue
		var d := t.global_position.distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = t
	return best


func count() -> int:
	return enemies.size()


## 적 상한 (0.20.4, Perf가 넣음): 갈라지기·알·되살리기·무리도 상한 + CAP_EXTRA를 넘으면 안 생긴다
var cap := 0
## 이보다 먼 적(화면 밖)은 두 프레임에 한 번 움직임 (0.20.7). 화면 반 폭 240 + 여유
const FAR_STEP := 300.0
## 적 그림자 모아 그리기 (0.20.7)
var shadows: EnemyShadows
const CAP_EXTRA := 20


func full() -> bool:
	return cap > 0 and enemies.size() >= cap + CAP_EXTRA


## 경험치·처치 없이 없앤다 (부화한 알, 층 이동)
func remove(e: Enemy) -> void:
	enemies.erase(e)
	by_id.erase(e.net_id)
	if is_instance_valid(e):
		e.queue_free()


func clear() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	by_id.clear()
	_corpses.clear()


func _on_died(e: Enemy) -> void:
	if e.def.split_into != null and e.def.split_count > 0 and not puppet:
		_split.call_deferred(e.def.split_into, e.def.split_count, e.global_position)
	if not puppet and not (e is Boss) and e.def.prop == "" and not e.has_meta("revived"):
		_corpses.append([e.def, e.global_position, _clock])
		if _corpses.size() > 40:
			_corpses.pop_front()
	enemies.erase(e)
	by_id.erase(e.net_id)
	if e.def.special == "burst" and not (e is Boss):
		EnemySpecials.on_death(e, self)
	Fx.death_puff(actors, e.body_center())
	BossArt.corpse(actors, e)
	Sfx.play("enemy_die")
	enemy_killed.emit(e)
	e.queue_free()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_clock += delta
	if puppet:
		# 손님 화면: 받은 자리로 부드럽게, 그림만 갱신 (범위 검색용 격자는 만든다)
		_rebuild_grid()
		for e in enemies:
			if not is_instance_valid(e):
				continue
			# 0.20.6: 받은 자리 + 빠르기 × 지난 시간(0.2초까지)으로 앞질러 따라간다 — 다음 것이 늦어도 멈추지 않게
			e.net_age += delta
			var goal := e.net_target + e.net_vel * minf(e.net_age, 0.2)
			if e.global_position.distance_to(goal) > 110.0:
				e.global_position = goal
			else:
				e.global_position = e.global_position.lerp(goal, clampf(delta * 12.0, 0.0, 1.0))
			# 0.20.9: 손님 화면도 가는 쪽을 보게 (전에는 늘 처음 방향 — 왼쪽으로 가면 뒷걸음질처럼 보였다)
			if absf(e.net_vel.x) > maxf(6.0, e.net_vel.length() * 0.3) and e.sprite != null:
				e.sprite.flip_h = e.net_vel.x < 0.0
			if e.burn_t > 0.0:
				e.burn_t -= delta
			e._update_visual(delta)
		return
	var t0 := Time.get_ticks_usec() if profiling else 0
	_rebuild_grid()
	if profiling:
		prof = [Time.get_ticks_usec() - t0, 0, 0, 0]
	var sep_r := config.enemy_separation
	_frame += 1
	var idx := 0
	for e: Enemy in enemies.duplicate():  # 벽꿍 피해로 도중에 죽을 수 있어 복사본으로
		if e.dead or not is_instance_valid(e):
			continue
		e.life_t += delta
		# 협동: 가장 가까운 플레이어를 노린다 (보스는 2초마다 다시 고름)
		var tgt: Player = player if targets.size() <= 1 else target_for(e.global_position)
		if e is Boss:
			var b := e as Boss
			if targets.size() > 1 and (b.player == null or b.player.dead or fmod(e.life_t, 2.0) < delta):
				b.player = tgt
			b.think(delta)
			b.special_tick(delta)
			continue
		if e.def.aura != "" and fmod(e.life_t, AURA_EVERY) < delta:
			_aura(e)
		if e.def.special != "":
			EnemySpecials.tick(e, delta, tgt, self, e.global_position.distance_to(tgt.global_position))
			if e.dead:
				continue
		if e.def.stationary or e.def.hatch_time > 0.0:
			e.step(delta, Vector2.ZERO)
			if e.def.hatch_time > 0.0 and e.life_t >= e.def.hatch_time and not e.dead:
				_hatch(e)
			continue
		# 0.20.11 수호 골렘이 가까이 있으면 술사 대신 골렘을 노린다
		var gol: GuardianGolem = null
		if not GuardianGolem.all.is_empty():
			gol = GuardianGolem.nearest_to(e.global_position, GuardianGolem.AGGRO)
		var goal_pos := tgt.global_position if gol == null else gol.global_position
		var to_player := goal_pos - e.global_position
		var dist := to_player.length()
		var dir := to_player / maxf(dist, 0.001)
		if flow != null and dist > 28.0:
			var fd := flow.dir_at(e.global_position)
			if fd != Vector2.ZERO and (fd.dot(dir) < 0.85 or not flow.clear_line(e.global_position, goal_pos)):
				dir = fd  # 곧장 못 가면 길을 따라 돈다 (방향은 비슷해도 사이에 벽이 있으면 — 넓은 동굴·방에서 벽에 붙어 멈추던 것)
		var desired := Vector2.ZERO
		# 0.20.10 성벽 안의 적은 바깥으로 (내 성벽·동료 성벽 모두)
		if not GuardZone.zones.is_empty():
			var z := GuardZone.zone_at(e.global_position)
			if not z.is_empty():
				var out: Vector2 = e.global_position - z[0]
				out = out.normalized() if out.length() > 0.5 else Vector2.RIGHT.rotated(randf() * TAU)
				e.knock = out * 240.0
				e.windup_t = 0.0
		# 0.20.12 그림자 걸음: 노리던 사람이 투명하면 쫓지 못하고 제자리에서 두리번 (골렘이 있으면 골렘을 노림)
		var blind := gol == null and tgt.stealth
		if blind:
			e.windup_t = 0.0
		if blind and e.fear_t <= 0.0:
			if fmod(e.life_t + e.net_id * 0.37, 2.0) < 0.6:
				desired = Vector2.from_angle(e.net_id * 1.7 + floorf(e.life_t / 2.0)) * e.def.speed * 0.3
		elif e.fear_t > 0.0 and e.stun_t <= 0.0:
			# 0.20.10 겁먹음: 함성 친 자리에서 멀어지는 쪽으로 도망 (공격 안 함)
			var away := e.global_position - e.fear_from
			desired = (away.normalized() if away.length() > 0.5 else -dir) * e.def.speed * e.speed_mult() * 1.15
			e.windup_t = 0.0
		elif e.stun_t <= 0.0 and e.windup_t <= 0.0:
			if e.def.ranged:
				# 원거리: 일정 거리를 유지 (너무 가까우면 물러남)
				if dist > e.def.keep_distance + 12.0:
					desired = dir * e.def.speed * e.speed_mult()
				elif dist < e.def.keep_distance - 12.0:
					desired = -to_player.normalized() * e.def.speed * 0.7
			else:
				# 공격 거리까지만 다가간다 (플레이어 몸을 뚫고 지나가지 않게)
				var stop := e.radius + (GuardianGolem.BODY if gol != null else config.player_radius)
				if dist > stop:
					desired = dir * minf(e.def.speed * e.speed_mult(), (dist - stop) * 10.0)
		# 주변 적과 겹치면 밀어낸다 (떼가 한 점에 뭉치지 않게)
		var ts := Time.get_ticks_usec() if profiling else 0
		idx += 1
		# 밀어내기는 적마다 두 프레임에 한 번 (번갈아) 계산하고 사이 프레임엔 지난 값을 쓴다
		if (idx + _frame) % 2 == 0:
			e.sep_push = _separation(e, sep_r)
		desired += e.sep_push * config.enemy_separation_force
		# 0.20.7: 화면 밖 먼 적은 두 프레임에 한 번만 움직인다 (대신 두 배로) — 몇 백 마리일 때 이동·충돌 계산 절반
		if dist > FAR_STEP and e.knock == Vector2.ZERO and e.slam_damage <= 0.0:
			if (idx + _frame) % 2 == 1:
				continue
			e.step(delta * 2.0, desired * 2.0)
			continue
		if not profiling:
			e.step(delta, desired)
			if not e.dead:
				_attack(e, dist, delta, tgt, gol)
			continue
		var tm := Time.get_ticks_usec()
		prof[1] += tm - ts
		e.step(delta, desired)
		var ta := Time.get_ticks_usec()
		prof[2] += ta - tm
		if not e.dead:
			_attack(e, dist, delta, tgt, gol)
		prof[3] += Time.get_ticks_usec() - ta


func _separation(e: Enemy, sep_r: float) -> Vector2:
		var push := Vector2.ZERO
		var epos := e.global_position
		var k := _key(epos)
		var seen := 0
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var cell: Array = _grid.get(k + Vector2i(dx, dy), [])
				for other in cell:
					if not is_instance_valid(other):
						continue
					if other == e:
						continue
					var d: Vector2 = epos - other.global_position
					var dl2 := d.length_squared()
					if dl2 < sep_r * sep_r and dl2 > 0.0001:
						var dl := sqrt(dl2)
						push += d / dl * (sep_r - dl) / sep_r
						seen += 1
						if seen >= MAX_NEIGHBORS:
							break
				if seen >= MAX_NEIGHBORS:
					break
			if seen >= MAX_NEIGHBORS:
				break
		return push


## 붙으면 예고(windup) → 그때도 닿을 거리면 공격
## gol = 노리는 수호 골렘 (있으면 골렘을 때리고·쏜다)
func _attack(e: Enemy, dist: float, delta: float, tgt: Player = null, gol: GuardianGolem = null) -> void:
	if tgt == null:
		tgt = player
	if e.stun_t > 0.0 or e.fear_t > 0.0:
		return
	if gol != null and (not is_instance_valid(gol) or gol.dead):
		gol = null
	var reach := e.radius + (GuardianGolem.BODY if gol != null else config.player_radius) + 3.0
	if e.def.ranged:
		reach = e.def.attack_range if world != null else -1.0
	if e.windup_t > 0.0:
		e.windup_t -= delta
		if e.windup_t <= 0.0:
			e.windup_t = 0.0
			e.attack_cd = e.def.attack_cooldown
			var amt := e.def.damage * e.damage_mult * (1.3 if e.buff_t > 0.0 else 1.0)
			if e.def.ranged:
				if dist <= reach + 40.0:
					if gol != null:
						_proj(e, tgt, (gol.body_center() - e.body_center()).normalized())
						Sfx.play("fireball")
					else:
						_shoot(e, tgt)
			elif dist <= reach + 6.0:
				if gol != null:
					gol.hurt(amt)
				else:
					tgt.hurt(amt, e.global_position, e)
		return
	e.attack_cd -= delta
	if e.attack_cd <= 0.0 and dist <= reach and (gol != null or (not tgt.dead and not tgt.stealth)):
		e.windup_t = e.def.windup


## 갈라지기 (죽은 자리에서 사방으로 튀어 나감)
func _split(into: EnemyDef, n: int, at: Vector2) -> void:
	if actors == null or not is_instance_valid(actors):
		return
	for i in n:
		if full():
			break
		var a := TAU * i / n + randf() * 0.6
		var s := spawn(into, at + Vector2.from_angle(a) * 5.0)
		s.knock = Vector2.from_angle(a) * 110.0


## 놀 주술사: 둘레 적을 빠르고 아프게 (buff = 고블린 족장 나팔과 같은 효과)
const AURA_EVERY := 4.0
const AURA_RADIUS := 80.0
## 타락한 사제 (aura "revive"): 둘레 REVIVE_RADIUS 안에서 REVIVE_WINDOW초 안에 죽은 적을 REVIVE_MAX마리까지 일으킨다
const REVIVE_RADIUS := 130.0
const REVIVE_WINDOW := 8.0
const REVIVE_MAX := 2
## [정의, 자리, 죽은 시각(_clock)]
var _corpses: Array = []
var _clock := 0.0


func _aura(e: Enemy) -> void:
	if e.def.aura == "revive":
		_revive(e)
		return
	for o in in_radius(e.global_position, AURA_RADIUS):
		if o != e and not (o is Boss):
			o.buff(2.5)
	Fx.ring(actors, e.body_center(), AURA_RADIUS * 0.6, Color(1.6, 0.9, 0.4, 0.8), 0.35)


func _revive(priest: Enemy) -> void:
	if puppet or full():
		return
	var n := 0
	for i in range(_corpses.size() - 1, -1, -1):
		var c: Array = _corpses[i]
		if _clock - float(c[2]) > REVIVE_WINDOW:
			continue
		if (c[1] as Vector2).distance_to(priest.global_position) > REVIVE_RADIUS:
			continue
		_corpses.remove_at(i)
		var r := spawn(c[0], c[1])
		r.set_meta("revived", true)
		r.xp_mult *= 0.3
		r.modulate = Color(0.75, 0.6, 1.0)
		Fx.ring(actors, r.body_center(), 14.0, Color(1.2, 0.6, 2.0), 0.4)
		n += 1
		if n >= REVIVE_MAX:
			break
	if n > 0:
		Fx.ring(actors, priest.body_center(), 26.0, Color(1.2, 0.6, 2.0), 0.4)
		Fx.text(actors, priest.body_center() - Vector2(0, 22), "일어나라…", Color("c9a0ff"), 8)


## 알이 깨진다: 새끼를 낳고 사라짐 (경험치 없음)
func _hatch(egg: Enemy) -> void:
	var into := egg.def.hatch_into
	for i in egg.def.hatch_count:
		if into != null and not full():
			var a := TAU * i / egg.def.hatch_count + randf() * 0.5
			var s := spawn(into, egg.global_position + Vector2.from_angle(a) * 6.0)
			s.knock = Vector2.from_angle(a) * 90.0
	Fx.ring(actors, egg.body_center(), 12.0, Color(1.4, 1.6, 1.0), 0.25)
	Sfx.play("enemy_die")
	remove(egg)


func _shoot(e: Enemy, tgt: Player = null) -> void:
	if tgt == null:
		tgt = player
	var aim := (tgt.body_center() - e.body_center()).normalized()
	var d := e.def
	match d.pattern:
		"spread":
			for i in d.shots:
				_proj(e, tgt, aim.rotated(deg_to_rad(d.spread_deg) * (i - (d.shots - 1) / 2.0)))
		"ring":
			var a0 := randf() * TAU
			for i in d.shots:
				_proj(e, tgt, Vector2.from_angle(a0 + TAU * i / d.shots))
		"burst":
			_proj(e, tgt, aim)
			for i in range(1, d.shots):
				get_tree().create_timer(0.13 * i, false).timeout.connect(func():
					if is_instance_valid(e) and not e.dead and e.stun_t <= 0.0 and is_instance_valid(tgt):
						_proj(e, tgt, (tgt.body_center() - e.body_center()).normalized()))
		"lob":
			_lob(e, tgt)
		"homing":
			var b := _proj(e, tgt, aim)
			b.homing = 2.4
			b.lifetime = 3.5
		_:
			_proj(e, tgt, aim)
	Sfx.play("fireball")


func _proj(e: Enemy, tgt: Player, dir: Vector2) -> EnemyProjectile:
	var b := EnemyProjectile.new()
	b.position = e.body_center()
	b.velocity = dir * e.def.projectile_speed
	b.damage = e.def.damage * e.damage_mult
	b.kind = e.def.proj_kind
	b.player = tgt
	b.enemies = self
	b.dungeon = dungeon
	b.source = e
	if b.kind == "arrow":
		b.hit_radius = 5.0
	world.add_child(b)
	return b


## 포물선 폭탄: 플레이어가 갈 곳(조금 앞)에 바닥 예고 → 날아가 터짐 (구르기로 피하기)
func _lob(e: Enemy, tgt: Player) -> void:
	var lead := tgt.velocity * 0.4 if "velocity" in tgt else Vector2.ZERO
	var to := tgt.global_position + lead.limit_length(50.0)
	if dungeon != null and dungeon.is_blocked(to):
		to = tgt.global_position
	var b := EnemyProjectile.new()
	b.position = e.body_center()
	b.kind = "bomb"
	b.lob_from = b.position
	b.lob_to = to
	b.lob_time = EnemyProjectile.LOB_TIME
	b.velocity = (to - b.position) / b.lob_time
	b.damage = e.def.damage * e.damage_mult
	b.player = tgt
	b.enemies = self
	b.source = e
	world.add_child(b)
	var fl: Node = floor_layer if floor_layer != null else world
	Telegraph.circle(fl, to, EnemyProjectile.BOMB_RADIUS, b.lob_time, Color(2.0, 0.9, 0.3))


func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func _rebuild_grid() -> void:
	_grid.clear()
	for e in enemies:
		var k := _key(e.global_position)
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append(e)


func _neighbors(p: Vector2) -> Array:
	var out := []
	var k := _key(p)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := k + Vector2i(dx, dy)
			if _grid.has(c):
				out.append_array(_grid[c])
	return out


# --- 무기용 검색 ---

## pos에서 가장 가까운 적 (max_dist 이내), 없으면 null
func nearest(pos: Vector2, max_dist: float = INF) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist * max_dist
	for e in enemies:
		if e.untargetable or e.def.prop != "":  # 지형지물은 자동 조준 대상이 아니다 (범위 공격엔 맞음)
			continue
		var d := e.body_center().distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = e
	return best


## 원 안의 적들 (몸통 반경 포함). 반경이 작으면 격자로 근처 칸만 본다
func in_radius(pos: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var reach := r + MAX_BODY
	if reach > 90.0 or _grid.is_empty():
		for e in enemies:
			if e.untargetable or e.dead:
				continue
			var rr := r + e.radius
			if e.body_center().distance_squared_to(pos) <= rr * rr:
				out.append(e)
		return out
	# 몸통 가운데는 발보다 위(최대 MAX_BODY)라 격자(발 기준)를 그만큼 넓혀 본다
	var a := _key(pos - Vector2(reach, reach))
	var b := _key(pos + Vector2(reach, reach + MAX_BODY))
	for cy in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			var cell = _grid.get(Vector2i(cx, cy))
			if cell == null:
				continue
			# 격자는 이 프레임 처음에 만든 것이라, 그 사이 죽어 지워진 적이 있을 수 있다 → 먼저 확인하고 꺼낸다
			for raw in cell:
				if not is_instance_valid(raw):
					continue
				var e: Enemy = raw
				if e.untargetable or e.dead:
					continue
				var rr := r + e.radius
				if e.body_center().distance_squared_to(pos) <= rr * rr:
					out.append(e)
	return out


## 부채꼴 안의 적들. dir 방향 기준 좌우 half_angle(라디안)
func in_arc(pos: Vector2, dir: Vector2, r: float, half_angle: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in in_radius(pos, r):
		var to := e.body_center() - pos
		if to.length() < 6.0 or absf(dir.angle_to(to)) <= half_angle:
			out.append(e)
	return out
