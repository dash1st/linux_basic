extends SceneTree
## 0.23 만렙 뒤 재앙 테스트: 만렙 전엔 꺼짐, 만렙이면 주기마다 재앙(망령·사슬 망자·운석 비)과 잿불 보상,
## 불멸의 망령(무기 안 통함·자동 조준 안 됨·시간 지나면 사라짐), 사슬 화살표 퍼즐(맞히면 탈출, 틀리면 처음부터, 시간 초과면 체력 15%)

var _fails := 0
const ACT := {Vector2.UP: "move_up", Vector2.DOWN: "move_down", Vector2.LEFT: "move_left", Vector2.RIGHT: "move_right"}


func _initialize() -> void:
	GameState.records_path = "user://test_records_calamity.cfg"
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
	await create_timer(s, false).timeout


func _tap(d: Vector2) -> void:
	Input.action_press(ACT[d])
	await _frames(3)
	Input.action_release(ACT[d])
	await _frames(3)


func _run() -> void:
	var m: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _frames(3)
	m.spawner.enabled = false
	m.player.stats.max_hp_bonus = 1000.0
	m.player.hp = m.player.max_hp()
	for w in m.loadout.weapons.values():
		if w is Node:
			w.process_mode = Node.PROCESS_MODE_DISABLED
	var cal: Calamity = m.get_node("Calamity")
	_check(cal != null and cal.qte != null, "재앙·퍼즐이 붙어 있음")

	# 1) 만렙 전: 꺼짐
	await _secs(0.5)
	_check(is_equal_approx(Calamity.cap_t, 0.0), "만렙 전엔 재앙 시간이 흐르지 않음")

	# 2) 만렙: 시간이 흐르고 주기마다 재앙
	m.level = LevelCap.MAX
	cal._next = 0.05
	var emb := m.combo_embers
	await _secs(0.4)
	_check(Calamity.cap_t > 0.2, "만렙이면 재앙 시간이 흐름 (%.2f)" % Calamity.cap_t)
	_check(m.combo_embers > emb, "재앙마다 잿불 보상 (%d → %d)" % [emb, m.combo_embers])
	_check(cal._next > 10.0, "다음 재앙까지 기다림 (%.0f초)" % cal._next)
	cal._next = 999.0
	for e in m.enemies.enemies.duplicate():
		m.enemies.remove(e)
	await _frames(2)

	# 3) 불멸의 망령
	cal.trigger("wraiths")
	await _frames(3)
	var wr: Array = m.enemies.enemies.filter(func(e): return e.def.id == "wraith")
	_check(wr.size() >= 2, "망령이 나옴 (%d)" % wr.size())
	if not wr.is_empty():
		var w: Enemy = wr[0]
		w.take_damage(9999.0)
		_check(not w.dead and w.hp > 0.0, "망령은 무기가 안 통함")
		_check(m.enemies.nearest(w.global_position, 50.0) != w, "망령은 자동 조준에 안 잡힘")
		w.life_t = Calamity.WRAITH_LIFE + 1.0
		await _frames(3)
		_check(not is_instance_valid(w) or not (w in m.enemies.enemies), "시간이 지나면 사라짐")
	for e in m.enemies.enemies.duplicate():
		m.enemies.remove(e)
	await _frames(2)

	# 4) 사슬 망자 → 묶임 → 화살표 퍼즐 맞히면 탈출
	cal.trigger("ghouls")
	await _frames(2)
	var gh: Array = m.enemies.enemies.filter(func(e): return e.def.id == "chain_ghoul")
	_check(gh.size() >= 3, "사슬 망자가 나옴 (%d)" % gh.size())
	for e in gh:
		e.attack_cd = 99.0
		e.global_position = m.player.global_position + Vector2(200, 0)
	m.player._iframes = 0.0
	m.player.hurt(3.0, gh[0].global_position, gh[0])
	await _frames(2)
	var q := cal.qte
	_check(q.active and m.player.bound_t > 0.0, "맞으면 묶이고 퍼즐이 열림 (화살표 %d개)" % q.seq.size())
	var pos0 := m.player.global_position
	_check(not m.player.try_roll(), "묶인 동안 구르기 안 됨")
	# 틀린 입력 → 처음부터
	var wrong := Vector2.UP if q.seq[0] != Vector2.UP else Vector2.DOWN
	await _tap(q.seq[0])
	await _tap(wrong if q.seq[1] != wrong else (Vector2.LEFT if q.seq[1] != Vector2.LEFT else Vector2.RIGHT))
	_check(q.done == 0, "틀리면 처음부터")
	var s := q.seq.duplicate()
	for i in s.size() - 1:
		await _tap(s[i])
	_check(m.player.global_position.distance_to(pos0) < 3.0, "묶인 동안 화살표 입력으로 움직이지 않음 (%.1f)" % m.player.global_position.distance_to(pos0))
	await _tap(s[s.size() - 1])
	_check(not q.active and m.player.bound_t <= 0.0, "다 맞히면 탈출")

	# 5) 시간 초과 → 체력 15%
	q._grace = 0.0
	m.player.hp = m.player.max_hp()
	var hp0 := m.player.hp
	q.start()
	await _secs(BindQTE.TIME + 1.2)
	_check(not q.active and m.player.hp <= hp0 - m.player.max_hp() * 0.14, "못 풀면 체력 15%% 잃고 풀림 (%.0f → %.0f)" % [hp0, m.player.hp])
	q.start()
	_check(not q.active, "풀린 직후엔 다시 안 묶임")
	for e in m.enemies.enemies.duplicate():
		m.enemies.remove(e)

	# 6) 운석 비: 가만히 있으면 맞음
	m.player.hp = m.player.max_hp()
	m.player._iframes = 0.0
	hp0 = m.player.hp
	cal.trigger("meteors")
	await _secs(1.3)
	_check(m.player.hp < hp0, "운석 비: 가만히 있으면 맞음")
	await _secs(3.0)

	m.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
