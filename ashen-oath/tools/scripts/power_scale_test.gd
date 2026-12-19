extends SceneTree
## 0.23 전투력 연동 밸런스 테스트: 초반(레벨 15 미만)엔 꺼짐, 넘치게 강하면 적 체력 배율이 오르고 상한을 지킨다,
## 약해지면 내려가되 1 밑으로는 안 내려간다, 난이도별 허용 넘침, 실제 적 생성·피해에 반영, 보스 최소 싸움 시간

var _fails := 0


func _initialize() -> void:
	GameState.records_path = "user://test_records_power.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## 초당 들어온 체력 inflow, 넣은 피해 = inflow × 실제 배율 × over (over = 넘침 비율)로 sec초 흉내
func _sim(sec: int, lv: int, inflow: float, over: float) -> void:
	for i in sec:
		PowerScale.on_spawn(inflow)
		PowerScale.on_hit(inflow * PowerScale.mult * over)
		PowerScale.tick(1.0, lv)


func _run() -> void:
	# 1) 레벨 15 미만: 아무리 넘쳐도 배율 1
	Difficulty.active = Difficulty.OATH
	PowerScale.reset(true)
	_sim(120, 10, 100.0, 30.0)
	_check(is_equal_approx(PowerScale.hp_mult(), 1.0), "레벨 10에선 꺼짐 (배율 %.2f)" % PowerScale.hp_mult())

	# 2) 만렙·크게 넘침 → 배율이 오르고 상한(맹세 7) 이하
	PowerScale.reset(true)
	_sim(300, 50, 100.0, 30.0)
	var m1 := PowerScale.hp_mult()
	_check(m1 > 3.0, "만렙 30배 넘침 → 체력 배율이 오름 (%.2f)" % m1)
	_check(m1 <= PowerScale.CAP[Difficulty.OATH] + 0.001, "맹세 상한 %.0f 이하" % PowerScale.CAP[Difficulty.OATH])

	# 3) 넘침이 허용치에 맞으면 그 근처에서 멈춘다: 실제 넘침 = 6/배율 → 배율 2에서 3(맹세 허용치)
	PowerScale.reset(true)
	for i in 400:
		PowerScale.on_spawn(100.0)
		PowerScale.on_hit(100.0 * 6.0)  # 일정한 화력 (적 체력이 오르면 넘침이 줄어든다)
		PowerScale.tick(1.0, 50)
	_check(absf(PowerScale.hp_mult() - 2.0) < 0.25, "일정한 화력이면 넘침이 허용치(3배)가 되는 배율 2 근처에서 멈춤 (%.2f)" % PowerScale.hp_mult())

	# 4) 약해지면 내려가지만 1 밑으로는 안 감
	_sim(400, 50, 100.0, 0.3)
	_check(is_equal_approx(PowerScale.hp_mult(), 1.0), "화력이 모자라면 배율 1로 돌아옴 (%.2f)" % PowerScale.hp_mult())

	# 5) 난이도: 같은 화력이면 견습 배율이 심연보다 낮다 (견습은 더 시원하게)
	Difficulty.active = Difficulty.NOVICE
	PowerScale.reset(true)
	for i in 400:
		PowerScale.on_spawn(100.0)
		PowerScale.on_hit(100.0 * 8.0)
		PowerScale.tick(1.0, 50)
	var nov := PowerScale.hp_mult()
	Difficulty.active = Difficulty.ABYSS
	PowerScale.reset(true)
	for i in 400:
		PowerScale.on_spawn(100.0)
		PowerScale.on_hit(100.0 * 8.0)
		PowerScale.tick(1.0, 50)
	var aby := PowerScale.hp_mult()
	_check(nov < aby, "같은 화력: 견습 배율 %.2f < 심연 배율 %.2f" % [nov, aby])
	_check(PowerScale.min_boss_time() > 60.0, "심연 만렙 보스 최소 싸움 시간 %.0f초" % PowerScale.min_boss_time())

	# 6) 손님(협동)은 재지 않는다
	PowerScale.reset(false)
	_sim(300, 50, 100.0, 30.0)
	_check(is_equal_approx(PowerScale.hp_mult(), 1.0), "협동 손님은 꺼짐")

	# 7) 실제 판: 배율이 새 적 체력·공격에 들어가고, 보스는 너무 빨리 깎이면 버틴다
	Difficulty.active = Difficulty.OATH
	var m: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _frames(3)
	m.spawner.enabled = false
	PowerScale.reset(true)
	PowerScale.level = 50
	PowerScale.mult = 4.0
	var def: EnemyDef = m.spawner.pick_def()
	var e := m.enemies.spawn(def, m.player.global_position + Vector2(120, 0))
	var base := def.max_hp * m.enemies.hp_mult
	_check(absf(e.hp - base * 4.0) < 0.01, "새 적 체력 ×4 (%.1f → %.1f)" % [base, e.hp])
	_check(e.damage_mult > m.enemies.dmg_mult * 1.5, "새 적 공격도 조금 오름 (×%.2f)" % (e.damage_mult / m.enemies.dmg_mult))
	var before := PowerScale._dealt
	e.take_damage(10.0)
	_check(PowerScale._dealt - before >= 10.0 - 0.01, "일반 적 피해가 재기에 들어감")

	m.level = 50
	var b: Boss = m.start_boss()
	_check(b != null, "보스 등장")
	if b != null:
		_check(b._min_time > 30.0, "보스 최소 싸움 시간 %.0f초" % b._min_time)
		var hp0: float = b.hp
		for i in 50:
			b.take_damage(b.max_hp_value * 0.1)
		var lost := 1.0 - b.hp / hp0
		_check(lost < 0.6 and not b.dead, "등장 직후 몰아쳐도 한 번에 녹지 않음 (깎인 비율 %.2f)" % lost)
	m.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
