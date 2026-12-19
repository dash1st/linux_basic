extends SceneTree
## 0.23 일반 몬스터 특수기 테스트: 특수기 9가지가 각자 일을 하고(돌진·도약·순간이동·방패·분노·죽음 폭발·함성·치유·그물),
## 보스·지형지물·알을 뺀 일반 적은 모두 특수기가 있다

var _fails := 0
const SKIP := ["arbiter", "ashen_lord", "fallen_knight", "lich", "plague_giant", "spider_queen", "stone_golem",
	"goblin_chief", "shadow_assassin", "flame_spirit", "barrel", "cracked_pillar", "phylactery", "spider_egg", "treasure_goblin"]


func _initialize() -> void:
	GameState.records_path = "user://test_records_espec.cfg"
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


func _def(id: String) -> EnemyDef:
	return load("res://assets/data/enemies/%s.tres" % id)


var m: Main


func _spawn(id: String, off: Vector2) -> Enemy:
	var e := m.enemies.spawn(_def(id), m.player.global_position + off)
	e.attack_cd = 99.0
	e.hp = 1.0e6  # 내 무기가 저절로 쏘므로 안 죽게 (밀려나지도 않게 질량도)
	e.spawn_hp = e.hp
	return e


func _clear() -> void:
	for e in m.enemies.enemies.duplicate():
		m.enemies.remove(e)
		e.queue_free()
	await _frames(2)


func _run() -> void:
	m = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _frames(3)
	m.spawner.enabled = false
	m.player.stats.max_hp_bonus = 100000.0
	m.player.hp = m.player.max_hp()
	# (플레이어는 입력이 없어 제자리. 물리를 끄면 무적 시간이 안 줄어든다)
	for w in m.loadout.weapons.values():
		if w is Node:
			w.process_mode = Node.PROCESS_MODE_DISABLED  # 무기가 적을 밀어내지 않게
	var home := m.player.global_position

	# 0) 일반 적은 모두 특수기
	var missing := []
	for f in DirAccess.get_files_at("res://assets/data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var id := f.get_basename()
		if id in SKIP:
			continue
		if _def(id).special == "":
			missing.append(id)
	_check(missing.is_empty(), "일반 적 모두 특수기 (없는 것: %s)" % str(missing))

	# 1) 돌진: 거리 100에서 → 플레이어 쪽으로 오고 맞힌다
	var e := _spawn("goblin", Vector2(100, 0))
	e.special_t = 0.0
	var hp0 := m.player.hp
	await _secs(1.2)
	_check(m.player.hp < hp0 or e.global_position.distance_to(home) < 60.0, "dash: 돌진해 옴 (거리 %.0f)" % e.global_position.distance_to(home))
	await _clear()

	# 2) 도약: 플레이어 자리에 착지
	m.player.hp = m.player.max_hp()
	e = _spawn("cave_bear", Vector2(110, 0))
	e.special_t = 0.0
	hp0 = m.player.hp
	await _secs(1.0)
	_check(m.player.hp < hp0, "leap: 착지 충격에 맞음")
	await _clear()

	# 3) 순간이동: 먼 근접 적이 가까이 나타남
	e = _spawn("imp", Vector2(160, 0))
	e.special_t = 0.0
	await _frames(3)
	_check(e.global_position.distance_to(home) < 70.0, "blink: 가까이 나타남 (거리 %.0f)" % e.global_position.distance_to(home))
	await _clear()

	# 4) 방패: 받는 피해가 줄어듦
	e = _spawn("skeleton", Vector2(60, 0))
	e.hp = 1000.0
	e.special_t = 0.0
	await _frames(3)
	_check(e.shield_t > 0.0, "shield: 방패를 듦")
	var h := e.hp
	e.take_damage(100.0, Vector2.ZERO, 0.0, false, false)
	_check(h - e.hp < 50.0, "shield: 피해 100 → %.0f" % (h - e.hp))
	await _clear()

	# 5) 분노: 체력 40% 아래
	e = _spawn("orc_brute", Vector2(150, 0))
	e.hp = e.spawn_hp * 0.3
	await _frames(3)
	_check(e.raged, "enrage: 체력이 줄면 분노")
	await _clear()

	# 6) 죽음 폭발: 옆에서 죽으면 잠시 뒤 터짐
	m.player.hp = m.player.max_hp()
	e = _spawn("goblin_bomber", Vector2(8, 0))
	e.hp = 1.0
	hp0 = m.player.hp
	e.take_damage(99999.0, Vector2.ZERO, 0.0, false, false)
	await _secs(1.2)
	_check(m.player.hp < hp0, "burst: 죽은 자리 폭발에 맞음")
	await _clear()

	# 7) 함성: 둘레 동료 강화
	var w := _spawn("wolf", Vector2(80, 0))
	var mates := []
	for i in 3:
		mates.append(_spawn("goblin", Vector2(80, 10 + i * 8)))
	w.special_t = 0.0
	await _frames(3)
	_check(mates.all(func(o): return o.buff_t > 0.0), "howl: 둘레 동료가 강해짐")
	await _clear()

	# 8) 치유: 다친 동료 회복
	var sh := _spawn("orc_shaman", Vector2(120, 0))
	var hurt := _spawn("orc_warrior", Vector2(120, 12))
	hurt.special_t = 99.0
	hurt.hp = hurt.spawn_hp * 0.3
	var before := hurt.hp
	sh.special_t = 0.0
	await _frames(3)
	_check(hurt.hp > before, "heal: 다친 동료 회복 (%.0f → %.0f)" % [before, hurt.hp])
	await _clear()

	# 9) 그물: 맞으면 둔화
	m.player.slow_t = 0.0
	e = _spawn("frost_wight", Vector2(90, 0))
	e.special_t = 0.0
	await _secs(1.6)
	_check(m.player.slow_t > 0.0, "snare: 맞으면 둔화")
	await _clear()

	m.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
