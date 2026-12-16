extends SceneTree
## 0.20.19 성직자 기술 개편 + 연금술사 현자의 돌 조준 테스트:
##  Q 치유의 빛 — 빛에 닿은 적에게 심판의 낙인(약점 노출)
##  E 빛의 감옥 — 조준(적에게 달라붙음·떨어질 자리 원), 안의 적은 밀려도 못 나감, 밖의 적은 들어올 수 있고 들어오면 갇힘,
##               보스는 1.5초 뒤 깨고 나옴, 끝나면 갇힌 수만큼 큰 심판
##  R 부활의 기적 — 성역: 안의 적은 밖으로, 밖의 적은 못 들어옴
##  연금술사 E — 조준한 적 둘레에 떨어짐, 톡 누르면 가장 몰린 곳으로

var _fails := 0
var main: Main
var p: Player
var goblin := preload("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records_cleric.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _start(hero_id: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	GameState.hero_id = hero_id
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 9999.0
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _clear() -> void:
	main.enemies.clear()
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Barrier or c is SnareTrap.Trap:
			c.queue_free()
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.facing = Vector2.RIGHT
	p.hp = p.max_hp()
	for sk in main.skills.skills:
		sk.cd = 0.0
	await _frames(2)


func _foe(off: Vector2, hp: float = 1e5) -> Enemy:
	var e := main.enemies.spawn(goblin, p.global_position + off)
	e.hp = hp
	e.spawn_hp = hp
	return e


func _cage() -> LightCageSkill.Cage:
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Cage and not c.is_queued_for_deletion():
			return c
	return null


func _sanct() -> LightCageSkill.Sanctuary:
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Sanctuary and not c.is_queued_for_deletion():
			return c
	return null


func _run() -> void:
	Enemy.diff_speed = 0.0  # 적이 다가오지 않게 (위치에 기대는 테스트)
	await _start("cleric")
	_check(main.skills.skills[0].def.id == "heal_light" and main.skills.skills[1].def.id == "light_cage" and main.skills.skills[2].def.id == "miracle", "성직자 기술: 치유의 빛·빛의 감옥·부활의 기적")
	var cage_sk: LightCageSkill = main.skills.skills[1]

	# ─── Q 심판의 낙인 ───
	await _clear()
	var lit := _foe(Vector2(60, 0))
	var far := _foe(Vector2(200, 0))
	_check(main.skills.try_use(0), "Q 치유의 빛")
	_check(lit.vuln_t > 3.0 and far.vuln_t <= 0.0, "빛에 닿은 적만 심판의 낙인 (받는 피해 +25%)")

	# ─── E 빛의 감옥 ───
	await _clear()
	var group := []
	for k in 4:
		group.append(_foe(Vector2(130, 0) + Vector2.from_angle(TAU * k / 4.0) * 14.0))
	var outside := _foe(Vector2(130, 120))
	cage_sk.hold_override = true
	_check(main.skills.try_use(1), "E 누르기 시작")
	await _frames(3)
	_check(cage_sk.target != null and group.has(cage_sk.target), "조준선이 앞쪽 무리에 달라붙음")
	_check(cage_sk.preview_point() != Vector2.INF and cage_sk.preview_radius() > 30.0, "떨어질 자리(원)가 보임 (반경 %.0f)" % cage_sk.preview_radius())
	await _secs(0.9)
	var r_full := cage_sk.preview_radius()
	cage_sk.hold_override = false
	await _frames(3)
	var cage := _cage()
	_check(cage != null and absf(cage.radius - r_full) < 1.0, "떼면 우리가 내려꽂힘 (당긴 만큼 큼 %.0f)" % (cage.radius if cage else 0.0))
	await _frames(3)
	_check(cage != null and group.all(func(e): return cage.caged.has(e)), "안의 적 모두 갇힘")
	_check(cage != null and not cage.caged.has(outside), "밖의 적은 아직 안 갇힘")
	# 갇힌 적을 세게 밀어도 못 나감
	var g0: Enemy = group[0]
	g0.knock = Vector2(700, 0)
	await _frames(20)
	var r := cage.radius if cage else 0.0
	_check(cage != null and g0.global_position.distance_to(cage.global_position) <= r, "갇힌 적은 세게 밀려도 못 나감 (%.0f/%.0f)" % [g0.global_position.distance_to(cage.global_position) if cage else -1.0, r])
	# 밖의 적은 들어올 수 있다 (끌려 옴) → 들어오면 갇힘
	outside.knock = (cage.global_position - outside.global_position).normalized() * 500.0
	await _frames(25)
	_check(cage != null and cage.caged.has(outside), "밖의 적은 들어올 수 있고, 들어오면 갇힘 (한쪽으로만 열림)")
	outside.knock = Vector2(0, 700)
	await _frames(20)
	_check(cage != null and outside.global_position.distance_to(cage.global_position) <= r, "들어온 적도 다시 못 나감")
	# 보스는 짧게
	var boss := _foe(cage.global_position - p.global_position + Vector2(-5, 5))
	boss.boss_puppet = true  # is_boss_unit() (보스 대신)
	await _frames(3)
	_check(cage.caged.has(boss), "보스도 처음엔 갇힘")
	await _secs(1.7)
	_check(not cage.caged.has(boss), "보스는 1.5초 뒤 우리를 부수고 나옴")
	boss.knock = Vector2(-700, 0)
	await _frames(25)
	_check(boss.global_position.distance_to(cage.global_position) > r, "부순 보스는 나갈 수 있음")
	# 심판: 끝나면 갇힌 적에게 피해 (많이 가둘수록 큼)
	var before: float = g0.hp
	await _secs(3.0)
	_check(_cage() == null, "5초 뒤 우리가 무너짐")
	var big_hit := before - g0.hp
	_check(big_hit > 0.0, "무너지며 심판 피해 (%.0f)" % big_hit)
	await _clear()
	var lone := _foe(Vector2(100, 0))
	main.skills.try_use(1)
	await _secs(5.4)
	var small_hit := lone.spawn_hp - lone.hp
	_check(big_hit > small_hit * 1.4, "많이 가둘수록 심판이 셈 (%.0f vs 혼자 %.0f)" % [big_hit, small_hit])

	# ─── R 부활의 기적: 성역 ───
	await _clear()
	var close := _foe(Vector2(20, 0))
	var near := _foe(Vector2(120, 0))
	main.skills.add_rage(9999.0)
	_check(main.skills.try_use(2), "R 부활의 기적")
	await _frames(4)
	var sa := _sanct()
	_check(sa != null, "성역이 펼쳐짐")
	if sa != null:
		_check(close.global_position.distance_to(sa.global_position) >= sa.radius, "안에 있던 적은 밖으로 밀려남")
		near.knock = (sa.global_position - near.global_position).normalized() * 600.0
		await _frames(20)
		_check(near.global_position.distance_to(sa.global_position) >= sa.radius, "밖의 적은 못 들어옴")
	await _secs(3.3)
	_check(_sanct() == null, "3초 뒤 성역이 걷힘")

	# ─── 연금술사 현자의 돌 조준 ───
	await _start("alchemist")
	await _clear()
	var gw: AimedSkill = main.skills.skills[1]
	_check(gw is AimedSkill, "현자의 돌도 조준 기술")
	var small_pack := []
	for k in 2:
		small_pack.append(_foe(Vector2(150, k * 12)))
	var big_pack := []
	for k in 7:
		big_pack.append(_foe(Vector2(-60, -150) + Vector2.from_angle(TAU * k / 7.0) * 20.0))
	gw.hold_override = true
	main.skills.try_use(1)
	await _frames(3)
	_check(small_pack.has(gw.target), "앞쪽 적에게 달라붙음")
	var spot: Vector2 = gw.preview_point()
	_check(spot.distance_to(small_pack[0].global_position) < 40.0, "떨어질 자리 = 조준한 적 둘레")
	gw.hold_override = false
	await _secs(0.6)
	var well := _find_well()
	_check(well != null and well.global_position.distance_to(small_pack[0].global_position) < 40.0, "조준한 곳에 떨어짐 (몰린 곳이 따로 있어도)")
	await _secs(1.5)
	await _clear()
	small_pack.clear()
	big_pack.clear()
	for k in 7:
		big_pack.append(_foe(Vector2(-60, -150) + Vector2.from_angle(TAU * k / 7.0) * 20.0))
	p.facing = Vector2.DOWN  # 부채꼴 안에 적 없음
	main.skills.try_use(1)  # 톡
	await _secs(0.6)
	well = _find_well()
	_check(well != null and well.global_position.distance_to(big_pack[0].global_position) < 60.0, "톡 누르면 적이 가장 몰린 곳으로")

	Enemy.diff_speed = 1.0
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _find_well() -> Node2D:
	for c in main.fx_layer.get_children():
		if c.get_class() == "Node2D" and "blast" in c and "_caught" in c:
			return c
	return null
