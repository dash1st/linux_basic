extends SceneTree
## 0.20.8 함께 잿불 부활: 둘 다 쓰러져 결과 화면 → 손님은 버튼을 못 누름 → 방장이 잿불 100을 내면
## 둘 다 살아나고(체력 가득) 같은 층을 처음부터, 결과 화면 닫힘·멈춤 풀림·쓰러짐 목록 비움, 방장 잿불만 100 줄어듦

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0
var _peer_data := {}


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_rez%s.cfg" % role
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
	var floor0 := main.floor_num
	await _sync(2)
	# 둘 다 쓰러짐 → 방장이 판 끝을 알림
	main.player._iframes = 0.0
	main.player.hurt(99999.0)
	_check(await _until(func(): return main.game_over.visible, 8.0), "둘 다 쓰러지면 결과 화면")
	await _sync(3)
	var em := Meta.embers()
	if role == "b":
		_check(not PaidRevive.button_state(main)[1], "손님은 부활 버튼을 못 누름: " + str(PaidRevive.button_state(main)[0]))
	if role == "a":
		Meta.add_embers(150 - Meta.embers())
		em = Meta.embers()
		_check(PaidRevive.button_state(main)[1], "방장 부활 버튼: " + str(PaidRevive.button_state(main)[0]))
		main.game_over.revive_requested.emit()
	_check(await _until(func(): return not main.game_over.visible and not main.player.dead and not main.downed, 6.0), "결과 화면 닫히고 살아남")
	await _wait(1.2)
	_check(not paused, "멈춤 풀림")
	_check(main.party.downed.is_empty(), "쓰러진 동료 목록 비움")
	_check(is_equal_approx(main.player.hp, main.player.max_hp()), "체력 가득")
	_check(main.floor_num == floor0 and main.phase == Main.Phase.WAVES and main.floor_t < 3.0, "같은 층 처음부터 (%d층 %.1f초)" % [main.floor_num, main.floor_t])
	_check(Meta.embers() == (em - 100 if role == "a" else em), "잿불은 방장만 100 냄 (%d → %d)" % [em, Meta.embers()])
	_check(main.revived_paid, "판 수를 두 번 세지 않게 표시")
	var partner: Node2D = main.remotes.values()[0] if not main.remotes.is_empty() else null
	_check(partner != null and await _until(func(): return (not partner.dead) if partner is ProxyPlayer else partner.hp > 0.0, 4.0), "동료도 살아 보임")
	await _sync(99)
	net.leave()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
