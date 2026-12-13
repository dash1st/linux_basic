extends SceneTree
## 0.19 4인 플레이 피드백 협동 테스트 (중계 서버 + a = 방장 그림자 사냥꾼, b = 손님 기사)
##  1) 늦게 들어온 사람 따라잡기: a가 Lv 6일 때 b가 "hello" → b가 Lv 6까지
##  2) "고르는 중" 글자가 실제로 고르는 사람 번호 (예전엔 방장 화면은 늘 P2, 손님 화면은 늘 P1)
##  3) 너무 오래 "고르는 중"인 사람(잠든 휴대폰)은 무시하고 다시 움직임
##  4) b의 정령·지뢰·폭탄·방패가 a 화면에도 보임 (그림만), 지뢰가 터지면 a 화면의 지뢰도 사라짐
##  5) a의 단검이 b 화면에서 a 몸에서부터 하나씩 날아감 (뒤에서부터 오지 않음)
##  1-2) 층을 건너뛰어 들어와도 서약 카드·층 결과로 모두를 멈추지 않음
##  6) 잿불 정산: 층을 내려가면 그때까지 번 만큼 바로 들어오고, 두 번 받지 않음

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c9%s.cfg" % role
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


func _other_id() -> int:
	for id in net.players:
		if id != net.my_id():
			return id
	return 0


