extends SceneTree
## 0.20.5 같은 와이파이 테스트 (중계 서버 없이). 두 번 동시에 돌린다:
##   godot --headless --path . -s res://tools/scripts/lan_test.gd -- a 8095   (방장 = 서버 + 플레이어)
##   godot --headless --path . -s res://tools/scripts/lan_test.gd -- b 8095   (손님, 코드 대신 127.0.0.1로)
## 대기실 2명 → 방장 시작 → 같은 판 → 서로 보이고 적이 손님 화면에도 → 손님이 나가면 방장 화면의 적 배율이 1명 몫으로.

var _fails := 0
var role := "a"
var net: Node


func _initialize() -> void:
	GameState.records_path = "user://test_records_lan_%s.cfg" % (OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a")
	_run.call_deferred()
	create_timer(90.0, true, false, true).timeout.connect(func():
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


func _run() -> void:
	Terrain.props_enabled = false
	var args := OS.get_cmdline_user_args()
	role = args[0] if args.size() > 0 else "a"
	var port := int(args[1]) if args.size() > 1 else 8095
	net = root.get_node("NetLink")
	# 초대 코드 바꾸기 (주소 ↔ 코드)
	_check(LanCode.code_for("192.168.0.12") == "12" and LanCode.code_for("192.168.1.23") == "279", "주소 → 초대 코드")
	_check(LanCode.ip_for("279") == "192.168.1.23" and LanCode.ip_for("1.23") == "192.168.1.23", "초대 코드 → 주소")
	_check(LanCode.ip_for("10.0.0.5") == "10.0.0.5" and LanCode.ip_for("abc") == "" and LanCode.ip_for("70000") == "", "주소 그대로·잘못된 코드")
	if role == "a":
		_check(net.host_lan("knight", "", port) == OK, "방 만들기 (서버 열기)")
		_check(net.lan_host and net.is_host() and net.players.size() == 1, "나 혼자 대기실 · 내가 방장")
	else:
		await create_timer(1.5).timeout
		net.join("ws://127.0.0.1:%d" % port, "elementalist")
	_check(await _until(func(): return net.connected(), 6.0), "접속")
	_check(await _until(func(): return net.players.size() == 2, 6.0), "대기실 2명 (%d)" % net.players.size())
	_check(net.is_host() == (role == "a"), "방장 = 방을 만든 사람")
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await create_timer(0.5).timeout
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "방장이 시작 → 둘 다 판 시작")
	_check(net.active and net.seed_value != 0, "협동 판 (시드 %d)" % net.seed_value)

	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	_check(main.remotes.size() == 1, "상대 캐릭터 1명")
	var rp = main.remotes.values()[0]
	_check(rp.hero.id == ("elementalist" if role == "a" else "knight"), "상대 직업: " + rp.hero.display_name)
	var other_start: Vector2 = rp.target
	var dir := "move_right" if role == "a" else "move_up"
	Input.action_press(dir)
	await _until(func(): return false, 1.5)
	Input.action_release(dir)
	_check(await _until(func(): return rp.target.distance_to(other_start) > 30.0, 3.0), "상대가 움직인 것이 보임 (방장 서버를 거쳐)")
	if role == "a":
		_check(is_equal_approx(main.spawner.party_mult, CoopParty.spawn_scale_for(2)), "2명 몫 생성 배율")
		var hp2: float = main.enemies.hp_mult
		# 손님이 나가면 1명 몫으로 (0.20.5)
		_check(await _until(func(): return main.remotes.is_empty(), 12.0), "손님이 나가면 캐릭터가 사라짐")
		_check(net.active and net.lan_host, "손님이 나가도 방장 판은 계속")
		_check(is_equal_approx(main.spawner.party_mult, 1.0) and is_equal_approx(main.spawner.party_hp, 1.0), "혼자 남으면 생성·체력 배율 1명 몫")
		_check(main.enemies.hp_mult < hp2, "적 체력 배율도 줄어듦 (%.2f → %.2f)" % [hp2, main.enemies.hp_mult])
		net.leave()
		_check(not net.lan_host and not net.is_relay, "나가기 → 서버 닫힘")
	else:
		# 방장 화면의 적이 손님 화면에도 보임
		_check(await _until(func(): return main.enemies.enemies.size() > 0, 8.0), "방장이 만든 적이 보임 (%d)" % main.enemies.enemies.size())
		await create_timer(1.0).timeout
		net.leave()
		_check(not net.active, "손님 나가기")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
