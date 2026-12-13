extends SceneTree
## M1 전투 테스트: 처치 → 보석 → 경험치 → 레벨업 카드 → 화염구 → 접촉 피해 → 사망 화면 → 웨이브 생성.
## 실행: godot --headless --path . -s res://tools/scripts/combat_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m1-combat.png  (창 모드)

var _fails := 0
var main: Main


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"  # 실제 기록을 건드리지 않게
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## cond가 참이 될 때까지 최대 n 프레임 기다린다
func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _run() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	Fx.enabled = true
	var p := main.player
	var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")

	# 1) 방패 밀치기로 고블린 처치
	_check(main.loadout.weapons.has("shield_bash"), "시작 무기 = 방패 밀치기")
	p.facing = Vector2.RIGHT
	main.enemies.spawn(goblin, p.global_position + Vector2(18, 0))
	var killed := await _until(func(): return main.kills >= 1, 180)
	_check(killed, "방패 밀치기로 고블린 처치 (kills=%d)" % main.kills)
	_check(main.gems.gems.size() == 1, "경험치 보석 1개 떨어짐")

	# 2) 보석 흡수
	var got := await _until(func(): return main.xp > 0.0, 120)
	_check(got and main.gems.gems.is_empty(), "보석 흡수 → 경험치 %.0f" % main.xp)

	# 3) 레벨업 카드
	main.add_xp(main.config.xp_to_next(main.level) - main.xp)
	await process_frame
	_check(main.level == 2, "레벨 2 도달")
	_check(paused and main.level_up.visible, "레벨업 화면 열림 + 일시정지")
	_check(main.level_up._choices.size() == 3, "카드 3장")
	main.level_up._pick(0)
	await process_frame
	_check(not paused and not main.level_up.visible, "카드 선택 후 재개")

	# 4) 화염구
	if not main.loadout.weapons.has("fireball"):
		main.loadout.add_weapon("fireball")
	var before := main.kills
	main.enemies.spawn(goblin, p.global_position + Vector2(-110, 0))
	var fb_kill := await _until(func(): return main.kills > before, 240)
	_check(fb_kill, "화염구로 멀리 있는 고블린 처치")

	# 5) 레벨업 여러 번 몰아서
	main.add_xp(500.0)
	var opened := 0
	while main.level_up.visible and opened < 50:
		opened += 1
		main.level_up._pick(randi() % main.level_up._choices.size())
		await process_frame
	_check(not paused and opened >= 2, "연속 레벨업 %d번 처리, Lv %d" % [opened, main.level])

	# 6) 접촉 피해 (무기 잠시 끄기)
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	var hp0 := p.hp
	var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")
	main.enemies.spawn(orc, p.global_position + Vector2(4, 0))
	var hit := await _until(func(): return p.hp < hp0, 60)
	_check(hit, "적과 닿으면 피해 (%.0f → %.0f)" % [hp0, p.hp])
	var hp1 := p.hp
	await _frames(10)
	_check(p.hp >= hp1, "무적 시간 동안 추가 피해 없음 (재생 패시브로 늘 수는 있음) (%.1f → %.1f)" % [hp1, p.hp])

	# 7) 사망 → 결과 화면
	await _frames(5)
	p._iframes = 0.0  # 오크가 계속 붙어 있어 무적이 이어지므로 초기화
	p.hurt(9999.0)
	_check(p.dead, "체력 0 → 사망")
	var go := await _until(func(): return main.game_over.visible, 120)
	_check(go, "결과 화면 표시")
	paused = false
	main.game_over.visible = false

	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	if shot >= 0 and shot + 1 < args.size():
		await _screenshot(args[shot + 1])

	# 8) 웨이브 생성 (새 판)
	main.queue_free()
	await process_frame
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.elapsed = 200.0  # 해골·오크도 나오는 시간대
	main.spawner.elapsed = 200.0
	for i in 40:
		main.spawner.spawn_one()
	var ids := {}
	var inside := true
	for e in main.enemies.enemies:
		ids[e.def.id] = true
		if main.dungeon.is_blocked(e.global_position, 0.0):
			inside = false
	_check(main.enemies.count() >= 35, "웨이브 생성 %d마리" % main.enemies.count())
	_check(inside, "모두 바닥 안·장애물 밖에서 생성")
	_check(ids.size() >= 2, "여러 종류 등장: %s" % ", ".join(ids.keys()))

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## 새 판에서 20초쯤 싸우는 장면을 찍는다 (레벨업은 자동 선택)
func _screenshot(res_path: String) -> void:
	main.queue_free()
	await process_frame
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.loadout.add_weapon("fireball")
	main.elapsed = 90.0
	var dirs := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	for step in 1200:
		if main.level_up.visible:
			main.level_up._pick(0)
		var d: Vector2 = dirs[(step / 150) % 4]
		Input.action_release("move_right"); Input.action_release("move_left")
		Input.action_release("move_up"); Input.action_release("move_down")
		if d.x > 0: Input.action_press("move_right")
		if d.x < 0: Input.action_press("move_left")
		if d.y > 0: Input.action_press("move_down")
		if d.y < 0: Input.action_press("move_up")
		main.player.hp = main.player.max_hp()  # 찍는 동안 죽지 않게
		await physics_frame
	for a in ["move_right", "move_left", "move_up", "move_down"]:
		Input.action_release(a)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var path := ProjectSettings.globalize_path(res_path)
	_check(img.save_png(path) == OK, "스크린샷 저장 " + path)
	# 레벨업 화면도 한 장
	main.add_xp(main.config.xp_to_next(main.level))
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	img = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	path = path.replace(".png", "-levelup.png")
	_check(img.save_png(path) == OK, "스크린샷 저장 " + path)
	main.level_up._pick(0)
	paused = false
