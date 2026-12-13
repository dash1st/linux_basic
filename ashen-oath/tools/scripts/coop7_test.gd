extends SceneTree
## 4인 협동 테스트 (0.19 Phase 1): 중계 서버 + 네 사람 (a 방장 기사, b 성직자, c 원소술사, d 그림자)
##  1) 넷이 모두 서로 보임, 적은 넷을 노림, 적 생성 x1.6·체력 x2.35, 동료 칸 3개, 함께 효과 대상 3명
##  2) 손님끼리도 움직임이 보임 (d가 움직이면 c 화면에서도)
##  3) b가 잡은 적: 경험치는 모두, 처치 수는 b만
##  4) b가 쓰러짐 → b는 관전(동료 바꿔 보기), 모두에게 쓰러짐이 알려짐 → c가 가서 일으킴 → 관전 끝
##  5) 층을 내려가면 모두 이번 층 통계를 나눠 받음 (비교표)
##  6) 넷 다 쓰러지면 판 끝

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _steps := {}


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c7%s.cfg" % role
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


## 넷 모두 step까지 왔을 때까지
func _sync(step: int) -> void:
	Net.inst.send(0, "test_step", [step, []])
	await _until(func():
		var n := 0
		for id in _steps:
			if _steps[id] >= step:
				n += 1
		return n >= 3, 40.0)


## 역할의 번호 (직업으로 찾음 — 번호 순서는 들어온 순서와 다를 수 있다)
func _id(r: String) -> int:
	var want: String = {"a": "knight", "b": "cleric", "c": "elementalist", "d": "shadow"}[r]
	for id in Net.inst.players:
		if str(Net.inst.players[id].get("hero", "")) == want:
			return id
	return 0


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8090
	var url := "ws://127.0.0.1:%d" % port
	net = Net.inst
	net.event.connect(func(f, kind, args):
		if kind == "test_step":
			_steps[f] = maxi(int(_steps.get(f, 0)), args[0]))
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	GameState.hero_id = {"a": "knight", "b": "cleric", "c": "elementalist", "d": "shadow"}[role]
	net.join(url, GameState.hero_id)
	if role == "a":
		await _until(func(): return net.players.size() == 4, 30.0)
		_check(net.players.size() == 4, "넷이 한 방에 (%d명)" % net.players.size())
		await _wait(0.5)
		net.request_start()
	_check(await _until(func(): return started[0], 30.0), "판 시작")
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.spawner.enabled = false
	await _sync(1)

	# 1) 넷이 보임
	_check(await _until(func(): return main.remotes.size() == 3, 5.0), "동료 3명이 보임")
	_check(main.party.panels.size() == 3, "동료 칸 3개")
	_check(main.bond.partners.size() == 3, "함께 효과 대상 3명")
	if role == "a":
		_check(main.enemies.targets.size() == 4, "적이 노리는 대상 4명")
		_check(is_equal_approx(main.spawner.rate_mult, CoopParty.spawn_scale_for(4) * main.spawner.layout_mult) and is_equal_approx(main.spawner.party_hp, CoopParty.scale_for(4)), "4명: 적 생성 x%.2f·체력 x%.2f" % [main.spawner.rate_mult, main.spawner.party_hp])
	await _sync(2)

	# 2) 손님끼리 움직임
	var spot := main.dungeon.center() + Vector2(90, 50)
	if role == "d":
		main.player.global_position = spot
	if role == "c":
		var dn: Node2D = main.remotes.get(_id("d"))
		_check(await _until(func(): return dn.global_position.distance_to(spot) < 12.0, 4.0), "손님끼리도 움직임이 보임 (c 화면의 d)")
	await _sync(3)

	# 3) b가 잡은 적: 경험치는 모두에게 같은 양, 처치 수는 b만 (0.20.7)
	var kills0 := main.kills
	var xp0 := main.xp
	var lv0 := main.level
	if role == "a":
		var e := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), main.dungeon.center() + Vector2(0, -90))
		e.hp = 5.0
	if role == "b":
		var got := await _until(func(): return not main.enemies.enemies.is_empty(), 4.0)
		_check(got, "방장이 만든 적이 b 화면에 보임")
		if got:
			main.enemies.enemies[0].take_damage(999.0)
		_check(await _until(func(): return main.kills > kills0, 4.0), "b가 잡은 적의 경험치는 b에게")
	await _wait(1.5)
	if role == "c":
		_check(main.kills == kills0, "c는 처치 수 그대로")
		_check(main.xp > xp0 or main.level > lv0, "c도 경험치를 나눠 받음")
	await _sync(4)

	# 4) b 쓰러짐 → 관전 → c가 일으킴
	if role == "b":
		main.player.hurt(99999.0)
		_check(main.downed and Spectate.active and main.camera.target is Spectate, "쓰러지면 관전 화면")
		main.party.spectate.next_partner()
		_check(main.party.spectate.follow != null, "회피 버튼으로 동료 따라가기")
		var p0 := main.party.spectate.global_position
		Input.action_press("move_right")
		await _wait(0.4)
		Input.action_release("move_right")
		_check(main.party.spectate.follow == null and main.party.spectate.global_position.x > p0.x + 20.0, "이동 키로 화면 자유 이동")
		_check(await _until(func(): return not main.downed, 12.0), "동료가 일으켜 줌")
		_check(not Spectate.active and main.camera.target == main.player, "일어나면 관전 끝")
	else:
		var bid := _id("b")
		_check(await _until(func(): return main.party.downed.has(bid), 4.0), "b 쓰러짐을 받음")
		if role == "c":
			var bn: Node2D = main.remotes[bid]
			var t := 0.0
			while t < 8.0 and main.party.downed.has(bid):
				main.player.global_position = bn.global_position
				await _wait(0.1)
				t += 0.1
			_check(not main.party.downed.has(bid), "c가 가까이 서서 일으킴")
		else:
			_check(await _until(func(): return not main.party.downed.has(bid), 12.0), "b가 일어난 걸 받음")
	await _sync(5)

	# 5) 층 통계 나눠 받기
	if role == "a":
		main.phase = Main.Phase.CLEARED
		main.next_floor()
	_check(await _until(func(): return main.floor_num == 2, 6.0), "2층으로")
	var all := await _until(func():
		var n := 0
		for id in main.party.summaries:
			if main.party.summaries[id].has(1):
				n += 1
		return n == 3, 6.0)
	_check(all, "동료 셋의 1층 통계를 받음 (비교표)")
	await _sync(6)

	# 6) 모두 쓰러지면 판 끝
	main.player._iframes = 0.0
	main.player._dodge_iframes = 0.0
	main.player.hurt(99999.0)
	_check(await _until(func(): return main.game_over.visible, 8.0), "넷 다 쓰러지면 판 끝")
	await _wait(0.5)
	net.leave()
	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
