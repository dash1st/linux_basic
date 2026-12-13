extends SceneTree
## 2인 협동 2단계 테스트 (중계 서버 + 이 스크립트 두 개: a = 방장, b = 손님). coop_test와 같은 방식으로 돌린다.
##   godot --headless --path . -s res://tools/net/relay.gd -- 8072
##   godot --headless --path . -s res://tools/scripts/coop2_test.gd -- a 8072
##   godot --headless --path . -s res://tools/scripts/coop2_test.gd -- b 8072
## 방장 적이 손님 화면에 보임 → 손님 공격이 방장 적에게 → 처치 경험치 공유 → 적이 손님을 때림 → 손님 패링이 방장 적을 기절
## → 카드 고르기: 둘 중 하나라도 고르는 동안 둘 다 멈춤

var _fails := 0
var role := "a"
var net: Net
var main: Main
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "a"
	GameState.records_path = "user://test_records_c2%s.cfg" % role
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


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


## 서로 단계를 맞추는 신호 (Net 사건으로 "step" 번호를 보낸다)
var _peer_step := 0
func _sync(step: int) -> void:
	Net.inst.send(0, "test_step", [step])
	await _until(func(): return _peer_step >= step, 15.0)


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	var port := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 8072
	net = Net.inst
	net.event.connect(func(_f, kind, args): if kind == "test_step": _peer_step = maxi(_peer_step, args[0]))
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


func _proxy() -> ProxyPlayer:
	return main.remotes.values()[0]


func _host() -> void:
	_check(main.enemies.targets.size() == 2 and _proxy() is ProxyPlayer, "방장: 적이 노릴 대상 2명 (나 + 손님 대역)")
	await _until(func(): return _proxy().global_position.distance_to(main.dungeon.center()) < 40.0, 3.0)
	# 1) 손님 옆에 기절한 고블린 3마리
	var gp := _proxy().global_position
	var gobs: Array[Enemy] = []
	for i in 3:
		var g := main.enemies.spawn(goblin, gp + Vector2(70, -20 + i * 20))
		g.stun(999.0)
		g.hp = 1000.0
		g.spawn_hp = 1000.0
		gobs.append(g)
	await _sync(2)
	# 2) 손님이 때린 피해가 들어오나
	await _sync(3)
	var hurt := await _until(func(): return gobs.any(func(g): return is_instance_valid(g) and g.hp < 1000.0), 3.0)
	_check(hurt, "손님 공격 → 방장 적 체력 감소")
	# 3) 처치 → 경험치 공유
	var xp_before := main.xp
	gobs[0].take_damage(99999.0)
	await _wait(0.3)
	_check(main.xp > xp_before or main.level > 1, "내가 잡음 → 방장 경험치")
	# 0.20.7: 경험치는 모두 같은 양, 처치 수는 잡은 사람만
	var xp_mid := main.xp
	var lv_mid := main.level
	var k_mid := main.kills
	gobs[1].remote_hit(99999.0, Vector2.ZERO, 0.0, false, "", main.remotes.keys()[0])  # 손님 번호가 붙은 피해
	await _wait(0.3)
	_check((main.xp > xp_mid or main.level > lv_mid) and main.kills == k_mid, "손님이 잡은 적 → 방장도 경험치, 처치 수는 그대로")
	await _sync(4)
	# 4) 적이 손님을 때림: 오크를 손님 바로 옆에
	for g in gobs:
		if is_instance_valid(g):
			main.enemies.remove(g)
	var o := main.enemies.spawn(orc, _proxy().global_position + Vector2(12, 0))
	o.hp = 1000.0
	o.spawn_hp = 1000.0
	await _sync(5)  # 손님이 맞았다고 알림
	# 5) 손님 패링 → 이 오크 기절
	o.stun_t = 0.0
	o.attack_cd = 0.3
	var stunned := await _until(func(): return not is_instance_valid(o) or o.stun_t > 1.0, 25.0)  # 손님은 패링을 여러 번 시도할 수 있다
	_check(stunned, "손님 패링 → 방장 적 기절")
	await _sync(6)
	if is_instance_valid(o):
		main.enemies.remove(o)
	# 6) 카드 고르기 멈춤: 큰 경험치 적을 각자 처치 → 둘 다 레벨업
	var big := main.enemies.spawn(goblin, main.player.global_position + Vector2(100, 0))
	big.xp_mult = 200.0
	big.take_damage(99999.0)
	# 큰 적 둘: 하나는 방장, 하나는 손님이 잡음 (경험치는 둘 다 나눠 받음)
	var big2 := main.enemies.spawn(goblin, main.player.global_position + Vector2(-100, 0))
	big2.xp_mult = 200.0
	big2.remote_hit(99999.0, Vector2.ZERO, 0.0, false, "", main.remotes.keys()[0])
	var opened := await _until(func(): return main.level_up.visible, 2.0)
	_check(opened and paused, "방장 레벨업 → 멈춤")
	await _wait(0.4)
	main.level_up._pick(0)
	await _wait(0.3)
	while main.level_up.visible:
		main.level_up._pick(0)
		await _wait(0.1)
	_check(paused and main.coop._hold.visible, "방장은 다 골라도 손님이 고르는 동안 멈춤 (안내 표시)")
	await _sync(7)  # 손님이 고름
	var resumed := await _until(func(): return not paused, 3.0)
	_check(resumed and not main.coop._hold.visible, "손님도 고르면 재개")
	# 7) 보스: 거미 여왕이 손님에게 천장 내리찍기
	for e in main.enemies.enemies.duplicate():
		main.enemies.remove(e)
	var q := main.start_boss() as SpiderQueen
	q.global_position = _proxy().global_position + Vector2(60, 0)
	q.player = _proxy()
	q.set("_tide_t", 99.0)
	await _sync(8)
	q.player = _proxy()
	q.force("slam")
	var landed := await _until(func(): return q.state == SpiderQueen.S.LANDED, 6.0)
	if not landed:
		var lt0: float = q.life_t
		var st0: float = q._state_t
		await _wait(0.5)
		print("[a] 여왕 디버그2: life_t %.2f→%.2f state_t %.2f→%.2f in_list=%s mgr_proc=%s inside=%s mark=%s" % [lt0, q.life_t, st0, q._state_t, main.enemies.enemies.has(q), main.enemies.is_physics_processing(), q.is_inside_tree(), q._mark])
		print("[a] 여왕 디버그: state=%s stun=%.2f dead=%s forced=%s next=%.2f p=%s pdead=%s paused=%s ts=%.2f hp=%.0f" % [q.state, q.stun_t, q.dead, q._forced, q._next, q.player, q.player.dead if q.player else null, paused, Engine.time_scale, q.hp])
	_check(landed, "여왕이 손님 쪽으로 내리찍음")
	await _sync(9)


