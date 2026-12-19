extends SceneTree
## M5 테스트: 2층 석상 골렘(단단함·패링 기절 → 룬·바위 되받기·균열 띠), 3층 리치(성물함 무적·탄막·소환·순간이동·죽음의 장판),
## 층별 새 적(임프 2층~, 거대 좀비 3층~), 기록 저장.
## 실행: godot --headless --path . -s res://tools/scripts/floor_boss_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m5-golem.png  (창 모드, 골렘·리치·타이틀 기록)

var _fails := 0
var main: Main
var p: Player
var imp: EnemyDef = load("res://assets/data/enemies/imp.tres")
var zombie: EnemyDef = load("res://assets/data/enemies/big_zombie.tres")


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


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _start(floor_n: int, hero_id: String = "knight") -> Boss:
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
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	if floor_n > 1:
		main._build_floor(floor_n)
		main.spawner.enabled = false
		await _frames(2)
	var b := main.start_boss()
	main.spawner.enabled = false
	return b


func _calm(b: Boss, offset: Vector2) -> void:
	b._special_t = 999.0  # 0.23 보스 특수기가 예고 개수를 바꾸지 않게
	for e in main.enemies.enemies.duplicate():
		if e != b and not (b is Lich and (b as Lich).phylacteries.has(e)):
			main.enemies.remove(e)
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in main.floor_layer.get_children():
		if c is Telegraph or c is DeathZone:
			c.queue_free()
	b.stun_t = 0.0
	b.windup_t = 0.0
	if b is StoneGolem:
		(b as StoneGolem).exposed_t = 0.0
		(b as StoneGolem)._to_chase(99.0)
		(b as StoneGolem)._swipe_cd = 99.0
	if b is Lich:
		(b as Lich)._to_float()
		(b as Lich)._next = 99.0
		(b as Lich)._blink_cd = 99.0
	p.global_position = main.dungeon.center()
	b.global_position = p.global_position + offset
	b.knock = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(30)
	p.hp = p.max_hp()
	p._iframes = 0.0
	b.global_position = p.global_position + offset


