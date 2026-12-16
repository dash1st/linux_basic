extends SceneTree
## 0.19 Phase 4 테스트: 새 직업 레인저·연금술사 — 시작 무기·스킬·무기 3개(갈래·진화)·해금 가격,
## 무기마다 실제로 적을 맞힘, 스킬 6개 효과 (멀티샷 관통·그물 묶기·폭풍 화살비·대형 폭탄·부식 구름·만능 영약), 영약 회복, 타이틀 카드 6장

var _fails := 0
var main: Main
var p: Player
var goblin := preload("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records_class.cfg"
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


func _start(hero_id: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	GameState.hero_id = hero_id
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 9999.0
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _clear() -> void:
	main.enemies.clear()
	for c in main.fx_layer.get_children():
		if c is SnareTrap.Trap or c is HolyWater.Pool:
			c.queue_free()
	p.global_position = main.dungeon.center()
	p.facing = Vector2.RIGHT
	p.hp = p.max_hp()
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	await _frames(2)


func _foe(off: Vector2, hp: float = 1e5) -> Enemy:
	var e := main.enemies.spawn(goblin, p.global_position + off)
	e.hp = hp
	e.spawn_hp = hp
	return e


## 무기 하나만 켜고 secs초 돌린 뒤 적이 피해를 입었나
func _weapon_hits(id: String, offs: Array, secs: float = 2.5) -> int:
	await _clear()
	var w: Weapon = main.loadout.weapons.get(id)
	if w == null:
		w = main.loadout.add_weapon(id)
	var foes := []
	for o in offs:
		foes.append(_foe(o))
	w._timer = 0.0
	w.set_physics_process(true)
	await _secs(secs)
	w.set_physics_process(false)
	return foes.filter(func(e): return is_instance_valid(e) and e.hp < 1e5).size()


func _run() -> void:
	# 타이틀 카드
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check(title._cards.size() == 6, "타이틀 직업 카드 6장")
	var right := 0.0
	for c in title._cards:
		right = maxf(right, c.position.x + c.size.x)
	_check(right <= 480.0 and title._cards[0].position.x >= 0.0, "카드가 화면 안에 (오른쪽 끝 %.0f)" % right)
	title.queue_free()
	_check(Meta.HERO_UNLOCKS.get("ranger", 0) > 0 and Meta.HERO_UNLOCKS.get("alchemist", 0) > 0, "두 직업 모두 잿불 해금")
	_check(not Meta.hero_unlocked("ranger") and not Meta.hero_unlocked("alchemist"), "처음엔 잠김")
	Meta.add_embers(1000)
	_check(Meta.unlock_hero("ranger") and Meta.unlock_hero("alchemist"), "잿불로 해금")

	for hid in ["ranger", "alchemist"]:
		var weps: Array = WeaponTree.HERO_WEAPONS[hid]
		_check(weps.size() == 3, "%s 무기 3개" % hid)
		for wid in weps:
			_check(Registry.WEAPONS.has(wid) and Registry.WEAPON_SCRIPTS.has(wid), "%s 등록" % wid)
			_check(WeaponTree.LIST.has(wid) and WeaponTree.LIST[wid].size() == 2, "%s 갈래 2개" % wid)
			_check(Evolutions.LIST.has(wid) and Registry.PASSIVES.has(Evolutions.passive_for(wid)), "%s 진화 (%s)" % [wid, Evolutions.passive_for(wid)])
		_check(BondLink.BONDS.has(hid) and Affinity.HERO_TYPE.has(hid), "%s 함께 효과·상성" % hid)

	# ─── 레인저 ───
	await _start("ranger")
	_check(p.hero.id == "ranger" and p.hero.sprite == "elf_f" and main.loadout.weapons.has("longbow"), "레인저 (장궁 시작, 엘프)")
	_check(main.skills.skills[0].def.id == "multishot" and main.skills.skills[1].def.id == "net_trap" and main.skills.skills[2].def.id == "arrow_storm", "스킬: 멀티샷·그물·폭풍 화살비")
	_check(await _weapon_hits("longbow", [Vector2(60, 0), Vector2(100, 0)], 1.5) == 2, "장궁: 화살이 적 둘을 꿰뚫음")
	var n := await _weapon_hits("snare", [Vector2(50, 10)], 3.0)
	_check(n == 1, "사냥 덫: 발밑에 놓여 밟은 적 피해")
	_check(main.enemies.enemies[0].stun_t > 0.0 if not main.enemies.enemies.is_empty() else false, "덫에 걸리면 묶임")
	_check(await _weapon_hits("volley", [Vector2(60, 0), Vector2(70, 10)], 2.0) == 2, "화살비: 무리 모두 맞음")
	# 멀티샷
	await _clear()
	var row := [_foe(Vector2(50, 0)), _foe(Vector2(80, 0)), _foe(Vector2(110, 0)), _foe(Vector2(60, 40))]
	_check(main.skills.try_use(0), "Q 멀티샷")
	await _secs(0.5)
	_check(row[0].hp < 1e5 and row[1].hp < 1e5 and row[2].hp < 1e5, "멀티샷: 한 줄 셋을 꿰뚫음")
	_check(row[3].hp < 1e5, "멀티샷: 부채꼴로 옆 적도")
	# 그물
	await _clear()
	var tied := [_foe(Vector2(70, 0)), _foe(Vector2(80, 20)), _foe(Vector2(-80, 0))]
	_check(main.skills.try_use(1), "E 그물 던지기")
	await _secs(0.5)
	_check(tied[0].stun_t > 1.5 and tied[1].stun_t > 1.5 and tied[2].stun_t <= 0.0, "그물: 앞쪽 적만 묶임")
	# 폭풍 화살비
	await _clear()
	var around := []
	for k in 6:
		around.append(_foe(Vector2.from_angle(TAU * k / 6.0) * 80.0))
	main.skills.add_rage(9999.0)
	_check(main.skills.try_use(2), "R 폭풍 화살비")
	await _secs(3.8)
	var hit := around.filter(func(e): return e.hp < 1e5).size()
	_check(hit >= 5, "폭풍 화살비: 둘레 적 %d/6 맞음" % hit)

	# ─── 연금술사 ───
	await _start("alchemist")
	_check(p.hero.id == "alchemist" and p.hero.sprite == "dwarf_m" and main.loadout.weapons.has("flask_bomb"), "연금술사 (화염 플라스크 시작, 드워프)")
	_check(main.skills.skills[0].def.id == "flamethrower" and main.skills.skills[1].def.id == "gravity_well" and main.skills.skills[2].def.id == "panacea", "스킬: 화염방사기·중력 붕괴·만능 영약")
	_check(await _weapon_hits("flask_bomb", [Vector2(70, 0)], 1.5) == 1, "화염 플라스크: 던져서 터짐")
	_check(not main.enemies.enemies.is_empty() and main.enemies.enemies[0].burn_t > 0.0, "플라스크: 화상")
	_check(await _weapon_hits("acid_flask", [Vector2(14, 0)], 2.0) == 1, "부식 장판: 안의 적 피해")
	_check(not main.enemies.enemies.is_empty() and main.enemies.enemies[0].vuln_t > 0.0, "부식 장판: 약점 노출")
	await _clear()
	p.hp = 40.0
	var near := _foe(Vector2(20, 0))
	var x0 := near.global_position.x
	var el := main.loadout.add_weapon("elixir")
	el._timer = 0.0
	el.set_physics_process(true)
	await _frames(3)
	el.set_physics_process(false)
	_check(p.hp > 40.0, "치유 영약: 나를 회복 (%.0f)" % p.hp)
	await _secs(0.3)
	_check(near.hp < 1e5 and near.global_position.x > x0 + 4.0, "치유 영약: 둘레 적 피해 + 밀침")
	# 0.20.14 화염방사기: 앞쪽 부채꼴 피해 + 화상 + 뒤로 밀림 (뒤는 무사)
	await _clear()
	var fl := [_foe(Vector2(40, 0)), _foe(Vector2(60, 10)), _foe(Vector2(-50, 0))]
	var fx0: float = fl[0].global_position.x
	_check(main.skills.try_use(0), "Q 화염방사기")
	await _secs(1.0)
	_check(fl[0].hp < 1e5 and fl[1].hp < 1e5 and fl[2].hp >= 1e5, "화염방사기: 앞쪽 부채꼴만")
	_check(fl[0].burn_t > 0.0 and fl[0].global_position.x > fx0 + 50.0, "화염방사기: 화상 + 불꽃 밖까지 확 밀림 (%.0f)" % (fl[0].global_position.x - fx0))
	await _secs(2.0)
	# 0.20.18 다 쓰면 불꽃이 확실히 꺼짐 (전엔 멈춘 뒤에도 0.35초마다 조금씩 다시 뿜음)
	var flames := 0
	for c in main.find_children("*", "Node2D", true, false):
		if c.has_method("is_stopped"):
			flames += 1
	_check(flames == 0, "화염방사기: 다 쓰면 불꽃이 사라짐 (%d개 남음)" % flames)
	# 0.20.14 중력 붕괴: 흩어진 적을 한곳으로 → 폭발. 엘리트는 안 빨림
	await _clear()
	var spread := []
	for k in 6:
		spread.append(_foe(Vector2.from_angle(TAU * k / 6.0) * 120.0 + Vector2(60, 0)))
	var el2 := _foe(Vector2(-150, 0))
	el2.elite = true
	var el_x := el2.global_position
	el2.stun(9.0)
	for e in spread:
		e.stun(9.0)
	_check(main.skills.try_use(1), "E 중력 붕괴")
	await _secs(1.6)
	var c := Vector2.ZERO
	for e in spread:
		c += e.global_position
	c /= spread.size()
	var far := 0.0
	for e in spread:
		far = maxf(far, e.global_position.distance_to(c))
	_check(far < 60.0, "중력 붕괴: 한곳으로 모임 (가장 먼 %.0f)" % far)
	await _secs(0.5)
	_check(spread.filter(func(e): return e.hp < 1e5).size() >= 5, "중력 붕괴: 압축 폭발 피해")
	_check(el2.global_position.distance_to(el_x) < 10.0, "중력 붕괴: 엘리트는 안 빨림")
	# 0.20.14 연막 도약: 2번, 떠난 자리 연막에 적이 겁먹음
	await _clear()
	_check(p.hero.dodge_name == "연막 도약" and p.hero.roll_charges == 2, "회피: 연막 도약 2번")
	var sm := _foe(Vector2(16, 0))
	p.try_roll()
	await _secs(0.5)
	_check(sm.fear_t > 0.0, "연막: 곁의 적이 헤맴")
	# 만능 영약
	await _clear()
	p.hp = 20.0
	var pushed := _foe(Vector2(40, 0))
	var px := pushed.global_position.x
	main.skills.add_rage(9999.0)
	_check(main.skills.try_use(2), "R 만능 영약")
	await _secs(0.4)
	_check(p.hp >= 20.0 + p.max_hp() * 0.45 and p.shield_t > 3.0, "만능 영약: 체력 50%% + 방패 (%.0f)" % p.hp)
	_check(pushed.hp < 1e5 and pushed.global_position.x > px + 10.0, "만능 영약: 둘레 적 날아감")
	_check(main.loadout.weapons["flask_bomb"].frenzy_t > 7.0, "만능 영약: 8초 플라스크 2배")

	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
