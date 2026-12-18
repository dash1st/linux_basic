extends SceneTree
## 0.20.8 피드백 테스트: 만렙 50·만렙 뒤 무기 강화 카드(경험치·보물 상자·다시 뽑기 모두 무기만),
## 잿불 부활(혼자: 100 내고 그 자리에서, 모자라면 못 누름, 판 수 두 번 안 셈), 운명의 주사위(잃는 것 없이 잿불만, 0.22.1)

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb0208.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _weapon_kinds(cards: Array) -> bool:
	for c in cards:
		if not (c.kind in ["weapon_up", "weapon_branch", "weapon_new", "evolve"]):
			return false
	return not cards.is_empty()


func _run() -> void:
	Terrain.props_enabled = false
	Interactions.gambler_chance = 0.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	var p := main.player

	# ─ 1) 만렙 50, 무기 카드 ─
	_check(LevelCap.MAX == 50, "만렙 50")
	main.level = LevelCap.MAX - 1
	main.xp = 0.0
	main.level_up.visible = true  # 카드 화면은 띄우지 않게 (카드는 쌓이기만)
	main.add_xp(main.config.xp_to_next(main.level) * 1.5)
	_check(main.level == LevelCap.MAX, "50에서 멈춤")
	_check(main.loadout.has_weapon_upgrade(), "아직 무기 강화가 남음")
	main._pending_levels = 0
	main._bonus_cards = 0
	main.add_xp(main.config.xp_to_next(main.level) * 1.2)
	_check(main.level == LevelCap.MAX and main._bonus_cards == 1, "만렙 뒤 막대가 차면 무기 카드 한 장 (%d)" % main._bonus_cards)
	_check(main._bonus_title == LevelCap.WEAPON_TITLE, "제목: " + main._bonus_title)
	_check(main.xp > 0.0 and LevelCap.filling, "남은 경험치는 막대에 (%.1f)" % main.xp)
	var ok_all := true
	for i in 20:
		ok_all = ok_all and _weapon_kinds(main._roll_cards())
	_check(ok_all, "만렙 카드(다시 뽑기도 같은 함수)는 무기만 — 패시브 없음")
	main.grant_bonus_card("보물 상자!")
	_check(main._bonus_cards == 2, "만렙 보물 상자도 무기 카드 (%d)" % main._bonus_cards)
	main._bonus_cards = 0
	main.level_up.visible = false

	# ─ 2) 잿불 부활 (혼자) ─
	p.hurt(99999.0)
	_check(await _until(func(): return main.game_over.visible, 4.0), "쓰러지면 결과 화면")
	Meta.add_embers(150 - Meta.embers())  # 결과 화면이 이 판 잿불을 먼저 더하므로 그 뒤에 맞춤
	var runs0 := int(GameState.record(p.hero.id)["runs"])
	_check(PaidRevive.button_state(main)[1], "잿불 150이면 부활 버튼: " + str(PaidRevive.button_state(main)[0]))
	var floor0 := main.floor_num
	main.game_over.revive_requested.emit()
	await _frames(3)
	_check(not main.game_over.visible and not p.dead and is_equal_approx(p.hp, p.max_hp()), "그 자리에서 체력 가득으로 일어남")
	_check(Meta.embers() == 50, "잿불 100 냄 (%d)" % Meta.embers())
	_check(main.floor_num == floor0 and main.revived_paid, "같은 층")
	_check(not get_root().get_tree().paused, "멈춤 풀림")
	p._iframes = 0.0
	p.hurt(99999.0)
	_check(await _until(func(): return main.game_over.visible, 4.0), "다시 쓰러짐")
	Meta.add_embers(50 - Meta.embers())
	_check(int(GameState.record(p.hero.id)["runs"]) == runs0, "부활 뒤 쓰러져도 판 수를 또 세지 않음 (%d)" % runs0)
	_check(not PaidRevive.button_state(main)[1], "잿불 50이면 부활 못 함: " + str(PaidRevive.button_state(main)[0]))
	main.game_over.revive_requested.emit()
	await _frames(2)
	_check(main.game_over.visible and p.dead and Meta.embers() >= 50, "모자라면 눌러도 그대로")
	main.game_over.close()
	paused = false
	p.revive(1.0)
	# 부활 뒤 이기면: 판 수는 그대로, 이긴 수는 +1
	var rec0 := GameState.record(p.hero.id)
	main._win()
	await _frames(2)
	var rec1 := GameState.record(p.hero.id)
	_check(rec1["wins"] == rec0["wins"] + 1 and rec1["runs"] == rec0["runs"], "부활 뒤 정복: 이긴 수 +1, 판 수 그대로 (%s → %s)" % [rec0, rec1])
	main.game_over.close()
	main.won = false
	paused = false

	# ─ 3) 운명의 주사위 (0.22.1: 예전 피의 도박 — 걸거나 잃는 것 없음) ─
	_check(Gambler.judge(6, 6)[2] == 500 and Gambler.judge(1, 1)[0] == "쌍둥이 눈", "최고 500, 1·1도 쌍둥이 눈")
	var counts := {}
	var best := 0
	var least := 99999
	for a in range(1, 7):
		for b in range(1, 7):
			var r: Array = Gambler.judge(a, b)
			counts[r[0]] = int(counts.get(r[0], 0)) + 1
			best = maxi(best, r[2])
			least = mini(least, r[2])
			_check(r.size() == 3, "규칙에 체력 거는 칸 없음 %s" % str(r))
	_check(best == 500 and least > 0 and counts.size() == Gambler.RULES.size(), "36가지 모두 잿불을 받고 모든 규칙이 나옴 %s" % str(counts))
	Interactions.gambler_chance = 1.0
	main.interactions.reset(4242)
	var g: Gambler = null
	for it in main.interactions.items:
		if it is Gambler:
			g = it
	_check(g != null, "확률 1이면 층에 점술사")
	Interactions.gambler_chance = 0.0
	if g != null:
		p.hp = p.max_hp() * 0.8
		var hp0 := p.hp
		var em_a := Meta.embers()
		Gambler.forced_dice = [1, 2]
		g.interact()
		await _until(func(): return Meta.embers() != em_a, 5.0)  # 앞 단계의 느린 화면 효과로 시간이 덜 갈 수 있어 결과를 기다린다
		_check(absf(p.hp - hp0) < 0.01 and Meta.embers() == em_a + 30, "1·2: 체력 그대로, 작은 행운 +30 (%.1f → %.1f, 잿불 %d → %d)" % [hp0, p.hp, em_a, Meta.embers()])
		_check(not g.can_use(), "한 번 굴리면 끝")
		await _until(func(): return not is_instance_valid(g), 6.0)
		_check(not is_instance_valid(g), "굴리고 나면 떠남")
	main.interactions.reset(4343)
	Interactions.gambler_chance = 1.0
	main.interactions.reset(4444)
	Interactions.gambler_chance = 0.0
	for it in main.interactions.items:
		if it is Gambler:
			g = it
	var em0 := Meta.embers()
	Gambler.forced_dice = [6, 6]
	g.interact()
	await _wait(Gambler.ROLL_TIME + 0.2)
	_check(Meta.embers() == em0 + 500, "천운: 잿불 +500 (%d → %d)" % [em0, Meta.embers()])
	Gambler.forced_dice = []

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _until(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec:
		if cond.call():
			return true
		await process_frame
		t += 1.0 / 60.0
	return cond.call()
