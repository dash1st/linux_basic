extends SceneTree
## 0.19 Phase 3 협동 테스트 (중계 서버 + a = 방장 기사, b = 손님 성직자): 떠돌이 상인
##  1) 같은 자리에 상인 → b가 말 걸면 두 화면 모두 상점 + 둘 다 멈춤
##  2) a가 먼저 나가기 → 아직 열림(기다림), b도 나가기 → 둘 다 닫힘, 상인 떠남
##  3) 아무도 안 나가도 시간이 지나면 함께 닫힘
##  4) b가 주문서를 쓰면 a 화면도 멈추고 같은 컷인
##  5) b의 폭탄이 방장 적을 잡음, b의 타임 스톱이 방장 적을 멈춤

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c8%s.cfg" % role
	_run.call_deferred()
	create_timer(150.0, true, false, true).timeout.connect(func():
		print("[%s] RESULT: FAIL (시간 초과)" % role)
		quit(1))


func _check(cond: bool, msg: String) -> void:
	print("[%s] %s%s" % [role, "ok: " if cond else "FAIL: ", msg])
	if not cond:
		_fails += 1


func _until(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		await create_timer(0.05, true, false, true).timeout
		t += 0.05
	return cond.call()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _sync(step: int) -> void:
	Net.inst.send(0, "test_step", [step, []])
	await _until(func(): return _peer_step >= step, 20.0)


func _run() -> void:
	Terrain.props_enabled = false
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8077
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0]))
	if role == "b":
		await _wait(0.5)
	net.join("ws://127.0.0.1:%d" % port, "knight" if role == "a" else "cleric")
	await _until(func(): return net.players.size() == 2, 6.0)
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await _wait(0.3)
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "판 시작")
	GameState.hero_id = "knight" if role == "a" else "cleric"
	Meta.add_embers(300 - Meta.embers())
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	await _sync(1)

	# 1) 상인
	Interactions.merchant_chance = 1.0
	main.floor_num = 2
	main.interactions.reset(4242)
	var mer := main.interactions.merchant
	_check(mer != null, "2층 상인")
	await _sync(2)
	if role == "b":
		main.player.global_position = mer.global_position + Vector2(6, 0)
		await _until(func(): return main.interactions.nearest == mer, 2.0)
		main.interactions.use_nearest()
	_check(await _until(func(): return main.items.shop.visible, 4.0), "b가 말 걸면 두 화면 모두 상점")
	_check(await _until(func(): return paused, 2.0), "상점 동안 멈춤")
	if role == "b":
		var e0 := Meta.embers()
		_check(main.items.shop.buy("bomb") and Meta.embers() == e0 - ItemDefs.price("bomb"), "내 잿불로 삼")
		main.items.shop.buy("s_fire")
		main.items.shop.buy("s_time")
	await _sync(3)

	# 2) 함께 나오기
	if role == "a":
		main.items.shop.leave()
		await _wait(1.0)
		_check(main.items.shop.visible, "a만 나가면 아직 열림 (기다리는 중)")
	await _sync(4)
	if role == "b":
		await _wait(0.3)
		main.items.shop.leave()
	_check(await _until(func(): return not main.items.shop.visible, 4.0), "둘 다 나가면 함께 닫힘")
	_check(await _until(func(): return not paused, 3.0), "다시 움직임")
	_check(await _until(func(): return not is_instance_valid(mer) or mer.is_queued_for_deletion(), 2.0), "상인 떠남")
	await _sync(5)

	# 3) 시간이 지나면 함께 닫힘
	ShopScreen.auto_close = 2.0
	main.items.open_shop()
	_check(main.items.shop.visible, "상점 다시 열기")
	_check(await _until(func(): return not main.items.shop.visible, 6.0), "아무도 안 나가도 시간이 지나면 닫힘")
	ShopScreen.auto_close = 40.0
	await _until(func(): return not paused, 3.0)
	await _sync(6)

	# 4) 주문서 컷인이 두 화면에
	if role == "b":
		main.items.cur = 0
		while main.items.current() != "s_fire":
			main.items.cycle()
		main.items.use_current()
	_check(await _until(func(): return ScrollCutin.active and paused, 3.0), "b의 주문서: 이 화면도 멈추고 컷인")
	_check(await _until(func(): return not ScrollCutin.active and not paused, 4.0), "컷인 끝나면 둘 다 움직임")
	await _sync(7)

	# 5) b의 폭탄 → 방장 적 / b의 타임 스톱 → 방장 적 멈춤
	var spot := main.dungeon.center() + Vector2(100, 60)
	if role == "a":
		var g := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), spot)
		g.hp = 30.0
		g.stun(3.0)
	if role == "b":
		await _until(func(): return not main.enemies.enemies.is_empty(), 4.0)
		await _wait(0.4)
		main.player.global_position = spot - Vector2(70, 0)
		main.player.facing = Vector2.RIGHT
		ItemEffects.cast(main, "bomb")
	if role == "a":
		_check(await _until(func(): return main.enemies.enemies.is_empty(), 5.0), "b의 폭탄이 방장 적을 잡음")
	await _sync(8)
	if role == "a":
		var runner := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), main.dungeon.center() + Vector2(150, 0))
		runner.hp = 1e5
	await _sync(9)
	if role == "b":
		await _wait(0.3)
		ItemEffects.cast(main, "s_time")
	if role == "a":
		_check(await _until(func(): return ItemEffects.TimeStop.active(), 3.0), "b의 타임 스톱이 방장 화면에도")
		await _wait(0.3)
		var r: Enemy = main.enemies.enemies[0]
		var p0 := r.global_position
		await _wait(1.5)
		_check(r.global_position.distance_to(p0) < 1.0, "방장 적이 멈춤 (%.1f px)" % r.global_position.distance_to(p0))
	await _sync(10)

	Interactions.merchant_chance = Merchant.CHANCE
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	await _wait(0.5)
	quit(0 if _fails == 0 else 1)
