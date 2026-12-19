extends SceneTree
## 0.23 보스 특수기 테스트: 특수기 9가지가 예고 → 피해를 주고(가만히 있으면 맞음), 예고 밖이면 안 맞음,
## 모든 층 보스·미니보스가 자기 특수기 묶음을 갖고 주기마다 쓰며, 쓰는 동안 스크립트 오류가 없다

var _fails := 0
const KINDS := ["rain", "cross", "hunt", "nova", "orbs", "spiral", "lanes", "snare", "summon"]


func _initialize() -> void:
	GameState.records_path = "user://test_records_bspec.cfg"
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


func _run() -> void:
	var m: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _frames(3)
	m.spawner.enabled = false
	m.player.stats.max_hp_bonus = 100000.0
	m.player.hp = m.player.max_hp()
	var b: Boss = m.start_boss(m.player.global_position + Vector2(90, 0))
	b.stun_t = 999.0  # 보스 자체 공격은 멈추고 특수기만 본다 (run은 기절과 무관)
	b._special_t = 999.0
	var lich_skel := load("res://assets/data/enemies/skeleton.tres")

	# 1) 가만히 서 있으면 맞는다 (orbs·spiral·snare는 탄이라 보스 쪽으로 서 있어야 함 — 보스와 가까움)
	for k in KINDS:
		m.player.hp = m.player.max_hp()
		m.player.global_position = b.global_position + Vector2(-60, 0)
		m.player.velocity = Vector2.ZERO
		var hp0 := m.player.hp
		var before := m.enemies.count()
		BossSpecials.run(b, k, "시험", Color(2, 0.4, 0.3), lich_skel)
		await _secs(3.6)
		if k == "summon":
			_check(m.enemies.count() > before, "summon: 졸개가 나옴 (%d → %d)" % [before, m.enemies.count()])
		else:
			_check(m.player.hp < hp0, "%s: 가만히 있으면 맞음 (%.0f → %.0f)" % [k, hp0, m.player.hp])
		for e in m.enemies.enemies.duplicate():
			if not (e is Boss):
				e.queue_free()
				m.enemies.remove(e)

	# 2) 예고 밖으로 피하면 안 맞음: rain 예고가 뜬 뒤 멀리 옮김
	m.player.hp = m.player.max_hp()
	m.player.global_position = b.global_position + Vector2(-60, 0)
	var hp1 := m.player.hp
	BossSpecials.run(b, "rain", "시험", Color(2, 0.4, 0.3))
	await _frames(2)
	m.player.global_position += Vector2(0, 260)
	await _secs(1.4)
	_check(is_equal_approx(m.player.hp, hp1), "rain: 예고 밖으로 피하면 안 맞음")

	# 3) 모든 보스·미니보스에 특수기 묶음
	var count := 0
	var ab := Arbiter.new()
	_check(not (ab.special_kit().get("kinds", []) as Array).is_empty(), "협동 최종 보스 심판자 특수기")
	ab.free()
	for n in range(1, 7):
		var entry: Array = m.boss_entry(n)
		var q: Boss = (entry[1] as GDScript).new()
		var kit := q.special_kit()
		_check(not (kit.get("kinds", []) as Array).is_empty(), "%d층 보스 %s 특수기 %s" % [n, entry[1].get_global_name(), str(kit.get("kinds", []))])
		q.free()
		count += 1
	for i in 3:
		var made := MiniBosses.make(i + 1)
		var mb: Boss = made[1]
		_check(not (mb.special_kit().get("kinds", []) as Array).is_empty(), "미니보스 %d 특수기 %s" % [i + 1, str(mb.special_kit().get("kinds", []))])
		mb.free()

	# 4) 주기마다 스스로 쓴다
	b.stun_t = 0.0
	b._special_t = 0.05
	var cut := [0]
	b.cutin_requested.connect(func(_t, _c): cut[0] += 1)
	m.player.hp = m.player.max_hp()
	await _secs(0.5)
	_check(cut[0] >= 1, "주기가 되면 특수기 이름 컷인")
	_check(b._special_t > 5.0, "다음 특수기까지 기다림 (%.1f초)" % b._special_t)
	m.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
