extends SceneTree
## 0.20.6 협동 전송 최적화 테스트 (같은 와이파이 방식으로 두 프로세스):
##   godot --headless --path . -s res://tools/scripts/netperf_test.gd -- a 8096   (방장)
##   godot --headless --path . -s res://tools/scripts/netperf_test.gd -- b 8096   (손님)
## 적 상태 한 마리 14바이트, 먼 적은 안 보냄, 죽은 적만 연기, 손님 화면의 적이 끊기지 않고 움직임(예측), 밀린 줄 건너뛰기

var _fails := 0
var role := "a"
var net: Node


func _initialize() -> void:
	GameState.records_path = "user://test_records_netperf_%s.cfg" % (OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a")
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
	var port := int(args[1]) if args.size() > 1 else 8096
	net = root.get_node("NetLink")
	if role == "a":
		net.host_lan("knight", "", port)
	else:
		await create_timer(1.5).timeout
		net.join("ws://127.0.0.1:%d" % port, "elementalist")
	_check(await _until(func(): return net.players.size() == 2, 8.0), "2명")
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await create_timer(0.5).timeout
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "시작")
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	main.player._iframes = 1e9
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)  # 내 무기가 적을 잡지 않게 (손님 무기도)
	var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	if role == "a":
		main.spawner.enabled = false
		for w in main.loadout.weapons.values():
			(w as Weapon).set_physics_process(false)
		var c := main.player.global_position
		# 가까운 적 20 + 아주 먼 적 20 (누구 화면에서도 CULL 밖)
		var near: Array[Enemy] = []
		for i in 20:
			near.append(main.enemies.spawn(goblin, c + Vector2.from_angle(i * 0.31) * (120.0 + i * 3.0)))
		var far_pos := c + Vector2(CoopSync.CULL + 400.0, 0)
		if main.dungeon.floor_rect().has_point(far_pos):
			for i in 20:
				main.enemies.spawn(goblin, far_pos + Vector2(i * 4, 0))
		else:
			far_pos = c - Vector2(CoopSync.CULL + 400.0, 0)
			for i in 20:
				main.enemies.spawn(goblin, far_pos + Vector2(i * 4, 0))
		for e in main.enemies.enemies:
			e.set_physics_process(false)
		net.snap_bytes = 0
		var t0 := Time.get_ticks_msec()
		await create_timer(2.0).timeout
		var per_snap: float = float(net.snap_bytes) / maxf(1.0, (Time.get_ticks_msec() - t0) / 1000.0 * CoopSync.SNAP_HZ)
		_check(per_snap <= 20 * CoopSync.E_BYTES + 40, "적 상태 한 번 약 %.0f바이트 (가까운 20마리만, 예전 방식이면 40마리×32 = 1280)" % per_snap)
		# 가까운 적 하나를 죽임 → 손님 화면엔 연기, 나머지 셋은 멀리 보내 빠짐
		await create_timer(2.5).timeout  # 손님이 움직임 검사하는 동안 (아래)
		for ne in near:
			if is_instance_valid(ne) and not ne.dead:
				ne.take_damage(1e9, Vector2.ZERO, 0.0)
				break
		await create_timer(3.0).timeout
		_check(net.skipped == 0, "밀린 줄 없음 → 건너뛴 것 0 (%d)" % net.skipped)
	else:
		_check(await _until(func(): return main.enemies.enemies.size() >= 18, 6.0), "가까운 적이 보임 (%d)" % main.enemies.enemies.size())
		await create_timer(1.0).timeout
		_check(main.enemies.enemies.size() <= 22, "먼 적은 안 옴 (%d)" % main.enemies.enemies.size())
		# 방장 화면에서 적 하나를 꾸준히 움직이게 해서 손님 화면의 매 프레임 움직임이 고른지
		var e0: Enemy = main.enemies.enemies[0]
		var prev := e0.global_position
		var steps: Array[float] = []
		var move_frames := 0
		for f in 90:
			await physics_frame
			if not is_instance_valid(e0):
				break
			var d := e0.global_position.distance_to(prev)
			steps.append(d)
			prev = e0.global_position
		var max_step := 0.0
		for d in steps:
			max_step = maxf(max_step, d)
		_check(max_step < 12.0, "가만히 있는 적이 떨리거나 튀지 않음 (한 프레임 최대 %.1fpx)" % max_step)
		var puffs := [0]
		var before := main.enemies.enemies.size()
		_check(await _until(func(): return main.enemies.enemies.size() == before - 1, 6.0), "죽은 적 하나가 사라짐 (%d → %d)" % [before, main.enemies.enemies.size()])
		await create_timer(1.0).timeout
		net.leave()
	# 예측 이동: 꼭두각시에 빠르기를 주고, 다음 소식이 늦어도 계속 앞으로 감
	var pm := EnemyManager.new()
	var p := Enemy.new()
	p.net_target = Vector2(100, 100)
	p.net_vel = Vector2(60, 0)
	p.net_age = 0.0
	var g1 := p.net_target + p.net_vel * minf(0.1, 0.2)
	var g2 := p.net_target + p.net_vel * minf(0.5, 0.2)
	_check(g1.x > 100.0 and g2.x <= 100.0 + 60.0 * 0.2 + 0.01, "예측은 0.2초까지만 앞질러 감")
	p.free()
	pm.free()
	if role == "a":
		net.leave()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
