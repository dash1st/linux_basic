extends SceneTree
## 협동 방 관리 테스트 (중계 서버 + 세 사람). run_tests.ps1이 중계 서버를 시간 초과 10초로 띄운다.
##   a = 방장, b = 손님 → 판 중에 b가 잠듦(휴대폰 화면 꺼짐처럼: 연결은 열린 채 아무 소식 없음)
##   c = 나중에 온 사람: 처음엔 "가득" → 잠든 b를 정리하고 들어옴 → 진행 중인 판(3층)으로 바로 합류
##   마지막: 모두 나가면 방이 없어져 다음 사람은 새 대기실

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c6%s.cfg" % role
	_run.call_deferred()
	create_timer(170.0, true, false, true).timeout.connect(func():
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
	await _until(func(): return _peer_step >= step, 40.0)


func _load_main() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.spawner.enabled = false


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8090
	var url := "ws://127.0.0.1:%d" % port
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0]))
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	var left := [0]
	net.peer_left.connect(func(_id): left[0] += 1)
	GameState.hero_id = {"a": "knight", "b": "cleric", "c": "elementalist"}[role]
	if role == "a":
		net.join(url, "knight")
		await _until(func(): return net.players.size() == 2, 15.0)
		await _wait(0.3)
		net.request_start()
		_check(await _until(func(): return started[0], 5.0), "판 시작")
		await _load_main()
		main._build_floor(3)
		await _sync(1)
		# b가 잠듦 → 중계 서버가 내보냄 (또는 c가 들어올 때 정리)
		var b_id: int = main.remotes.keys()[0]
		_check(await _until(func(): return left[0] >= 1 and not main.remotes.has(b_id), 30.0), "잠든 손님이 정리됨 → 동료 사라짐")
		# c가 판 도중에 합류
		_check(await _until(func(): return main.remotes.size() == 1 and main.enemies.targets.size() == 2, 40.0), "새 사람이 판 도중에 합류 (적이 노릴 대상 2명)")
		_check(main.partner_panel != null and is_instance_valid(main.partner_panel) and main.bond.partners.has(main.party.partners()[0]), "동료 칸·함께 효과도 새 동료로")
		await _sync(2)
		await _sync(3)
		net.leave()
		await _wait(1.5)
		# 모두 나간 뒤 다시: 새 대기실 (진행 중인 판으로 들어가지 않음)
		started[0] = false
		net.join(url, "knight")
		await _until(func(): return net.players.size() == 1, 5.0)
		await _wait(1.5)
		_check(net.players.size() == 1 and net.is_host() and not started[0], "모두 나가면 방이 없어짐 → 새 대기실, 내가 방장")
		net.leave()
	elif role == "b":
		await _wait(0.5)
		net.join(url, "cleric")
		_check(await _until(func(): return started[0], 15.0), "판 시작")
		await _load_main()
		await _sync(1)
		# 휴대폰 화면이 꺼진 것처럼: 연결은 열어 둔 채 아무것도 안 보냄
		main.queue_free()
		main = null
		net.set_process(false)
		net.active = false
		_check(await _until(func(): return net.status == "closed", 40.0), "조용하면 중계 서버가 연결을 끊음")
	else:
		# 처음엔 방이 가득 → 잠깐씩 다시 시도
		var full_seen := false
		var joined := false
		for i in 40:
			net.join(url, "elementalist")
			await _until(func(): return net.status in ["full", "failed"] or net.players.has(net.my_id()), 3.0)
			if net.status == "full":
				full_seen = true
				await _wait(1.0)
				continue
			if net.players.has(net.my_id()):
				joined = true
				break
			await _wait(1.0)
		_check(full_seen, "처음엔 방이 가득 (2명)")
		_check(joined, "잠든 사람 자리를 정리하고 들어옴")
		_check(await _until(func(): return started[0], 5.0), "대기실 없이 진행 중인 판으로 바로")
		await _load_main()
		_check(await _until(func(): return main.floor_num == 3, 8.0), "방장이 있는 층(3층)으로 맞춰짐 (%d층)" % main.floor_num)
		_check(main.remotes.size() == 1, "방장 캐릭터가 보임")
		await _sync(2)
		await _sync(3)
		net.leave()
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
