extends SceneTree
## 0.19 Phase 3 테스트 (한 프로세스): 떠돌이 상인(2층부터·확률·시드), 상점(잿불 결제·칸 3개·쌓기·멈춤·나가기·상인 떠남),
## F 겸용(짧게 = 사용, 길게 = 칸 바꾸기, 가까이 물건이 있으면 물건 먼저), 아이템·주문서 효과 9가지 (주문서 컷인 동안 멈춤),
## 타임 스톱(적·투사체 정지), 통계에 "아이템"

var _fails := 0
var main: Main
var p: Player
var goblin := preload("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records_shop.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _foe(off: Vector2, hp: float = 1e5) -> Enemy:
	var e := main.enemies.spawn(goblin, p.global_position + off)
	e.hp = hp
	e.spawn_hp = hp
	e.special_t = 999.0  # 0.23 특수기(돌진)로 자리를 옮기지 않게
	return e


func _gone(e: Variant) -> bool:
	return not is_instance_valid(e) or e.dead


func _clear() -> void:
	for c in main.fx_layer.get_children() + main.floor_layer.get_children():
		if c is ItemEffects.Spirit or c is ItemEffects.Mine:
			c.queue_free()
	main.enemies.clear()
	p.global_position = main.dungeon.center()
	p.facing = Vector2.RIGHT
	p.hp = p.max_hp()
	await _frames(2)


func _press(seconds: float) -> void:
	Input.action_press("interact")
	await _secs(seconds)
	Input.action_release("interact")
	await _frames(3)


func _run() -> void:
	Terrain.props_enabled = false
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	p = main.player
	p._iframes = 9999.0

	# 1) 상인 등장
	_check(main.interactions.merchant == null, "1층엔 상인 없음")
	Interactions.merchant_chance = 1.0
	main.floor_num = 2
	main.interactions.reset(777)
	var mer := main.interactions.merchant
	_check(mer != null and mer in main.interactions.items, "2층부터 상인 (확률 1)")
	var spot := mer.position
	main.interactions.reset(777)
	_check(main.interactions.merchant.position == spot, "같은 시드면 같은 자리 (협동)")
	Interactions.merchant_chance = 0.0
	main.interactions.reset(777)
	_check(main.interactions.merchant == null, "확률 0이면 없음")
	var seen := 0
	Interactions.merchant_chance = Merchant.CHANCE
	for s in 40:
		main.interactions.reset(1000 + s * 1000)
		if main.interactions.merchant != null:
			seen += 1
	_check(seen == 40, "0.20.5: 2층부터 매 층 나옴 (40층 중 %d)" % seen)

	# 2) 상점
	Interactions.merchant_chance = 1.0
	main.interactions.reset(777)
	mer = main.interactions.merchant
	Meta.add_embers(200)
	p.global_position = mer.global_position + Vector2(8, 0)
	await _frames(3)
	_check(main.interactions.nearest == mer, "상인 곁에서 F 안내 (%s)" % mer.prompt)
	await _press(0.05)
	_check(main.items.shop.visible and paused, "F → 상점 열림 + 게임 멈춤")
	var e0 := Meta.embers()
	_check(main.items.shop.buy("potion") and Meta.embers() == e0 - 15, "물약 사기: 잿불 -15 (%d → %d)" % [e0, Meta.embers()])
	main.items.shop.buy("potion")
	_check(main.items.count("potion") == 2 and main.items.slots[1].is_empty(), "같은 물건은 한 칸에 쌓임")
	main.items.shop.buy("bomb")
	main.items.shop.buy("s_fire")
	_check(not main.items.can_add("mine") and not main.items.shop.buy("mine"), "칸 3개가 차면 다른 물건은 못 삼")
	_check(main.items.shop.buy("bomb"), "있는 물건은 더 살 수 있음")
	main.items.shop.buy("bomb")
	_check(main.items.count("bomb") == 3 and not main.items.shop.buy("bomb"), "폭탄은 3개까지")
	for k in 4:
		main.items.shop.buy("potion")
	_check(main.items.count("potion") == 5 and not main.items.can_add("potion"), "기력 물약은 5개까지")
	var before := Meta.embers()
	Meta.add_embers(-Meta.embers() + 10)
	_check(not main.items.shop.buy("s_time") and Meta.embers() == 10, "잿불이 모자라면 못 삼")
	Meta.add_embers(before - 10)
	main.items.shop.leave()
	await _frames(3)
	_check(not main.items.shop.visible and not paused, "나가기 → 닫히고 다시 움직임")
	_check(not is_instance_valid(mer) or mer.is_queued_for_deletion(), "상인은 떠남 (한 층에 한 번)")

	# 3) F 겸용: 짧게 = 사용, 길게 = 바꾸기, 가까이 물건이 있으면 물건 먼저
	await _clear()
	main.items.cur = 0
	p.hp = 20.0
	await _press(0.05)
	_check(p.hp > 20.0 and main.items.count("potion") == 4, "짧게 F → 물약 사용 (체력 %.0f)" % p.hp)
	await _press(1.0)
	_check(main.items.cur == 1 and main.items.count("bomb") == 3, "길게 F → 다음 칸(폭탄), 쓰지 않음 (%d, %s)" % [main.items.cur, main.items.slots])
	var chest := main.interactions.spawn_chest(p.global_position + Vector2(6, 0))
	await _frames(2)
	var bombs := main.items.count("bomb")
	await _press(0.05)
	_check((chest as Chest).opened and main.items.count("bomb") == bombs, "가까이 상자가 있으면 상자를 열고 아이템은 안 씀")
	for k in 40:  # 상자 보상 카드 고르기 (보석이 빨려 와 레벨업이 이어질 수 있음)
		await _frames(2)
		if main.level_up.visible:
			main.level_up._pick(0)
	await _frames(2)
	_check(not paused, "상자 보상 뒤 다시 움직임")

	# 4) 폭탄
	await _clear()
	var f1 := _foe(Vector2(70, 0), 30.0)
	var f2 := _foe(Vector2(75, 15), 30.0)
	var far := _foe(Vector2(-120, 0), 30.0)
	var d0 := float(RunStats.dmg.get("item", 0.0))
	ItemEffects.cast(main, "bomb")
	await _secs(1.2)
	_check(_gone(f1) and _gone(f2) and not _gone(far), "폭탄: 앞쪽 적 처치, 먼 적은 무사")
	_check(float(RunStats.dmg.get("item", 0.0)) > d0, "통계에 아이템 피해")

	# 5) 지뢰
	await _clear()
	ItemEffects.cast(main, "mine")
	var mine_pos := p.global_position
	p.global_position += Vector2(-150, 0)
	var walker := _foe(Vector2(150 + 60, 0), 30.0)
	walker.global_position = mine_pos + Vector2(60, 0)
	await _secs(0.8)
	walker.global_position = mine_pos + Vector2(4, 0)
	await _frames(4)
	_check(_gone(walker), "지뢰: 밟은 적 폭발")

	# 6) 주문서: 컷인 동안 멈춤 → 화염
	await _clear()
	var ring := []
	for k in 8:
		ring.append(_foe(Vector2.from_angle(TAU * k / 8.0) * 70.0 - Vector2(0, -6)))
	main.items.slots = [{id = "s_fire", n = 1}, {}, {}]
	main.items.cur = 0
	main.items.use_current()
	await _frames(1)
	_check(paused and ScrollCutin.active, "주문서: 화면 멈춤 + 가운데 컷인")
	var hp0: float = ring[0].hp
	await _secs(ScrollCutin.TIME + 0.7)
	_check(not paused and not ScrollCutin.active, "컷인 끝나면 다시 움직임")
	var burned := ring.filter(func(e): return e.hp < hp0).size()
	_check(burned >= 6, "화염 주문서: 둘레 적 %d/8 피해" % burned)

	# 7) 수룡
	await _clear()
	var line := [_foe(Vector2(60, 0)), _foe(Vector2(140, 0)), _foe(Vector2(0, 90))]
	var x0: float = line[1].global_position.x
	ItemEffects.cast(main, "s_water")
	await _secs(1.0)
	_check(line[0].hp < 1e5 and line[1].hp < 1e5 and line[2].hp >= 1e5, "수룡: 앞줄 적만 맞음")
	_check(line[1].global_position.x > x0 + 15.0, "수룡: 밀어냄 (%.0f px)" % (line[1].global_position.x - x0))

	# 8) 바람: 앞쪽 한 점으로 모음
	await _clear()
	var center := p.global_position + Vector2(60, 0)
	var spread := [_foe(Vector2(60, -110)), _foe(Vector2(60, 110)), _foe(Vector2(170, 0))]
	var dist0 := 0.0
	for e in spread:
		dist0 += e.global_position.distance_to(center)
	ItemEffects.cast(main, "s_wind")
	await _secs(0.8)
	var dist1 := 0.0
	for e in spread:
		dist1 += e.global_position.distance_to(center)
	_check(dist1 < dist0 * 0.6, "바람: 적을 한 점으로 끌어옴 (%.0f → %.0f)" % [dist0, dist1])

	# 9) 정령
	await _clear()
	var target := _foe(Vector2(90, 0))
	ItemEffects.cast(main, "s_spirit")
	await _secs(1.5)
	_check(target.hp < 1e5, "정령: 가까운 적을 쏨")
	_check(main.fx_layer.get_children().filter(func(c): return c is ItemEffects.Spirit).size() == 2, "정령 둘")

	# 10) 방패
	ItemEffects.cast(main, "s_shield")
	_check(p.shield_t >= 7.9 and is_equal_approx(p.shield_mult, 0.4), "방패 주문서: 8초 받는 피해 -60%")

	# 11) 타임 스톱
	await _clear()
	var runner := _foe(Vector2(120, 0))
	var pos0 := runner.global_position
	var bolt := EnemyProjectile.new()
	bolt.position = p.global_position + Vector2(-100, 0)
	bolt.velocity = Vector2(60, 0)
	bolt.player = p
	bolt.enemies = main.enemies
	bolt.dungeon = main.dungeon
	main.fx_layer.add_child(bolt)
	var b0 := bolt.position
	ItemEffects.cast(main, "s_time")
	await _secs(1.5)
	_check(runner.global_position.distance_to(pos0) < 2.0, "타임 스톱: 적이 멈춤 (%.1f px, 기절 %.2f)" % [runner.global_position.distance_to(pos0), runner.stun_t])
	_check(is_instance_valid(bolt) and bolt.position.distance_to(b0) < 1.0, "타임 스톱: 투사체도 공중에 멈춤")
	await _secs(4.2)
	_check(runner.global_position.distance_to(pos0) > 4.0, "5초 뒤 다시 움직임")

	Interactions.merchant_chance = Merchant.CHANCE
	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
