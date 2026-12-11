extends SceneTree
## 0.19 Phase 1 테스트: 판 통계 (무기별 피해·처치, 받은 피해·회복, 받은 능력·능력치 줄, 층 몫 따로 세기),
## 층 결과 화면 (층을 내려가면 열리고 멈춤 → 닫으면 재개), 결과 화면의 "통계" 버튼

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _run() -> void:
	GameState.hero_id = "knight"
	StageStatsScreen.force = true
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	p = main.player
	var wid: String = main.loadout.weapons.keys()[0]

	# 무기로 잡기 → 그 무기 몫
	var e := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), p.global_position + Vector2(60, 0))
	e.hp = 40.0
	RunStats.src = wid
	e.take_damage(25.0)
	RunStats.src = wid
	e.take_damage(999.0)
	_check(is_equal_approx(float(RunStats.dmg.get(wid, 0.0)), 40.0), "무기 피해는 남은 체력까지만 셈 (%.0f)" % float(RunStats.dmg.get(wid, 0.0)))
	_check(int(RunStats.kills.get(wid, 0)) == 1, "무기 처치 1")
	var e2 := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), p.global_position + Vector2(-60, 0))
	e2.take_damage(3.0)
	_check(float(RunStats.dmg.get("other", 0.0)) >= 3.0, "출처 없는 피해는 기타")
	_check(RunStats.src == "", "한 번 센 뒤 출처 비움")

	# 받은 피해·회복
	var t0 := RunStats.taken
	p.hurt(10.0)
	_check(RunStats.taken > t0, "받은 피해 셈 (%.1f)" % (RunStats.taken - t0))
	var h0 := RunStats.healed
	p.heal(5.0)
	_check(RunStats.healed > h0, "회복 셈")

	# 받은 능력·능력치 줄
	main.loadout.apply({"kind": "passive", "id": "might"})
	main.loadout.apply({"kind": "passive", "id": "might"})
	var s := StageStatsScreen.summary(main, true)
	_check(s["passives"].size() >= 1 and int(s["passives"][0][1]) == 2, "받은 능력 Lv2")
	_check(s["stats"].any(func(x): return str(x).begins_with("피해 +")), "능력치 줄에 피해 +%")
	_check(s["src"].size() >= 2 and str(s["src"][0][0]).contains("Lv"), "가장 센 공격이 맨 위 (%s)" % str(s["src"][0][0]))

	# 층을 내려가면 층 결과 화면 (멈춤) → 닫으면 재개, 다음 층은 새로 셈
	main.phase = Main.Phase.CLEARED
	main.next_floor()
	_check(await _until(func(): return main.stage_stats.visible, 200), "층 결과 화면이 열림")
	_check(main.get_tree().paused, "보는 동안 멈춤")
	_check(main.stage_stats.key == 1, "1층 결과")
	main.stage_stats.close()
	await _frames(2)
	_check(not main.stage_stats.visible, "닫힘")
	_check(not main.get_tree().paused or main.level_up.visible, "재개 (서약 고르기 화면이면 그 화면이 멈춤)")
	if main.level_up.visible:
		main.level_up._pick(main.level_up._choices.size() - 1)
		await _frames(2)
	var s2 := StageStatsScreen.summary(main, true)
	_check(s2["src"].is_empty() and s2["dmg"] == 0, "2층 몫은 새로")
	var run := StageStatsScreen.summary(main, false)
	_check(run["dmg"] >= 43, "판 전체 몫은 그대로 (%d)" % run["dmg"])

	# 결과 화면의 통계 버튼
	main.get_tree().paused = true
	main.game_over.open(main._finish(false))
	main.game_over.stats_requested.emit()
	await process_frame
	_check(main.stage_stats.visible and main.stage_stats.key == 0, "결과 화면 → 판 통계")
	main.stage_stats.close()
	_check(main.get_tree().paused, "판 통계를 닫아도 결과 화면은 멈춘 채")

	StageStatsScreen.force = false
	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
