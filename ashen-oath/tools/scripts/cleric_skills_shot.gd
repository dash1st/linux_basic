extends SceneTree
## 0.20.19 화면 확인: 성직자 빛의 감옥(조준·갇힌 무리)·성역, 연금술사 현자의 돌 조준

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_cleric_shot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _foe(off: Vector2, elite := false) -> Enemy:
	var e := main.enemies.spawn(load("res://assets/data/enemies/goblin.tres"), main.player.global_position + off)
	e.hp = 9999.0
	e.spawn_hp = 9999.0
	if elite:
		e.make_elite(2.0, 1.0, 1.3)
	return e


func _clear() -> void:
	for e in main.enemies.enemies:
		e.queue_free()
	main.enemies.enemies.clear()
	for sk in main.skills.skills:
		sk.cd = 0.0
	await create_timer(0.3).timeout


func _start(hero: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
	GameState.hero_id = hero
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var p := main.player
	p.input_enabled = false
	p._iframes = 9999.0
	p.facing = Vector2.RIGHT
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	Interactions.gambler_chance = 0.0
	Enemy.diff_speed = 0.0
	await _start("cleric")
	# 감옥 조준
	for k in 6:
		_foe(Vector2(120, 10) + Vector2.from_angle(TAU * k / 6.0) * 16.0)
	var cs: AimedSkill = main.skills.skills[1]
	cs.hold_override = true
	main.skills.try_use(1)
	await create_timer(0.9).timeout
	await _shot("cl_cage_aim")
	cs.hold_override = false
	await create_timer(0.5).timeout
	for e in main.enemies.enemies:
		e.knock = Vector2(400, 0).rotated(randf() * TAU)
	await create_timer(0.3).timeout
	await _shot("cl_cage")
	await create_timer(4.5).timeout
	await _clear()
	# 성역
	for k in 8:
		_foe(Vector2.from_angle(TAU * k / 8.0) * 30.0)
	main.skills.add_rage(9999.0)
	main.skills.try_use(2)
	await create_timer(1.0).timeout
	await _shot("cl_sanct")
	# 현자의 돌 조준
	await _start("alchemist")
	for k in 5:
		_foe(Vector2(150, -20) + Vector2.from_angle(TAU * k / 5.0) * 18.0)
	var gw: AimedSkill = main.skills.skills[1]
	gw.hold_override = true
	main.skills.try_use(1)
	await create_timer(0.5).timeout
	await _shot("al_stone_aim")
	gw.hold_override = false
	Enemy.diff_speed = 1.0
	quit()
