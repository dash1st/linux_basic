extends SceneTree
## M9 테스트: 설정(소리·화면 흔들림·피해 숫자, 저장), 피해 숫자 상한, 격자 범위 검색이 전체 검색과 같은지, 떼가 한 점에 뭉치지 않는지,
## 휴대폰 적 상한, 적 처리 시간.
## 실행: godot --headless --path . -s res://tools/scripts/polish_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m11-hint.png  (창 모드, 첫 판 안내)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	Settings.path = "user://test_settings.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.load_and_apply()
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)

	# 1) 설정: 일시정지 메뉴 → 바로 적용 + 저장
	_check(Settings.sound and Settings.shake and Settings.numbers, "기본값: 모두 켬")
	main.pause_menu.open()
	await process_frame
	var texts: Array = main.pause_menu._toggles.map(func(t): return (t[0] as Button).text)
	_check(texts == ["소리: 켬", "음악: 100%", "효과음: 100%", "화면 흔들림: 켬", "피해 숫자: 켬", "저사양 모드: 끔"], "설정 버튼: %s" % [texts])
	# 0.21.1 음악·효과음 크기 (100 → 75 → … → 끔 → 100)
	main.pause_menu.toggle("music")
	main.pause_menu.toggle("music")
	_check(Settings.music == 2 and (main.pause_menu._toggles[1][0] as Button).text == "음악: 50%", "음악 크기 50%")
	_check(is_equal_approx(Settings.level_db(2), linear_to_db(0.5)) and Settings.level_db(0) <= -79.0, "크기 → dB")
	for i in 2:
		main.pause_menu.toggle("sfx")
	main.pause_menu.toggle("sfx")
	main.pause_menu.toggle("sfx")
	_check(Settings.sfx == 0 and (main.pause_menu._toggles[2][0] as Button).text == "효과음: 끔", "효과음 끔")
	main.pause_menu.toggle("sfx")
	_check(Settings.sfx == Settings.STEPS, "끔 다음은 다시 100%")
	Settings.music = 0
	Settings.sfx = 3
	Settings.save()
	Settings.music = 4
	Settings.sfx = 4
	Settings.load_and_apply()
	_check(Settings.music == 0 and Settings.sfx == 3, "크기 저장·다시 읽기")
	Settings.music = Settings.STEPS
	Settings.sfx = Settings.STEPS
	Settings.save()
	main.pause_menu.toggle("shake")
	main.pause_menu.toggle("numbers")
	main.pause_menu.toggle("sound")
	_check(not Settings.shake and not Settings.numbers and Sfx.muted and not Fx.numbers, "끄면 바로 적용")
	_check((main.pause_menu._toggles[3][0] as Button).text == "화면 흔들림: 끔", "버튼 글자 갱신")
	main.pause_menu.close()
	main.camera._shake = 0.0
	main.camera.shake(5.0)
	_check(main.camera._shake == 0.0, "화면 흔들림 끄면 안 흔들림")
	var before := main.fx_layer.get_child_count()
	Fx.damage_number(main.fx_layer, p.global_position, 10.0)
	_check(main.fx_layer.get_child_count() == before, "피해 숫자 끄면 안 뜸")
	# 다시 읽어도 유지
	Settings.sound = true
	Settings.shake = true
	Settings.numbers = true
	Settings.load_and_apply()
	_check(not Settings.shake and not Settings.numbers and not Settings.sound, "저장된 설정 다시 읽기")
	Settings.toggle("shake")
	Settings.toggle("numbers")
	Settings.toggle("sound")

	# 2) 피해 숫자 상한
	for i in 100:
		Fx.damage_number(main.fx_layer, p.global_position, 1.0)
	_check(Fx._numbers_alive <= Fx.MAX_NUMBERS, "피해 숫자 동시 %d개 (상한 %d)" % [Fx._numbers_alive, Fx.MAX_NUMBERS])
	Fx.damage_number(main.fx_layer, p.global_position, 99.0, Color.WHITE, true)
	_check(Fx._numbers_alive == Fx.MAX_NUMBERS + 1, "치명타 숫자는 상한을 넘어도 뜬다")
	await _frames(40)
	_check(Fx._numbers_alive == 0, "사라지면 개수 줄어듦")

	# 3) 격자 범위 검색 = 전체 검색
	for i in 150:
		var e := main.enemies.spawn(goblin, p.global_position + Vector2(randf_range(-150, 150), randf_range(-150, 150)))
		e.stun(99.0)
	await _frames(2)
	var same := true
	for i in 60:
		var c := p.global_position + Vector2(randf_range(-120, 120), randf_range(-120, 120))
		var r := randf_range(4.0, 80.0)
		var fast := main.enemies.in_radius(c, r)
		var slow := main.enemies.enemies.filter(func(e): return e.body_center().distance_to(c) <= r + e.radius)
		if fast.size() != slow.size():
			same = false
			print("  다름: r=%.0f 격자 %d 전체 %d" % [r, fast.size(), slow.size()])
	_check(same, "격자 범위 검색 결과 = 전체 검색 (60회)")

	# 4) 떼가 한 점에 뭉치지 않음
	for e in main.enemies.enemies.duplicate():
		main.enemies.remove(e)
	await _frames(1)
	for i in 80:
		main.enemies.spawn(goblin, p.global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
	p._iframes = 999.0
	await _frames(120)
	var close_pairs := 0
	var es := main.enemies.enemies
	for i in es.size():
		for j in range(i + 1, es.size()):
			if es[i].global_position.distance_to(es[j].global_position) < 2.0:
				close_pairs += 1
	_check(close_pairs < 8, "80마리가 붙어도 겹친 쌍 %d개" % close_pairs)

	# 5) 적 처리 시간 (적 220마리 기준, 이 PC)
	for i in 140:
		main.enemies.spawn(goblin, p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(30, 200))
	main.enemies.profiling = true
	var total := 0
	for i in 120:
		await physics_frame
		total += main.enemies.prof[0] + main.enemies.prof[1] + main.enemies.prof[2] + main.enemies.prof[3]
	var ms := total / 120.0 / 1000.0
	_check(ms < 10.0, "적 %d마리 처리 평균 %.2f ms (기준 10)" % [main.enemies.count(), ms])
	main.enemies.profiling = false

	# 6) 휴대폰 상한
	_check(main.config.max_enemies_touch < main.config.max_enemies, "휴대폰 적 상한 %d (PC %d)" % [main.config.max_enemies_touch, main.config.max_enemies])

	# 6-1) 코드가 부르는 효과음 이름이 모두 실제로 있는지 (없으면 조용히 안 남)
	var missing := []
	var re := RegEx.create_from_string(r'Sfx\.play\("([a-z_]+)"\)')
	var dirs := ["res://src"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var text := FileAccess.get_file_as_string(d + "/" + f)
				for m in re.search_all(text):
					if not Sfx.SOUNDS.has(m.get_string(1)) and not (m.get_string(1) in missing):
						missing.append(m.get_string(1))
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
	_check(missing.is_empty(), "효과음 이름 모두 있음 (없는 것: %s)" % [missing])
	_check(main.sfx._streams.size() == Sfx.SOUNDS.size(), "효과음 %d개 불러옴" % main.sfx._streams.size())

	# 7) 첫 판 안내: 상황이 처음 생길 때 한 번씩, 다음 판엔 안 나옴
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	var tut := main.tutorial
	await _frames(45)
	_check(tut.current == "move" and tut._panel.visible, "시작하면 이동 안내: " + tut._label.text)
	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		_check(img.save_png(ProjectSettings.globalize_path(args[si + 1])) == OK, "스크린샷 저장")
	var g := main.enemies.spawn(goblin, p.global_position + Vector2(10, 0))
	var queued := false
	for i in 60:
		if tut.seen("windup") or "windup" in tut._queue:
			queued = true
			break
		await physics_frame
	_check(queued, "적이 붉게 빛나면 패링 안내 (줄 세움)")
	main.enemies.remove(g)
	p.hp = p.max_hp() * 0.5
	await _frames(2)
	_check(tut.seen("hurt") or "hurt" in tut._queue, "체력이 줄면 회피 안내")
	tut._t = 0.0
	await process_frame
	await process_frame
	_check(tut.current == "windup", "앞 안내가 끝나면 다음 안내")
	main.queue_free()
	await process_frame
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(45)
	_check(main.tutorial.current == "" or main.tutorial.current == "hurt", "다음 판엔 본 안내(이동)가 다시 안 나옴 (지금: %s)" % main.tutorial.current)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
