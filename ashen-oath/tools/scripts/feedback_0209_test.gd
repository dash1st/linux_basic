extends SceneTree
## 0.20.9 피드백 테스트: 카드 고르기 시간 제한(저절로 고름), 용병이 벽을 뚫지 않고 멀어지면 곁으로 순간이동,
## 성직자 치유 효과, 적이 가는 쪽을 봄 (손님 화면 포함)

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb0209.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(sec: float) -> void:  # 실제 시간으로
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _run() -> void:
	Terrain.props_enabled = false
	Interactions.gambler_chance = 0.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false

	var p := main.player

	# ─ 1) 카드 고르기 시간 제한 ─
	_check(LevelUpScreen.auto_secs >= 5.0, "기본 제한 %.0f초" % LevelUpScreen.auto_secs)
	LevelUpScreen.auto_secs = 0.6
	var picked := []
	var cb := func(c): picked.append(c)
	main.level_up.chosen.connect(cb)
	main._open_level_up()
	await _frames(2)
	_check(main.level_up.visible, "카드 화면이 열림")
	await _wait(1.0)
	_check(not main.level_up.visible and picked.size() == 1, "답이 없으면 저절로 한 장 고름 (%d)" % picked.size())
	main.level_up.chosen.disconnect(cb)
	LevelUpScreen.auto_secs = 0.0
	main._open_level_up()
	await _wait(0.8)
	_check(main.level_up.visible, "제한 0이면 끔 (테스트용)")
	main.level_up._pick(0)
	LevelUpScreen.auto_secs = 10.0
	paused = false

	# ─ 2) 용병: 벽을 뚫지 않음, 멀어지면 곁으로 ─
	var d := main.dungeon
	d.rebuild(4242, "rooms")
	main.terrain.populate(4242)
	await _frames(2)
	_check(main.enemies.flow != null, "미궁 방: 길 찾기 있음")
	var t := float(main.config.tile_size)
	var spots := []
	for y in range(2, int(d.floor_rect().size.y / t) - 2):
		for x in range(2, int(d.floor_rect().size.x / t) - 2):
			var q := (Vector2(x, y) + Vector2(0.5, 0.5)) * t
			if not d.is_blocked(q, 8.0):
				spots.append(q)
	var home: Vector2 = spots[spots.size() / 2]
	p.global_position = home
	var c := Companion.hire(main, "ranger")
	await _frames(2)
	_check(not d.is_blocked(c.global_position, 3.0), "고용하면 빈자리에 나타남")
	# 벽 너머 먼 자리에 두고 따라오게
	var far := home
	for q in spots:
		if q.distance_to(home) > 170.0 and q.distance_to(home) < 260.0 and not main.enemies.flow.clear_line(q, home):
			far = q
			break
	_check(far != home, "벽 너머 자리 찾음")
	c.global_position = far
	var in_wall := 0
	var near := false
	for i in 300:  # 5초
		await physics_frame
		if d.is_wall(c.global_position):
			in_wall += 1
		if c.global_position.distance_to(p.global_position) < 50.0:
			near = true
			break
	_check(in_wall == 0, "벽 속을 지나가지 않음 (%d프레임)" % in_wall)
	_check(near, "곁으로 돌아옴 (길 따라 또는 순간이동, 거리 %.0f)" % c.global_position.distance_to(p.global_position))
	# 갇힘: 매 프레임 같은 자리로 되돌려도 → 곧 순간이동
	var trap := far
	c.global_position = trap
	c._stuck = Companion.STUCK_WARP + 0.1
	await _frames(2)
	_check(c.global_position.distance_to(p.global_position) < 50.0 and not d.is_blocked(c.global_position, 3.0), "갇히면 곁 빈자리로 순간이동")
	c.queue_free()

	# ─ 3) 성직자: 치유가 눈에 띄게 ─
	var cl := Companion.hire(main, "cleric")
	p.hp = p.max_hp() * 0.5
	var hp0 := p.hp
	cl._cd = 0.0
	await _frames(3)
	var fx := main.fx_layer.get_children().filter(func(x): return x is HealFx)
	_check(p.hp > hp0, "성직자가 체력을 채움 (%.1f → %.1f)" % [hp0, p.hp])
	_check(fx.size() >= 1, "치유 빛기둥·십자 효과 (%d)" % fx.size())
	await _wait(HealFx.LIFE + 0.2)
	_check(main.fx_layer.get_children().filter(func(x): return x is HealFx).is_empty(), "효과는 잠깐 뒤 사라짐")
	cl.queue_free()

	# ─ 4) 적이 가는 쪽을 봄 ─
	# 방패기사 자동 무기가 가끔 늑대를 잡아 사라지면 스크립트 오류로 테스트가 끝나지 않고 멈췄다 (2026-12-16) → 무기 끄고 늑대는 안 죽게
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	var wolf := main.enemies.spawn(load("res://assets/data/enemies/wolf.tres"), p.global_position + Vector2(60, 0))
	wolf.hp = 1e9
	wolf.spawn_hp = 1e9
	await _frames(2)
	wolf.sprite.flip_h = false
	wolf.step(1.0 / 60.0, Vector2(-60, 0))
	_check(wolf.sprite.flip_h, "왼쪽으로 가면 왼쪽을 봄")
	wolf.step(1.0 / 60.0, Vector2(8, 60))
	_check(wolf.sprite.flip_h, "거의 아래로 가면 그대로 (떨지 않음)")
	# 손님 화면 (받은 자리로만 움직이는 적)
	main.enemies.puppet = true
	wolf.net_target = wolf.global_position + Vector2(-20, 0)
	wolf.net_vel = Vector2(-80, 0)
	wolf.net_age = 0.0
	wolf.sprite.flip_h = false
	await _frames(2)
	_check(wolf.sprite.flip_h, "손님 화면: 왼쪽으로 오면 왼쪽을 봄")
	wolf.net_vel = Vector2(80, 0)
	await _frames(2)
	_check(not wolf.sprite.flip_h, "손님 화면: 오른쪽으로 가면 오른쪽")
	main.enemies.puppet = false

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
