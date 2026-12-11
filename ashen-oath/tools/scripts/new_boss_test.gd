extends SceneTree
## M13 테스트: 4층 타락한 기사, 5층 역병 거인, 6층 잿빛 군주(최종), 6층 정복 = 승리.
## 실행: godot --headless --path . -s res://tools/scripts/new_boss_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m13-knight.png  (창 모드, 기사·거인·군주 해일)

var _fails := 0
var main: Main
var p: Player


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


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _until_real(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		if main.level_up.visible:
			main.level_up._pick(0)
		await create_timer(0.02, true, false, true).timeout
		t += 0.02
	return cond.call()


func _start(floor_n: int) -> Boss:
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
	main._build_floor(floor_n)
	main.spawner.enabled = false
	await _frames(2)
	return main.start_boss()


## 보스만 남기고 정리, 보스를 offset 자리에, 행동은 force 전까지 멈춤
func _calm(b: Boss, offset: Vector2) -> void:
	for e in main.enemies.enemies.duplicate():
		if e != b:
			main.enemies.remove(e)
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in main.floor_layer.get_children():
		c.queue_free()
	main.gems.clear()
	while main.level_up.visible:
		main.level_up._pick(0)
		await process_frame
	b.stun_t = 0.0
	b.windup_t = 0.0
	b.set("_next", 99.0)
	for k in ["_slam_cd", "_claw_cd"]:
		if k in b:
			b.set(k, 99.0)
	if b is AshenLord:
		(b as AshenLord)._tide_t = 99.0
	b.call("_to_chase", 99.0)
	p.global_position = main.dungeon.center()
	b.global_position = p.global_position + offset
	b.knock = Vector2.ZERO
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.parry_lock = 0.0
	p.parry_window = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(20)
	p.hp = p.max_hp()
	p._iframes = 0.0
	b.global_position = p.global_position + offset


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_check(main == null and load("res://assets/data/game_config.tres").final_floor == 6, "마지막 층 6")

	# ── 4층 타락한 기사 ──
	var k := await _start(4) as FallenKnight
	_check(k != null and k.boss_name == "타락한 기사", "4층 보스 = 타락한 기사")
	# 1) 연속 베기 세 번 모두 패링 → 3초 기절
	await _calm(k, Vector2(20, 0))
	k.force("combo")
	var parried := 0
	for i in 200:
		if k.state == FallenKnight.S.COMBO and k.windup_t > 0.0 and k.windup_t < 0.08 and p.parry_window <= 0.0:
			p.parry_lock = 0.0
			p.try_parry()
		if k.stun_t > 2.0:
			break
		await physics_frame
	parried = main.parries
	_check(parried == 3 and k.stun_t > 2.0 and p.hp == p.max_hp(), "연속 베기 3번 모두 패링 → 무너짐 (패링 %d, 기절 %.1f초)" % [parried, k.stun_t])
	# 2) 한 번만 패링하면 계속 베고, 맞으면 끝
	await _calm(k, Vector2(20, 0))
	var par0 := main.parries
	k.force("combo")
	await _until(func(): return k.state == FallenKnight.S.COMBO and k.windup_t > 0.0 and k.windup_t < 0.08, 90)
	p.try_parry()
	await _until(func(): return main.parries > par0, 20)
	await _frames(2)
	_check(main.parries == par0 + 1 and k.stun_t < 1.0 and (k.state == FallenKnight.S.COMBO or k.state == FallenKnight.S.COMBO_GAP), "한 번 패링으로는 안 멈춤")
	var hit := await _until(func(): return p.hp < p.max_hp(), 90)
	await _frames(2)
	_check(hit and k.state == FallenKnight.S.CHASE, "맞으면 연속 베기 끝 (피해 %.0f)" % (p.max_hp() - p.hp))
	# 3) 돌진 베기: 띠 위면 맞고, 띠 밖이면 무사
	await _calm(k, Vector2(90, 0))
	k.force("dash")
	await _frames(3)
	_check(main.floor_layer.get_children().any(func(c): return c is Telegraph and c.width > 0.0), "돌진 띠 예고")
	var dashed := await _until(func(): return p.hp < p.max_hp(), 80)
	_check(dashed, "띠 위에 있으면 돌진에 맞음")
	await _calm(k, Vector2(90, 0))
	k.force("dash")
	await _frames(5)
	p.global_position += Vector2(0, 40)
	await _until(func(): return k.state == FallenKnight.S.CHASE, 90)
	_check(p.hp == p.max_hp(), "띠 밖으로 비키면 무사")
	# 4) 검기 → 패링 반사
	await _calm(k, Vector2(110, 0))
	k.force("wave")
	var waves := await _until(func(): return main.fx_layer.get_children().filter(func(c): return c is EnemyProjectile and c.kind == "slash").size() == 3, 60)
	_check(waves, "검기 3발")
	# 5) 2위상: 연속 베기 4번
	await _calm(k, Vector2(20, 0))
	k.take_damage(k.hp - k.max_hp_value * 0.49)
	k.force("combo")
	await _frames(2)
	_check(k.phase == 2 and k._combo_total == 4, "2위상: 연속 베기 4번")

	# ── 5층 역병 거인 ──
	var g := await _start(5) as PlagueGiant
	_check(g != null and g.boss_name == "역병 거인", "5층 보스 = 역병 거인")
	# 6) 독 토하기 → 예고 → 웅덩이 3개, 위에 있으면 피해
	await _calm(g, Vector2(100, 0))
	g.force("vomit")
	await _frames(2)
	_check(main.floor_layer.get_children().filter(func(c): return c is Telegraph).size() == 3, "독 떨어질 자리 예고 3곳")
	var pools := await _until(func(): return main.floor_layer.get_children().filter(func(c): return c is PlagueGiant.PoisonPool).size() == 3, 140)
	_check(pools, "독 웅덩이 3개")
	var pool: Node2D = main.floor_layer.get_children().filter(func(c): return c is PlagueGiant.PoisonPool)[0]
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.global_position = pool.global_position
	_check(await _until(func(): return p.hp < p.max_hp(), 60), "웅덩이 위면 피해")
	# 7) 충격파: 가만히 있으면 맞고, 지나갈 때 구르면 무사
	await _calm(g, Vector2(70, 0))
	g.force("stomp")
	var rung := await _until(func(): return p.hp < p.max_hp(), 160)
	_check(rung, "충격파에 맞음 (피해 %.0f)" % (p.max_hp() - p.hp))
	await _calm(g, Vector2(70, 0))
	g.force("stomp")
	await _until(func(): return main.floor_layer.get_children().any(func(c): return c is PlagueGiant.ShockRing and absf(c.radius() - 70.0 * 1.0) < 28.0), 160)
	p.try_roll()
	await _until(func(): return not main.floor_layer.get_children().any(func(c): return c is PlagueGiant.ShockRing), 120)
	_check(p.hp == p.max_hp(), "구르기로 충격파를 넘음")
	# 8) 시체 부르기
	await _calm(g, Vector2(100, 0))
	g.force("call")
	var called := await _until(func(): return main.enemies.enemies.filter(func(e): return e.def.id == "rot_zombie").size() == 6, 90)
	_check(called, "썩은 시체 6마리")

	# ── 6층 잿빛 군주 ──
	var l := await _start(6) as AshenLord
	_check(l != null and l.boss_name == "잿빛 군주", "6층 보스 = 잿빛 군주")
	# 새 그림 (제미나이 컨셉 시트에서 자른 64x72): 화면에선 원래 픽셀 크기
	_check(l.sprite.sprite_frames == BossArt.frames("ashen_lord") and absf(l.sprite.scale.y - 1.0) < 0.15, "잿빛 군주 새 그림, 크기 1:1 (%.2f)" % l.sprite.scale.y)
	# 걷기 그림 대신 떠다님: 쫓을 땐 7px 떠서 흔들림, 그림자는 작아짐
	await _frames(40)
	_check(l.state == AshenLord.S.CHASE and l._float_h > 5.0 and l.sprite.position.y < l._sprite_y * l._base_scale - 4.0 and l._shadow.scale.x < l.radius / 5.0, "쫓아올 땐 떠다님 (높이 %.1f)" % l._float_h)
	# 9) 할퀴기 패링
	await _calm(l, Vector2(22, 0))
	l.force("claw")
	await _until(func(): return l.state == AshenLord.S.CLAW and l.windup_t > 0.0 and l.windup_t < 0.08, 90)
	p.try_parry()
	_check(await _until(func(): return main.parries >= 1, 20) and l.stun_t > 1.0, "할퀴기 패링 → 기절")
	# 10) 화염 숨결: 부채꼴 안이면 맞고, 옆이면 무사
	await _calm(l, Vector2(80, 0))
	l.force("cone")
	_check(await _until(func(): return l.state == AshenLord.S.CONE, 30) and l.sprite.animation == "roar", "숨결 = 포효 자세")
	_check(await _until(func(): return p.hp < p.max_hp(), 90), "부채꼴 안 → 숨결에 맞음")
	await _calm(l, Vector2(80, 0))
	l.force("cone")
	await _frames(3)
	p.global_position += Vector2(0, 70)
	await _until(func(): return l.state == AshenLord.S.CHASE, 90)
	_check(p.hp == p.max_hp(), "부채꼴 밖으로 피하면 무사")
	# 11) 잿불 비
	await _calm(l, Vector2(100, 0))
	l.force("rain")
	await _frames(3)
	_check(main.floor_layer.get_children().filter(func(c): return c is Telegraph).size() == 6, "잿불 비 예고 6곳")
	_check(await _until_real(func(): return p.hp < p.max_hp(), 3.0), "가만히 있으면 잿불에 맞음")
	# 12) 잿빛 해일: 기둥 뒤면 무사, 트인 곳이면 큰 피해
	var col := Rect2()
	for r: Rect2 in main.dungeon.obstacles:
		if r.size.x <= 16.0 and main.dungeon.floor_rect().grow(-60).encloses(r):
			col = r
			break
	await _calm(l, Vector2(100, 0))
	l.global_position = col.get_center() + Vector2(-70, 0)
	var hide := col.get_center() + Vector2(col.size.x / 2.0 + 6.0, 0)
	p.global_position = hide
	await _frames(2)
	_check(l.covered(p.global_position), "기둥 뒤 = 숨결이 막힘")
	l.force("tide")
	await _frames(3)
	_check(l.state == AshenLord.S.TIDE and l.untargetable, "날아올라 해일 예고 (공격 안 받음)")
	_check(l.sprite.animation == "smash", "해일 = 날개 자세")
	await _frames(30)
	_check(l._float_h > 12.0, "해일 땐 높이 솟구침 (%.1f)" % l._float_h)
	_check(main.floor_layer.get_children().any(func(c): return c is AshenLord.TideZone), "맵 전체 예고 + 그림자 안전지대 그림")
	p.global_position = hide
	await _until(func(): return l.state != AshenLord.S.TIDE, 200)
	_check(p.hp == p.max_hp(), "기둥 뒤에 숨으면 무사")
	await _calm(l, Vector2(100, 0))
	# 트인 자리 찾기 (가운데에서 군주와 사이에 장애물이 없는 곳)
	for i in 40:
		if not l.covered(p.global_position):
			break
		p.global_position = main.dungeon.center() + Vector2.from_angle(TAU * i / 40.0) * 40.0
		l.global_position = p.global_position + Vector2(60, 0)
	_check(not l.covered(p.global_position), "트인 자리 찾음")
	l.force("tide")
	await _until(func(): return l.state == AshenLord.S.TIDE, 30)
	await _until(func(): return l.state != AshenLord.S.TIDE, 200)
	_check(p.max_hp() - p.hp > 30.0, "트인 곳이면 큰 피해 (%.0f)" % (p.max_hp() - p.hp))
	# 13) 2위상 숨결 두 번
	await _calm(l, Vector2(80, 0))
	l.take_damage(l.hp - l.max_hp_value * 0.49)
	l.force("cone")
	await _frames(2)
	_check(l.phase == 2 and l._cones_left == 2, "2위상: 숨결 두 번 연속")

	# 14) 6층 군주 처치 = 승리
	l.take_damage(1e9)
	var won := await _until_real(func(): return main.game_over.visible, 6.0)
	_check(won and main.game_over.victory, "6층 정복 → 승리 화면")
	paused = false
	_check(Codex.count("enemy_ashen_lord") == 1, "도감에 잿빛 군주")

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


func _shot_frames(n: int, stop: Callable) -> void:
	for i in n:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
		if stop.call():
			return


func _screenshot(path: String) -> void:
	var k := await _start(4) as FallenKnight
	await _calm(k, Vector2(80, -10))
	k.force("dash")
	await _shot_frames(60, func(): return k.state == FallenKnight.S.DASH_WIND and k._state_t < 0.35)
	await _save(path)
	var g := await _start(5) as PlagueGiant
	await _calm(g, Vector2(60, -10))
	g.force("vomit")
	await _shot_frames(150, func(): return main.floor_layer.get_children().any(func(c): return c is PlagueGiant.PoisonPool))
	g.force("stomp")
	await _shot_frames(150, func(): return main.floor_layer.get_children().any(func(c): return c is PlagueGiant.ShockRing and c.radius() > 50.0))
	await _save(path.replace("knight", "giant"))
	var l := await _start(6) as AshenLord
	await _calm(l, Vector2(60, -20))
	l.force("tide")
	await _shot_frames(100, func(): return l._state_t < 1.0)
	await _save(path.replace("knight", "lord"))
