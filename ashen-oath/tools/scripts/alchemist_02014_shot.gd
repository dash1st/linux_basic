extends SceneTree
## 0.20.14 화면 확인: 연금술사 화염방사기, 중력 붕괴(빨아들이는 중), 연막 도약

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_al02014shot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	RunSave.path = "user://test_run_save_02014shot.cfg"
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "alchemist"
	Interactions.gambler_chance = 0.0
	TreasureGoblin.chance = 0.0
	LevelUpScreen.auto_secs = 0.05
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	main.gems.process_mode = Node.PROCESS_MODE_DISABLED
	var p := main.player
	p.input_enabled = false
	p._iframes = 99999.0
	(main.loadout.weapons["flask_bomb"] as Weapon).set_physics_process(false)
	var goblin: EnemyDef = load("res://assets/data/enemies/goblin.tres")
	main.camera.zoom = Vector2(2.2, 2.2)

	# 화염방사기
	p.facing = Vector2.RIGHT
	for i in 7:
		var e := main.enemies.spawn(goblin, p.global_position + Vector2(30 + i * 9, randf_range(-22, 22)))
		e.hp = 1e5
	main.skills.try_use(0)
	await _wait(0.6)
	await _shot("al_flamethrower")
	await _wait(2.2)
	main.enemies.clear()

	# 중력 붕괴
	main.camera.zoom = Vector2(1.4, 1.4)
	for k in 14:
		var e := main.enemies.spawn(goblin, p.global_position + Vector2(70, 0) + Vector2.from_angle(TAU * k / 14.0) * randf_range(60, 130))
		e.hp = 1e5
		e.stun(9.0)
	main.skills.try_use(1)
	await _wait(0.95)
	await _shot("al_gravity_pull")
	await _wait(0.85)
	await _shot("al_gravity_boom")
	await _wait(0.6)
	main.enemies.clear()

	# 연막 도약
	main.camera.zoom = Vector2(2.2, 2.2)
	for k in 5:
		var e := main.enemies.spawn(goblin, p.global_position + Vector2.from_angle(TAU * k / 5.0) * 22.0)
		e.hp = 1e5
	p.try_roll()
	await _wait(0.45)
	await _shot("al_smoke_leap")
	quit(0)
