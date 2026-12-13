extends SceneTree
## 0.18 Phase 2 협동 테스트 (중계 서버 + a = 방장 방패기사, b = 손님 원소술사). coop_test와 같은 방식.
## 손님이 냉기로 때린 적을 방장이 때림 → 산산조각 콤보가 두 화면에 / 손님 핑이 방장 화면에 마커로 /
## 균형의 심판자 모습·봉인이 손님 HUD와 머리 위 막대에 (악마 모습이면 손님 원소술사는 "내 공격 무효")

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0
var _peer_data := {}


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c5%s.cfg" % role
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
	if main != null:
		print("[%s] step %d: dead=%s hp=%.0f downed=%s pdown=%s paused=%s partner_hp=%s" % [role, step, main.player.dead, main.player.hp, main.downed, main.party.any_downed(), paused, main.party.partners()[0].hp if not main.party.partners().is_empty() else -1])
	Net.inst.send(0, "test_step", [step, data])
	await _until(func(): return _peer_step >= step, 20.0)


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8075
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0])
			_peer_data[args[0]] = args[1])
	if role == "b":
		await _wait(0.5)
	net.join("ws://127.0.0.1:%d" % port, "knight" if role == "a" else "elementalist")
	await _until(func(): return net.players.size() == 2, 6.0)
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await _wait(0.3)
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "판 시작")
	GameState.hero_id = "knight" if role == "a" else "elementalist"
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


func _host() -> void:
	var dummy := Enemy.new()
	main.enemies.spawn(load("res://assets/data/enemies/orc_warrior.tres"), main.player.global_position + Vector2(60, 0), dummy)
	dummy.hp = 1e6
	dummy.spawn_hp = 1e6
	dummy.stun(60.0)
	await _sync(2)  # 손님이 냉기로 때림
	_check(await _until(func(): return dummy.marks.has("ice"), 3.0), "손님 냉기 공격 → 방장 적에 냉기 표식")
	var c0 := CoopCombo.count
	dummy.take_damage(1.0, Vector2.ZERO, 0.0, false, true)
	_check(CoopCombo.count == c0 + 1, "방장(방패기사)이 때려 산산조각 콤보")
	await _sync(3)
	await _sync(4)  # 손님 핑
	_check(await _until(func(): return main.ping.received >= 1 and not main.ping.marker_items().is_empty(), 3.0), "손님 핑이 방장 화면에 마커로")
	main.enemies.remove(dummy)
	var arb := Arbiter.new()
	main.enemies.spawn(main.COOP_FINAL[0], main.player.global_position + Vector2(120, 0), arb)
	arb.setup_boss(main.enemies, main.player, main.fx_layer, main.floor_layer, main.dungeon)
	main.boss = arb
	arb._enter_aspect(3)  # 악마: 마법(원소술사) 안 통함
	arb.seal = arb.seal_max * 0.5
	await _sync(5)
	_check(await _until(func(): return main.arbiter_hud.visible and main.arbiter_hud.shown.size() == 4, 2.0) and not main.arbiter_hud.my_blocked(), "방장 심판자 칸 (방패기사는 악마 모습에 막히지 않음)")
	await _sync(6)
	# 7) 잿빛 서약: 각자 고름, 상대가 고르는 동안 같이 멈춤
	main.enemies.remove(arb)
	main.boss = null
	main.oath.offer(2)
	_check(main.level_up.visible and paused, "방장 서약 화면")
	main.level_up._choices[0] = {kind = "oath", id = "blood", title = "피의 서약", desc = "", icon = "skull"}
	main.level_up._pick(0)
	await _wait(0.3)
	_check(paused and main.coop._hold.visible and main.oath.active == "blood", "방장은 골랐지만 손님이 고르는 동안 멈춤")
	await _sync(7)
	_check(await _until(func(): return not paused, 3.0), "손님도 고르면 재개")
	_check(is_equal_approx(main.stats.taken_mult, 1.3), "방장에게만 피의 서약")
	await _sync(8)


func _guest() -> void:
	await _sync(2)
	_check(await _until(func(): return main.enemies.enemies.size() > 0, 3.0), "방장 적이 손님 화면에")
	var pup: Enemy = main.enemies.enemies[0]
	Enemy.element = "ice"
	pup.take_damage(1.0, Vector2.ZERO, 0.0, false, true)
	Enemy.element = ""
	await _sync(3)
	_check(await _until(func(): return CoopCombo.count >= 1, 3.0), "손님 화면에도 산산조각 콤보 연출")
	_check(main.ping.send(1), "손님 핑 보내기 (여기로!)")
	await _sync(4)
	await _sync(5)
	_check(await _until(func(): return main.arbiter_hud.shown.size() == 4 and int(main.arbiter_hud.shown[0]) == 3, 3.0), "손님 HUD에 심판자 모습 (악마)")
	_check(main.arbiter_hud.my_blocked(), "손님 원소술사: '내 공격 무효' 표시")
	_check(absf(float(main.arbiter_hud.shown[1]) - 0.5) < 0.05, "봉인 비율 맞음 (%.2f)" % float(main.arbiter_hud.shown[1]))
	var has_bar := false
	for e in main.enemies.enemies:
		if e.get_node_or_null("SealBar") != null:
			has_bar = true
	_check(has_bar, "손님 화면 심판자 머리 위 봉인 막대")
	await _sync(6)
	main.oath.offer(2)
	_check(main.level_up.visible and main.level_up._choices[0].kind == "oath", "손님 서약 화면")
	await _wait(1.0)
	main.level_up._pick(2)  # 거절
	await _sync(7)
	_check(await _until(func(): return not paused, 3.0), "손님 재개")
	_check(main.oath.active == "" and is_equal_approx(main.stats.taken_mult, 1.0), "손님은 거절 → 방장 서약 영향 없음")
	await _sync(8)
