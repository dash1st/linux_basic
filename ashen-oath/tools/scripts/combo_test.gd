extends SceneTree
## 0.18 Phase 2 테스트 (한 프로세스): 협동 콤보 표 — 서로 다른 직업 6조합 모두 콤보, 같은 직업은 없음,
## 지속 피해는 표식 안 남김, 같은 적 3초 재발동 대기, 콤보로 죽어도 한 번만 죽음, 일식 잿불, 혼자 판엔 콤보 없음.
## 손님 공격은 Enemy.remote_hit()로 흉내 낸다 (방장 화면에서 일어나는 일과 같음). 핑·심판자 칸 기본 동작도.

var _fails := 0
var main: Main
var p: Player
var orc: EnemyDef = load("res://assets/data/enemies/orc_warrior.tres")


func _initialize() -> void:
	Affinity.neutral_for_tests()
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _start(hero: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	GameState.hero_id = hero
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	for id in main.loadout.weapons.keys():
		(main.loadout.weapons[id] as Weapon).queue_free()
	main.loadout.weapons.clear()


func _dummy(off: Vector2 = Vector2(120, 0)) -> Enemy:
	var e := main.enemies.spawn(orc, p.global_position + off)
	e.hp = 1e6
	e.spawn_hp = 1e6
	e.stun(60.0)
	return e


## 방장 local이 때림 (직접 공격)
func _local(e: Enemy, elem: String = "") -> void:
	Enemy.element = elem
	e.take_damage(1.0, Vector2.ZERO, 0.0, false, true)
	Enemy.element = ""


## 손님이 때림
func _remote(e: Enemy, elem: String = "") -> void:
	e.remote_hit(1.0, Vector2.ZERO, 0.0, false, elem)


func _run() -> void:
	Terrain.props_enabled = false  # 적 목록을 직접 세는 테스트 (통·기둥 없이)
	await _start("knight")
	# 0) 혼자 판: 콤보 없음
	var e0 := _dummy()
	Enemy.remote_hero = "elementalist"
	_remote(e0, "ice")
	_local(e0)
	_check(CoopCombo.main == null and CoopCombo.count == 0 and e0.marks.is_empty(), "혼자 판에서는 콤보·표식 없음")

	# 협동 방장처럼: CoopCombo.main 설정
	CoopCombo.main = main
	CoopCombo.count = 0
	var heroes := ["knight", "elementalist", "shadow", "cleric"]
	var pairs := 0
	for a in heroes:
		for b in heroes:
			if a == b:
				continue
			Enemy.local_hero = b
			Enemy.remote_hero = a
			var e := _dummy(Vector2(randf_range(-200, 200), 150))
			var c0 := CoopCombo.count
			_remote(e, "ice" if a == "elementalist" else "")  # a가 표식
			_local(e)  # b가 때림
			if CoopCombo.count == c0 + 1:
				pairs += 1
			else:
				print("  콤보 안 터짐: %s 표식 → %s" % [a, b])
			main.enemies.remove(e)
	_check(pairs == 12, "서로 다른 직업 표식→때리기 12가지 모두 콤보 (%d)" % pairs)

	# 같은 직업끼리는 없음
	Enemy.local_hero = "knight"
	Enemy.remote_hero = "knight"
	var e1 := _dummy()
	var c1 := CoopCombo.count
	_remote(e1)
	_local(e1)
	_local(e1)
	_check(CoopCombo.count == c1, "같은 직업끼리는 콤보 없음")

	# 지속 피해(proc=false, 방장 쪽)는 표식을 안 남김
	Enemy.local_hero = "elementalist"
	Enemy.remote_hero = "knight"
	var e2 := _dummy()
	e2.take_damage(1.0, Vector2.ZERO, 0.0, false, false)
	_check(e2.marks.is_empty(), "화상 같은 지속 피해는 표식 없음")

	# 재발동 대기: 3초 안에 다시 안 터짐
	var e3 := _dummy()
	var c3 := CoopCombo.count
	_local(e3, "ice")
	_remote(e3)  # 산산조각
	_local(e3, "ice")
	_remote(e3)
	_check(CoopCombo.count == c3 + 1, "같은 적 3초 안 재발동 없음 (%d번)" % (CoopCombo.count - c3))
	e3.combo_ready = 0
	_local(e3, "ice")
	_remote(e3)
	_check(CoopCombo.count == c3 + 2, "대기 끝나면 다시 터짐")

	# 콤보 폭발에 죽어도 한 번만 죽는다
	var e4 := _dummy()
	e4.hp = 3.0
	var deaths := [0]
	e4.died.connect(func(_x): deaths[0] += 1)
	_local(e4, "fire")
	e4.hp = 3.0
	_remote(e4)  # 열폭풍
	_check(e4.dead and deaths[0] == 1, "콤보로 죽어도 한 번만 죽음 (%d)" % deaths[0])

	# 일식: 잿불
	Enemy.local_hero = "shadow"
	Enemy.remote_hero = "cleric"
	var e5 := _dummy(Vector2(0, -150))
	var em0 := main.combo_embers
	_remote(e5)
	_local(e5)
	_check(main.combo_embers > em0 and e5.vuln_t > 0.0, "일식: 받는 피해 증가 + 잿불 +%d" % (main.combo_embers - em0))

	# 핑: 붙여서 보내기·받기 (연결 없이)
	var ping := Ping.attach(main)
	main.ping = ping
	_check(ping.send(0) and not ping.send(1), "핑 보내기 + 1초 연타 막기")
	ping.receive(1, p.global_position + Vector2(600, 0))
	_check(ping.marker_items().size() == 1 and main._marker_targets().size() >= 1, "받은 핑 → 마커·화면 밖 화살표")
	await _frames(int(Ping.LIFE * 60) + 5)
	_check(ping.markers.is_empty(), "핑 마커 %.0f초 뒤 사라짐" % Ping.LIFE)

	# 심판자 칸 (혼자 띄워서)
	var hud := ArbiterHud.attach(main)
	var arb := Arbiter.new()
	main.enemies.spawn(main.COOP_FINAL[0], p.global_position + Vector2(140, 0), arb)
	arb.setup_boss(main.enemies, p, main.fx_layer, main.floor_layer, main.dungeon)
	main.boss = arb
	await process_frame
	await process_frame
	_check(hud.visible and hud.shown.size() == 4, "심판자 칸 보임 (모습·봉인·시간·심판)")
	arb._enter_aspect(3)  # 악마 → 그림자… 아니라 마법이 안 통함
	await process_frame
	await process_frame
	_check(not hud.my_blocked(), "그림자 사냥꾼은 악마 모습에 막히지 않음")
	arb._enter_aspect(1)
	p.hero = Registry.hero("knight")
	await process_frame
	await process_frame
	_check(hud.my_blocked(), "방패기사는 갑옷 모습에 '내 공격 무효'")

	CoopCombo.main = null
	main.queue_free()
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
