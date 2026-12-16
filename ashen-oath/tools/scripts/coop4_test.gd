extends SceneTree
## 2인 협동 4단계 테스트 (중계 서버 + a = 방장 방패기사, b = 손님 성직자). coop_test와 같은 방식.
## 동료 상태(레벨) 전달·상태 칸·미니맵 → 함께 효과(가까우면 켜짐, 멀면 꺼짐) → 상대 무기 연출이 보임
## → 동료가 때린 피해 숫자 → 성직자 치유의 빛이 동료에게·빛의 감옥이 방장 화면 적을 가둠 → 부활의 기적으로 먼 곳의 쓰러진 동료 일으키기

var _fails := 0
var role := "a"
var net: Net
var main: Main
var _peer_step := 0
var _peer_data := {}


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c4%s.cfg" % role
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
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8074
	net = Net.inst
	net.event.connect(func(_f, kind, args):
		if kind == "test_step":
			_peer_step = maxi(_peer_step, args[0])
			_peer_data[args[0]] = args[1])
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


func _partner_nums() -> int:
	return DamageNumbers.of(main.actors).count_color([CoopSync.PARTNER_NUM, CoopSync.PARTNER_CRIT])  # 0.20.7: 숫자는 한 노드가 모아 그림


func _has_fx(parent: Node, cls: Variant) -> bool:
	for c in parent.get_children():
		if is_instance_of(c, cls):
			return true
	return false


func _host() -> void:
	_check(main.minimap != null and main.partner_panel != null and main.bond != null, "미니맵·동료 상태 칸·함께 효과 준비")
	var proxy := main.remotes.values()[0] as ProxyPlayer
	await _sync(2)
	_check(await _until(func(): return proxy.net_level == 3, 3.0), "손님 레벨이 방장에게 전달 (Lv %d)" % proxy.net_level)
	# 함께 효과: 가까이
	main.player.global_position = main.dungeon.center()
	await _sync(3)
	_check(await _until(func(): return main.bond.active and main.stats.bond_heal > 0.0, 3.0), "성직자 곁: 방장 체력 회복 효과 (%s)" % main.bond.text_with(main.party.partners()[0]))
	await _sync(4)
	main.player.global_position = main.dungeon.center() + Vector2(-300, 0)
	_check(await _until(func(): return not main.bond.active and main.stats.bond_heal == 0.0, 3.0), "멀어지면 함께 효과 꺼짐")
	await _sync(5)
	# 방장 무기(방패 밀치기) 발사 → 손님 화면에 연출
	main.player.global_position = main.dungeon.center()
	var gob := Enemy.new()
	main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), main.player.global_position + Vector2(14, 0), gob)
	gob.hp = 1e6
	gob.spawn_hp = 1e6
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	# 0.20.20 손님 성직자의 빛의 사슬(시작 무기)이 방장 화면에 보임
	_check(await _until(func(): return _has_fx(main.fx_layer, HolyChain.ChainFx), 4.0), "손님 빛의 사슬이 방장 화면에 보임")
	await _sync(6)
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	# 손님이 치유의 빛: 방장 체력 회복
	main.player.hp = 40.0
	await _sync(7)
	_check(await _until(func(): return main.player.hp >= 60.0, 3.0), "손님 치유의 빛으로 방장 회복 (%.0f)" % main.player.hp)
	await _sync(8)
	_check(await _until(func(): return _host_cage() != null, 3.0), "손님 빛의 감옥이 방장 화면에 (방장이 적을 가둠)")
	# 쓰러진 뒤 먼 곳의 손님이 부활의 기적
	main.player.shield_t = 0.0
	main.player._iframes = 0.0
	main.player.hurt(99999.0)
	_check(main.downed and not main.game_over.visible, "방장 쓰러짐 (판은 계속)")
	await _sync(9)
	var up := await _until(func(): return not main.player.dead, 4.0)
	_check(up and main.player.hp >= main.player.max_hp() * 0.45, "부활의 기적으로 먼 곳에서 일어남 (체력 %.0f)" % main.player.hp)
	gob.take_damage(1e7)
	await _sync(10)
	# 0.18: 손님이 패링 → 방장 쪽 적에 충격파 (기절)
	# (0.20.19 빛의 감옥(5초)·부활의 기적의 성역(3초)이 적을 가두거나 밀어내므로 걷힌 뒤에 시험한다)
	_check(await _until(func(): return _host_barrier() == null, 7.0), "손님이 놓은 감옥·성역이 시간이 되면 걷힘")
	var g2 := Enemy.new()
	main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), proxy.global_position + Vector2(24, 0), g2)
	g2.hp = 1e6
	g2.spawn_hp = 1e6
	g2.stun_t = 0.0
	await _sync(11)
	_check(await _until(func(): return g2.stun_t > 0.0, 3.0), "손님 패링 충격파가 방장 적을 기절시킴")
	g2.take_damage(1e7)
	await _sync(12)


func _guest() -> void:
	_check(main.minimap != null and main.partner_panel != null, "손님도 미니맵·상태 칸")
	main.level = 3
	await _sync(2)
	main.player.global_position = main.dungeon.center() + Vector2(30, 0)
	await _sync(3)
	_check(await _until(func(): return main.bond.active and is_equal_approx(main.stats.bond_guard, 0.8), 3.0), "방패기사 곁: 손님 받는 피해 -20%")
	await _sync(4)
	_check(await _until(func(): return not main.bond.active and main.stats.bond_guard == 1.0, 3.0), "멀어지면 손님 쪽도 꺼짐")
	await _sync(5)
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	_check(await _until(func(): return _has_fx(main.fx_layer, SwooshFx), 4.0), "방장 방패 밀치기 연출이 손님 화면에 보임")
	_check(await _until(func(): return _partner_nums() > 0, 3.0), "방장이 때린 피해 숫자가 손님 화면에 (하늘색)")
	await _sync(6)
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	await _sync(7)
	_check(main.skills.try_use(0), "손님 치유의 빛 사용")
	await _sync(8)
	_check(main.skills.try_use(1), "손님 빛의 감옥 (0.20.19)")
	await _until(func(): return not main.skills.skills[1].is_active(), 1.0)  # 톡 → 다음 프레임에 놓임
	main.player.global_position = main.dungeon.center() + Vector2(400, 200)
	await _sync(9)
	_check(await _until(func(): return main.party.any_downed(), 3.0), "방장 쓰러짐을 받음")
	main.skills.rage = main.config.rage_max
	main.skills.skills[SkillSet.ULT].cd = 0.0
	_check(main.skills.try_use(SkillSet.ULT), "손님 부활의 기적 (멀리서)")
	_check(not main.party.any_downed(), "동료 쓰러짐 풀림")
	await _sync(10)
	await _sync(11)
	ParryFeedback.play(main, null)
	_check(true, "손님 패링 연출 (충격파는 방장에게 보냄)")
	await _sync(12)


## 방장 화면: 동료가 놓은 빛의 감옥 (적을 실제로 가두는 쪽)
func _host_cage() -> Node:
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Cage and (c as LightCageSkill.Cage).enforce:
			return c
	return null


## 방장 화면에 남은 빛의 벽 (감옥·성역)
func _host_barrier() -> Node:
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Barrier and not c.is_queued_for_deletion():
			return c
	return null
