extends SceneTree
## 0.18 Phase 1 테스트: 패링 줌 펀치·충격파(일반 적만)·소리 3겹, 터치 패링 보정, 선입력 버퍼, 배경 드론·심장박동.
## 실행: godot --headless --path . -s res://tools/scripts/feel_test.gd   (터치 보정까지: 끝에 -- --touch)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _start() -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for id in main.loadout.weapons.keys():
		(main.loadout.weapons[id] as Weapon).queue_free()
	main.loadout.weapons.clear()


func _parry_from(attacker: Enemy) -> bool:
	p.parry_lock = 0.0
	p.try_parry()
	var before := p.hp
	p.hurt(5.0, attacker.global_position, attacker)
	return p.hp == before


func _run() -> void:
	await _start()
	var cfg := main.config

	# 1) 패링 줌 펀치: 1.0 → 1.08 → 1.0 (실제 시간 0.15초)
	var atk := main.enemies.spawn(goblin, p.global_position + Vector2(16, 0))
	var near := main.enemies.spawn(goblin, p.global_position + Vector2(-40, 0))
	var mid := main.enemies.spawn(orc, p.global_position + Vector2(0, 70))
	var far := main.enemies.spawn(goblin, p.global_position + Vector2(200, 0))
	var q := SpiderQueen.new()
	main.enemies.spawn(load("res://assets/data/enemies/spider_queen.tres"), p.global_position + Vector2(0, -60), q)
	q.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
	for e in [near, mid, far, q]:
		e.stun_t = 0.0
	for i in 30:  # 시작 직후 첫 프레임은 시간 간격이 커서 0.15초 줌이 한 프레임에 끝난다
		await process_frame
	for e in [near, mid, far, q]:
		e.stun_t = 0.0
	var near0 := near.global_position
	_check(_parry_from(atk), "패링 성공 (피해 없음)")
	var peak := 1.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 400:
		peak = maxf(peak, main.camera.zoom.x)
		await process_frame
	_check(peak > 1.05 and peak <= cfg.parry_zoom + 0.001, "줌 펀치 최고 %.3f (목표 %.2f)" % [peak, cfg.parry_zoom])
	_check(is_equal_approx(main.camera.zoom.x, 1.0), "줌 원래대로 1.0")

	# 2) 충격파: 반경 안 일반 적만 밀리고 기절, 보스·먼 적은 그대로
	_check(near.global_position.distance_to(p.global_position) > near0.distance_to(p.global_position) + 4.0,
		"가까운 고블린이 밀려남 (%.0f → %.0f)" % [near0.distance_to(p.global_position), near.global_position.distance_to(p.global_position)])
	_check(near.stun_t > 0.0 or near.global_position.distance_to(near0) > 4.0, "가까운 고블린 기절/밀림")
	var n := ParryFeedback.shockwave(main, p.global_position, cfg.parry_shock_radius)
	_check(n >= 2, "충격파 일반 적 %d마리" % n)
	_check(near.stun_t > 0.0 and mid.stun_t > 0.0, "반경 안 고블린·오크 기절")
	_check(far.stun_t <= 0.0, "반경 밖(200px) 적은 그대로")
	_check(q.stun_t <= 0.0, "보스(거미 여왕)는 충격파에 기절 안 함")

	# 3) 소리 3겹이 있음
	for s in ["parry", "parry_ring", "parry_thump"]:
		_check(Sfx.SOUNDS.has(s) and ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % s), "효과음 %s" % s)

	# 4) 터치 패링 보정
	p.parry_lock = 0.0
	p.try_parry()
	var expect := p.hero.parry_window + p.stats.parry_bonus + (cfg.touch_parry_bonus if UiKit.is_touch() else 0.0)
	_check(is_equal_approx(p.parry_window, expect), "패링 판정 %.2f초 (터치 %s)" % [p.parry_window, UiKit.is_touch()])
	_check(cfg.touch_parry_bonus >= 0.05, "터치 보정 +%.2f초" % cfg.touch_parry_bonus)

	# 5) 선입력: 구르는 중 패링 → 끝나는 즉시 패링 / 잠금 중 구르기 → 바로 가능해지면 구르기
	p.parry_window = 0.0
	p.parry_lock = 0.0
	p.roll_charges = 2
	while Engine.time_scale < 1.0:  # 앞 패링의 슬로우가 끝날 때까지
		await process_frame
	p.try_roll()
	# 구르기가 선입력 시간보다 조금 덜 남았을 때 패링을 누른다
	while p.rolling > cfg.input_buffer * 0.6:
		await physics_frame
	p.press_parry()
	_check(p.buf_parry > 0.0 and p.parry_window <= 0.0, "구르는 중 패링 → 선입력 기억")
	var fired := false
	for i in 20:
		await physics_frame
		if p.parry_window > 0.0:
			fired = true
			break
	_check(fired, "구르기 끝나자 선입력 패링 실행")
	# 선입력은 시간이 지나면 사라짐
	p.parry_lock = 5.0
	p.press_parry()
	await _frames(int(cfg.input_buffer * 60) + 4)
	_check(p.buf_parry <= 0.0, "선입력 %.2f초 지나면 사라짐" % cfg.input_buffer)
	p.parry_lock = 0.0

	# 6) 배경 드론·심장박동
	_check(main.ambience.current.begins_with("amb_low"), "1층 드론 " + main.ambience.current)
	main._build_floor(3)
	await _frames(2)
	_check(main.ambience.current.begins_with("amb_dark"), "3층 드론 " + main.ambience.current)
	_check(not main.ambience.heartbeat_on, "체력 가득이면 심장박동 없음")
	p.hp = p.max_hp() * 0.1
	var b0 := main.ambience.beats
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1300:
		await process_frame
	_check(main.ambience.heartbeat_on and main.ambience.beats - b0 >= 2, "체력 10%%: 심장박동 %d번 (1.3초)" % (main.ambience.beats - b0))

	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
