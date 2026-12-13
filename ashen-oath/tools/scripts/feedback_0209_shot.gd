extends SceneTree
## 0.20.9 화면 확인: 성직자 치유 효과, 카드 시간 제한 막대

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb0209s.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "knight"
	Interactions.gambler_chance = 0.0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var c := Companion.hire(main, "cleric")
	for i in 40:
		await physics_frame
	main.player.hp = main.player.max_hp() * 0.4
	c._cd = 0.0
	for i in 9:
		await process_frame
	await _shot("fb9_cleric_heal")
	await create_timer(1.0).timeout
	main.add_xp(main.config.xp_to_next(main.level) * 1.1)
	var until := Time.get_ticks_msec() + 3500
	while Time.get_ticks_msec() < until:
		await process_frame
	await _shot("fb9_card_timer")
	quit()
