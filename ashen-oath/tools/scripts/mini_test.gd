extends SceneTree
## M8 테스트: 미니보스 3종(고블린 족장 돌격 나팔, 그림자 암살자 뒤치기, 불꽃 정령 분열), 반지 상자 → 반지 고르기, 반지 효과 6종.
## 실행: godot --headless --path . -s res://tools/scripts/mini_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m8-mini.png  (창 모드)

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


func _until_proc(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _start(floor_n: int = 1) -> void:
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
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	if floor_n > 1:
		main._build_floor(floor_n)
		main.spawner.enabled = false
		await _frames(2)


func _clear_others(keep: Enemy) -> void:
	for e in main.enemies.enemies.duplicate():
		if e != keep:
			main.enemies.remove(e)
	main.gems.clear()
	while main.level_up.visible:
		main.level_up._pick(0)
		await process_frame
	p.hp = p.max_hp()
	p._iframes = 0.0


func _minis() -> Array:
	return main.enemies.enemies.filter(func(e): return e is Boss and e.is_mini and not e.dead)


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))

	# 1) 2:30에 미니보스
	await _start(1)
	main.floor_t = main.config.miniboss_time - 0.05
	var came := await _until(func(): return main.miniboss != null, 10)
	var chief := main.miniboss
	_check(came and chief is MiniBosses.GoblinChief, "1층 2:30 → 고블린 족장")
	_check(main.boss == null and main.phase == Main.Phase.WAVES, "미니보스는 층을 끝내지 않음")
	_check(main.hud._boss_root.visible and main.hud._boss_name.text.begins_with("고블린 족장"), "미니보스 체력 막대")
	_check(chief.radius > chief.def.radius, "크기 x1.6")

	# 2) 돌격 나팔: 고블린 5마리 + 주변 강화
	await _clear_others(chief)
	chief.global_position = p.global_position + Vector2(100, 0)
	var g := main.enemies.spawn(goblin, chief.global_position + Vector2(20, 0))
	g.stun(10.0)
	(chief as MiniBosses.GoblinChief)._special_cd = 0.0
	var horn := await _until(func(): return main.enemies.enemies.filter(func(e): return e.def == goblin).size() >= 6, 120)
	_check(horn, "돌격 나팔: 고블린 5마리")
	_check(g.buff_t > 4.0 and g.speed_mult() > 1.3, "주변 적 강화 (이동 x%.1f)" % g.speed_mult())

	# 3) 근접 공격 패링 가능
	await _clear_others(chief)
	chief.global_position = p.global_position + Vector2(16, 0)
	(chief as MiniBosses.GoblinChief)._special_cd = 99.0
	chief._melee_cd = 0.0
	await _until(func(): return chief.windup_t > 0.0 and chief.windup_t < 0.1, 90)
	p.try_parry()
	_check(await _until(func(): return main.parries >= 1, 20) and chief.stun_t > 1.0, "족장 공격 패링 → 기절")

	# 4) 처치 → 반지 상자 → 반지 고르기
	await _clear_others(chief)
	var pos := chief.global_position
	chief.take_damage(999999.0)
	await _frames(3)
	var rc: Chest = null
	for it in main.interactions.items:
		if it is Chest and (it as Chest).ring:
			rc = it
	_check(rc != null and not main.hud._boss_root.visible, "족장 처치 → 반지 상자, 막대 숨김")
	await _clear_others(null)
	p.global_position = rc.global_position + Vector2(8, 0)
	await _frames(2)
	_check(main.interactions.nearest == rc and main.interactions.use_nearest(), "F로 반지 상자")
	var opened := await _until_proc(func(): return main.level_up.visible, 120)
	var labels := main.level_up.find_children("*", "Label", true, false).map(func(l): return l.text)
	_check(opened and labels.has("반지 선택") and main.level_up._choices.all(func(c): return c.kind == "ring"), "반지 3개 중 고르기")
	var picked: String = main.level_up._choices[0].id
	main.level_up._pick(0)
	await process_frame
	_check(main.rings.has(picked) and not paused and main.hud._ring_row.get_child_count() == 1, "반지 얻음 (%s), HUD 표시" % Rings.info(picked)[1])
	_check(not main.rings.roll_choices(6).any(func(c): return c.id == picked), "가진 반지는 다시 안 나옴")

	# 5) 반지 효과
	main.rings.owned.clear()
	for id in ["vampire", "thorns", "time"]:
		main.rings.add(id)
	_check(main.rings.owned.size() == 3, "반지 3개까지")
	main.rings.add("storm")
	_check(main.rings.owned.size() == 3, "4번째는 안 들어감")
	# 반지가 가득이면 반지 상자는 아이템을 준다
	for i in ItemBag.SLOTS:
		main.items.slots[i] = {}
	main._ring_pending = 0
	main.grant_ring_choice()
	_check(not main.items.is_empty() and main._ring_pending == 0 and not main.level_up.visible, "반지 가득: 반지 상자 → 아이템 (%s)" % main.items.current())
	# 흡혈
	p.hp = 50.0
	var e1 := main.enemies.spawn(goblin, p.global_position + Vector2(60, 0))
	e1.take_damage(9999.0)
	await _frames(1)
	_check(is_equal_approx(p.hp, 50.6), "흡혈: 처치 → 체력 +0.6")
	# 가시
	var o := main.enemies.spawn(orc, p.global_position + Vector2(20, 0))
	o.stun(10.0)
	p._iframes = 0.0
	p.hurt(5.0, o.global_position)
	_check(o.hp < o.spawn_hp, "가시: 맞으면 주변 피해 %.0f" % (o.spawn_hp - o.hp))
	# 시간
	await _clear_others(null)
	var rage0 := main.skills.rage
	var o2 := main.enemies.spawn(orc, p.global_position + Vector2(12, 0))
	main._on_parried(o2)
	_check(main.skills.rage >= rage0 + main.config.rage_per_parry + 10.0 and o2.stun_t > main.config.parry_stun + 0.3, "시간: 분노 +10, 기절 +0.5")
	Engine.time_scale = 1.0
	# 메아리
	main.rings.owned.clear()
	main.rings.add("echo")
	var resets := 0
	var uses := 0
	var guard := 0
	while uses < 60 and guard < 3000:
		guard += 1
		if main.level_up.visible:
			main.level_up._pick(0)
		var sk := main.skills.skills[0]
		sk.cd = 0.0
		if not sk.is_active() and main.skills.try_use(0):
			uses += 1
			if sk.cd == 0.0:
				resets += 1
		await physics_frame
	_check(resets > 5 and resets < 35, "메아리: 60번 중 %d번 재사용 대기 초기화 (~30%%)" % resets)
	# 탐욕
	main.rings.owned.clear()
	var xm := main.stats.xp_mult
	main.rings.add("greed")
	_check(is_equal_approx(main.stats.xp_mult, xm + 0.2) and main.rings.ember_mult() == 1.25, "탐욕: 경험치 +20%, 잿불 x1.25")
	# 폭풍
	await _clear_others(null)
	main.rings.add("storm")
	var t1 := main.enemies.spawn(orc, p.global_position + Vector2(50, 0))
	t1.stun(20.0)
	main.rings._storm_t = 0.05
	await _frames(5)
	_check(t1.hp < t1.spawn_hp, "폭풍: 낙뢰")

	# 6) 그림자 암살자: 뒤에 나타나 찌름
	await _start(2)
	main.floor_t = main.config.miniboss_time - 0.05
	await _until(func(): return main.miniboss != null, 10)
	var sa := main.miniboss as MiniBosses.ShadowAssassin
	_check(sa != null, "2층 미니보스 = 그림자 암살자")
	await _clear_others(sa)
	sa.global_position = p.global_position + Vector2(90, 0)
	p.facing = Vector2.RIGHT
	sa._special_cd = 0.0
	var gone := await _until(func(): return sa.untargetable, 30)
	var mark := main.floor_layer.get_children().filter(func(c): return c is Telegraph)
	_check(gone and mark.size() == 1, "사라짐 + 나타날 자리 예고")
	var behind_ok := mark.size() == 1 and (mark[0] as Node2D).global_position.x < p.global_position.x
	_check(behind_ok, "예고 자리가 플레이어 뒤")
	await _until(func(): return not sa.untargetable, 90)
	_check(sa.windup_t > 0.0 and sa.global_position.distance_to(p.global_position) < 30.0, "뒤에 나타나 찌르기 예고")
	await _until(func(): return sa.windup_t < 0.1, 40)
	p.try_parry()
	_check(await _until(func(): return main.parries >= 1, 40), "찌르기 패링")

	# 7) 불꽃 정령: 불꽃 8발, 둘로 갈라짐 ×2 → 마지막에 반지 상자
	await _start(3)
	main.floor_t = main.config.miniboss_time - 0.05
	await _until(func(): return main.miniboss != null, 10)
	var fs := main.miniboss as MiniBosses.FlameSpirit
	_check(fs != null, "3층 미니보스 = 불꽃 정령")
	await _clear_others(fs)
	fs.global_position = p.global_position + Vector2(90, 0)
	fs._special_cd = 0.0
	var fired := await _until(func(): return main.fx_layer.get_children().filter(func(c): return c is EnemyProjectile and c.kind == "fire").size() == 8, 90)
	_check(fired, "불꽃 8발")
	# 이프리트 그림: 평소 16x16, 체력 절반 밑이면 분노 그림(20x20) + 빨라짐
	_check(fs.sprite.sprite_frames == ProcArt.frames("ifrit") and not fs.raged, "불꽃 정령 = 이프리트 그림")
	var sm := fs.speed_mult()
	fs.hp = fs.spawn_hp * 0.4
	await _frames(2)
	_check(fs.raged and fs.sprite.sprite_frames == ProcArt.frames("ifrit_rage") and is_equal_approx(fs.speed_mult(), sm * 1.25), "체력 절반 밑 → 분노 그림 + 25% 빠름")
	fs.take_damage(999999.0)
	await _frames(3)
	_check(_minis().size() == 2 and _minis().all(func(m): return m.gen == 1), "죽으면 둘로 갈라짐")
	_check(not main.interactions.items.any(func(it): return it is Chest and it.ring), "아직 반지 상자 없음")
	for m in _minis():
		m.take_damage(999999.0)
	await _frames(3)
	_check(_minis().size() == 4, "또 갈라짐 (4마리)")
	for m in _minis():
		m.take_damage(999999.0)
	await _frames(3)
	_check(_minis().is_empty() and main.interactions.items.any(func(it): return it is Chest and it.ring), "모두 잡으면 반지 상자")

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


func _screenshot(path: String) -> void:
	await _start(1)
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.spawner.enabled = true
	main.spawner.elapsed = 150.0
	main.floor_t = main.config.miniboss_time - 0.05
	await _until(func(): return main.miniboss != null, 10)
	var chief := main.miniboss as MiniBosses.GoblinChief
	chief.global_position = p.global_position + Vector2(60, 0)
	for i in 30:
		main.spawner.spawn_one()
	chief._special_cd = 0.0
	for i in 70:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	main.rings.add("vampire")
	main.rings.add("storm")
	await _save(path)
	# 반지 고르기 화면
	main._ring_pending = 0
	main.grant_ring_choice()
	for i in 3:
		await process_frame
	await _save(path.replace("mini", "rings"))
	paused = false