func _projectiles() -> Array:
	return main.fx_layer.get_children().filter(func(c): return c is EnemyProjectile and not c.is_queued_for_deletion())


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))

	# ── 석상 골렘 ──
	var g := await _start(2) as StoneGolem
	_check(g != null and g.boss_name == "석상 골렘", "2층 보스 = 석상 골렘")
	_check(is_equal_approx(g.hp, g.def.max_hp * 1.5), "골렘 체력 %.0f (2층 x1.5)" % g.hp)

	# 1) 평소엔 단단함
	await _calm(g, Vector2(80, 0))
	var hp0 := g.hp
	g.take_damage(100.0)
	_check(is_equal_approx(hp0 - g.hp, 10.0), "룬 안 보이면 피해 90%% 감소 (100 → %.0f)" % (hp0 - g.hp))

	# 2) 휘두르기 패링 → 기절 + 룬
	await _calm(g, Vector2(28, 0))
	g.force("swipe")
	await _until(func(): return g.state == StoneGolem.S.SWIPE and g.windup_t < 0.1 and g.windup_t > 0.0, 90)
	p.try_parry()
	var parried := await _until(func(): return main.parries >= 1, 20)
	_check(parried and p.hp == p.max_hp(), "휘두르기 패링")
	_check(g.stun_t > 1.0 and g.is_exposed(), "기절 + 룬 노출 (%.1f초)" % g.exposed_t)
	hp0 = g.hp
	g.take_damage(100.0)
	_check(is_equal_approx(hp0 - g.hp, 100.0), "룬 노출 중 피해 그대로")

	# 3) 휘두르기 맞음
	await _calm(g, Vector2(28, 0))
	g.force("swipe")
	_check(await _until(func(): return p.hp < p.max_hp(), 90), "패링 안 하면 맞음 (%.0f)" % (p.max_hp() - p.hp))

	# 4) 바위 → 패링 → 되돌아가 3초 기절
	await _calm(g, Vector2(110, 0))
	main.enemies.spawn(imp, p.global_position + Vector2(-40, 0)).stun(30.0)  # 더 가까운 적이 있어도 석상에게 간다
	g.force("throw")
	var thrown := await _until(func(): return _projectiles().any(func(b): return b.kind == "rock"), 90)
	_check(thrown, "바위 던지기")
	var rock: EnemyProjectile = _projectiles()[0]
	await _until(func(): return not is_instance_valid(rock) or rock.global_position.distance_to(p.body_center()) < 14.0, 150)
	hp0 = g.hp
	p.try_parry()
	var returned := await _until(func(): return g.stun_t > 2.0, 120)
	_check(returned and g.is_exposed(), "바위를 패링 → 석상 3초 기절 + 룬 (%.1f초)" % g.stun_t)
	_check(hp0 - g.hp > 30.0, "되돌아간 바위 큰 피해 %.0f" % (hp0 - g.hp))

	# 5) 내리찍기 띠: 위에 있으면 맞고, 옆으로 비키면 안 맞음, 뒤에 룬 노출
	await _calm(g, Vector2(60, 0))
	g.force("slam")
	await _frames(3)
	var band := main.floor_layer.get_children().filter(func(c): return c is Telegraph and c.width > 0.0)
	_check(band.size() == 1, "균열 띠 예고")
	await _until(func(): return g.state == StoneGolem.S.SLAM_RECOVER, 90)
	_check(p.hp < p.max_hp(), "띠 위면 맞음 (%.0f)" % (p.max_hp() - p.hp))
	_check(g.is_exposed(), "내리찍기 뒤 룬 노출")
	await _calm(g, Vector2(60, 0))
	g.force("slam")
	await _frames(10)
	p.global_position += Vector2(0, 40)  # 띠 옆으로
	await _until(func(): return g.state == StoneGolem.S.SLAM_RECOVER, 90)
	_check(p.hp == p.max_hp(), "띠 밖으로 피하면 안 맞음")

	# 6) 2위상
	await _calm(g, Vector2(60, 0))
	g.exposed_t = 5.0
	g.take_damage(g.hp - g.max_hp_value * 0.49)
	_check(g.phase == 2, "골렘 2위상")
	await _calm(g, Vector2(60, 0))
	g.force("slam")
	await _frames(3)
	_check(main.floor_layer.get_children().filter(func(c): return c is Telegraph and c.width > 0.0).size() == 3, "2위상 균열 3줄")

	# ── 리치 ──
	var l := await _start(3, "elementalist") as Lich
	_check(l != null and l.boss_name == "리치", "3층 보스 = 리치")
	_check(l.alive_phylacteries().size() == 3 and l.shielded(), "성물함 3개 → 무적")
	await _calm(l, Vector2(110, 0))
	hp0 = l.hp
	l.take_damage(500.0)
	_check(l.hp == hp0, "성물함 있으면 피해 0")
	for ph in l.alive_phylacteries():
		ph.take_damage(99999.0)
	await _frames(2)
	_check(not l.shielded(), "성물함 다 부수면 무적 해제")
	l.take_damage(100.0)
	_check(l.hp < hp0, "이제 피해 들어감")

	# 7) 탄막
	await _calm(l, Vector2(110, 0))
	l.force("volley")
	_check(await _until(func(): return _projectiles().size() == 10, 90), "마법탄 10발")

	# 8) 해골 소환
	await _calm(l, Vector2(110, 0))
	l.force("summon")
	await _frames(3)
	_check(main.floor_layer.get_children().filter(func(c): return c is Telegraph).size() == 3, "소환 자리 예고 3곳")
	var summoned := await _until(func(): return main.enemies.enemies.filter(func(e): return e.def.id == "skeleton").size() == 3, 90)
	_check(summoned, "해골 병사 3마리")

	# 9) 가까이 가면 순간이동
	await _calm(l, Vector2(30, 0))
	l._blink_cd = 0.0
	await _frames(3)
	_check(l.global_position.distance_to(p.global_position) > 100.0, "붙으면 순간이동 (%.0f px)" % l.global_position.distance_to(p.global_position))

	# 10) 2위상: 성물함 2개 + 죽음의 장판
	await _calm(l, Vector2(110, 0))
	l.take_damage(l.hp - l.max_hp_value * 0.49)
	_check(l.phase == 2 and l.alive_phylacteries().size() == 2, "2위상: 성물함 2개 다시")
	var zone := l.death_zone()
	_check(zone.safe.size() == 3, "안전지대 3곳")
	p.global_position = zone.global_position + zone.safe[0]
	await _until(func(): return zone._done, 200)
	_check(p.hp == p.max_hp(), "안전지대 안이면 무사")
	await _calm(l, Vector2(110, 0))
	zone = l.death_zone()
	# 모든 안전지대에서 가장 먼, 원 안의 빈 자리 (예전엔 중심 근처를 골라 가끔 안전지대 안이었다)
	var bad := zone.global_position
	var best := -1.0
	for gx in range(-6, 7):
		for gy in range(-6, 7):
			var c := zone.global_position + Vector2(gx, gy) * 12.0
			if zone.is_safe(c) or main.dungeon.is_blocked(c, 8.0):
				continue
			var far := 1e9
			for s in zone.safe:
				far = minf(far, DeathZone._flat(c - zone.global_position - s).length())
			if far > best:
				best = far
				bad = c
	p.global_position = bad
	_check(not zone.is_safe(bad), "시험 자리는 안전지대 밖 (가장 가까운 안전지대까지 %.0f)" % best)
	await _until(func(): return zone._done, 200)
	_check(p.hp < p.max_hp(), "밖이면 큰 피해 (%.0f)" % (p.max_hp() - p.hp))

	# ── 층별 새 적 ──
	main.spawner.floor_num = 1
	main.spawner.elapsed = 400.0
	var ids := {}
	for i in 400:
		ids[main.spawner.pick_def().id] = true
	_check(not ids.has("imp") and not ids.has("big_zombie"), "1층엔 임프·거대 좀비 없음")
	main.spawner.floor_num = 2
	ids.clear()
	for i in 400:
		ids[main.spawner.pick_def().id] = true
	_check(ids.has("imp") and not ids.has("big_zombie"), "2층부터 임프")
	main.spawner.floor_num = 3
	ids.clear()
	for i in 600:
		ids[main.spawner.pick_def().id] = true
	_check(ids.has("big_zombie"), "3층부터 거대 좀비")
	var z := main.enemies.spawn(zombie, p.global_position + Vector2(150, 0))
	_check(z.sprite.sprite_frames.get_frame_count("run") > 0 and is_equal_approx(z.hp, zombie.max_hp * 2.0), "거대 좀비 생성 (체력 %.0f)" % z.hp)

	# ── 기록 ──
	_check(GameState.record_text("knight") == "기록 없음", "처음엔 기록 없음")
	_check(GameState.submit("knight", {"floor": 1, "time": 200.0}), "첫 판 = 새 기록")
	_check(not GameState.submit("knight", {"floor": 1, "time": 100.0}), "같은 층 더 짧게 버티면 기록 아님")
	_check(GameState.submit("knight", {"floor": 2, "time": 150.0}), "더 깊이 가면 새 기록")
	_check(GameState.record_text("knight") == "최고 2층 · 2:30", "기록 글자: " + GameState.record_text("knight"))
	_check(GameState.submit("knight", {"floor": 3, "time": 900.0, "victory": true}), "정복 = 새 기록")
	_check(GameState.submit("knight", {"floor": 3, "time": 800.0, "victory": true}), "더 빨리 정복 = 새 기록")
	var rec := GameState.record("knight")
	_check(rec["runs"] == 5 and rec["wins"] == 2 and GameState.record_text("knight") == "정복 2회 · 최단 13:20", "기록: " + GameState.record_text("knight"))
	_check(GameState.record_text("elementalist") == "기록 없음", "직업마다 따로")

	# 사망하면 저장되고 결과에 새 기록 표시
	await _start(1, "elementalist")
	p.hurt(99999.0)
	await _until(func(): return main.game_over.visible, 200)
	var shown := main.game_over.find_children("*", "Label", true, false).any(func(c): return (c as Label).text == "새 기록!")
	_check(shown and GameState.record("elementalist")["runs"] == 1, "사망 → 기록 저장 + '새 기록!'")
	paused = false

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


