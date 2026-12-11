extends SceneTree
## M3 2차 테스트: 직업 선택·원소술사(점멸·순간이동·원소·유성우), 새 카드 7종, 상호작용(상자·함정·제단).
## 실행: godot --headless --path . -s res://tools/scripts/hero_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m3-heroes.png  (창 모드, 타이틀 + 원소술사 전투)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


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


func _start(hero_id: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	GameState.hero_id = hero_id
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _clear() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(20)


func _stunned(def: EnemyDef, offset: Vector2) -> Enemy:
	var e := main.enemies.spawn(def, p.global_position + offset)
	e.stun(30.0)
	return e


func _run() -> void:
	# 0) 타이틀 직업 선택
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check(title._cards.size() == TitleScreen.HERO_ORDER.size(), "타이틀 직업 카드 %d장" % title._cards.size())
	title._select(1)
	_check(TitleScreen.HERO_ORDER[title.selected] == "elementalist", "오른쪽 = 원소술사 선택")
	title.queue_free()

	# 1) 원소술사 기본
	await _start("elementalist")
	_check(p.hero.id == "elementalist" and p.hero.sprite == "wizzard_m", "원소술사 (그림 %s)" % p.hero.sprite)
	_check(main.loadout.weapons.has("fireball") and not main.loadout.weapons.has("shield_bash"), "시작 무기 화염구")
	_check(p.max_hp() == 80.0, "체력 80")
	_check(main.skills.skills[0].def.id == "blink" and main.skills.skills[2].def.id == "meteor", "스킬: 순간이동·원소 전환·유성우")
	_check(Enemy.element == "fire", "처음 원소 = 불")

	# 2) 점멸 회피 (회전 없음, 짧고 멀리)
	await _clear()
	var start := p.global_position
	p.try_roll()
	await _frames(3)
	_check(is_zero_approx(p.sprite.rotation), "점멸은 회전하지 않음")
	await _until(func(): return not p.is_rolling(), 20)
	_check(p.global_position.distance_to(start) > 40.0, "점멸 거리 %.0f px" % p.global_position.distance_to(start))

	# 3) 순간이동 + 출발 지점 폭발
	await _clear()
	start = p.global_position
	var g := _stunned(goblin, Vector2(0, -4))
	_check(main.skills.try_use(0), "Q 순간이동")
	_check(p.global_position.distance_to(start) > 60.0, "순간이동 %.0f px" % p.global_position.distance_to(start))
	_check(not is_instance_valid(g) or g.dead or g.hp < goblin.max_hp, "떠난 자리 폭발로 피해")

	# 4) 원소: 불 → 화상, 얼음 → 둔화, 번개
	await _clear()
	var o := _stunned(orc, Vector2(40, 0))
	o.take_damage(10.0)
	_check(o.burn_t > 0.0, "불: 화상")
	var hp_b := o.hp
	await _frames(40)
	_check(o.hp < hp_b, "화상 지속 피해 %.1f" % (hp_b - o.hp))
	main.skills.skills[1].cd = 0.0
	_check(main.skills.try_use(1) and Enemy.element == "ice", "E → 얼음")
	o.take_damage(1.0)
	_check(o.slow_t > 0.0 and o.speed_mult() < 1.0, "얼음: 둔화")
	main.skills.skills[1].cd = 0.0
	main.skills.try_use(1)
	_check(Enemy.element == "lightning", "E → 번개")
	main.skills.skills[1].cd = 0.0
	main.skills.try_use(1)
	_check(Enemy.element == "fire", "E → 다시 불")

	# 5) 유성우
	await _clear()
	var ring: Array[Enemy] = []
	for i in 6:
		ring.append(_stunned(orc, Vector2.from_angle(TAU * i / 6.0) * 60.0))
	main.skills.add_rage(1000.0)
	_check(main.skills.try_use(2), "R 유성우")
	await _frames(200)
	var hurt := 0
	for e in ring:
		if not is_instance_valid(e) or e.dead or e.hp < orc.max_hp:
			hurt += 1
	_check(hurt >= 4, "유성이 적 %d/6에게 명중" % hurt)

	# 6) 방패기사로 돌아가면 원소 없음
	await _start("knight")
	_check(Enemy.element == "" and p.hero.id == "knight", "방패기사: 원소 효과 없음")

	# 7) 새 무기 3종
	for id in ["lightning", "frost_orbit", "dagger"]:
		await _clear()
		var w := main.loadout.add_weapon(id)
		var t := _stunned(goblin, Vector2(30, -2) if id != "frost_orbit" else Vector2(28, 6))
		var hit := await _until(func(): return not is_instance_valid(t) or t.dead or t.hp < goblin.max_hp, 180)
		_check(hit, "%s: 적에게 피해" % w.def.display_name)
		w.set_physics_process(false)
		w.visible = false

	# 8) 새 패시브
	await _clear()
	main.stats.apply("crit", 1.0)
	_check(is_equal_approx(main.stats.crit_chance, 0.75), "치명타 확률 상한 75%")
	Enemy.crit_chance = 1.0  # 판정을 확정으로 (Main이 다음 프레임에 되돌림)
	var c := _stunned(orc, Vector2(40, 0))
	c.take_damage(5.0)
	_check(is_equal_approx(c.hp, orc.max_hp - 10.0), "숫돌: 치명타 피해 2배 (남은 체력 %.1f / %.0f)" % [c.hp, orc.max_hp])
	main.stats.crit_chance = 0.0
	Enemy.crit_chance = 0.0
	var pw := p.hero.parry_window
	main.stats.apply("parry", 0.03)
	p.parry_lock = 0.0
	p.try_parry()
	_check(is_equal_approx(p.parry_window, pw + 0.03), "패링 부적: 판정 %.2f초" % p.parry_window)
	var xp0 := main.xp
	main.stats.apply("xp", 0.5)
	main.gems.collected.emit(2.0)
	_check(is_equal_approx(main.xp - xp0, 3.0), "현자의 해골: 경험치 +50%")
	_check(Registry.WEAPONS.size() + Registry.PASSIVES.size() == 25, "카드 %d종" % (Registry.WEAPONS.size() + Registry.PASSIVES.size()))

	# 9) 상호작용 배치
	await _clear()
	var inter := main.interactions
	var kinds := {}
	for it in inter.items:
		kinds[it.get_class() if it.get_script() == null else (it.get_script() as Script).get_global_name()] = \
			kinds.get((it.get_script() as Script).get_global_name(), 0) + 1
	_check(kinds.get("Chest", 0) == Interactions.START_CHESTS and kinds.get("SpikeTrap", 0) == Interactions.TRAPS and kinds.get("BloodAltar", 0) == 1, "배치: %s" % kinds)

	# 10) 상자 → 카드
	var chest: Chest = null
	for it in inter.items:
		if it is Chest:
			chest = it
	p.global_position = chest.global_position + Vector2(8, 0)
	await _frames(2)
	_check(inter.nearest == chest, "상자 가까이 → 안내 표시")
	_check(inter.use_nearest(), "F로 상자 열기")
	var opened := await _until(func(): return main.level_up.visible, 60)
	_check(opened and paused, "보물 상자 카드 화면")
	main.level_up._pick(0)
	await process_frame
	_check(not paused and chest.opened, "카드 고르면 재개, 상자는 열린 채")
	await _frames(2)
	_check(inter.nearest != chest, "열린 상자는 다시 못 씀")

	# 11) 가시 함정
	var trap: SpikeTrap = null
	for it in inter.items:
		if it is SpikeTrap:
			trap = it
	p.global_position = trap.global_position + Vector2(0, 6)
	await _frames(2)
	var victims: Array[Enemy] = []
	for i in 3:
		var v := main.enemies.spawn(orc, trap.area_center + Vector2(-12 + i * 12, 0))
		v.stun(30.0)
		victims.append(v)
	_check(inter.nearest == trap and inter.use_nearest(), "F로 함정 발동")
	await _frames(40)
	_check(victims.all(func(v): return not is_instance_valid(v) or v.hp < orc.max_hp), "가시 위 적 모두 피해")
	_check(not trap.can_use(), "함정 재사용 대기")

	# 12) 피의 제단
	var altar: BloodAltar = null
	for it in inter.items:
		if it is BloodAltar:
			altar = it
	main.skills.rage = 0.0
	p.hp = p.max_hp()
	p.global_position = altar.global_position + Vector2(8, 0)
	await _frames(2)
	var hp0 := p.hp
	_check(inter.nearest == altar and inter.use_nearest(), "F로 제단 사용")
	_check(is_equal_approx(hp0 - p.hp, BloodAltar.COST) and main.skills.rage_full(), "체력 %d 바치고 분노 가득" % int(BloodAltar.COST))

	# 13) 엘리트 → 상자
	await _clear()
	main.spawner.elapsed = 200.0
	var el := main.spawner.spawn_elite()
	var n0 := inter.items.size()
	el.take_damage(99999.0)
	await _frames(3)
	_check(inter.items.size() == n0 + 1, "엘리트가 상자를 떨굼")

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


func _screenshot(path: String) -> void:
	main.queue_free()
	await process_frame
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	title._select(1)
	for i in 5:
		await process_frame
	await _save(path.replace(".png", "-title.png"))
	title.queue_free()
	main = null
	await _start("elementalist")
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.loadout.add_weapon("frost_orbit")
	main.loadout.add_weapon("lightning")
	main.spawner.elapsed = 150.0
	main.elapsed = 150.0
	for i in 50:
		main.spawner.spawn_one()
	main.skills.skills[1].cd = 0.0
	main.skills.try_use(1)  # 얼음
	for i in 120:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	for i in 50:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	await _save(path)