func _guest() -> void:
	_check(main.enemies.puppet and not main.spawner.enabled, "손님: 적은 받아서 보여 주기만")
	await _sync(2)
	var got := await _until(func(): return main.enemies.count() == 3, 3.0)
	_check(got, "방장 적 3마리가 손님 화면에 (%d)" % main.enemies.count())
	var e0: Enemy = main.enemies.enemies[0] if main.enemies.count() > 0 else null
	_check(e0 != null and e0.puppet and e0.global_position.distance_to(main.player.global_position) < 120.0, "적 위치가 방장과 같은 곳")
	# 2) 내 공격
	if e0 != null:
		e0.take_damage(7.0)
	await _sync(3)
	# 3) 처치 → 경험치·처치 수 공유, 적 하나 사라짐
	# 처음 경험치는 0이므로 0보다 크면 받은 것 (방장 처치가 이 줄보다 먼저 올 수도 있어 시작값과 비교하지 않는다)
	var shared := await _until(func(): return main.kills == 1 and (main.xp > 0.0 or main.level > 1), 3.0)
	await _wait(0.5)
	_check(shared and main.kills == 1, "경험치는 나눠 받고 처치 수는 내가 잡은 것만 (%d)" % main.kills)
	_check(await _until(func(): return main.enemies.count() == 1, 2.0), "죽은 적이 손님 화면에서 사라짐")
	await _sync(4)
	# 4) 맞기
	main.player.hp = main.player.max_hp()
	var hit := await _until(func(): return main.player.hp < main.player.max_hp(), 6.0)
	_check(hit, "방장 적의 공격이 손님에게 (피해 %.0f)" % (main.player.max_hp() - main.player.hp))
	await _sync(5)
	# 5) 패링: 오크가 예고를 보이면 잠깐 뒤 패링 (예고 0.5초, 패링 판정 0.2초)
	var parried := false
	for i in 6:
		main.player.hp = main.player.max_hp()
		main.player._iframes = 0.0
		var o: Enemy = main.enemies.enemies[0] if main.enemies.count() > 0 else null
		if o == null:
			break
		await _until(func(): return o.windup_t > 0.0, 4.0)
		await _wait(0.28)
		main.player.parry_lock = 0.0
		main.player.try_parry()
		await _wait(0.4)
		if main.parries > 0:
			parried = true
			break
		await _wait(1.0)
	_check(parried, "손님이 방장 적의 공격을 패링 (%d번)" % main.parries)
	await _sync(6)
	# 6) 카드: 손님은 늦게 고른다 → 방장이 기다리는지 방장 쪽에서 확인
	var opened := await _until(func(): return main.level_up.visible, 3.0)
	_check(opened and paused, "손님도 같이 레벨업 → 멈춤")
	await _wait(1.5)
	while main.level_up.visible:
		main.level_up._pick(0)
		await _wait(0.1)
	await _sync(7)
	_check(await _until(func(): return not paused, 3.0), "둘 다 고르면 손님도 재개")
	# 7) 보스가 손님 화면에: 막대·예고 원·피해
	main.player.hp = main.player.max_hp()
	main.player._iframes = 0.0
	await _sync(8)
	_check(await _until(func(): return main.hud._boss_root.visible and main.hud._boss_name.text.begins_with("거미 여왕"), 3.0), "손님 화면에 보스 막대")
	var mark := await _until(func(): return main.floor_layer.get_children().any(func(c): return c is Telegraph and c.tracking), 4.0)
	_check(mark, "손님 화면에 내리찍기 예고 원 (나를 따라옴)")
	var slam_hit := await _until(func(): return main.player.hp < main.player.max_hp(), 6.0)
	_check(slam_hit, "가만히 있으면 내리찍기에 맞음 (%.0f)" % (main.player.max_hp() - main.player.hp))
	await _sync(9)
