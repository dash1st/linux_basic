extends SceneTree
## M4 테스트: 거미 여왕(물기 패링·거미줄·알·내리찍기·2위상) → 처치 → 계단 → 2층 → 3층 보스 처치 = 승리, 사망 결과 화면.
## 실행: godot --headless --path . -s res://tools/scripts/boss_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m4-boss.png  (창 모드)

var _fails := 0
var main: Main
var p: Player
var q: SpiderQueen
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")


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


## 일시정지·슬로우 중에도 도는 대기 (process_frame 기준)
func _until_proc(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _start(hero_id: String = "knight") -> void:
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


func _minions() -> Array:
	return main.enemies.enemies.filter(func(e): return e != q and is_instance_valid(e))


func _eggs() -> Array:
	return _minions().filter(func(e): return e.def.id == "spider_egg")


func _clear_minions() -> void:
	for e in _minions():
		main.enemies.remove(e)
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in main.floor_layer.get_children():
		if c is WebPatch or c is Telegraph:
			c.queue_free()


## 보스를 가만히 두고 플레이어 상태 초기화
func _calm(boss_offset: Vector2) -> void:
	_clear_minions()
	q._special_t = 999.0  # 0.23 보스 특수기가 예고 개수를 바꾸지 않게
	q.stun(0.0)
	q.stun_t = 0.0
	q._to_chase(99.0)
	q._bite_cd = 99.0
	p.global_position = main.dungeon.center()
	q.global_position = p.global_position + boss_offset
	q.knock = Vector2.ZERO
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.slow_t = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(30)
	p.hp = p.max_hp()
	q.global_position = p.global_position + boss_offset


func _run() -> void:
	BossRoom.enabled = false  # 보스 기술만 본다 (보스방 문·방은 boss_room_test)
	await _start()

	# 0) 보스 타이머
	_check(main.hud.boss_timer_label.text.begins_with("보스 "), "HUD: " + main.hud.boss_timer_label.text)
	_check(main.hud.floor_label.text == "1층", "HUD 층 표시")

	# 1) 시간이 되면 보스 등장
	main.floor_t = main.config.floor_time - 0.05
	var came := await _until(func(): return main.boss != null, 10)
	_check(came and main.phase == Main.Phase.BOSS, "%d초 버티면 보스 등장" % int(main.config.floor_time))
	q = main.boss as SpiderQueen
	_check(q != null and q.boss_name == "거미 여왕", "거미 여왕")
	_check(main.hud._boss_root.visible, "보스 체력 막대 표시")
	_check(is_equal_approx(main.spawner.rate_mult, main.config.boss_spawn_mult) and not main.spawner.elites, "보스전: 일반 적 줄고 엘리트 멈춤")
	_check(q.sprite.sprite_frames.get_frame_count("run") == 4, "여왕 그림 4프레임 (코드로 그림)")

	# 2) 물기 → 패링 → 기절
	await _calm(Vector2(24, 0))
	q.force("bite")
	var wound := await _until(func(): return q.state == SpiderQueen.S.BITE and q.windup_t > 0.0 and q.windup_t < 0.1, 90)
	_check(wound, "물기 예고 (%.1f초)" % SpiderQueen.BITE_WINDUP)
	_check(p.hp == p.max_hp(), "예고 중엔 피해 없음")
	p.try_parry()
	var parried := await _until(func(): return main.parries >= 1, 20)
	_check(parried and p.hp == p.max_hp(), "물기 패링")
	_check(q.stun_t > 1.0, "여왕 기절 %.1f초" % q.stun_t)

	# 3) 물기 명중
	await _calm(Vector2(24, 0))
	q.force("bite")
	var bitten := await _until(func(): return p.hp < p.max_hp(), 90)
	_check(bitten, "패링 안 하면 물림 (피해 %.0f)" % (p.max_hp() - p.hp))

	# 4) 거미줄
	await _calm(Vector2(110, 0))
	q.force("web")
	await _frames(3)
	var lines := main.floor_layer.get_children().filter(func(c): return c is Telegraph and c.length > 0.0)
	_check(lines.size() == 3, "거미줄 방향 예고 %d줄" % lines.size())
	var webs := await _until(func(): return main.fx_layer.get_children().any(func(c): return c is EnemyProjectile and c.kind == "web"), 60)
	_check(webs, "거미줄 발사")
	var slowed := await _until(func(): return p.slow_t > 0.0, 90)
	_check(slowed and p.hp < p.max_hp(), "거미줄 맞으면 둔화")
	var patch := await _until(func(): return main.floor_layer.get_children().any(func(c): return c is WebPatch), 120)
	_check(patch, "빗나간 거미줄이 바닥에 남음")
	if patch:
		var wp: WebPatch = main.floor_layer.get_children().filter(func(c): return c is WebPatch)[0]
		p.slow_t = 0.0
		p.global_position = wp.global_position
		await _frames(2)
		_check(p.slow_t > 0.0, "바닥 거미줄 밟으면 느려짐")

	# 5) 거미줄 패링 → 반사
	await _calm(Vector2(90, 0))
	q.force("web")
	await _until(func(): return main.fx_layer.get_children().any(func(c): return c is EnemyProjectile), 60)
	var shot: EnemyProjectile = main.fx_layer.get_children().filter(func(c): return c is EnemyProjectile)[1]
	await _until(func(): return not is_instance_valid(shot) or shot.global_position.distance_to(p.body_center()) < 12.0, 90)
	var hp_q := q.hp
	p.try_parry()
	await _until(func(): return is_instance_valid(shot) and shot.friendly, 10)
	var back := await _until(func(): return q.hp < hp_q, 90)
	_check(back, "거미줄 반사 → 여왕 피해 %.0f" % (hp_q - q.hp))

	# 6) 알 → 부화
	await _calm(Vector2(60, 0))
	q.force("eggs")
	var laid := await _until(func(): return _eggs().size() == 3, 80)
	_check(laid, "알 3개")
	q.stun(60.0)
	var egg0: Enemy = _eggs()[0]
	egg0.take_damage(9999.0)
	await _frames(2)
	_check(_eggs().size() == 2, "알 깨기")
	await _until(func(): return _eggs().is_empty(), 420)
	var lings := _minions().filter(func(e): return e.def.id == "spiderling").size()
	_check(_eggs().is_empty() and lings == 10, "6초 뒤 부화: 새끼 거미 %d마리 (깬 알은 안 나옴)" % lings)

	# 7) 천장 내리찍기: 가만히 있으면 맞음
	await _calm(Vector2(70, 0))
	q.force("slam")
	var up := await _until(func(): return q.is_airborne(), 60)
	_check(up and q.untargetable and not q.sprite.visible, "천장으로 사라짐")
	_check(not main.enemies.in_radius(q.body_center(), 60.0).has(q), "매달린 동안 공격 대상 아님")
	var mark := main.floor_layer.get_children().filter(func(c): return c is Telegraph and c.length == 0.0)
	_check(mark.size() == 1, "바닥 붉은 원 예고")
	var landed := await _until(func(): return q.state == SpiderQueen.S.LANDED, 200)
	_check(landed and q.global_position.distance_to(p.global_position) < SpiderQueen.SLAM_RADIUS, "플레이어 자리로 내리찍기")
	_check(p.hp < p.max_hp(), "가만히 있으면 맞음 (피해 %.0f)" % (p.max_hp() - p.hp))

	# 8) 내리찍기를 구르기로 피함
	await _calm(Vector2(70, 0))
	q.force("slam")
	await _until(func(): return q.state == SpiderQueen.S.DROP and q._state_t < 0.12, 200)
	p.try_roll()
	await _until(func(): return q.state == SpiderQueen.S.LANDED, 30)
	_check(p.hp == p.max_hp(), "구르기로 내리찍기 회피")

	# 9) 2위상
	await _calm(Vector2(70, 0))
	q.take_damage(q.hp - q.max_hp_value * 0.49)
	_check(q.phase == 2, "체력 50% → 2위상")
	_check(_minions().filter(func(e): return e.def.id == "spiderling").size() == 6, "새끼 거미 6마리 소환")
	await _calm(Vector2(110, 0))
	q.force("web")
	await _frames(3)
	_check(main.floor_layer.get_children().filter(func(c): return c is Telegraph and c.length > 0.0).size() == 5, "2위상 거미줄 5갈래")

	# 10) 처치 → 계단
	await _calm(Vector2(70, 0))
	for i in 4:
		main.enemies.spawn(goblin, p.global_position + Vector2(-60, -30 + i * 20))
	q.take_damage(999999.0)
	await _until_proc(func(): return main.phase == Main.Phase.CLEARED, 10)
	await _frames(3)
	_check(main.phase == Main.Phase.CLEARED and main.boss_kills == 1, "여왕 처치")
	_check(main.enemies.count() == 0, "남은 적 모두 쓰러짐")
	_check(not main.hud._boss_root.visible, "보스 막대 숨김")
	var stairs: Stairs = null
	for it in main.interactions.items:
		if it is Stairs:
			stairs = it
	_check(stairs != null, "계단 등장")

	# 11) 계단 → 2층
	Engine.time_scale = 1.0
	var obs1 := main.dungeon.obstacles.duplicate()
	var seed1 := main.dungeon.seed_used
	# 보스를 잡으며 모인 보석으로 레벨업 카드가 떠 있으면 고르고 간다
	main.gems.clear()  # 슬로우모션 중 날아오는 보석은 기다리지 않는다
	for i in 600:
		if main.level_up.visible:
			main.level_up._pick(0)
		elif not paused:
			break
		await process_frame
	p.global_position = stairs.global_position + Vector2(6, 0)
	await _frames(2)
	_check(main.interactions.nearest == stairs and main.interactions.use_nearest(), "F로 계단 내려가기")
	var moved := await _until_proc(func(): return main.floor_num == 2, 300)
	await _until_proc(func(): return p.input_enabled, 300)
	_check(moved and main.phase == Main.Phase.WAVES and main.floor_t < 5.0, "2층 도착")
	_check(main.dungeon.seed_used != seed1 and main.dungeon.obstacles != obs1, "새 맵 (시드 %d)" % main.dungeon.seed_used)
	_check(p.global_position.distance_to(main.dungeon.center()) < 20.0, "플레이어 가운데에서 시작")
	var chests := main.interactions.items.filter(func(it): return it is Chest).size()
	_check(chests == Interactions.START_CHESTS and not main.interactions.items.any(func(it): return it is Stairs), "새 상자 %d개, 계단 없음" % chests)
	_check(main.hud.floor_label.text == "2층", "HUD 2층")
	var g2 := main.enemies.spawn(goblin, p.global_position + Vector2(80, 0))
	_check(is_equal_approx(g2.hp, goblin.max_hp * 1.5), "2층 적 체력 x1.5 (%.0f)" % g2.hp)
	await _frames(2)
	_check(main.spawner.elapsed >= main.config.floor_wave_head_start, "2층 웨이브가 %.0f초 앞당겨짐" % main.config.floor_wave_head_start)

	# 12) 3층 보스(리치)를 잡아도 아직 계단, 마지막 층(6층) 보스 처치 = 승리
	main._build_floor(3)
	await _frames(2)
	var q3 := main.start_boss()
	_check(q3 is Lich and q3.hp >= q3.def.max_hp * 2.0 - 1.0, "3층 보스 리치 체력 %.0f" % q3.hp)
	for ph in (q3 as Lich).alive_phylacteries():
		ph.take_damage(999999.0)
	q3.take_damage(9999999.0)
	await _until_proc(func(): return main.interactions.items.any(func(it): return is_instance_valid(it) and it is Stairs), 60)
	_check(not main.game_over.visible and main.interactions.items.any(func(it): return is_instance_valid(it) and it is Stairs), "3층 보스 뒤엔 계단 (승리 아님)")
	main._build_floor(main.config.final_floor)
	await _frames(2)
	var q6 := main.start_boss()
	_check(q6 is AshenLord, "%d층 보스 = 잿빛 군주" % main.config.final_floor)
	q6.take_damage(9999999.0)
	var won := await _until_proc(func(): return main.game_over.visible, 600)
	_check(won and main.won and main.game_over.victory, "마지막 층 보스 → 승리 화면")
	paused = false

	# 13) 사망 결과 화면
	await _start("elementalist")
	main.parries = 4
	main.elite_kills = 2
	p.hurt(9999.0)
	var over := await _until_proc(func(): return main.game_over.visible, 300)
	var texts := _labels(main.game_over)
	_check(over and not main.game_over.victory, "사망 결과 화면")
	_check(texts.has("원소술사 · 1층에서") and texts.has("패링") and texts.has("4") and texts.has("엘리트 처치"), "결과: 직업·패링·엘리트 표시")
	paused = false

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _labels(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return out


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


## 보스전 장면 (거미줄·알·예고) + 승리 화면
func _screenshot(path: String) -> void:
	await _start("knight")
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(true)
	main.loadout.add_weapon("holy_aura")
	main.floor_t = main.config.floor_time - 0.05
	await _until(func(): return main.boss != null, 10)
	q = main.boss as SpiderQueen
	q.global_position = p.global_position + Vector2(70, -10)
	main.spawner.enabled = true
	q.force("eggs")
	for i in 70:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	q.force("web")
	for i in 80:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
		if q.state == SpiderQueen.S.WEB and q._state_t < 0.3:
			break
	await _save(path)
	q.force("slam")
	for i in 500:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
		if q.state == SpiderQueen.S.DROP and q._state_t < 0.35:
			break
	await _save(path.replace(".png", "-slam.png"))
	main._build_floor(main.config.final_floor)
	main.start_boss().take_damage(9999999.0)
	await _until_proc(func(): return main.game_over.visible, 600)
	await _save(path.replace(".png", "-win.png"))
