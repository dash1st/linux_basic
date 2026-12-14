extends SceneTree
## M7 테스트: 그림자 사냥꾼(잿불 해금, 질주 2회, 칼날 폭풍, 그림자 걸음 은신, 처형), 화면 밖 화살표, 오라 그리기 순서.
## 실행: godot --headless --path . -s res://tools/scripts/shadow_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m7-shadow.png  (창 모드)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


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


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


## 실제 시간 기준 대기 (히트스톱·슬로우는 실제 시간으로 풀린다)
func _until_real(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		if main.level_up.visible:
			main.level_up._pick(0)  # 처형으로 모은 보석 → 레벨업이면 고르고 계속
		await create_timer(0.02, true, false, true).timeout
		t += 0.02
	return cond.call()


func _wipe() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))


func _start(hero_id: String) -> void:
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


func _clear() -> void:
	for e in main.enemies.enemies.duplicate():
		main.enemies.remove(e)
	main.gems.clear()
	while main.level_up.visible:
		main.level_up._pick(0)
		await process_frame
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(20)


func _ring(def: EnemyDef, n: int, r: float, stunned: bool = true) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in n:
		var e := main.enemies.spawn(def, p.global_position + Vector2.from_angle(TAU * i / n) * r)
		if stunned:
			e.stun(30.0)
		out.append(e)
	return out


func _run() -> void:
	_wipe()
	# 1) 해금
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check(title._cards.size() == TitleScreen.HERO_ORDER.size() and not Meta.hero_unlocked("shadow"), "타이틀 카드 %d장, 그림자 사냥꾼 잠김" % title._cards.size())
	title._start(2)
	_check(not title._started and title._hint.text.begins_with("잿불이 모자라다"), "잿불 없으면 못 엶: " + title._hint.text)
	Meta.add_embers(320)
	title._start(2)
	_check(Meta.hero_unlocked("shadow") and Meta.embers() == 20 and not title._started, "잿불 300으로 해금 (바로 시작하진 않음)")
	_check((title._cards[2].find_child("Record", true, false) as Label).text == "기록 없음", "해금 후 카드에 기록 표시")
	title._select(0)
	title._select(title.selected + 1)
	_check(title.selected == 1, "← → 한 칸씩")
	title.queue_free()

	# 2) 기본
	await _start("shadow")
	_check(p.hero.id == "shadow" and p.hero.sprite == "elf_m" and main.loadout.weapons.has("dagger"), "그림자 사냥꾼 (단검 시작)")
	_check(is_equal_approx(p.max_hp(), 85.0), "체력 85")
	await _clear()
	var r1 := p.try_roll()
	await _until(func(): return not p.is_rolling(), 30)
	var r2 := p.try_roll()
	await _until(func(): return not p.is_rolling(), 30)
	_check(r1 and r2 and not p.try_roll(), "질주 2회 연속 (세 번째는 재충전 대기)")

	# 3) Q 집중난사 (자세한 건 shadow_skills_test): 바라보는 쪽만
	await _clear()
	p.facing = Vector2.RIGHT
	var front := main.enemies.spawn(goblin, p.global_position + Vector2(50, -2))
	var back := main.enemies.spawn(goblin, p.global_position + Vector2(-50, -2))
	_check(main.skills.try_use(0), "Q 집중난사")
	await _frames(30)
	_check((not is_instance_valid(front) or front.dead or front.hp < goblin.max_hp) and is_instance_valid(back) and back.hp == back.spawn_hp, "바라보는 쪽 적만 맞음")

	# 4) E 그림자 걸음: 투명 중 공격 안 받음
	await _clear()
	var g := main.enemies.spawn(orc, p.global_position + Vector2(12, 0))
	_check(main.skills.try_use(1) and p.stealth and is_equal_approx(p.speed_bonus, 1.4), "투명 + 이동 +40%")
	var attacked := false
	for i in 150:
		if (is_instance_valid(g) and not g.dead and g.is_winding_up()) or p.hp < p.max_hp():
			attacked = true
		await physics_frame
	_check(not attacked, "투명 중 적이 공격 시작 못 함")
	await _until_real(func(): return not p.stealth, 10.0)
	await _frames(2)
	_check(not p.stealth and p.speed_bonus == 1.0, "끝나면 다시 보임")

	# 5) R 처형: 체력 50% 이하는 즉사, 무적
	await _clear()
	var weak := _ring(orc, 8, 60.0)
	for e in weak:
		e.hp = e.spawn_hp * 0.45
	var strong := main.enemies.spawn(orc, p.global_position + Vector2(0, 420))  # 범위 밖
	main.skills.add_rage(1000.0)
	_check(main.skills.try_use(2), "R 처형")
	_check(not p.input_enabled, "처형 중 조작 잠김")
	var hp0 := p.hp
	p.hurt(50.0, p.global_position + Vector2(5, 0))
	_check(p.hp == hp0, "처형 중 무적")
	await _until_real(func(): return not main.skills.skills[2].is_active(), 4.0)
	var dead := weak.filter(func(e): return not is_instance_valid(e) or e.dead).size()
	_check(dead == 8, "약한 적 %d/8 처형" % dead)
	_check(is_instance_valid(strong) and strong.hp == strong.spawn_hp, "범위 밖은 그대로")
	_check(p.input_enabled, "끝나면 조작 복구")

	# 6) 보스는 즉사 안 함
	await _clear()
	var q := main.start_boss()
	q.global_position = p.global_position + Vector2(60, 0)
	q.hp = q.max_hp_value * 0.45
	var qhp := q.hp
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	await _until_real(func(): return not main.skills.skills[2].is_active(), 4.0)
	_check(not q.dead and q.hp < qhp, "보스는 처형 즉사 없음 (피해만 %.0f)" % (qhp - q.hp))

	# 7) 화면 밖 화살표
	q.global_position = p.global_position + Vector2(600, 0)
	await _frames(3)
	var marks := main.hud.markers.offscreen()
	_check(marks.size() >= 1, "화면 밖 보스 → 가장자리 화살표 %d개" % marks.size())
	q.global_position = p.global_position + Vector2(40, 0)
	await _frames(3)
	_check(main.hud.markers.offscreen().is_empty(), "화면 안이면 화살표 없음")

	# 8) 오라가 바닥 아래로 숨지 않음 (z_index >= 0)
	var aura := main.loadout.add_weapon("holy_aura")
	await _frames(2)
	var ring_node: Node2D = aura.get_child(0)
	_check(ring_node.z_index >= 0, "성스러운 오라 원이 바닥 위에 그려짐")

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	_wipe()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


func _screenshot(path: String) -> void:
	_wipe()
	Meta.add_embers(300)
	Meta.unlock_hero("shadow")
	main.queue_free()
	main = null
	paused = false
	await process_frame
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	title._select(2)
	for i in 4:
		await process_frame
	await _save(path.replace("shadow", "title3"))
	title.queue_free()
	await _start("shadow")
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.loadout.add_weapon("holy_aura")
	main.spawner.enabled = true
	main.spawner.elapsed = 150.0
	for i in 40:
		main.spawner.spawn_one()
	for i in 100:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	main.skills.try_use(1)
	for i in 20:
		await physics_frame
	main.skills.try_use(0)
	for i in 6:
		await physics_frame
	await _save(path)
