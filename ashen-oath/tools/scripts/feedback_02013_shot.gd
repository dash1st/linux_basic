extends SceneTree
## 0.20.13 화면 확인: 보물 고블린(자루·도망), 보물 쏟기, 피의 도박 참가 창, 타이틀 이어하기 단추

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb02013shot.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	RunSave.path = "user://test_run_save_02013shot.cfg"
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "knight"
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
	(main.loadout.weapons["shield_bash"] as Weapon).set_physics_process(false)

	var tg: TreasureGoblin = main.get_node("TreasureGoblin")
	var g := tg.spawn(p.global_position + Vector2(40, 10))
	await _wait(0.15)
	main.camera.zoom = Vector2(2.5, 2.5)
	await _shot("fb_goblin_flee")
	main.camera.zoom = Vector2.ONE
	TreasureGoblin.forced_ring = 1.0
	g.take_damage(99999.0)
	await _wait(0.35)
	await _shot("fb_goblin_loot")
	await _wait(1.6)

	Interactions.gambler_chance = 1.0
	main.interactions.reset(6161)
	var gm: Gambler = null
	for it in main.interactions.items:
		if it is Gambler:
			gm = it
	p.global_position = gm.global_position + Vector2(-40, 10)
	gm.interact_by(false)
	gm._show_join(true)
	await _wait(0.3)
	gm.show_remote("P2", 4, 3)
	await _wait(0.2)
	await _shot("fb_gamble_join")

	RunSave.enabled = true
	main.floor_num = 4
	main.level = 17
	RunSave.save(main)
	main.queue_free()
	var title: Control = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _wait(0.3)
	await _shot("fb_title_resume")
	RunSave.clear()
	quit(0)
