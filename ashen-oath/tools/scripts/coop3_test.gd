extends SceneTree
## 2인 협동 3단계 테스트 (중계 서버 + a = 방장, b = 손님). coop_test와 같은 방식으로 돌린다.
## 물건 번호 일치 → 손님이 상자 열기(카드는 손님, 상자는 양쪽에서 열림) → 판 중 생긴 상자 공유 → 쓰러짐·동료가 일으키기
## → 계단·층 이동 → 승리 공유

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0
var _peer_data := {}


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c3%s.cfg" % role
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


func _sync(step: int, data: Array = []) -> void:
	Net.inst.send(0, "test_step", [step, data])
	await _until(func(): return _peer_step >= step, 20.0)


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8073
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0])
			_peer_data[args[0]] = args[1])
	if role == "b":
		await _wait(0.5)
	net.join("ws://127.0.0.1:%d" % port, "knight" if role == "a" else "shadow" if Meta.hero_unlocked("shadow") else "elementalist")
	await _until(func(): return net.players.size() == 2, 6.0)
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await _wait(0.3)
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "판 시작")
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.spawner.enabled = false
	await _sync(1)
	if role == "a":
		await _host()
	else:
		await _guest()
	await _sync(99)
	net.leave()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _item_list() -> Array:
	var out := []
	for it in main.interactions.items:
		if is_instance_valid(it):
			out.append([it.net_id, it.get_script().get_global_name(), it.global_position.round()])
	return out


func _proxy() -> Node2D:
	return main.remotes.values()[0]


func _host() -> void:
	await _sync(2, _item_list())
	# 손님이 상자를 연다 → 방장 화면의 그 상자도 열림, 방장은 카드 안 받음
	await _sync(3)
	var chest_id: int = _peer_data[3][0]
	var opened := await _until(func(): var c = main.interactions.find_id(chest_id); return c == null or (c as Chest).opened, 4.0)
	_check(opened, "손님이 연 상자가 방장 화면에서도 열림")
	_check(not main.level_up.visible, "방장은 손님 상자의 카드를 안 받음")
	await _sync(4)
	# 판 중 생긴 상자 (엘리트가 떨군 것처럼)
	var c2 := main.interactions.spawn_chest(main.dungeon.center() + Vector2(0, 60))
	await _sync(5, [c2.net_id])
	# 쓰러짐 → 방장이 손님 옆에 서서 일으키기
	await _until(func(): return main.party.any_downed(), 5.0)
	_check(main.party.any_downed(), "손님 쓰러짐을 받음")
	var proxy := _proxy() as ProxyPlayer
	_check(proxy.dead and not main.enemies.targets.filter(func(t): return not t.dead).has(proxy), "쓰러진 손님은 적이 안 노림")
	main.player.global_position = proxy.global_position + Vector2(10, 0)
	var revived := await _until(func(): return not main.party.any_downed() and not proxy.dead, 6.0)
	_check(revived, "옆에 서 있으면 손님을 일으킴")
	await _sync(6)
	# 계단 → 2층 (손님도)
	var q := main.start_boss()
	q.take_damage(1e9)
	await _until(func(): return main.interactions.items.any(func(it): return is_instance_valid(it) and it is Stairs), 4.0)
	await _wait(0.5)
	var st: Interactable = null
	for it in main.interactions.items:
		if is_instance_valid(it) and it is Stairs:
			st = it
	_check(st != null, "보스 처치 → 계단")
	await _sync(7)
	main.coop.request_use(st)
	_check(await _until(func(): return main.floor_num == 2, 4.0), "방장 2층으로")
	await _sync(8, [main.dungeon.seed_used])
	# 승리: 마지막 층 보스 처치
	await _until(func(): return main.player.input_enabled, 3.0)
	main._build_floor(main.final_floor())
	main.phase = Main.Phase.WAVES
	var last := main.start_boss()
	last.take_damage(1e9)
	_check(await _until(func(): return main.game_over.visible and main.game_over.victory, 6.0), "방장 승리 화면")
	await _sync(9)
	paused = false


func _guest() -> void:
	await _sync(2, _item_list())
	if str(_peer_data[2]) != str(_item_list()):
		print("방장 ", _peer_data[2], "\n손님 ", _item_list())
	_check(str(_peer_data[2]) == str(_item_list()), "처음 물건(상자·함정·제단) 번호·자리가 방장과 같음 (%d개)" % _item_list().size())
	# 상자 열기
	var chest: Chest = null
	for it in main.interactions.items:
		if it is Chest:
			chest = it
	main.player.global_position = chest.global_position + Vector2(6, 0)
	await _wait(0.2)
	_check(main.interactions.nearest == chest and main.interactions.use_nearest(), "손님 F로 상자")
	var card := await _until(func(): return main.level_up.visible, 3.0)
	_check(card and chest.opened, "손님이 카드를 받음, 상자 열림")
	await _sync(3, [chest.net_id])
	main.level_up._pick(0)
	await _sync(4)
	await _sync(5)
	var c2_id: int = _peer_data[5][0]
	_check(await _until(func(): return main.interactions.find_id(c2_id) is Chest, 3.0), "방장 쪽에 생긴 상자가 손님에게도 (번호 %d)" % c2_id)
	# 쓰러지기
	await _until(func(): return not paused, 3.0)
	main.player._iframes = 0.0
	main.player.hurt(99999.0)
	_check(main.downed and main.player.dead and not main.game_over.visible, "쓰러짐 (판은 계속)")
	var up := await _until(func(): return not main.player.dead, 8.0)
	_check(up and main.player.hp > main.player.max_hp() * 0.3, "방장이 일으켜 줌 (체력 %.0f)" % main.player.hp)
	await _sync(6)
	await _sync(7)
	var moved := await _until(func(): return main.floor_num == 2, 5.0)
	_check(moved, "방장이 계단을 쓰면 손님도 2층")
	await _sync(8)
	_check(main.dungeon.seed_used == int(_peer_data[8][0]), "같은 2층 맵 (시드 %d)" % main.dungeon.seed_used)
	_check(await _until(func(): return main.game_over.visible and main.game_over.victory, 8.0), "손님도 승리 화면")
	var cont := main.game_over.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("더 깊이"))
	_check(not cont, "더 깊이는 방장만")
	await _sync(9)
	paused = false
