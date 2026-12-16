extends SceneTree
## 0.20.19 화면 확인: 레인저 조준선(정예에게 달라붙음)·관통 저격·그물 화살(엉킨 무리)·사냥의 표식

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_ranger_shot.cfg"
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "ranger"
	Interactions.gambler_chance = 0.0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	Enemy.diff_speed = 0.0
	var p := main.player
	p.input_enabled = false
	p._iframes = 9999.0
	p.facing = Vector2.RIGHT
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	# 조준: 정예에게 달라붙고 꽉 당김
	_foe(Vector2(60, -30))
	_foe(Vector2(150, 25), true)
	_foe(Vector2(90, 60))
	var q: AimedSkill = main.skills.skills[0]
	q.hold_override = true
	main.skills.try_use(0)
	await create_timer(0.9).timeout
	await _shot("rg_aim")
	q.hold_override = false
	for i in 4:
		await physics_frame
	await _shot("rg_snipe")
	await _clear()
	# 그물: 무리에 쏨
	for k in 7:
		_foe(Vector2(130, 0) + Vector2.from_angle(TAU * k / 7.0) * 20.0)
	main.skills.try_use(1)
	await create_timer(0.6).timeout
	await _shot("rg_net")
	await _clear()
	# 표식
	_foe(Vector2(120, -50), true)
	for k in 5:
		_foe(Vector2.from_angle(TAU * k / 5.0 + 0.4) * 80.0)
	main.skills.add_rage(9999.0)
	main.skills.try_use(2)
	await create_timer(0.8).timeout
	await _shot("rg_mark")
	await create_timer(0.35).timeout
	await _shot("rg_mark_hit")
	Enemy.diff_speed = 1.0
	quit()
