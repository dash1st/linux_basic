extends SceneTree
## M0 스모크 테스트: 메인 씬 로드 → 이동 입력 → 이동·벽 충돌·카메라 추적 확인.
## 실행: godot --headless --path . -s res://tools/scripts/smoke_test.gd
## 스크린샷: godot --path . -s res://tools/scripts/smoke_test.gd -- --shot res://production/qa/evidence/m0.png

var _fails := 0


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


func _run() -> void:
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false  # 이동 테스트만 — 적 없이
	var p := main.player
	var start := p.global_position
	_check(main.dungeon.floor_rect().has_point(start), "플레이어가 바닥 안에서 시작")

	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	_check(p.global_position.x > start.x + 50.0, "오른쪽 이동 (%.1f px)" % (p.global_position.x - start.x))
	_check(p.velocity.length() <= p.hero.max_speed + 0.01, "최고 속도 제한")
	_check(p.facing.x > 0.9, "바라보는 방향 갱신")

	await _frames(30)
	_check(p.velocity.length() < 1.0, "입력 해제 후 정지")

	# 대각선은 빠르지 않아야 함
	Input.action_press("move_down")
	Input.action_press("move_left")
	await _frames(40)
	_check(p.velocity.length() <= p.hero.max_speed + 0.01, "대각선 속도도 제한")
	Input.action_release("move_down")
	Input.action_release("move_left")

	# 벽 충돌: 위로 오래 밀기 (기둥에 막힐 수 있으니 바닥 안에만 있으면 됨)
	Input.action_press("move_up")
	await _frames(600)
	Input.action_release("move_up")
	var r := main.dungeon.floor_rect()
	_check(r.has_point(p.global_position), "벽 밖으로 못 나감 (y=%.1f)" % p.global_position.y)

	await _frames(60)
	_check(main.camera.global_position.distance_to(p.global_position) < 200.0, "카메라가 플레이어 근처")

	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	if shot >= 0 and shot + 1 < args.size():
		# 윗벽·기둥이 같이 보이도록 위쪽 벽 근처로 이동
		Input.action_press("move_right")
		await _frames(50)
		Input.action_release("move_right")
		Input.action_press("move_down")
		await _frames(40)
		Input.action_release("move_down")
		await _frames(20)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)  # 보기 좋게 3배
		var path := ProjectSettings.globalize_path(args[shot + 1])
		var err := img.save_png(path)
		_check(err == OK, "스크린샷 저장 " + path)

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
