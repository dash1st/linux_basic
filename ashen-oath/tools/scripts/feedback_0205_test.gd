extends SceneTree
## 0.20.5 피드백 테스트: 미믹 물기(연 사람 최대 체력 10%, 무조건·안 쓰러짐), 상인(2층부터 매 층·시작 자리 가까이·
## 미니맵·화살표), 층 결과의 패시브 수치, 만렙(경험치 멈춤·상자는 아이템 — 무기가 다 강할 때), 장판 겹침·중첩 제한, 아이콘이 이름에 맞음

var _fails := 0
var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb0205.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _run() -> void:
	Terrain.props_enabled = false
	GameState.hero_id = "knight"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	var p := main.player

	# ─ 1) 미믹: 연 사람은 무조건 최대 체력 10% ─
	Interactions.mimic_chance = 1.0
	main.floor_num = 2
	main.interactions.reset(4242)
	var chests: Array = main.interactions.items.filter(func(it): return it is Chest)
	var mc: Chest = chests[0]
	p.hp = p.max_hp()
	p._iframes = 9999.0  # 무적이어도
	p.blocking = true
	mc.interact_by(true)
	_check(is_equal_approx(p.hp, p.max_hp() * 0.9), "미믹을 연 사람: 최대 체력 10%% 물림 (무적·막기여도) %.0f/%.0f" % [p.hp, p.max_hp()])
	p.blocking = false
	var other: Chest = chests[1]
	var hp0 := p.hp
	other.interact_by(false)
	_check(is_equal_approx(p.hp, hp0), "동료가 연 미믹은 내 체력을 안 깎음")
	p.hp = 3.0
	(chests[2] as Chest).interact_by(true)
	_check(p.hp >= 1.0 and not p.dead, "체력이 적어도 쓰러지지는 않음 (%.1f)" % p.hp)
	p.hp = p.max_hp()
	await _wait(0.6)
	main.enemies.clear()
	Interactions.mimic_chance = 0.15

	# ─ 2) 상인: 2층부터 매 층, 시작 자리 가까이 ─
	Interactions.merchant_chance = Merchant.CHANCE
	var near := 0
	for s in 12:
		main.interactions.reset(9000 + s * 77)
		var mer := main.interactions.merchant
		if mer != null and mer.position.distance_to(main.dungeon.center()) < 170.0 and not main.dungeon.is_blocked(mer.position, 10.0):
			near += 1
	_check(near == 12, "매 층 상인이 시작 자리 가까이·트인 곳에 (12층 중 %d)" % near)
	main.interactions.reset(321)
	var spot := main.interactions.merchant.position
	main.interactions.reset(321)
	_check(main.interactions.merchant.position == spot, "같은 시드면 같은 자리 (협동)")
	var marks: Array = main._marker_targets()
	_check(marks.any(func(m): return m[1] == Color("7dffa0")), "화면 밖 화살표에 상인")
	main.floor_num = 1
	main.interactions.reset(321)
	_check(main.interactions.merchant == null, "1층엔 상인 없음")

	# ─ 3) 층 결과: 패시브마다 모은 효과 ─
	main.loadout.apply({kind = "passive", id = "might"})
	main.loadout.apply({kind = "passive", id = "might"})
	main.loadout.apply({kind = "passive", id = "focus"})
	main.loadout.apply({kind = "passive", id = "vigor"})
	var sm := StageStatsScreen.summary(main, true)
	var texts := {}
	for pa in sm["passives"]:
		texts[pa[0]] = pa[2]
	_check(texts.get("힘의 반지") == "피해 +20%", "힘의 반지 2 → %s" % texts.get("힘의 반지"))
	_check(texts.get("집중의 묵주") == "재사용 -8%", "집중의 묵주 1 → %s" % texts.get("집중의 묵주"))
	_check(texts.get("활력의 물약") == "최대 체력 +20", "활력의 물약 1 → %s" % texts.get("활력의 물약"))
	_check((Registry.PASSIVES["parry_charm"] as PassiveDef).total_text(2) == "패링 시간 +0.06초", "패링의 부적 2 → 초")

	# ─ 4) 만렙 ─
	main.level = LevelCap.MAX - 1
	main.xp = 0.0
	main.level_up.visible = true  # 카드 화면은 띄우지 않게 (카드는 쌓이기만)
	main.add_xp(main.config.xp_to_next(main.level) * 3.0)
	_check(main.level == LevelCap.MAX, "만렙에서 멈춤 (Lv %d)" % main.level)
	_check(main.xp == 0.0, "만렙이면 경험치가 쌓이지 않음")
	# 0.20.8: 무기를 다 강하게 했으면 예전처럼 멈춤 (무기 카드가 남은 경우는 feedback_0208_test)
	for w in main.loadout.weapons.values():
		(w as Weapon).level = (w as Weapon).def.max_level
	var slots0: int = main.config.weapon_slots
	main.config.weapon_slots = main.loadout.weapons.size()
	main._bonus_cards = 0
	main.add_xp(9999.0)
	_check(main.level == LevelCap.MAX and main.xp == 0.0 and main._bonus_cards == 0, "무기도 다 강하면 더 먹어도 그대로")
	_check(main.hud.level_label.text.contains("만렙"), "HUD에 만렙 표시: " + main.hud.level_label.text)
	var bonus0: int = main._bonus_cards
	main.grant_bonus_card("보물 상자!")
	_check(main._bonus_cards == bonus0, "무기도 다 강하면 만렙 보물 상자는 카드 대신 아이템")
	main.config.weapon_slots = slots0
	main.level_up.visible = false
	_check(LateJoin.catch_up(main, LevelCap.MAX + 20) == 0, "따라잡기도 만렙까지만")

	# ─ 5) 장판: 같은 자리 겹침 2개까지, 한 적이 받는 장판 피해 3개까지 ─
	HolyWater.Pool.live.clear()
	var at := p.global_position + Vector2(90, 0)
	var pools := []
	for i in 6:
		var pl := HolyWater.Pool.new()
		pl.position = at
		pl.radius = 20.0
		pl.damage = 5.0
		pl.heal = 0.0
		pl.life = 3.0
		pl.src = "fireball"
		pl.enemies = main.enemies
		main.fx_layer.add_child(pl)
		pools.append(pl)
	await _frames(1)
	var alive := pools.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	_check(alive.size() == HolyWater.Pool.MAX_OVERLAP, "같은 무기 장판은 한 자리에 %d개까지 (%d)" % [HolyWater.Pool.MAX_OVERLAP, alive.size()])
	var dummy := Node.new()
	var ok := 0
	for i in 6:
		if HolyWater.Pool.can_hit(dummy):
			ok += 1
	_check(ok == HolyWater.Pool.MAX_STACK, "한 적이 한 번에 받는 장판 피해 %d개까지 (%d)" % [HolyWater.Pool.MAX_STACK, ok])
	await _frames(HolyWater.Pool.STACK_FRAMES + 1)
	_check(HolyWater.Pool.can_hit(dummy), "잠시 뒤엔 다시 받음")
	dummy.free()

	# ─ 6) 아이콘이 이름에 맞음 ─
	var want := {"might": "pi_ring_might", "twin_ring": "pi_twin_ring", "focus": "pi_rosary", "reach": "pi_glove",
		"swift": "pi_boots", "regen": "pi_chalice", "magnet": "pi_magnet", "whetstone": "pi_whetstone", "parry_charm": "pi_charm"}
	for id in want:
		_check((Registry.PASSIVES[id] as PassiveDef).icon == want[id], "%s 아이콘 %s" % [Registry.PASSIVES[id].display_name, Registry.PASSIVES[id].icon])
	var all_ok := true
	for id in Registry.PASSIVES:
		all_ok = all_ok and SpriteAtlas.has(Registry.PASSIVES[id].icon)
	for id in Registry.WEAPONS:
		all_ok = all_ok and SpriteAtlas.has(Registry.WEAPONS[id].icon) and SpriteAtlas.has(Evolutions.icon_for(id, Registry.WEAPONS[id].icon))
	_check(all_ok, "모든 패시브·무기·진화 아이콘이 있음")
	for n: String in ProcIcons.NAMES:
		var t := SpriteAtlas.texture(n)
		var img := t.atlas.get_image()
		var opaque := 0
		for y in 16:
			for x in 16:
				if img.get_pixel(x, y).a > 0.5:
					opaque += 1
		if opaque < 20:
			_check(false, "%s 그림이 비어 있음 (%d칸)" % [n, opaque])
	_check(Registry.WEAPONS["shield_bash"].icon == "pi_shield" and Evolutions.icon_for("fireball", "") == "pi_sun", "방패 밀치기=방패, 태양 화구=해")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
