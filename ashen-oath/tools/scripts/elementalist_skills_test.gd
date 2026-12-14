extends SceneTree
## 0.20.11 원소술사 기술 테스트: 파이어월(걸어간 만큼 불길·지나가면 계속 피해·오래 남음),
## 원소 마법(길게 눌러 바꾸기 / 화염 장판·블리자드·골렘), 유성우(즉사 · 보스·엘리트·악몽 이상 센 몹은 버팀)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef
var orc: EnemyDef


func _initialize() -> void:
	GameState.records_path = "user://test_records_elem.cfg"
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


## 실제 시간으로 기다림 (히트스톱은 실제 시간 기준이라 헤드리스에선 프레임이 아주 많이 지나간다)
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
	GuardianGolem.clear_all()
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
	return e


func _run() -> void:
	Terrain.props_enabled = false
	LevelUpScreen.auto_secs = 0.05  # 유성우로 잡은 적의 경험치로 레벨업 → 카드 창이 바로 닫히게
	Interactions.gambler_chance = 0.0
	GameState.hero_id = "elementalist"
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	main.spawner.enabled = false
	p = main.player
	p.input_enabled = false
	goblin = load("res://assets/data/enemies/goblin.tres")
	orc = load("res://assets/data/enemies/orc_warrior.tres")
	for w in main.loadout.weapons.values():  # 자동 무기는 끈다 (기술 피해만 보게)
		w.set_physics_process(false)
		w.visible = false
	var wall: Skill = main.skills.skills[0]
	var spell: Skill = main.skills.skills[1]
	var met: Skill = main.skills.skills[2]
	_check(wall.def.id == "fire_wall" and spell.def.id == "element_spell" and met.def.id == "meteor", "Q 파이어월 · E 원소 마법 · R 유성우")
	_check(Enemy.element == "fire", "원소술사 공격은 불")

	# ─ 1) 파이어월 ─
	await _reset()
	var mv0 := p.stats.move_mult
	var target := _spawn(goblin, Vector2(60, 0), 99999.0)
	target.stun(30.0)
	_check(wall.use(false), "Q 파이어월")
	_check(p.stats.move_mult > mv0, "쓰는 동안 빨라짐")
	var start := p.global_position
	for i in 60:  # 오른쪽으로 120px 걸어감
		p.global_position += Vector2(2, 0)
		await physics_frame
	var fw: FireWall = null
	for c in main.enemies.floor_layer.get_children() + main.fx_layer.get_children():
		if c is FireWall:
			fw = c
	_check(fw != null and fw.points.size() >= 14, "걸어간 만큼 불길 (%d점)" % (fw.points.size() if fw else 0))
	var h1 := target.hp
	await _frames(60)
	var h2 := target.hp
	await _frames(60)
	_check(h1 < 99999.0 and target.hp < h2, "불길 위 적은 계속 데임 (%.0f → %.0f → %.0f)" % [99999.0 - h1, 99999.0 - h2, 99999.0 - target.hp])
	await _until(func(): return not wall.is_active(), 300)
	_check(is_equal_approx(p.stats.move_mult, mv0), "끝나면 빠르기 원래대로")
	_check(is_instance_valid(fw) and fw.points.size() > 0, "다 깐 뒤에도 불길이 남아 있음")
	p.global_position = start

	# ─ 2) 길게 눌러 바꾸기 / 짧게 눌러 쓰기 ─
	await _reset()
	p.input_enabled = true
	_check(spell.spell == "fire" and spell.current_name() == "화염", "처음 마법 = 화염 장판")
	Input.action_press("skill_2")
	await _frames(28)  # 0.45초
	Input.action_release("skill_2")
	await _frames(2)
	_check(spell.spell == "ice" and spell.cd == 0.0, "길게 누르면 블리자드로 바뀜 (쓰지는 않음)")
	Input.action_press("skill_2")
	await _frames(2)
	Input.action_release("skill_2")
	await _frames(2)
	_check(spell.cd > 0.0, "짧게 누르면 지금 마법을 씀 (대기 %.1f초)" % spell.cd)
	spell.cd = 5.0
	Input.action_press("skill_2")
	await _frames(28)
	Input.action_release("skill_2")
	await _frames(2)
	_check(spell.spell == "earth", "재사용 대기 중에도 바꿀 수 있음 → 골렘 소환")
	p.input_enabled = false

	# ─ 3) 화염 장판 ─
	await _reset()
	spell.spell = "fire"
	var near := _spawn(goblin, Vector2(150, 0), 99999.0)   # 화면 가장자리쯤
	var far := _spawn(goblin, Vector2(320, 0), 99999.0)    # 화면 밖
	near.stun(30.0)
	far.stun(30.0)
	_check(spell.use(false), "E 화염 장판")
	var ff: FireField = null
	for c in main.enemies.floor_layer.get_children():
		if c is FireField:
			ff = c
	_check(ff != null and ff.rx >= 190.0 and ff.ry >= 110.0, "화면을 거의 채우는 크기 (%.0f×%.0f)" % [ff.rx if ff else 0.0, ff.ry if ff else 0.0])
	await _frames(70)
	_check(near.hp < 99999.0 and far.hp == 99999.0, "안의 적만 데임 (안 %.0f · 밖 %.0f)" % [99999.0 - near.hp, 99999.0 - far.hp])
	_check(ff.life >= 8.0, "오래 탄다 (%.0f초)" % ff.life)
	ff._t = ff.FULL_T + (ff.life - ff.FULL_T) * 0.5
	_check(ff.scale_k() < 0.6 and ff.scale_k() > 0.4, "시간이 지나면 작아짐 (%.2f)" % ff.scale_k())
	_check(not ff.contains(ff.global_position + Vector2(150, 0)), "작아지면 가장자리 적은 빠져나감")
	near.elite = true
	var lm1 := FireField.level_mult(far, 1)
	var lm5 := FireField.level_mult(near, 5)
	_check(lm5 > lm1 * 3.0, "센 몹일수록 더 아프게 (레벨 1 ×%.1f · 5층 엘리트 ×%.1f)" % [lm1, lm5])
	var ffr: WeakRef = weakref(ff)
	await _until(func(): return ffr.get_ref() == null, 600)
	_check(ffr.get_ref() == null, "끝나면 사라짐")

	# ─ 4) 블리자드 ─
	await _reset()
	spell.spell = "ice"
	var on_screen: Array[Enemy] = []
	for off in [Vector2(80, 30), Vector2(-150, -60), Vector2(200, 100)]:
		on_screen.append(_spawn(orc, off, 5000.0))
	var off_screen := _spawn(orc, Vector2(420, 0), 5000.0)
	_check(spell.use(false), "E 블리자드")
	var frozen := 0
	for e in on_screen:
		if e.stun_t >= 3.5 and e.freeze_t > 0.0:
			frozen += 1
	_check(frozen == 3, "화면 안의 적 모두 얼어 멈춤 (%d/3)" % frozen)
	_check(off_screen.stun_t <= 0.0, "화면 밖은 안 얼음")
	var lost := 5000.0 - on_screen[0].hp
	_check(lost > 0.0 and lost < 30.0, "피해는 약함 (%.1f)" % lost)
	var pos0 := on_screen[0].global_position
	await _frames(90)
	_check(on_screen[0].global_position.distance_to(pos0) < 2.0, "얼어 있는 동안 움직이지 않음")

	# ─ 5) 골렘 소환 ─
	await _reset()
	spell.spell = "earth"
	_check(spell.use(false), "E 골렘 소환")
	_check(GuardianGolem.all.size() == 1, "골렘 하나")
	var g: GuardianGolem = GuardianGolem.all[0]
	_check(g.max_hp >= 300.0, "몸이 단단함 (체력 %.0f)" % g.max_hp)
	var php := p.hp
	var ghp := g.hp
	p.hurt(25.0, p.global_position + Vector2(20, 0))
	_check(p.hp == php and g.hp < ghp, "술사에게 온 공격을 골렘이 대신 맞음")
	var attacker := _spawn(goblin, Vector2(-70, 0), 99999.0)
	var ghp2 := g.hp
	await _until(func(): return g.hp < ghp2, 400)
	_check(g.hp < ghp2 and p.hp == php, "적이 술사 대신 골렘을 때림")
	_check(attacker.hp < 99999.0, "골렘 내려치기로 적이 맞음 (%.0f)" % (99999.0 - attacker.hp))
	_check(GuardianGolem.SPEED < p.hero.max_speed * 0.4, "골렘은 아주 느림 (%.0f)" % GuardianGolem.SPEED)
	attacker.queue_free()
	main.enemies.enemies.erase(attacker)
	p.global_position += Vector2(0, 260)  # 멀리 달아나면 지켜 주지 못함
	p._iframes = 0.0
	php = p.hp
	p.hurt(10.0, p.global_position + Vector2(20, 0))
	_check(p.hp < php, "골렘에게서 멀리 떨어지면 직접 맞음")
	g.hurt(99999.0)
	_check(g.dead and GuardianGolem.all.is_empty(), "체력이 다하면 무너짐")

	# ─ 6) 유성우 ─ (밀침은 끈다 — 맵에 따라 용암·구덩이로 밀려 죽으면 판정이 흔들림)
	met.def.knockback = 0.0
	main.gems.process_mode = Node.PROCESS_MODE_DISABLED  # 경험치 보석을 안 줍게 — 레벨업 카드로 새 무기가 들어와 버티는 적을 잡지 않도록
	await _reset()
	Difficulty.active = Difficulty.OATH
	var weak: Array[Enemy] = []
	for i in 5:
		weak.append(_spawn(orc, Vector2.from_angle(TAU * i / 5.0) * 40.0))
	var elite := _spawn(orc, Vector2(0, 30))
	elite.elite = true
	main.skills.add_rage(1000.0)
	_check(main.skills.try_use(2), "R 유성우")
	_check(met.area() >= 100.0, "반경 %.0f" % met.area())
	await _wait_real(func(): return not met.is_active(), 15.0)
	await _frames(60)
	var dead := 0
	for e in weak:
		if not is_instance_valid(e) or e.dead:
			dead += 1
	_check(dead == 5, "맞은 적은 즉사 (%d/5)" % dead)
	_check(is_instance_valid(elite) and not elite.dead and elite.hp < elite.spawn_hp, "엘리트는 버팀 (%.0f/%.0f)" % [elite.hp if is_instance_valid(elite) else 0.0, elite.spawn_hp if is_instance_valid(elite) else 0.0])
	await _reset()
	Difficulty.active = Difficulty.NIGHTMARE
	var small := _spawn(goblin, Vector2(30, 0))
	var strong := _spawn(orc, Vector2(-30, 0))
	main.skills.add_rage(1000.0)
	met.cd = 0.0
	_check(main.skills.try_use(2), "악몽: 유성우")
	await _wait_real(func(): return not met.is_active(), 15.0)
	await _frames(60)
	_check(not is_instance_valid(small) or small.dead, "악몽: 약한 적은 죽음")
	_check(is_instance_valid(strong) and not strong.dead, "악몽: 센 몹(오크 전사)은 버팀 (%.0f/%.0f)" % [strong.hp if is_instance_valid(strong) else 0.0, strong.spawn_hp if is_instance_valid(strong) else 0.0])
	Difficulty.active = Difficulty.OATH

	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
