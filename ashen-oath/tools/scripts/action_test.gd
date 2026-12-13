extends SceneTree
## M2 액션 테스트: 적 공격 예고 → 패링·헛손질·막기 → 구르기(무적·통과 스택) → Q 돌진(벽꿍) → E 함성 → R 성벽 → 패링 연계 치명타.
## 실행: godot --headless --path . -s res://tools/scripts/action_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m2-actions.png  (창 모드)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var skeleton: EnemyDef = load("res://assets/data/enemies/skeleton.tres")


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


## 적 전부 지우고 플레이어를 가운데로, 상태 초기화
func _reset() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	await _frames(40)  # 패링 잠금·슬로우 등이 풀릴 때까지


func _run() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)  # 자동 무기 끄고 액션만 본다
	_check(main.sfx != null and main.sfx._streams.size() == Sfx.SOUNDS.size(), "효과음 %d개 불러옴" % main.sfx._streams.size())

	# 1) 적 공격 예고
	await _reset()
	var g := main.enemies.spawn(goblin, p.global_position + Vector2(10, 0))
	var wound := await _until(func(): return g.is_winding_up(), 30)
	_check(wound, "붙은 적이 공격 예고 시작")
	_check(p.hp == p.max_hp(), "예고 중에는 아직 피해 없음")
	var hit := await _until(func(): return p.hp < p.max_hp(), 40)
	_check(hit, "예고 끝나면 공격 (%.0f)" % p.hp)

	# 2) 패링 성공
	await _reset()
	var rage0 := main.skills.rage
	g = main.enemies.spawn(goblin, p.global_position + Vector2(10, 0))
	await _until(func(): return g.is_winding_up() and g.windup_t < 0.12, 60)
	_check(p.try_parry(), "패링 입력")
	var parried := await _until(func(): return main.parries >= 1, 30)
	_check(parried, "패링 성공")
	_check(p.hp == p.max_hp(), "패링하면 피해 없음")
	_check(g.stun_t > 1.0, "공격자 기절 (%.2f초)" % g.stun_t)
	_check(main.time_fx.is_slowmo() and Engine.time_scale < 1.0, "슬로우모션 (배율 %.2f)" % Engine.time_scale)
	_check(main.skills.rage >= rage0 + main.config.rage_per_parry, "분노 +%.0f" % (main.skills.rage - rage0))
	_check(main.skills.combo_active(), "패링 연계 창 열림")
	# 연계: 바로 Q → 확정 치명타
	_check(main.skills.try_use(0) and main.skills.skills[0].crit, "패링 직후 스킬 = 확정 치명타")
	await _frames(20)

	# 3) 헛손질 잠금
	await _reset()
	_check(p.try_parry(), "헛패링 입력")
	await _frames(int(p.hero.parry_window * 60.0) + 2)
	_check(not p.try_parry(), "헛손질 직후 다시 패링 불가")
	await _frames(int(main.config.parry_whiff_lock * 60.0) + 2)
	_check(p.try_parry(), "잠금 풀리면 다시 패링 가능")

	# 4) 막기: 패링 키를 누르고 있으면 정면 피해 감소
	await _reset()
	Input.action_press("parry")
	await _frames(20)  # 패링 판정 시간은 넘긴다
	_check(p.blocking, "패링 키 누르고 있으면 막기")
	g = main.enemies.spawn(goblin, p.global_position + Vector2(10, 0))
	await _until(func(): return p.hp < p.max_hp(), 60)
	var expect := goblin.damage * (1.0 - main.config.block_reduction) * p.hero.damage_taken  # 방패기사는 받는 피해 -15%
	_check(is_equal_approx(p.max_hp() - p.hp, expect), "막기로 피해 감소 (%.1f, 기대 %.1f)" % [p.max_hp() - p.hp, expect])
	Input.action_release("parry")
	await _frames(2)
	_check(not p.blocking, "키를 떼면 막기 해제")

	# 5) 구르기
	await _reset()
	var start := p.global_position
	_check(p.try_roll(), "구르기")
	_check(not p.try_roll(), "충전 1회 → 연속 구르기 불가")
	_check(p.hurt(50.0, p.global_position + Vector2(5, 0)) == Player.Hit.DODGED, "구르는 중 공격은 회피")
	await _until(func(): return not p.is_rolling(), 40)
	_check(p.global_position.distance_to(start) > 40.0, "구르기 이동 %.0f px" % p.global_position.distance_to(start))
	_check(p.hp == p.max_hp(), "회피해서 체력 그대로")
	var back := await _until(func(): return p.roll_charges >= 1, 120)
	_check(back, "재충전 뒤 다시 구를 수 있음")

	# 6) 적을 통과하는 구르기 3번 → 자동 무기 재발동
	await _reset()
	main.roll_stack = 0
	for i in main.config.roll_stack_needed:
		await _until(func(): return p.roll_charges >= 1, 120)
		var e := main.enemies.spawn(goblin, p.global_position + Vector2(18, 0))
		e.stun(3.0)
		p.facing = Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT
		if i % 2 == 1:
			e.global_position = p.global_position + Vector2(-18, 0)
		p.try_roll()
		await _until(func(): return not p.is_rolling(), 40)
		_check(main.roll_stack == (i + 1) % main.config.roll_stack_needed, "통과 스택 %d" % main.roll_stack)
	var bash: Weapon = main.loadout.weapons["shield_bash"]
	_check(bash._timer <= 0.0, "3스택 → 방패 밀치기 즉시 재발동 대기")

	# 7) Q 돌진 → 벽꿍
	await _reset()
	var top := main.dungeon.floor_rect().position.y
	# 위쪽 벽까지 기둥·상자가 없는 줄 (지도가 바뀌면 가운데 위에 기둥이 있을 수 있음)
	var cx := main.dungeon.center().x
	for k in 40:
		var x := main.dungeon.center().x + (k / 2) * 24.0 * (1 if k % 2 == 0 else -1)
		var clear := true
		for y in range(int(top) + 2, int(top) + 64, 4):
			if main.dungeon.is_blocked(Vector2(x, y), 10.0):
				clear = false
				break
		if clear:
			cx = x
			break
	p.global_position = Vector2(cx, top + 44.0)
	await _frames(1)
	p.facing = Vector2.UP
	var sk := main.enemies.spawn(skeleton, p.global_position + Vector2(0, -14))
	sk.stun(5.0)
	main.skills.skills[0].cd = 0.0
	_check(main.skills.try_use(0), "Q 돌진 사용")
	_check(not main.skills.try_use(0), "재사용 대기 중엔 못 씀")
	var sk_id := sk.get_instance_id()
	var slam := await _until(func(): return not is_instance_id_valid(sk_id) or (instance_from_id(sk_id) as Enemy).dead, 90)
	_check(slam, "돌진에 밀려 벽에 박힌 해골 처치")
	await _frames(20)  # 돌진이 끝날 때까지 (0.19.5: 돌진 피해가 올라 해골이 바로 죽기도 함)
	_check(p.global_position.y < top + 44.0 - 15.0, "돌진으로 앞으로 이동 (%.0f → %.0f)" % [top + 44.0, p.global_position.y])

	# 8) E 전투 함성 (0.20.10: 밀쳐 내고 겁먹어 도망)
	await _reset()
	var ring: Array[Enemy] = []
	for i in 6:
		ring.append(main.enemies.spawn(goblin, p.global_position + Vector2.from_angle(TAU * i / 6.0) * 30.0))
		ring[-1].hp = 999.0  # 함성 피해가 올라 고블린이 죽지 않게 (밀침만 확인)
	var d0 := ring[0].global_position.distance_to(p.global_position)
	_check(main.skills.try_use(1), "E 전투 함성 사용")
	_check(ring.all(func(e: Enemy): return e.fear_t > 0.0), "주변 적 모두 겁먹음")
	_check(is_equal_approx(p.damage_taken_mult, 1.0 - main.skills.skills[1].def.value), "받는 피해 감소 x%.1f" % p.damage_taken_mult)
	await _frames(10)
	_check(ring[0].global_position.distance_to(p.global_position) > d0 + 5.0, "적을 밀쳐냄")
	await _until(func(): return not main.skills.skills[1].is_active(), 800)
	_check(p.damage_taken_mult == 1.0, "지속 끝나면 원래대로")

	# 9) R 성벽 (궁극기)
	await _reset()
	main.skills.rage = 0.0
	_check(not main.skills.try_use(2), "분노 부족하면 궁극기 불가")
	main.skills.add_rage(1000.0)
	_check(main.skills.rage_full(), "분노 가득")
	_check(main.skills.try_use(2), "R 성벽 사용")
	_check(p.walled and main.skills.rage == 0.0, "방벽 생성 + 분노 소모")
	var inside := main.enemies.spawn(goblin, p.global_position + Vector2(8, 0))
	inside.hp = 999.0  # 방벽 피해가 올라도 살아 있게 (튕겨남·공격 막힘 확인용)
	inside.stun(0.0)
	await _frames(30)
	var r := main.skills.skills[2].area()
	_check(not is_instance_valid(inside) or inside.dead or inside.global_position.distance_to(p.global_position) > r * 0.8, "방벽 안 적은 밖으로 튕겨남")
	_check(p.hurt(30.0, p.global_position + Vector2(5, 0), inside) == Player.Hit.BLOCKED and p.hp == p.max_hp(), "방벽 중 적 공격 막힘")
	var left := main.skills.skills[2].active_t
	p.parried.emit(null)
	_check(main.skills.skills[2].active_t > left + 0.9, "성벽 중 패링 → 지속 +1초")
	await _until(func(): return not p.walled, 600)
	_check(not p.walled, "지속 끝나면 방벽 사라짐")

	Engine.time_scale = 1.0
	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	if shot >= 0 and shot + 1 < args.size():
		await _screenshot(args[shot + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)


## 적 떼 속에서 성벽 + 패링 장면
func _screenshot(res_path: String) -> void:
	main.queue_free()
	await process_frame
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	p = main.player
	main.loadout.add_weapon("fireball")
	main.elapsed = 120.0
	main.spawner.elapsed = 120.0
	for i in 60:
		main.spawner.spawn_one()
	for step in 420:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	main.skills.add_rage(60.0)
	# 적 공격 직전에 패링
	var hit := false
	for step in 300:
		p.hp = p.max_hp()
		for e in main.enemies.enemies:
			if e.is_winding_up() and e.windup_t < 0.1:
				p.try_parry()
				hit = true
				break
		if hit and main.parries > 0:
			break
		await physics_frame
	await _frames(4)
	await _save(res_path)
	Engine.time_scale = 1.0
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	for i in 25:
		if main.level_up.visible:
			main.level_up._pick(0)
		await physics_frame
	await _save(res_path.replace(".png", "-ult.png"))
