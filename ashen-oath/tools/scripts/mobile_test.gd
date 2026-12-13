extends SceneTree
## 모바일 터치 조작 테스트. 반드시 --touch 인자와 함께 실행 (터치 기기처럼 동작).
## 실행: godot --headless --path . -s res://tools/scripts/mobile_test.gd -- --touch
## 스크린샷 (와이드 휴대폰 20:9 비율): ... -- --touch --shot res://production/qa/evidence/mobile.png

var _fails := 0
var main: Main
var tc: TouchControls


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"  # 실제 기록을 건드리지 않게
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _btn(action: String) -> TouchButton:
	for b in tc.buttons:
		if b.action == action:
			return b
	return null


func _tap(index: int, action: String, hold_frames: int = 2) -> void:
	var c := _btn(action).center()
	tc.touch(index, c, true)
	await _frames(hold_frames)
	tc.touch(index, c, false)
	await _frames(1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	if shot >= 0:
		DisplayServer.window_set_size(Vector2i(1800, 810))  # 20:9
		await _frames(3)
	_check(UiKit.is_touch(), "터치 모드 (--touch)")
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	tc = main.touch
	_check(tc != null and tc.visible, "터치 조작 표시")
	_check(not main.hud._slot_root.visible, "HUD 액션 칸은 숨김 (터치 버튼이 대신)")
	var p := main.player
	var view := tc._view.size
	print("화면 크기 %s" % view)

	# 1) 조이스틱: 왼쪽을 누르고 오른쪽으로 끌기
	var start := p.global_position
	var o := Vector2(60, view.y - 60)
	tc.touch(0, o, true)
	tc.drag(0, o + Vector2(40, 0))
	await _frames(40)
	_check(p.global_position.x > start.x + 30.0, "조이스틱으로 오른쪽 이동 (%.0f px)" % (p.global_position.x - start.x))
	_check(tc.stick_vector().x > 0.9, "조이스틱 값 %.2f" % tc.stick_vector().x)
	# 2) 끌고 있는 채로 회피 버튼 (두 손가락)
	await _tap(1, "dodge")
	_check(p.is_rolling() or p.roll_charges == 0, "이동 중 다른 손가락으로 회피")
	tc.touch(0, o, false)
	await _frames(40)
	_check(p.velocity.length() < 1.0, "손을 떼면 멈춤")
	_check(not Input.is_action_pressed("move_right"), "이동 입력 해제")

	# 3) 패링 버튼 누르고 있기 = 막기
	var pc := _btn("parry").center()
	tc.touch(2, pc, true)
	await _frames(3)
	_check(p.blocking, "패링 버튼 누르고 있으면 막기")
	tc.touch(2, pc, false)
	await _frames(2)
	_check(not p.blocking, "떼면 막기 해제")

	# 4) Q 버튼
	await _tap(3, "skill_1")
	_check(main.skills.skills[0].cd > 0.0, "Q 버튼으로 돌진")
	# 5) 오른쪽 빈 곳은 조이스틱이 아님
	tc.touch(4, Vector2(view.x * 0.6, 40), true)
	_check(tc.stick_index == -1, "오른쪽 빈 곳 터치는 무시")
	tc.touch(4, Vector2(view.x * 0.6, 40), false)

	# 6) 일시정지 버튼
	await _tap(5, "pause")
	await process_frame
	_check(paused and main.pause_menu.is_open(), "II 버튼 → 일시정지")
	main.pause_menu.close()
	await process_frame
	_check(not paused, "계속하기")

	# 7) 레벨업 화면이 뜨면 누르고 있던 입력 해제
	tc.touch(6, o, true)
	tc.drag(6, o + Vector2(0, -30))
	await _frames(2)
	main.add_xp(main.config.xp_to_next(main.level))
	await process_frame
	await process_frame
	_check(tc.stick_index == -1 and not Input.is_action_pressed("move_up"), "레벨업 화면에서 조이스틱 해제")
	_check(not tc.visible, "레벨업 중 터치 버튼 숨김")
	main.level_up._pick(0)
	await _frames(2)

	# 8) 화면 위쪽 글자와 일시정지 버튼이 겹치지 않음 (웹에서 "보스 m:ss"를 가리던 것)
	var pause_r := tc.pause_button.get_global_rect()
	var hud := main.hud
	var overlap := []
	for l: Label in [hud.boss_timer_label, hud.time_label, hud.floor_label, hud.level_label, hud.hp_label]:
		var lr := Rect2(l.global_position, l.get_minimum_size())
		if lr.intersects(pause_r):
			overlap.append(l.text)
	_check(overlap.is_empty(), "일시정지 버튼이 위쪽 글자를 안 가림 %s" % [overlap])

	if shot >= 0 and shot + 1 < args.size():
		await _screenshot(args[shot + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.get_height() < 500:
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _screenshot(path: String) -> void:
	main.spawner.enabled = true
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.elapsed = 100.0
	for i in 40:
		main.spawner.spawn_one()
	var o := Vector2(70, tc._view.size.y - 70)
	tc.touch(0, o, true)
	tc.drag(0, o + Vector2(22, -10))
	tc.touch(1, _btn("parry").center(), true)
	for i in 240:
		if main.level_up.visible:
			main.level_up._pick(0)
			tc.touch(0, o, true)
			tc.drag(0, o + Vector2(22, -10))
			tc.touch(1, _btn("parry").center(), true)
		main.player.hp = main.player.max_hp()
		await physics_frame
	await _save(path)
	tc.release_all()
