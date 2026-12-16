extends SceneTree
## 0.17 테스트: 상성(직업 계열 × 적 종족), 직업 전용 무기 3개씩, 무기 테크 트리(3레벨 갈림길),
## 새 무기 5종이 적을 맞힘, 갈래 특수 효과, 난이도 기본 배율, 균형의 심판자(모습별 무적·봉인·심판).
## 실행: godot --headless --path . -s res://tools/scripts/tree_test.gd

var _fails := 0
var main: Main
var p: Player
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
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
		if main.level_up.visible:
			main.level_up._pick(0)
		await physics_frame
	return cond.call()


func _start(hero: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	GameState.hero_id = hero
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player


func _clear_weapons() -> void:
	for id in main.loadout.weapons.keys():
		(main.loadout.weapons[id] as Weapon).queue_free()
	main.loadout.weapons.clear()


func _run() -> void:
	# 1) 상성 표
	_check(Affinity.mult("knight", "goblin") == Affinity.STRONG, "방패기사 → 야수(고블린) x1.5")
	_check(Affinity.mult("knight", "orc_warrior") == Affinity.WEAK, "방패기사 → 갑옷(오크) x0.6")
	_check(Affinity.mult("elementalist", "orc_warrior") == Affinity.STRONG, "원소술사 → 갑옷 x1.5")
	_check(Affinity.mult("shadow", "imp") == Affinity.STRONG and Affinity.mult("shadow", "skeleton") == Affinity.WEAK,
		"그림자 → 악마↑ 언데드↓")
	_check(Affinity.mult("cleric", "skeleton") == Affinity.STRONG and Affinity.mult("cleric", "goblin") == Affinity.WEAK,
		"성직자 → 언데드↑ 야수↓")
	# 모든 종족에 강한 계열이 정확히 하나 (같은 계열 직업은 한 번만 셈 — 레인저=물리, 연금술사=마법)
	var by_type := {}
	for h in TitleScreen.HERO_ORDER:
		by_type[Affinity.type_of(h)] = h
	for r in ["beast", "armored", "undead", "demon"]:
		var strong := 0
		var weak := 0
		for h in by_type.values():
			var m := Affinity.mult_race(h, r)
			strong += 1 if m > 1.0 else 0
			weak += 1 if m < 1.0 else 0
		_check(strong == 1 and weak == 1, "%s: 강한 직업 1, 약한 직업 1" % Affinity.RACE_NAMES[r])

	# 2) 직업 전용 무기
	var all := {}
	for h: String in WeaponTree.HERO_WEAPONS:
		var ws: Array = WeaponTree.HERO_WEAPONS[h]
		_check(ws.size() == 4 and Registry.hero(h).start_weapon in ws, "%s 무기 4개 (0.21.2), 시작 무기 포함" % h)
		for id in ws:
			_check(not all.has(id), "무기 %s는 한 직업 것" % id)
			all[id] = true
			_check(Registry.WEAPONS.has(id) and WeaponTree.LIST.has(id) and Evolutions.LIST.has(id),
				"%s: 등록·갈래 2개·진화" % id)

	await _start("cleric")
	_check(main.enemies.hp_mult == main.config.enemy_hp_base and main.config.enemy_hp_base > 1.0, "1층부터 적 체력 x%.2f" % main.enemies.hp_mult)
	_check(main.enemies.dmg_mult > 1.0, "1층부터 적 공격 x%.2f" % main.enemies.dmg_mult)
	var seen := {}
	for i in 40:
		for c in main.loadout.roll_choices(4):
			if c.kind.begins_with("weapon"):
				seen[c.id] = true
	var ok := true
	for id in seen:
		if not id in WeaponTree.HERO_WEAPONS["cleric"]:
			ok = false
	_check(ok and seen.size() >= 2, "성직자 카드엔 성직자 무기만: %s" % ", ".join(seen.keys()))

	# 3) 테크 트리: 2레벨 → 다음 카드에 갈래 A/B
	var aura: Weapon = main.loadout.weapons["holy_chain"]  # 0.20.20 성직자 시작 무기 = 빛의 사슬
	aura.level = WeaponTree.BRANCH_LEVEL - 1
	var pair_seen := false
	for i in 60:
		var cs := main.loadout.roll_choices(4)
		var br := cs.filter(func(c): return c.kind == "weapon_branch")
		if br.size() == 2:
			pair_seen = br[0].branch != br[1].branch
			break
	_check(pair_seen, "3레벨 갈림길: 두 갈래 카드가 함께")
	var before_area := aura.area()
	main.loadout.apply({kind = "weapon_branch", id = "holy_chain", branch = 1})
	_check(aura.level == WeaponTree.BRANCH_LEVEL and aura.branch == 1, "갈래 고르면 3레벨 + 갈래 B")
	_check(aura.display_name().contains("·"), "무기 이름에 갈래: " + aura.display_name())
	_check(aura.damage() > 0.0 and aura.area() > 0.0 and before_area > 0.0, "갈래 배율 적용")
	var again := false
	for i in 30:
		for c in main.loadout.roll_choices(4):
			if c.kind == "weapon_branch":
				again = true
	_check(not again, "갈래는 한 번만")

	# 4) 상성 피해: 성직자 → 해골(언데드) 크게, 고블린(야수) 작게
	_clear_weapons()
	var skel: EnemyDef = load("res://assets/data/enemies/skeleton.tres")
	var s := main.enemies.spawn(skel, p.global_position + Vector2(200, 0))
	var g := main.enemies.spawn(goblin, p.global_position + Vector2(-200, 0))
	s.hp = 1000.0
	g.hp = 1000.0
	s.take_damage(10.0, Vector2.ZERO, 0.0, false, true)
	g.take_damage(10.0, Vector2.ZERO, 0.0, false, true)
	var ds := 1000.0 - s.hp
	var dg := 1000.0 - g.hp
	_check(ds >= 14.9 and dg <= 6.1, "성직자: 해골 %.1f / 고블린 %.1f" % [ds, dg])
	s.queue_free()
	g.queue_free()

	# 5) 새 무기 5종이 적을 맞힌다
	for pair in [["knight", "war_hammer"], ["shadow", "shuriken"], ["shadow", "shadow_spikes"],
			["cleric", "holy_lance"], ["cleric", "holy_water"]]:
		await _start(pair[0])
		_clear_weapons()
		var w := main.loadout.add_weapon(pair[1])
		var t := main.enemies.spawn(orc, p.global_position + Vector2(40, 0))
		t.stun(30.0)
		t.hp = 1e6
		var hit := await _until(func(): return t.hp < 1e6, 300)
		_check(hit, "%s(%s): 적에게 피해" % [w.def.display_name, pair[0]])

	# 6) 갈래 특수: 방패 밀치기 기절 / 전쟁 망치 약점 노출
	await _start("knight")
	_clear_weapons()
	var bash := main.loadout.add_weapon("shield_bash")
	bash.level = 3
	bash.choose_branch(0, WeaponTree.LIST["shield_bash"][0])
	var t2 := main.enemies.spawn(orc, p.global_position + Vector2(18, 0))
	p.facing = Vector2.RIGHT
	t2.hp = 1e6
	var stunned := await _until(func(): return t2.stun_t > 0.0, 240)
	_check(stunned, "기절 갈래: 방패 밀치기에 기절")
	# 자동 무기 기절은 보스 제외 (계속 묶여 패턴이 안 나오던 문제)
	var gq := StoneGolem.new()
	main.enemies.spawn(load("res://assets/data/enemies/stone_golem.tres"), p.global_position + Vector2(20, 0), gq)
	gq.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
	gq.hp = 1e6
	var gq_hit := await _until(func(): return gq.hp < 1e6, 240)
	_check(gq_hit and gq.stun_t <= 0.0, "기절 갈래도 보스는 기절 안 시킴 (골렘 기믹 보호)")
	main.enemies.remove(gq)
	_clear_weapons()
	var hm := main.loadout.add_weapon("war_hammer")
	hm.level = 3
	hm.choose_branch(1, WeaponTree.LIST["war_hammer"][1])
	t2.hp = 1e6
	var exposed := await _until(func(): return t2.vuln_t > 0.0, 300)
	_check(exposed, "분쇄 갈래: 망치 맞은 적 약점 노출")

	# 7) 균형의 심판자 (혼자 판에서도 시험할 수 있게 직접 소환)
	await _start("knight")
	_clear_weapons()
	var arb := Arbiter.new()
	main.enemies.spawn(main.COOP_FINAL[0], p.global_position + Vector2(120, 0), arb)
	arb.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
	_check(arb.aspect_race() == "beast" and arb.immune_type() == "holy", "첫 모습 야수: 신성 안 통함")
	Enemy.local_hero = "cleric"
	var hp0 := arb.hp
	arb.take_damage(50.0)
	_check(arb.hp == hp0, "야수 모습에 성직자 공격 무효")
	Enemy.local_hero = "knight"
	arb.take_damage(50.0)
	_check(is_equal_approx(hp0 - arb.hp, 75.0), "야수 모습에 방패기사 x1.5 (%.1f)" % (hp0 - arb.hp))
	arb.take_damage(arb.seal + 10.0)
	_check(arb.seal <= 0.0 and arb.stun_t > 0.0 and arb.broken_t > 0.0, "봉인 파괴 → 기절 + 약점")
	# 다음 모습: 갑옷 → 방패기사 무효
	arb.aspect_t = 0.01
	await _frames(3)
	_check(arb.aspect_race() == "armored" and arb.immune_type() == "physical", "다음 모습 갑옷: 물리 안 통함")
	var hp1 := arb.hp
	arb.take_damage(50.0)
	_check(arb.hp == hp1, "갑옷 모습에 방패기사 공격 무효")
	# 봉인을 못 깨면 심판 → 쓰러짐
	p._dodge_iframes = 0.0
	p._iframes = 0.0
	arb.aspect_t = 0.01
	var judged := await _until(func(): return p.dead, int((Arbiter.JUDGE_WARN + 1.0) * 60))
	_check(judged, "봉인 못 깨면 심판 → 쓰러짐")
	_check(Affinity.race_line("arbiter").contains("모습"), "도감 안내: " + Affinity.race_line("arbiter"))

	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
