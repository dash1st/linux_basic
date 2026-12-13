extends SceneTree
## 2인 협동 1단계 테스트: 중계 서버(tools/net/relay.gd)를 먼저 띄우고, 이 스크립트를 두 번 동시에 돌린다.
##   godot --headless --path . -s res://tools/net/relay.gd -- 8071
##   godot --headless --path . -s res://tools/scripts/coop_test.gd -- a 8071   (방장, 오른쪽으로 걸음)
##   godot --headless --path . -s res://tools/scripts/coop_test.gd -- b 8071   (손님, 위로 걸음)
## 대기실 → 방장 시작 → 같은 판 → 상대 캐릭터가 보이고 움직이는지 확인.

var _fails := 0
var role := "a"
var net: Node


func _initialize() -> void:
	GameState.records_path = "user://test_records_%s.cfg" % (OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a")
	_run.call_deferred()
	# 오류로 멈춰도 끝나도록 (전체 테스트가 기다리다 멈추지 않게)
	create_timer(120.0, true, false, true).timeout.connect(func():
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
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var args := OS.get_cmdline_user_args()
	role = args[0] if args.size() > 0 else "a"
	var port := int(args[1]) if args.size() > 1 else 8061
	net = root.get_node("NetLink")
	if role == "b":
		await create_timer(0.5).timeout  # 방장이 먼저 들어가게
	net.join("ws://127.0.0.1:%d" % port, "knight" if role == "a" else "elementalist")
	_check(await _until(func(): return net.connected(), 5.0), "중계 서버 접속")
	_check(await _until(func(): return net.players.size() == 2, 6.0), "대기실 2명 (%d)" % net.players.size())
	_check(net.is_host() == (role == "a"), "방장 = 먼저 들어온 사람 (%s)" % role)
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await create_timer(0.3).timeout
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "방장이 시작 → 둘 다 판 시작")
	_check(net.active and net.seed_value != 0, "협동 판 (시드 %d)" % net.seed_value)

	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	_check(main.remotes.size() == 1, "상대 캐릭터 1명")
	main.spawner.enabled = false  # 이 테스트는 이동만 본다
	var rp = main.remotes.values()[0]  # 방장 쪽은 ProxyPlayer, 손님 쪽은 RemotePlayer
	_check(rp.target.distance_to(main.dungeon.center()) < 40.0, "상대 캐릭터가 시작 자리에 (상태 받기 전에도)")
	_check(rp.hero.id == ("elementalist" if role == "a" else "knight"), "상대 직업: " + rp.hero.display_name)
	var other_start: Vector2 = rp.target
	# 내 캐릭터 움직이기
	var dir := "move_right" if role == "a" else "move_up"
	Input.action_press(dir)
	await _until(func(): return false, 1.5)
	Input.action_release(dir)
	var moved_me := main.player.global_position.distance_to(main.dungeon.center()) > 40.0
	_check(moved_me, "내 캐릭터 이동")
	var got := await _until(func(): return rp.target.distance_to(other_start) > 40.0, 3.0)
	_check(got, "상대가 움직인 것이 보임 (%.0f px)" % rp.target.distance_to(other_start))
	var expect := Vector2.UP if role == "a" else Vector2.RIGHT
	_check((rp.target - other_start).normalized().dot(expect) > 0.8, "상대가 움직인 방향이 맞음")
	await _until(func(): return rp.position.distance_to(rp.target) < 2.0, 2.0)
	_check(rp.position.distance_to(rp.target) < 3.0, "보이는 위치가 받은 위치를 따라감")
	# 일시정지해도 세상이 멈추지 않음
	main.pause_menu.open()
	_check(main.pause_menu.visible and not paused, "협동 중 일시정지 메뉴는 세상을 멈추지 않음")
	main.pause_menu.close()
	# 방장(a)이 먼저 나가면 손님은 "나감"을 받는다
	if role == "a":
		await create_timer(1.0).timeout
		net.leave()
		_check(not net.active, "나가기")
	else:
		var left := await _until(func(): return main.remotes.is_empty(), 5.0)
		_check(left, "상대가 나가면 캐릭터가 사라짐")
		_check(await _until(func(): return not net.active, 3.0), "방장이 나가면 손님 판도 끝남 (판은 방장 화면에서 돌아가므로)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