func _run_frames(n: int, stop: Callable = Callable()) -> void:
	for i in n:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
		if stop.is_valid() and stop.call():
			return


func _screenshot(path: String) -> void:
	# 골렘: 바위 되받아 룬 노출 + 2위상 균열 띠
	var g := await _start(2) as StoneGolem
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.spawner.enabled = true
	g.global_position = p.global_position + Vector2(70, -10)
	g.exposed_t = 3.0
	g.take_damage(g.hp - g.max_hp_value * 0.49)
	g.stun_t = 0.0
	await _run_frames(60)
	g.force("slam")
	await _run_frames(120, func(): return g.state == StoneGolem.S.SLAM and g._state_t < 0.4)
	await _save(path)
	# 리치: 성물함 줄 + 죽음의 장판
	var l := await _start(3, "elementalist") as Lich
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.spawner.enabled = true
	l.global_position = p.global_position + Vector2(90, -20)
	await _run_frames(90)
	l.take_damage(0.0)
	for ph in l.alive_phylacteries():
		ph.take_damage(99999.0)
	l.take_damage(l.hp - l.max_hp_value * 0.49)
	await _run_frames(150, func(): return main.floor_layer.get_children().any(func(c): return c is DeathZone and c.progress() > 0.5))
	await _save(path.replace("golem", "lich"))
	# 타이틀 기록
	main.queue_free()
	await process_frame
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	for i in 5:
		await process_frame
	await _save(path.replace("golem", "title"))
