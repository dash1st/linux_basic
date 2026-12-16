extends SceneTree
## 0.21.1 혼자 맹세의 시련 (점검 13번: 진엔딩이 협동 전용이었다) — OathTrial
## 실행: godot --headless --path . -s res://tools/scripts/oath_trial_test.gd

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_oath_records.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	Story.no_save = true
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until_proc(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _start(hero_id: String = "knight") -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	GameState.hero_id = hero_id
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 99999.0
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _stairs() -> bool:
	return main.interactions.items.any(func(it): return is_instance_valid(it) and it is Stairs)


func _labels(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return out


func _run() -> void:
	var six := TitleScreen.HERO_ORDER.size()
	# 1) 기록으로 맹세 세기
	_check(OathTrial.count() == 0 and not OathTrial.unlocked(), "기록 없음 → 맹세 0")
	GameState.submit("knight", {"floor": 6, "victory": true, "time": 900.0})
	_check(OathTrial.count() == 1, "기사 정복 → 맹세 1")
	var line := OathTrial.result_line({"victory": true})
	_check(line.contains("1/%d" % six), "결과 화면 한 줄: " + line)
	_check(OathTrial.result_line({"victory": false}) == "" and OathTrial.result_line({"victory": true, "coop": true}) == "", "패배·협동엔 안 보임")

	# 2) 아직 못 모았으면 6층 보스 = 바로 정복 (예전 그대로)
	await _start()
	main._build_floor(main.config.final_floor)
	await _frames(2)
	main.start_boss().take_damage(9999999.0)
	var won := await _until_proc(func(): return main.game_over.visible, 600)
	_check(won and main.won and not main.trial, "맹세가 모자라면 6층 보스 → 정복")
	_check(_labels(main.game_over).has(OathTrial.result_line({"victory": true})), "결과 화면에 맹세 진행")
	paused = false

	# 3) 여섯 맹세 → 6층 보스 뒤 계단, 내려가면 7층 심판자 (혼자: 메아리)
	OathTrial.force_count = six
	await _start("cleric")
	main._build_floor(main.config.final_floor)
	await _frames(2)
	main.start_boss().take_damage(9999999.0)
	await _until_proc(func(): return _stairs(), 300)
	_check(_stairs() and main.trial and not main.won and Arbiter.echo, "여섯 맹세 → 6층 보스 뒤 맹세의 자리 계단 (정복 아님)")
	_check(main.final_floor() == main.config.final_floor + 1, "정복 층 = 7층")
	main._build_floor(main.config.final_floor + 1)
	await _frames(2)
	_check(Story.floor_key(main.floor_num, Story.together(main)) == 7, "7층 이야기 = 맹세의 자리")
	var arb := main.start_boss()
	_check(arb is Arbiter, "7층 보스 = 균형의 심판자")
	_check(main.boss_entry(main.floor_num) == OathTrial.FINAL and float(OathTrial.FINAL[2]) < float(main.COOP_FINAL[2]), "혼자 심판자 체력 배율 x%.1f (협동 x%.1f보다 낮음)" % [OathTrial.FINAL[2], main.COOP_FINAL[2]])
	# 성직자(신성)가 막히는 모습으로 바꿔도 맹세의 메아리로 들어간다
	var a := arb as Arbiter
	for i in Arbiter.ASPECTS.size():
		if a.immune_for(Arbiter.ASPECTS[i]) == Affinity.type_of("cleric"):
			a._enter_aspect(i)
	_check(a.immune_type() == Affinity.type_of("cleric"), "성직자가 막히는 모습")
	var before := a.hp
	a.take_damage(100.0)
	_check(a.hp < before and a.hp > before - 100.0 + 1.0, "안 통하는 모습에도 메아리로 %.0f 피해 (x%.1f)" % [before - a.hp, OathTrial.ECHO])
	a.take_damage(9999999.0)
	won = await _until_proc(func(): return main.game_over.visible, 600)
	_check(won and main.won and main.game_over.victory and main.floor_num == main.config.final_floor + 1, "심판자 처치 → 7층 정복")
	paused = false

	# 4) 계단 앞에서 기다리기만 하면 평소 정복
	await _start()
	main._build_floor(main.config.final_floor)
	await _frames(2)
	main.start_boss().take_damage(9999999.0)
	await _until_proc(func(): return _stairs(), 300)
	var trial := main.get_children().filter(func(c): return c is OathTrial)
	_check(trial.size() == 1, "기다림 시계")
	(trial[0] as OathTrial)._t = 0.05
	won = await _until_proc(func(): return main.game_over.visible, 300)
	_check(won and main.won and not main.trial and not Arbiter.echo and main.floor_num == main.config.final_floor, "%d초 안 내려가면 6층 정복" % int(OathTrial.WAIT))
	paused = false

	# 5) 협동엔 영향 없음 / 엔딩 글
	_check(Story.ENDING_TRIAL[2][1].contains("여섯 맹세"), "혼자 진엔딩 글")
	OathTrial.force_count = -1
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
