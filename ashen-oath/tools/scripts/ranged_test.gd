extends SceneTree
## 0.18 원거리 적 테스트: 해골 궁수 3연사 / 어둠 마법사 부채꼴 3발 / 저주 사제 사방 10발 /
## 고블린 폭탄병 바닥 예고 → 폭발 (서 있으면 맞고 비키면 안 맞음) / 도마뱀 추적자 유도탄이 따라 휨 /
## 층 제한 (1층엔 2·3층 원거리 적 없음), 화살 패링 반사

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _projs(kind: String) -> Array:
	return main.fx_layer.get_children().filter(func(c): return c is EnemyProjectile and c.kind == kind and not c.is_queued_for_deletion())


func _clear() -> void:
	for e in main.enemies.enemies.duplicate():
		main.enemies.remove(e)
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	await _frames(2)


func _spawn(id: String, off: Vector2 = Vector2(130, 0)) -> Enemy:
	await _clear()
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	var e := main.enemies.spawn(load("res://assets/data/enemies/%s.tres" % id), p.global_position + off)
	e.hp = 1e5
	return e


func _run() -> void:
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	for id in main.loadout.weapons.keys():
		(main.loadout.weapons[id] as Weapon).queue_free()
	main.loadout.weapons.clear()
	p._iframes = 999.0

	# 궁수: 3연사
	await _spawn("skeleton_archer")
	var max_arrows := [0]
	await _until(func():
		max_arrows[0] = maxi(max_arrows[0], _projs("arrow").size())
		return max_arrows[0] >= 3, 300)
	_check(max_arrows[0] >= 3, "해골 궁수 화살 3연사 (%d발)" % max_arrows[0])

	# 마법사: 같은 순간 3발 부채꼴
	await _spawn("dark_mage")
	_check(await _until(func(): return _projs("").size() >= 3, 300), "어둠 마법사 부채꼴 3발")
	var orbs := _projs("")
	if orbs.size() >= 3:
		var a0: float = orbs[0].velocity.angle()
		var spread := 0.0
		for o in orbs:
			spread = maxf(spread, absf(angle_difference(a0, o.velocity.angle())))
		_check(spread > deg_to_rad(10.0), "부채꼴로 퍼짐 (%.0f도)" % rad_to_deg(spread))

	# 저주 사제: 사방 10발
	await _spawn("hex_priest")
	_check(await _until(func(): return _projs("hex").size() >= 10, 360), "저주 사제 사방 10발")

	# 폭탄병: 바닥 예고 → 서 있으면 맞음
	await _spawn("goblin_bomber")
	p._iframes = 0.0
	p.hp = p.max_hp()
	var tele := await _until(func(): return main.floor_layer.get_children().any(func(c): return c is Telegraph and is_equal_approx(c.radius, EnemyProjectile.BOMB_RADIUS)), 360)
	_check(tele, "폭탄병: 떨어질 곳 바닥 예고")
	_check(await _until(func(): return p.hp < p.max_hp(), 90), "가만히 있으면 폭탄에 맞음 (%.0f)" % (p.max_hp() - p.hp))
	# 다시: 예고가 뜨면 비킨다
	p.hp = p.max_hp()
	p._iframes = 0.0
	for c in main.floor_layer.get_children():
		if c is Telegraph:
			c.queue_free()
	await _frames(2)
	await _until(func(): return main.floor_layer.get_children().any(func(c): return c is Telegraph and not c.is_queued_for_deletion()), 360)
	p.global_position += Vector2(0, 70)
	var hp_before := p.hp
	await _frames(80)
	_check(p.hp == hp_before, "예고를 보고 비키면 안 맞음")

	# 추적자: 유도탄이 휜다
	await _spawn("lizard_hunter")
	p._iframes = 999.0
	_check(await _until(func(): return _projs("homing").size() >= 1, 300), "도마뱀 추적자 유도탄")
	var h: EnemyProjectile = _projs("homing")[0] if _projs("homing").size() > 0 else null
	if h != null:
		var a1 := h.velocity.angle()
		p.global_position += Vector2(0, -90)
		main.enemies.enemies[0].stun(10.0)
		await _frames(30)
		_check(is_instance_valid(h) and absf(angle_difference(a1, h.velocity.angle())) > 0.3, "내가 움직이면 유도탄이 따라 휨")

	# 화살 패링 → 반사
	await _spawn("skeleton_archer", Vector2(150, 0))
	p._iframes = 0.0
	p.hp = p.max_hp()
	var arrow_near := await _until(func(): return _projs("arrow").any(func(b): return b.global_position.distance_to(p.body_center()) < 40.0), 400)
	if arrow_near:
		p.try_parry()
		await _frames(20)
	_check(main.fx_layer.get_children().any(func(c): return c is EnemyProjectile and c.friendly), "화살 패링 → 반사")

	# 층 제한
	var sp := main.spawner
	sp.floor_num = 1
	sp.elapsed = 600.0
	var seen := {}
	for i in 400:
		seen[sp.pick_def().id] = true
	_check(seen.has("skeleton_archer") and seen.has("goblin_bomber") and not seen.has("dark_mage") and not seen.has("hex_priest"), "1층: 궁수·폭탄병만 (마법사·사제 없음)")
	sp.floor_num = 3
	seen.clear()
	for i in 600:
		seen[sp.pick_def().id] = true
	_check(seen.has("dark_mage") and seen.has("hex_priest") and seen.has("lizard_hunter"), "3층: 원거리 적 5종 모두 나옴")

	# 협동 어그로: 적은 둘 중 한 사람 둘레에 번갈아 생긴다 (예전엔 방장 둘레에만 → 늘 방장 쪽으로 몰림)
	p.global_position = main.dungeon.center() + Vector2(-200, 0)
	var proxy := ProxyPlayer.new()
	proxy.position = main.dungeon.center() + Vector2(200, 0)
	main.actors.add_child(proxy)
	proxy.setup_proxy(main.config, Registry.hero("cleric"), 99, "P2")
	main.enemies.targets = [p, proxy]
	await _frames(2)
	var near_proxy := 0
	var total := 0
	for i in 200:
		var sp_pt := main.spawner.find_spawn_point()
		if sp_pt == Vector2.INF:
			continue
		total += 1
		if sp_pt.distance_to(proxy.global_position) < sp_pt.distance_to(p.global_position):
			near_proxy += 1
	_check(total > 100 and near_proxy > total * 0.3 and near_proxy < total * 0.7, "협동: 적이 두 사람 둘레에 고르게 생김 (손님 쪽 %d/%d)" % [near_proxy, total])
	var e_near := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), proxy.global_position + Vector2(30, 0))
	_check(main.enemies.target_for(e_near.global_position) == proxy, "가까운 사람을 노림 (손님 옆 적 → 손님)")

	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
