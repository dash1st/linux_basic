extends SceneTree
## M3 콘텐츠 테스트: 원거리 적(거리 유지·투사체·패링 반사·구르기 회피·성벽 차단), 엘리트, 새 무기·패시브.
## 실행: godot --headless --path . -s res://tools/scripts/content_test.gd
## 스크린샷: ... -- --shot res://production/qa/evidence/m3-content.png  (창 모드)

var _fails := 0
var main: Main
var p: Player
var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
var shaman: EnemyDef = load("res://assets/data/enemies/orc_shaman.tres")


func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"  # 실제 기록을 건드리지 않게
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _projectiles() -> Array:
	return main.fx_layer.get_children().filter(func(n): return n is EnemyProjectile and not n.is_queued_for_deletion())


func _reset() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	for b in _projectiles():
		b.queue_free()
	await _frames(1)
	p.global_position = main.dungeon.center()
	p.velocity = Vector2.ZERO
	p.hp = p.max_hp()
	p._iframes = 0.0
	p.facing = Vector2.RIGHT
	Engine.time_scale = 1.0
	await _frames(40)


func _set_weapons(on: bool) -> void:
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(on)


func _run() -> void:
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(2)
	main.spawner.enabled = false
	p = main.player
	_set_weapons(false)

	# 1) 주술사: 거리 유지
	await _reset()
	var s := main.enemies.spawn(shaman, p.global_position + Vector2(50, 0))
	s.attack_cd = 99.0
	await _frames(90)
	var d := s.global_position.distance_to(p.global_position)
	_check(d > 75.0, "가까우면 물러남 (%.0f px)" % d)
	s.global_position = p.global_position + Vector2(220, 0)
	await _frames(240)
	d = s.global_position.distance_to(p.global_position)
	_check(d < 150.0, "멀면 다가옴 (%.0f px)" % d)

	# 2) 투사체 명중
	s.attack_cd = 0.0
	var shot := await _until(func(): return not _projectiles().is_empty(), 120)
	_check(shot, "주술사가 마법탄 발사 (예고 %.1f초 뒤)" % shaman.windup)
	var hit := await _until(func(): return p.hp < p.max_hp(), 120)
	_check(hit, "마법탄 명중 → 피해 %.0f" % (p.max_hp() - p.hp))

	# 3) 패링 → 반사 → 주술사에게 피해
	await _reset()
	s = main.enemies.spawn(shaman, p.global_position + Vector2(100, 0))
	s.attack_cd = 0.0
	await _until(func(): return not _projectiles().is_empty(), 150)
	var b: EnemyProjectile = _projectiles()[0]
	await _until(func(): return not is_instance_valid(b) or b.global_position.distance_to(p.body_center()) < 14.0, 120)
	_check(p.try_parry(), "다가오는 마법탄에 패링")
	var reflected := await _until(func(): return is_instance_valid(b) and b.friendly, 20)
	_check(reflected and main.parries == 1, "마법탄 반사 (아군 탄)")
	_check(p.hp == p.max_hp(), "반사하면 피해 없음")
	Engine.time_scale = 1.0
	var hurt_shaman := await _until(func(): return not is_instance_valid(s) or s.dead or s.hp < shaman.max_hp, 120)
	_check(hurt_shaman, "반사탄이 주술사에게 명중 (피해 x%.0f)" % main.config.reflect_damage_mult)

	# 4) 구르기로 마법탄 회피
	await _reset()
	s = main.enemies.spawn(shaman, p.global_position + Vector2(100, 0))
	s.attack_cd = 0.0
	await _until(func(): return not _projectiles().is_empty(), 150)
	b = _projectiles()[0]
	await _until(func(): return not is_instance_valid(b) or b.global_position.distance_to(p.body_center()) < 16.0, 120)
	p.facing = Vector2.UP
	p.try_roll()
	await _frames(30)
	_check(p.hp == p.max_hp(), "구르기로 마법탄 회피")

	# 5) 성벽이 마법탄 차단
	await _reset()
	main.skills.add_rage(1000.0)
	main.skills.try_use(2)
	s = main.enemies.spawn(shaman, p.global_position + Vector2(110, 0))
	s.attack_cd = 0.0
	await _until(func(): return not _projectiles().is_empty(), 150)
	await _frames(90)
	_check(p.hp == p.max_hp(), "성벽이 마법탄을 막음")
	await _until(func(): return not p.walled, 400)

	# 6) 엘리트
	await _reset()
	main.spawner.elapsed = 200.0
	var elite := main.spawner.spawn_elite()
	_check(elite != null and elite.elite, "엘리트 생성 (%s)" % (elite.def.display_name if elite else "-"))
	_check(elite.hp >= elite.def.max_hp * main.config.elite_hp_mult - 0.1, "엘리트 체력 %.0f" % elite.hp)
	_check(elite.radius > elite.def.radius, "엘리트가 더 큼 (반경 %.1f)" % elite.radius)
	var big_xp := elite.def.xp * 10.0
	p.hp = 50.0
	var kills0 := main.kills
	elite.take_damage(99999.0)
	await _frames(2)
	_check(main.kills == kills0 + 1 and main.elite_kills == 1, "엘리트 처치")
	_check(p.hp > 50.0, "엘리트 처치로 체력 회복 (%.0f)" % p.hp)
	var big := false
	for g: Array in main.gems.gems:
		if g[1] >= big_xp:
			big = true
	_check(big, "큰 경험치 보석")

	# 7) 도끼 투척
	await _reset()
	var axe := main.loadout.add_weapon("throwing_axe")
	var g1 := main.enemies.spawn(goblin, p.global_position + Vector2(60, 0))
	g1.stun(9.0)
	var axe_kill := await _until(func(): return not is_instance_valid(g1) or g1.dead, 120)
	_check(axe_kill, "도끼 투척으로 고블린 처치")
	axe.set_physics_process(false)

	# 8) 성스러운 오라
	await _reset()
	var aura := main.loadout.add_weapon("holy_aura")
	var g2 := main.enemies.spawn(goblin, p.global_position + Vector2(14, 0))
	g2.stun(9.0)
	var aura_hit := await _until(func(): return not is_instance_valid(g2) or g2.hp < goblin.max_hp, 90)
	_check(aura_hit, "오라가 주변 적에게 피해")
	aura.set_physics_process(false)

	# 9) 패시브
	await _reset()
	var hp0 := p.hp
	main.stats.apply("armor", 0.3)
	p.hurt(10.0)
	_check(is_equal_approx(hp0 - p.hp, 7.0 * p.hero.damage_taken), "철갑: 피해 10 → %.1f" % (hp0 - p.hp))
	p.hp = 50.0
	await _frames(60)
	_check(p.hp == 50.0, "자동 재생 없음 (%.1f)" % p.hp)
	main.stats.apply("heal", 0.5)
	p.heal(10.0)
	_check(is_equal_approx(p.hp, 65.0), "축복의 성배: 회복 10 → %.1f" % (p.hp - 50.0))
	main.skills.rage = 0.0
	main.stats.apply("rage", 1.0)
	p.hp = p.max_hp()
	main.skills.add_rage(10.0)
	_check(is_equal_approx(main.skills.rage, 20.0), "광전사: 분노 충전 2배 (%.0f)" % main.skills.rage)
	var missing := WaveSpawner.DEFS.filter(func(d): return not CoopSync.DEF_IDS.has(d.id)).map(func(d): return d.id)
	for e: Array in Codex.ENEMIES + Codex.MINIBOSSES + Codex.BOSSES:
		if not CoopSync.DEF_IDS.has(e[0]):
			missing.append(e[0])
	_check(missing.is_empty(), "모든 적이 협동 동기화 목록에 (없으면 손님 화면에 안 보임): %s" % [missing])
	var regen_def: PassiveDef = Registry.PASSIVES["regen"]
	_check(regen_def.desc().contains("15"), "성배 설명: " + regen_def.desc())
	_check(Registry.WEAPONS.size() + Registry.PASSIVES.size() >= 13, "카드 종류 %d" % (Registry.WEAPONS.size() + Registry.PASSIVES.size()))

	var args := OS.get_cmdline_user_args()
	var si := args.find("--shot")
	if si >= 0 and si + 1 < args.size():
		await _screenshot(args[si + 1])

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## 주술사·엘리트·새 무기가 함께 나오는 장면
func _screenshot(path: String) -> void:
	await _reset()
	_set_weapons(true)
	main.loadout.weapons["holy_aura"].set_physics_process(true)
	main.loadout.weapons["throwing_axe"].set_physics_process(true)
	main.stats.armor = 0.0
	main.spawner.elapsed = 200.0
	main.elapsed = 200.0
	for i in 45:
		main.spawner.spawn_one()
	for i in 6:
		main.enemies.spawn(shaman, p.global_position + Vector2.from_angle(TAU * i / 6.0) * 120.0)
	var el := main.spawner.spawn_elite()
	el.global_position = p.global_position + Vector2(-50, 10)
	for i in 150:
		if main.level_up.visible:
			main.level_up._pick(0)
		p.hp = p.max_hp()
		await physics_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(img.save_png(ProjectSettings.globalize_path(path)) == OK, "스크린샷 저장 " + path)
