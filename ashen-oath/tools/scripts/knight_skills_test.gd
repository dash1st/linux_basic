extends SceneTree
## 0.20.10 방패기사 기술 테스트: 전투 함성(레벨 비례 피해·반경 밖으로 밀침·도망·피해 -50% 10초),
## 돌진(누르고 있으면 벽까지·짧게 누르면 짧게), 성벽(투사체 막음·안은 피해 -90%·안의 적 밀어냄·밀쳐 내기 충격파)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef


func _initialize() -> void:
	GameState.records_path = "user://test_records_knight.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, limit: int) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _reset() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	await _frames(20)


func _run() -> void:
	Terrain.props_enabled = false
	Interactions.gambler_chance = 0.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p.input_enabled = false
	goblin = load("res://assets/data/enemies/goblin.tres")
	var cry: Skill = main.skills.skills[1]
	var charge: Skill = main.skills.skills[0]
	_check(cry.def.display_name == "전투 함성" and cry.def.radius == 100.0, "E = 전투 함성, 반경 100")

	# ─ 1) 전투 함성: 몬스터 레벨이 높을수록 더 아픔 ─
	await _reset()
	var dealt := []
	for fl in [1, 5]:
		main.floor_num = fl
		var g := main.enemies.spawn(goblin, p.global_position + Vector2(40, 0))
		g.hp = 99999.0
		cry.cd = 0.0
		cry.active_t = 0.0
		cry.use(false)
		dealt.append(99999.0 - g.hp)
		cry.active_t = 0.0
		cry._finish()
		await _reset()
	_check(dealt[1] > dealt[0] * 2.0, "레벨 5 적이 레벨 1보다 훨씬 아픔 (%.0f → %.0f)" % [dealt[0], dealt[1]])
	main.floor_num = 1

	# ─ 2) 반경 안 적은 모두 반경 밖으로, 도망, 공격 안 함 ─
	var ring: Array[Enemy] = []
	for i in 8:
		var e := main.enemies.spawn(goblin, p.global_position + Vector2.from_angle(TAU * i / 8.0) * (12.0 + i * 10.0))
		e.hp = 99999.0
		ring.append(e)
	cry.cd = 0.0
	_check(main.skills.try_use(1), "함성 사용")
	_check(ring.all(func(e: Enemy): return e.fear_t > 0.0), "모두 겁먹음")
	_check(is_equal_approx(p.damage_taken_mult, 0.5) and is_equal_approx(cry.def.duration, 10.0), "10초 동안 받는 피해 -50%")
	await _frames(45)
	var r := cry.area()
	var out := ring.filter(func(e: Enemy): return e.global_position.distance_to(p.global_position) > r - 4.0).size()
	_check(out == ring.size(), "반경 밖으로 밀려남 (%d/%d)" % [out, ring.size()])
	var d1 := ring.map(func(e: Enemy): return e.global_position.distance_to(p.global_position))
	await _frames(40)
	var fled := 0
	for i in ring.size():
		if ring[i].global_position.distance_to(p.global_position) > d1[i] + 3.0 or main.dungeon.is_blocked(ring[i].global_position, 8.0):
			fled += 1
	_check(fled >= ring.size() - 1, "겁먹은 적은 도망침 (%d/%d)" % [fled, ring.size()])
	_check(ring.all(func(e: Enemy): return e.windup_t <= 0.0), "겁먹은 동안 공격 안 함")
	await _until(func(): return not cry.is_active(), 700)
	_check(p.damage_taken_mult == 1.0, "지속 끝나면 원래대로")

	# ─ 3) 돌진: 짧게 vs 누르고 있기 ─
	await _reset()
	var c0 := p.global_position
	p.facing = Vector2.RIGHT
	charge.cd = 0.0
	charge.hold_override = false
	main.skills.try_use(0)
	await _until(func(): return not charge.is_active(), 120)
	var tap := p.global_position.distance_to(c0)
	await _reset()
	c0 = p.global_position
	charge.cd = 0.0
	charge.hold_override = true
	main.skills.try_use(0)
	await _frames(3)
	var ram := p.get_children().filter(func(x): return x.has_method("fade")).size()
	_check(ram >= 1, "돌진 중 앞에 방패")
	await _until(func(): return not charge.is_active(), 200)
	charge.hold_override = false
	var held := p.global_position.distance_to(c0)
	_check(held > tap * 2.0, "누르고 있으면 훨씬 멀리 (%.0f vs %.0f)" % [held, tap])
	_check(main.dungeon.is_blocked(p.global_position + Vector2(14, 0), 4.0) or held >= charge.def.speed * 1.5, "벽에 닿거나 끝까지 감")

	# ─ 4) 성벽 ─
	await _reset()
	main.skills.add_rage(1000.0)
	_check(main.skills.try_use(2), "R 성벽")
	var wr: float = main.skills.skills[2].area()
	_check(GuardZone.covers(p.global_position) and wr >= 60.0, "보호 구역 (반경 %.0f)" % wr)
	var hp0 := p.hp
	p.hurt(40.0, p.global_position + Vector2(30, 0))
	_check(hp0 - p.hp <= 40.0 * 0.15, "안에서는 받는 피해 -90%% (%.1f)" % [hp0 - p.hp])
	# 적 투사체: 밖에서 쏘면 안으로 못 들어옴
	var pr := EnemyProjectile.new()
	pr.velocity = Vector2(-150, 0)
	pr.damage = 20.0
	pr.player = p
	pr.enemies = main.enemies
	main.fx_layer.add_child(pr)
	pr.global_position = p.global_position + Vector2(wr + 30.0, -6)
	await _frames(30)
	_check(not is_instance_valid(pr), "투사체가 성벽에 부서짐")
	var inside := main.enemies.spawn(goblin, p.global_position + Vector2(10, 4))
	inside.hp = 99999.0
	await _frames(30)
	_check(inside.global_position.distance_to(p.global_position) > wr - 4.0, "안의 적은 밖으로 밀려남")
	var outside := main.enemies.spawn(goblin, p.global_position + Vector2(0, wr + 25.0))
	outside.hp = 99999.0
	var o0 := outside.global_position.distance_to(p.global_position)
	await _frames(100)  # 밀쳐 내기 1.5초마다
	_check(outside.global_position.distance_to(p.global_position) > o0 + 15.0, "성벽 밀쳐 내기로 바깥 적도 튕겨 남 (%.0f → %.0f)" % [o0, outside.global_position.distance_to(p.global_position)])
	await _until(func(): return not p.walled, 700)
	_check(not GuardZone.covers(p.global_position), "끝나면 보호 구역 사라짐")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