func _run() -> void:
	Terrain.props_enabled = false
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8077
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0]))
	if role == "b":
		await _wait(0.5)
	net.join("ws://127.0.0.1:%d" % port, "shadow" if role == "a" else "knight")
	await _until(func(): return net.players.size() == 2, 6.0)
	var started := [false]
	net.game_started.connect(func(): started[0] = true)
	if role == "a":
		await _wait(0.3)
		net.request_start()
	_check(await _until(func(): return started[0], 5.0), "판 시작")
	GameState.hero_id = "shadow" if role == "a" else "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.spawner.enabled = false
	main.player._iframes = 9999.0
	var other := _other_id()
	await _sync(1)

	# 1) 따라잡기
	if role == "a":
		main.level = 6
	await _wait(0.6)  # 레벨이 상태로 건너가게
	await _sync(2)
	if role == "b":
		net.send(net.host_id, "hello")
		_check(await _until(func(): return main.level >= 6, 3.0), "늦게 들어온 사람이 평균 레벨까지 (Lv %d)" % main.level)
		var lvls := main.loadout.weapons.values().map(func(w): return w.level)
		_check(lvls.reduce(func(a, b): return a + b, 0) + main.loadout.passives.size() >= 4, "따라잡으며 카드도 받음 (무기 %s, 패시브 %s)" % [lvls, main.loadout.passives])
	# 1-2) 다시 들어와 층을 건너뛰면 서약 카드·층 결과 없이 (예전엔 서약 카드 때문에 모두 멈춤)
	if role == "a":
		net.send(other, "floor", [3])
		await _wait(2.0)
		_check(not paused, "다시 들어온 사람이 층을 건너뛰어도 모두 안 멈춤")
	if role == "b":
		_check(await _until(func(): return main.floor_num == 3, 3.0), "건너뛴 층으로 감")
		await _wait(1.0)
		_check(not main.level_up.visible and not main.stage_stats.visible, "서약 카드·층 결과 안 뜸")
	await _sync(3)

	# 2) 고르는 사람 이름
	if role == "b":
		main.add_xp(main.config.xp_to_next(main.level) + 1.0)
	if role == "a":
		_check(await _until(func(): return paused and main.coop._hold.visible, 3.0), "b가 고르는 동안 a도 멈춤")
		_check(main.coop._hold.text.begins_with(CoopParty.tag(other)), "고르는 사람 번호가 맞음: " + main.coop._hold.text)
		# 3) 너무 오래 고르는 중 → 무시
		main.party.choosing[other] = Time.get_ticks_msec() - int(CoopParty.CHOOSE_MAX * 1000.0) - 1000
		var ok3 := await _until(func(): return not paused, 2.0)
		_check(ok3, "너무 오래 고르는 사람은 무시하고 움직임 (고르는 중 %s, 내 카드 %s, 상점 %s)" % [main.party.choosing_ids(), main.level_up.visible, main.items.busy()] + " was=%s pm=%s inside=%s" % [main.party._was_choosing, main.party.process_mode, main.party.is_inside_tree()])
	await _sync(4)
	if role == "b":
		while main.level_up.visible:
			main.level_up._pick(0)
			await _wait(0.2)
	await _sync(5)

	# 4) 아이템 그림이 a 화면에도
	if role == "b":
		main.player.global_position = main.dungeon.center() + Vector2(-60, 40)
		main.player.facing = Vector2.RIGHT
		await _wait(0.3)
		ItemEffects.cast(main, "s_spirit")
		ItemEffects.cast(main, "mine")
		ItemEffects.cast(main, "bomb")
		ItemEffects.cast(main, "s_shield")
	if role == "a":
		var vis := func(cls) -> Array: return main.fx_layer.get_children().filter(func(c): return is_instance_of(c, cls) and c.visual_only)
		_check(await _until(func(): return vis.call(ItemEffects.Spirit).size() == 2, 3.0), "b의 정령 둘이 a 화면에도")
		var sp: Array = vis.call(ItemEffects.Spirit)
		var who: Node2D = main.remotes.get(other)
		_check(not sp.is_empty() and who != null and sp[0].global_position.distance_to(who.global_position) < 50.0, "정령이 b 둘레를 돎")
		_check(await _until(func(): return main.floor_layer.get_children().any(func(c): return c is ItemEffects.Mine and c.visual_only), 2.0), "b의 지뢰가 a 화면에도")
		_check(await _until(func(): return not vis.call(ItemEffects.Bomb).is_empty() or main.fx_layer.get_children().any(func(c): return c is ItemEffects.Bomb), 2.0), "b의 폭탄이 날아가는 모습")
		_check(who != null and who.get_children().any(func(c): return c is ShieldFx), "b의 방패가 a 화면에도")
		# 지뢰 밟기 (방장 적)
		var mine_at := main.dungeon.center() + Vector2(-60, 40)
		for c in main.floor_layer.get_children():
			if c is ItemEffects.Mine:
				mine_at = c.global_position  # 실제로 놓인 자리 (지도에 따라 달라짐)
		var g := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), mine_at + Vector2(4, 0))
		g.hp = 1e5
	if role == "b":
		await _until(func(): return not main.enemies.enemies.is_empty(), 3.0)
		await _wait(4.0)
	if role == "a":
		var gone := await _until(func(): return not main.floor_layer.get_children().any(func(c): return c is ItemEffects.Mine and c.visual_only), 8.0)
		var ms := main.floor_layer.get_children().filter(func(c): return c is ItemEffects.Mine).map(func(c): return c.global_position)
		var es := main.enemies.enemies.map(func(e): return e.global_position)
		_check(gone, "지뢰가 터지면 a 화면 지뢰도 사라짐 (지뢰 %s, 적 %s)" % [ms, es])
		main.enemies.clear()
	await _sync(6)

	# 5) 단검이 몸에서부터
	if role == "a":
		main.player.global_position = main.dungeon.center() + Vector2(100, -60)
		main.player.facing = Vector2.RIGHT
		await _wait(0.4)
		var d: Weapon = main.loadout.weapons["dagger"]
		d.level = 5
		d._timer = 0.0
		d.set_physics_process(true)
		await _wait(0.6)
		d.set_physics_process(false)
	if role == "b":
		var who2: Node2D = main.remotes.get(other)
		var max_back := [0.0]
		var seen := [0]
		var t := 0.0
		while t < 1.5:
			for c in main.fx_layer.get_children():
				if c is DaggerWeapon.Knife and not c.has_meta("seen"):
					c.set_meta("seen", true)
					seen[0] += 1
					max_back[0] = maxf(max_back[0], (who2.global_position - Vector2(0, 8)).x - c.global_position.x)
			await process_frame
			t += 1.0 / 60.0
		_check(seen[0] >= 2, "a의 단검 %d개가 보임" % seen[0])
		_check(max_back[0] < 6.0, "단검이 a 몸 뒤에서 나오지 않음 (뒤로 %.1f px)" % max_back[0])
	await _sync(7)

	# 6) 잿불 정산
	if role == "a":
		main.kills = 100
		main.floor_num = 3
		var e0 := Meta.embers()
		var got := Meta.settle(main)
		_check(got > 0 and Meta.embers() == e0 + got, "층을 내려가면 번 잿불이 바로 (+%d)" % got)
		_check(Meta.settle(main) == 0, "두 번 받지 않음")
		main.kills = 150
		_check(Meta.settle(main) > 0, "더 잡으면 그만큼 더")
	await _sync(8)

	# 7) 상점에서 동료에게 잿불 보내기
	Meta.add_embers(200 - Meta.embers())
	await _sync(9)
	if role == "a":
		main.items.open_shop()
		var shop := main.items.shop
		_check(shop.gift_to == other, "받을 사람 = 동료")
		var e0 := Meta.embers()
		_check(shop.gift(50) and Meta.embers() == e0 - 50, "잿불 50 보냄")
		Meta.add_embers(-Meta.embers() + 5)
		_check(not shop.gift(10) and Meta.embers() == 5, "모자라면 못 보냄")
		shop.close()
	if role == "b":
		_check(await _until(func(): return Meta.embers() == 250, 3.0), "동료에게서 잿불 50 받음 (%d)" % Meta.embers())
	await _sync(10)

	# 8) 협동 인원 배율은 층이 바뀌어도 그대로 (예전엔 2층부터 보스전 배율이 곱해져 적이 약했음)
	if role == "a":
		main.spawner.reset(0.0)
		_check(is_equal_approx(main.spawner.party_mult, CoopParty.spawn_scale_for(2)) and is_equal_approx(main.spawner.party_hp, CoopParty.scale_for(2)) and is_equal_approx(main.spawner.rate_mult, main.spawner.party_mult * main.spawner.layout_mult), "층이 바뀌어도 2인 배율 x%.2f 유지" % main.spawner.rate_mult)
	await _sync(11)

	print("[%s] RESULT: %s (%d fail)" % [role, "PASS" if _fails == 0 else "FAIL", _fails])
	await _wait(0.5)
	quit(0 if _fails == 0 else 1)
