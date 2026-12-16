extends SceneTree
## 0.20.20 성직자 시작 무기 빛의 사슬 + 빛의 창 약한 적 먼저 + 요정의 광폭 테스트:
##  - 성직자 시작 무기 = 빛의 사슬, 오라는 직업 무기에서 빠짐, 진화·아이콘
##  - 사슬: 가까운 적 2마리 묶고 피해, 먼 적은 안 닿음, 다음엔 안 묶인 적 먼저
##  - 갈래 인도의 사슬: 한데 끌어 모음 (빛의 감옥이 있으면 그 안으로) / 심판의 사슬: 낙인
##  - 빛의 창: 묶이거나 낙인 찍힌 적을 먼저 노림
##  - 요정: 성직자에겐 층마다 반드시, 붙잡으면 체력 50% + 광폭(사슬·창 피해 x3·개수 +6·재사용 x0.3, 창은 사방으로), 시간이 지나면 걷힘

var _fails := 0
var main: Main
var p: Player
var goblin := preload("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records_chain.cfg"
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


func _clear() -> void:
	main.enemies.clear()
	for c in main.fx_layer.get_children():
		if c is LightCageSkill.Barrier or c is HolyChain.ChainFx:
			c.queue_free()
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.facing = Vector2.RIGHT
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
		(w as Weapon)._timer = 0.0
	await _frames(2)


func _foe(off: Vector2, hp: float = 1e5) -> Enemy:
	var e := main.enemies.spawn(goblin, p.global_position + off)
	e.hp = hp
	e.spawn_hp = hp
	return e


func _run() -> void:
	Enemy.diff_speed = 0.0
	FairyVisitor.force = 0  # 요정이 저절로 나오지 않게 (직접 불러 시험)
	GameState.hero_id = "cleric"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 9999.0

	# ─── 시작 무기 ───
	_check(main.loadout.weapons.has("holy_chain") and not main.loadout.weapons.has("holy_aura"), "성직자 시작 무기 = 빛의 사슬")
	_check(WeaponTree.pool("cleric") == ["holy_chain", "holy_lance", "holy_water", "holy_bell"], "성직자 무기: 사슬·창·성수·종 (오라는 빠짐)")
	_check(Evolutions.LIST.has("holy_chain") and ProcIcons.has("pi_chain") and ProcIcons.has("pi_chain_gold"), "사슬 진화·아이콘")
	_check(WeaponTree.LIST.has("holy_chain") and WeaponTree.LIST["holy_chain"].size() == 2, "사슬 갈래 둘")
	var chain: HolyChain = main.loadout.weapons["holy_chain"]

	# ─── 사슬: 가까운 둘 묶기 ───
	await _clear()
	var a := _foe(Vector2(50, 0))
	var b := _foe(Vector2(-60, 20))
	var c := _foe(Vector2(0, 100))
	var far := _foe(Vector2(260, 0))
	_check(chain.fire(), "사슬 발동")
	_check(a.stun_t > 0.3 and b.stun_t > 0.3, "가까운 둘 묶임")
	_check(a.hp < a.spawn_hp and b.hp < b.spawn_hp, "묶인 적 피해")
	_check(c.stun_t <= 0.0 and far.stun_t <= 0.0, "셋째·먼 적은 이번엔 안 묶임")
	_check(_count_chains() == 2, "사슬 그림 둘")
	chain.fire()
	_check(c.stun_t > 0.0, "다음 사슬은 아직 안 묶인 적 먼저")
	_check(far.stun_t <= 0.0, "먼 적은 안 닿음")

	# ─── 갈래 A 인도의 사슬 ───
	main.loadout.apply({kind = "weapon_branch", id = "holy_chain", branch = 0})
	_check(chain.has("gather"), "갈래 A: 인도의 사슬")
	await _clear()
	var l := _foe(Vector2(60, -70))
	var r := _foe(Vector2(60, 70))
	var gap0 := l.global_position.distance_to(r.global_position)
	chain.fire()
	await _frames(30)
	var gap1 := l.global_position.distance_to(r.global_position)
	_check(gap1 < gap0 * 0.5, "묶은 적을 한데 끌어 모음 (%.0f → %.0f)" % [gap0, gap1])
	# 빛의 감옥이 있으면 그 안으로
	await _clear()
	var cage := LightCageSkill.Cage.new()
	cage.position = p.global_position + Vector2(0, -110)
	cage.radius = 45.0
	cage.life = 5.0
	cage.enemies = main.enemies
	cage.deal = false
	main.fx_layer.add_child(cage)
	var x1 := _foe(Vector2(70, 30))
	var x2 := _foe(Vector2(-70, 30))
	chain.fire()
	await _frames(40)
	var in_cage := [x1, x2].filter(func(e): return e.global_position.distance_to(cage.global_position) <= cage.radius).size()
	_check(in_cage == 2, "빛의 감옥이 있으면 그 안으로 끌어 넣음 (%d/2)" % in_cage)
	_check(cage.caged.has(x1) and cage.caged.has(x2), "끌려 들어간 적은 감옥에 갇힘")

	# ─── 갈래 B 심판의 사슬 (새로 시작해 시험) ───
	chain.branch = -1
	chain.special = ""
	chain.choose_branch(1, WeaponTree.LIST["holy_chain"][1])
	_check(chain.has("mark"), "갈래 B: 심판의 사슬")
	await _clear()
	var m := _foe(Vector2(50, 0))
	chain.fire()
	_check(m.vuln_t > 2.0, "묶인 적에게 심판의 낙인")

	# ─── 빛의 창: 약한 적 먼저 ───
	var lance: Weapon = main.loadout.add_weapon("holy_lance")
	await _clear()
	var plain := _foe(Vector2(50, 0))
	var weak := _foe(Vector2(-120, 0))
	weak.stun_t = 5.0
	lance.fire()
	_check(weak.hp < weak.spawn_hp and plain.hp >= plain.spawn_hp, "빛의 창은 묶인 적을 먼저 노림 (가까운 보통 적보다)")

	# ─── 요정의 광폭 ───
	var fairy := main.fairy
	FairyVisitor.force = -1
	fairy._new_floor()
	_check(fairy._when >= 0.0, "성직자에겐 층마다 반드시 요정")
	FairyVisitor.force = 0
	await _clear()
	var base_dmg := chain.damage()
	var base_n := chain.amount()
	var base_lance_n := lance.amount()
	var base_cd := lance.cooldown()
	p.hp = p.max_hp() * 0.3
	fairy.appear()
	_check(fairy._fairy != null, "빛의 요정이 나타남")
	p.global_position = fairy._fairy.global_position
	await _frames(3)
	_check(fairy._fairy == null and FairyVisitor.frenzy > 7.0, "붙잡으면 광폭 (%.1f초)" % FairyVisitor.frenzy)
	_check(p.hp >= p.max_hp() * 0.75, "체력 50%% 회복 (%.0f/%.0f)" % [p.hp, p.max_hp()])
	_check(chain.damage() >= base_dmg * 2.9 and chain.amount() == base_n + FairyVisitor.FRENZY_PLUS, "광폭: 사슬 피해 x3·개수 +6 (%d → %d)" % [base_n, chain.amount()])
	_check(lance.amount() == base_lance_n + FairyVisitor.FRENZY_PLUS and lance.cooldown() < base_cd * 0.35, "광폭: 창 개수 +6·재사용 x0.3")
	var water: Weapon = main.loadout.add_weapon("holy_water")
	_check(not water.frenzied(), "광폭은 사슬·창만")
	# 창이 사방으로 (둘러싼 적마다)
	await _clear()
	var ring := []
	for k in 6:
		ring.append(_foe(Vector2.from_angle(TAU * k / 6.0) * 70.0))
	lance.fire()
	var hit := ring.filter(func(e): return e.hp < e.spawn_hp).size()
	_check(hit >= 5, "광폭 창은 사방으로 (%d/6)" % hit)
	# 끝
	FairyVisitor.frenzy = 0.05
	await _frames(6)
	_check(FairyVisitor.frenzy == 0.0 and absf(chain.damage() - base_dmg) < 0.01, "광폭이 걷히면 원래대로")
	_check(fairy._when >= 0.0 or fairy._visits >= FairyVisitor.CLERIC_VISITS, "성직자: 이 층에 요정이 한 번 더 옴")

	Enemy.diff_speed = 1.0
	FairyVisitor.force = -1
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _count_chains() -> int:
	var n := 0
	for c in main.fx_layer.get_children():
		if c is HolyChain.ChainFx and not c.is_queued_for_deletion():
			n += 1
	return n
