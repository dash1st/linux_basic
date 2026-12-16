extends SceneTree
## 0.20.19 레인저 기술 개편 테스트:
##  공통 조준 — 누르는 동안 느려짐·조준선, 앞쪽 부채꼴 안 강한 적(정예)에게 달라붙음, 떼면 발사, 너무 오래 쥐면 저절로
##  Q 관통 저격 — 톡: 약하게·몇 명만 / 꽉: 세게·한 줄 모두, 묶인 적엔 치명타(x1.5)
##  E 그물 화살 — 쏘면 뒤로 뜀, 걸린 적 3초+ 묶임·약점 노출, 많이 엉킬수록 오래, 나중에 끌려 들어온 적도 붙잡음, 보스는 짧게
##  R 사냥의 표식 — 정예 먼저 표식(약점 노출), 잠시 뒤 큰 화살, 표식 적을 잡으면 게이지 일부 돌려받음, 적 없어도 헛되지 않음
##  협동: 약점 노출이 동료(손님) 피해에도 들어감

var _fails := 0
var main: Main
var p: Player
var goblin := preload("res://assets/data/enemies/goblin.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records_ranger.cfg"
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
		if c is SnareTrap.Trap:
			c.queue_free()
	for c in main.find_children("*", "Node2D", true, false):
		if c.has_method("hold_for"):  # 남은 바닥 그물
			c.queue_free()
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.facing = Vector2.RIGHT
	p.hp = p.max_hp()
	for sk in main.skills.skills:
		sk.cd = 0.0
	await _frames(2)


func _foe(off: Vector2, hp: float = 1e5) -> Enemy:
	var e := main.enemies.spawn(goblin, p.global_position + off)
	e.hp = hp
	e.spawn_hp = hp
	return e


func _run() -> void:
	GameState.hero_id = "ranger"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p._iframes = 9999.0
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	Enemy.diff_speed = 0.0  # 적이 다가오지 않게 (위치에 기대는 테스트)
	var q: AimedSkill = main.skills.skills[0]
	var e_sk: AimedSkill = main.skills.skills[1]

	# ─── 조준 ───
	await _clear()
	var near := _foe(Vector2(70, -25))  # 부채꼴 안이지만 정예 쪽 화살길에서는 벗어남
	var elite := _foe(Vector2(200, 30))
	elite.make_elite(2.0, 1.0, 1.0)
	var off := _foe(Vector2(0, 120))  # 부채꼴 밖
	q.hold_override = true
	_check(main.skills.try_use(0), "Q 누르기 시작")
	await _frames(3)
	_check(q.is_active() and p.aim_move < 0.5, "당기는 동안 느려짐 (%.2f)" % p.aim_move)
	_check(q.target == elite, "조준선이 앞쪽 정예에게 달라붙음 (가까운 보통 적보다 먼저)")
	_check(q._line != null and is_instance_valid(q._line), "조준선 보임")
	await _secs(0.9)
	_check(q.charge_ratio() >= 1.0, "0.8초면 꽉 당김")
	q.hold_override = false
	await _secs(0.5)
	_check(not q.is_active() and p.aim_move == 1.0, "떼면 발사, 속도 돌아옴")
	_check(elite.hp < elite.spawn_hp, "달라붙은 정예가 맞음")
	_check(off.hp >= off.spawn_hp, "부채꼴 밖 적은 안 맞음")
	_check(near.hp >= near.spawn_hp, "조준선 밖 가까운 적은 안 맞음 (정예 쪽으로 쏨)")
	_check(q.cd > 0.0, "재사용 대기 시작")

	# 너무 오래 쥐면 저절로
	await _clear()
	var lone := _foe(Vector2(90, 0))
	q.hold_override = true
	main.skills.try_use(0)
	await _secs(AimedSkill.AUTO_FIRE + 0.4)
	_check(not q.is_active() and lone.hp < lone.spawn_hp, "%.1f초 쥐고 있으면 저절로 발사" % AimedSkill.AUTO_FIRE)
	q.hold_override = false

	# ─── Q: 톡 vs 꽉 ───
	await _clear()
	var row := []
	for k in 6:
		row.append(_foe(Vector2(50 + k * 22, 0)))
	main.skills.try_use(0)  # 톡 (hold_override 없음 → 다음 프레임에 뗌)
	await _secs(0.6)
	var tap_hit := row.filter(func(e): return e.hp < e.spawn_hp).size()
	var tap_dmg: float = row[0].spawn_hp - row[0].hp
	_check(tap_hit >= 2 and tap_hit <= 4, "톡: 몇 명만 꿰뚫음 (%d/6)" % tap_hit)
	await _clear()
	row.clear()
	for k in 6:
		row.append(_foe(Vector2(50 + k * 22, 0)))
	q.hold_override = true
	main.skills.try_use(0)
	await _secs(0.9)
	q.hold_override = false
	await _secs(0.6)
	var full_hit := row.filter(func(e): return e.hp < e.spawn_hp).size()
	var full_dmg: float = row[0].spawn_hp - row[0].hp
	_check(full_hit == 6, "꽉: 한 줄 모두 꿰뚫음 (%d/6)" % full_hit)
	_check(full_dmg > tap_dmg * 2.0, "꽉 당기면 훨씬 셈 (%.0f vs %.0f)" % [full_dmg, tap_dmg])

	# 묶인 적엔 치명타
	await _clear()
	var plain := _foe(Vector2(60, 0))
	var tied := _foe(Vector2(100, 0))
	tied.stun_t = 5.0
	q.hold_override = true
	main.skills.try_use(0)
	await _secs(0.9)
	q.hold_override = false
	await _secs(0.5)
	var d_plain := plain.spawn_hp - plain.hp
	var d_tied := tied.spawn_hp - tied.hp
	_check(d_tied > d_plain * 1.35, "묶인 적엔 치명타 (%.0f vs %.0f)" % [d_tied, d_plain])

	# ─── E: 그물 화살 ───
	await _clear()
	var pile := []
	for k in 6:
		pile.append(_foe(Vector2(150, 0) + Vector2.from_angle(TAU * k / 6.0) * 18.0))
	var x0 := p.global_position.x
	main.skills.try_use(1)
	await _secs(0.15)
	_check(p.global_position.x < x0 - 15.0, "그물을 쏘면 뒤로 뜀 (%.0fpx)" % (x0 - p.global_position.x))
	await _secs(0.5)
	var held := pile.filter(func(e): return e.stun_t > 0.0).size()
	_check(held == 6, "무리 모두 그물에 걸림 (%d/6)" % held)
	var min_stun := 99.0
	for e in pile:
		min_stun = minf(min_stun, e.stun_t)
	_check(min_stun > 3.7, "6마리가 엉켜 오래 묶임 (%.1f초 남음, 혼자면 3초)" % min_stun)
	_check(pile.all(func(e): return e.vuln_t > 0.0), "걸린 적은 약점 노출 (받는 피해 +25%)")
	_check(pile.all(func(e): return e.hp < e.spawn_hp), "그물에 걸리면 약한 피해")
	# 펼쳐진 그물로 끌려 들어온 적도 붙잡힘 (현자의 돌 연계)
	var late := _foe(Vector2(-150, 0))
	await _frames(2)
	_check(late.stun_t <= 0.0, "그물 밖 적은 멀쩡")
	late.global_position = (pile[0] as Enemy).global_position
	await _frames(3)
	_check(late.stun_t > 2.0, "나중에 그물 안으로 끌려 온 적도 붙잡힘 (%.1f초)" % late.stun_t)

	# 혼자 걸린 적·보스
	await _clear()
	var solo := _foe(Vector2(120, 0))
	main.skills.try_use(1)
	await _secs(0.6)
	_check(solo.stun_t > 2.4 and solo.stun_t < 3.1, "혼자 걸리면 3초쯤 (%.1f)" % solo.stun_t)
	var zone := NetZoneProbe.find(main)
	_check(zone != null, "바닥에 그물이 남음")
	if zone != null:
		var boss_like := _foe(Vector2(300, 300))
		boss_like.make_elite(2.0, 1.0, 1.0)
		_check(zone.hold_for(boss_like) < zone.hold_for(solo), "정예는 더 빨리 빠져나옴")

	# 그물 조준: 달라붙은 적에게 날아감 (멀리 있어도)
	await _clear()
	var far := _foe(Vector2(230, 20))
	e_sk.hold_override = true
	main.skills.try_use(1)
	await _secs(0.3)
	_check(e_sk.target == far, "그물도 조준선이 달라붙음")
	e_sk.hold_override = false
	await _secs(0.8)
	_check(far.stun_t > 0.0, "달라붙은 먼 적에게 그물이 펼쳐짐")

	# ─── R: 사냥의 표식 ───
	await _clear()
	var small := []
	for k in 4:
		small.append(_foe(Vector2.from_angle(TAU * k / 4.0) * 70.0))
	var big := _foe(Vector2(160, -40))
	big.make_elite(2.0, 1.0, 1.0)
	var weakling := _foe(Vector2(-120, 60), 30.0)  # 표식 셋 중 하나가 되어 잡힘 → 게이지 환급
	weakling.hp = 30.0
	main.skills.add_rage(9999.0)
	_check(main.skills.try_use(2), "R 사냥의 표식")
	_check(big.vuln_t > 0.0, "정예에게 먼저 표식 (약점 노출)")
	var marked := small.filter(func(e): return e.vuln_t > 0.0).size() + (1 if weakling.vuln_t > 0.0 else 0)
	_check(marked == 2, "표식은 모두 3명 (정예 + %d)" % marked)
	await _secs(1.8)
	_check(big.hp < big.spawn_hp, "표식 정예에게 큰 화살")
	var big_dmg := big.spawn_hp - big.hp
	_check(big_dmg > 60.0, "큰 화살이 셈 (%.0f)" % big_dmg)
	# 체력 많은 순으로 골라 weakling은 표식이 안 됐을 수 있다 → 따로 환급 확인
	await _clear()
	var prey := _foe(Vector2(80, 0), 20.0)
	main.skills.rage = 0.0
	main.skills.add_rage(9999.0)
	main.skills.try_use(2)
	await _secs(1.6)
	_check(not is_instance_valid(prey) or prey.dead, "표식 적을 잡음")
	_check(main.skills.rage >= main.config.rage_max * 0.19, "표식 적을 잡으면 게이지 돌려받음 (%.0f/%.0f)" % [main.skills.rage, main.config.rage_max])
	# 적이 없어도 헛되지 않음 (오류 없이 둘레에 떨어짐)
	await _clear()
	main.skills.add_rage(9999.0)
	_check(main.skills.try_use(2), "적이 없어도 쓸 수 있음")
	await _secs(1.8)
	_check(not main.skills.skills[2].is_active(), "끝까지 떨어지고 끝남")

	# ─── 협동: 약점 노출은 동료 피해에도 ───
	await _clear()
	var shared := _foe(Vector2(60, 0))
	shared.vuln_t = 3.0
	var hp0 := shared.hp
	shared.remote_hit(100.0, Vector2.ZERO, 0.0, false, "")
	_check(absf((hp0 - shared.hp) - 125.0) < 30.0 and hp0 - shared.hp > 110.0, "동료 피해도 약점 노출 +25%% (%.0f)" % (hp0 - shared.hp))

	Enemy.diff_speed = 1.0
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## 바닥 그물 찾기
class NetZoneProbe:
	static func find(m: Node) -> Node:
		for c in m.find_children("*", "Node2D", true, false):
			if c.has_method("hold_for"):
				return c
		return null
