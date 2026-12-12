extends SceneTree
## 0.20.4 테스트: 6명 협동 인원·자리, 사람 수 배율(수는 덜, 체력은 더), 적 상한(갈라지기·알·무리 포함),
## 저사양 모드 (빛 끔·어둡기 밝게·그림자·사망 연기·상한 LOW_CAP), 방장이 손님 저사양을 받아 상한 낮춤

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_lowspec.cfg"
	Settings.path = "user://test_settings_lowspec.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.low = false
	Settings.low_decided = false
	Settings.apply()
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _def(id: String) -> EnemyDef:
	return load("res://assets/data/enemies/%s.tres" % id)


func _lights_on() -> int:
	return root.find_children("*", "Light2D", true, false).filter(func(l): return (l as Light2D).enabled).size()


func _run() -> void:
	# ─ 인원·배율 ─
	_check(Net.MAX_PLAYERS == 6, "협동 최대 %d명" % Net.MAX_PLAYERS)
	_check(is_equal_approx(CoopParty.spawn_scale_for(1), 1.0) and is_equal_approx(CoopParty.scale_for(1), 1.0), "혼자면 배율 1")
	var s4 := CoopParty.spawn_scale_for(4)
	var s6 := CoopParty.spawn_scale_for(6)
	_check(s4 < 1.0 + 0.4 * 3 and s6 <= 2.0 + 0.01, "생성 배율이 덜 늘어남 (4명 x%.2f, 6명 x%.2f — 예전 4명 x2.2)" % [s4, s6])
	_check(CoopParty.scale_for(4) > s4 and CoopParty.scale_for(6) > s6, "대신 체력 배율이 더 큼 (4명 x%.2f, 6명 x%.2f)" % [CoopParty.scale_for(4), CoopParty.scale_for(6)])

	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.player._iframes = 1e9
	var pc_cap := main.perf.base_cap
	_check(main.enemies.cap == pc_cap and main.config.max_enemies == pc_cap, "보통 상한 %d" % pc_cap)

	# ─ 상한: 갈라지기·알도 상한 + 여유를 넘지 않음 ─
	main.enemies.cap = 30
	var at := main.player.global_position + Vector2(140, 0)
	for i in 30 + EnemyManager.CAP_EXTRA:
		main.enemies.spawn(_def("goblin"), at + Vector2(i % 10, i / 10) * 6.0)
	var before := main.enemies.count()
	_check(main.enemies.full(), "상한+여유(%d)에 닿으면 가득" % before)
	main.enemies._split(_def("goblin"), 4, at)
	_check(main.enemies.count() == before, "가득이면 갈라지기로 안 늘어남 (%d)" % main.enemies.count())
	var egg := main.enemies.spawn(_def("spider_egg"), at)
	before = main.enemies.count()
	main.enemies._hatch(egg)
	_check(main.enemies.count() == before - 1, "가득이면 알에서 새끼가 안 나옴")
	var full_n := main.enemies.count()
	main.spawner.enabled = true
	main.spawner.elapsed = 300.0
	main.spawner._next_elite = 0.0
	await _frames(90)
	_check(main.enemies.count() <= full_n, "생성기·엘리트도 상한을 지킴 (%d → %d)" % [full_n, main.enemies.count()])
	main.spawner.enabled = false
	main.enemies.clear()
	main.perf.refresh_cap()

	# ─ 저사양 모드 ─
	var lit := _lights_on()
	var amb := main._ambient.color
	_check(lit > 0, "보통 모드: 빛 켜짐 (%d개)" % lit)
	Settings.toggle("low")
	await _frames(2)
	_check(Settings.low and Settings.low_decided, "저사양 모드 켬 (직접 바꾸면 자동 감지 안 함)")
	_check(_lights_on() == 0, "저사양: 빛 모두 꺼짐")
	_check(main._ambient.color.v > amb.v, "저사양: 어둡기를 밝힘 (%.2f → %.2f)" % [amb.v, main._ambient.color.v])
	_check(main.enemies.cap == Perf.LOW_CAP and main.config.max_enemies == Perf.LOW_CAP, "저사양: 적 상한 %d" % main.enemies.cap)
	_check(Fx.low, "저사양: 연출 줄임")
	var e := main.enemies.spawn(_def("goblin"), at)
	_check(not e._shadow.visible, "저사양: 새 적 그림자 없음")
	var light := PointLight2D.new()
	main.add_child(light)
	_check(not light.enabled, "저사양: 새로 생긴 빛도 꺼짐")
	var puffs := main.actors.get_child_count()
	Fx.death_puff(main.actors, at)
	_check(main.actors.get_child_count() == puffs, "저사양: 사망 연기 없음")
	var cf := ConfigFile.new()
	cf.load(Settings.path)
	_check(cf.get_value("settings", "low", false) == true, "저사양 설정 저장됨")
	Settings.toggle("low")
	await _frames(2)
	_check(not Settings.low and _lights_on() > 0 and main.enemies.cap == pc_cap, "저사양 끄면 빛·상한 되돌림")
	_check(is_equal_approx(main._ambient.color.v, amb.v), "어둡기도 되돌림")

	# ─ 방장: 손님이 저사양이면 상한 낮춤 ─
	main.perf.set_party_low(77, true)
	_check(main.enemies.cap == Perf.LOW_CAP, "손님 저사양 → 방장 상한 %d" % main.enemies.cap)
	main.perf.set_party_low(77, false)
	_check(main.enemies.cap == pc_cap, "손님이 끄면 되돌림")

	# ─ 자동 감지 ─
	main.perf.turn_on_auto(22.0)
	_check(Settings.low and Settings.low_decided and main.enemies.cap == Perf.LOW_CAP, "느린 기기: 자동으로 저사양 켬")
	Settings.toggle("low")

	# ─ 일시정지 메뉴에 저사양 버튼 ─
	main.pause_menu.open()
	await _frames(2)
	var found := false
	for t: Array in main.pause_menu._toggles:
		if t[1] == "low":
			found = true
	_check(found, "일시정지 메뉴에 저사양 모드")
	main.pause_menu.close()

	# ─ 타이틀에서도 켜고 끔 (게임 전에) ─
	main.queue_free()
	await _frames(2)
	var title: Node = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _frames(2)
	var btn := title.get_node_or_null("LowSpecButton") as Button
	_check(btn != null and btn.text.ends_with("끔"), "타이틀에 저사양 버튼")
	if btn != null:
		btn.pressed.emit()
		_check(Settings.low and btn.text.ends_with("켬"), "타이틀에서 켬")
		btn.pressed.emit()
		_check(not Settings.low, "타이틀에서 끔")
	title.queue_free()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
