extends SceneTree
## 0.20.12 그림자 사냥꾼 기술 테스트: 집중난사(가진 무기마다 줄기·바라보는 쪽만·조준 따라 돎, 0.20.19 조준선 달라붙음·따라가기),
## 그림자 걸음(투명 — 쫓지도 때리지도 못함·보스 공격도 안 닿음, 누를 때마다 폭탄 최대 10개, 다시 누르면 꽝·저절로 꽝),
## 처형(화면 적 굳음·24마리·엘리트·보스 먼저 3배·50% 이하 즉사)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef
var orc: EnemyDef


func _initialize() -> void:
	GameState.records_path = "user://test_records_shadowsk.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, limit: int) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _wait_real(cond: Callable, secs: float) -> bool:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _reset() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	for sk in main.skills.skills:
		sk.cd = 0.0
	await _frames(20)


func _spawn(def: EnemyDef, off: Vector2, hp: float = -1.0) -> Enemy:
	var e := main.enemies.spawn(def, p.global_position + off)
	if hp > 0.0:
		e.hp = hp
		e.spawn_hp = hp
	return e


func _run() -> void:
	Terrain.props_enabled = false
	Interactions.gambler_chance = 0.0
	LevelUpScreen.auto_secs = 0.05
	GameState.hero_id = "shadow"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	main.gems.process_mode = Node.PROCESS_MODE_DISABLED
	p = main.player
	p.input_enabled = false
	goblin = load("res://assets/data/enemies/goblin.tres")
	orc = load("res://assets/data/enemies/orc_warrior.tres")
	var ff: Skill = main.skills.skills[0]
	var step: Skill = main.skills.skills[1]
	var ex: Skill = main.skills.skills[2]
	_check(ff.def.id == "focus_fire" and step.def.id == "shadow_step" and ex.def.id == "execution", "Q 집중난사 · E 그림자 걸음 · R 처형")

	# ─ 1) 집중난사 ─
	await _reset()
	for w in main.loadout.weapons.values():
		w.set_physics_process(false)
	var front := _spawn(orc, Vector2(70, -2), 5000.0)
	var side := _spawn(orc, Vector2(0, 70), 5000.0)
	front.stun(30.0)
	side.stun(30.0)
	ff.use(false)
	_check(ff.target == front, "0.20.19 조준선이 앞의 적에게 달라붙음")
	await _frames(3)  # 톡 → 떼면 난사 시작
	_check(ff.lock == front, "난사가 달라붙은 적을 따라감")
	_check(ff._streams.size() == main.loadout.weapons.size(), "가진 무기 %d개 → 줄기 %d개" % [main.loadout.weapons.size(), ff._streams.size()])
	await _until(func(): return not ff.is_active(), 200)
	var one := 5000.0 - front.hp
	_check(one > 100.0 and side.hp == 5000.0, "바라보는 쪽 적에게 집중 (%.0f) · 옆 적은 안 맞음" % one)
	# 무기를 늘리면 더 아프다
	main.loadout.add_weapon("shuriken")
	main.loadout.add_weapon("throwing_axe")
	for w in main.loadout.weapons.values():
		w.set_physics_process(false)
		w.visible = false
	front.hp = 5000.0
	ff.cd = 0.0
	ff.use(false)
	await _frames(3)
	_check(ff._streams.size() == 3, "무기 3개 → 줄기 3개")
	await _until(func(): return not ff.is_active(), 200)
	_check(5000.0 - front.hp > one * 2.0, "무기가 많을수록 더 쏟아부음 (%.0f → %.0f)" % [one, 5000.0 - front.hp])
	# 조준을 돌리면 줄기도 돈다
	await _frames(45)  # 날아가던 것 다 사라지게
	front.hp = 5000.0
	side.hp = 5000.0
	ff.cd = 0.0
	p.facing = Vector2.LEFT
	ff.use(false)
	await _frames(25)
	p.facing = Vector2.DOWN
	await _until(func(): return not ff.is_active(), 200)
	_check(front.hp == 5000.0 and side.hp < 5000.0, "잘못 겨누면 빗나가고, 돌린 쪽 적이 맞음")
	# 0.20.19 달라붙은 적은 끝까지 따라간다 (쏘는 중에 바라보는 쪽을 돌려도)
	await _frames(45)
	front.hp = 5000.0
	side.hp = 5000.0
	ff.cd = 0.0
	p.facing = Vector2.RIGHT
	ff.use(false)
	await _frames(10)
	p.facing = Vector2.DOWN
	await _until(func(): return not ff.is_active(), 200)
	_check(5000.0 - front.hp > one * 0.8, "조준한 적을 끝까지 따라가며 쏨 (%.0f)" % (5000.0 - front.hp))

	# ─ 2) 그림자 걸음: 투명 ─
	await _reset()
	var chaser := _spawn(goblin, Vector2(90, 0))
	await _frames(10)
	_check(step.use(false) and p.stealth, "E 투명")
	var d0 := chaser.global_position.distance_to(p.global_position)
	await _frames(90)
	_check(chaser.global_position.distance_to(p.global_position) > d0 - 25.0, "적이 쫓아오지 못함 (%.0f → %.0f)" % [d0, chaser.global_position.distance_to(p.global_position)])
	var hp0 := p.hp
	p.hurt(30.0, p.global_position + Vector2(10, 0))
	_check(p.hp == hp0, "보이지 않으니 공격이 안 닿음 (보스 공격 포함)")
	_check(p.sprite.modulate.a < 0.25, "거의 안 보임 (%.2f)" % p.sprite.modulate.a)

	# ─ 3) 폭탄 설치 → 터뜨리기 ─
	var boss_like := _spawn(orc, Vector2(0, 0), 4000.0)
	boss_like.stun(60.0)
	var planted := 0
	for i in 10:
		main.skills.try_use(1)
	planted = step.bombs.size()
	_check(planted == 10, "누를 때마다 폭탄, 10개까지 (%d)" % planted)
	_check(step.current_name() == "폭발", "다 깔면 칸 이름 '폭발'")
	_check(p.stealth, "다 깔아도 아직 투명")
	var bhp := boss_like.hp
	_check(main.skills.try_use(1), "한 번 더 누르면 터뜨림")
	_check(not p.stealth, "터뜨리면 모습이 드러남")
	await _wait_real(func(): return boss_like.hp < bhp - step.bomb_damage() * 9.0, 3.0)
	_check(bhp - boss_like.hp >= step.bomb_damage() * 9.0, "겹쳐 깐 10개가 한 적에게 꽝 (%.0f, 한 개 %.0f)" % [bhp - boss_like.hp, step.bomb_damage()])
	_check(step.cd > 0.0, "터진 뒤부터 재사용 대기 (%.0f초)" % step.cd)

	# ─ 4) 몇 개만 깔고 투명이 끝나면 → 터뜨리기 대기, 안 누르면 저절로 ─
	await _reset()
	var t2 := _spawn(orc, Vector2(0, 0), 4000.0)
	t2.stun(60.0)
	step.use(false)
	main.skills.try_use(1)
	main.skills.try_use(1)
	main.skills.try_use(1)
	_check(step.bombs.size() == 3, "3개만 설치")
	step.active_t = 0.05
	await _wait_real(func(): return not p.stealth, 2.0)
	_check(not p.stealth and step.current_name() == "폭발" and t2.hp == 4000.0, "투명이 끝나도 폭탄은 기다림")
	step._arm_t = 0.05
	await _wait_real(func(): return t2.hp < 4000.0 - step.bomb_damage() * 2.0, 3.0)
	_check(4000.0 - t2.hp >= step.bomb_damage() * 2.0, "안 누르면 저절로 터짐 (설치한 만큼만 %.0f)" % (4000.0 - t2.hp))
	# 하나도 안 깔면 바로 재사용 대기
	await _reset()
	step.use(false)
	step.active_t = 0.05
	await _wait_real(func(): return not p.stealth, 2.0)
	_check(step.state == step.S.IDLE and step.cd > 0.0, "폭탄 없이 끝나면 바로 재사용 대기")

	# ─ 5) 처형 ─
	await _reset()
	var many: Array[Enemy] = []
	for i in 20:
		var e := _spawn(goblin, Vector2.from_angle(TAU * i / 20.0) * randf_range(60.0, 200.0))
		e.hp = e.spawn_hp * 0.45
		many.append(e)
	var el := _spawn(orc, Vector2(220, 40), 900.0)
	el.elite = true
	var far := _spawn(goblin, Vector2(0, 420))
	main.skills.add_rage(1000.0)
	_check(main.skills.try_use(2), "R 처형")
	_check(el.stun_t > 1.0 and many[0].stun_t > 1.0, "화면의 적이 모두 굳음")
	_check(ex._targets.size() == 21 and ex._targets[0] == el, "21마리 모두 노림, 엘리트 먼저 (%d)" % ex._targets.size())
	await _wait_real(func(): return not ex.is_active(), 6.0)
	var dead := many.filter(func(e): return not is_instance_valid(e) or e.dead).size()
	_check(dead == 20, "체력 50%% 이하 일반 적 즉사 (%d/20)" % dead)
	_check(is_instance_valid(el) and 900.0 - el.hp >= ex.dmg() * 2.5, "엘리트는 3배 피해 (%.0f)" % (900.0 - el.hp if is_instance_valid(el) else 0.0))
	_check(is_instance_valid(far) and far.hp == far.spawn_hp, "화면 밖은 그대로")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
