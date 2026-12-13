extends SceneTree
## 0.20.8 화면 확인: 부활 버튼(잿불 충분·모자람), 피의 도박 규칙표·주사위

var main: Main


func _initialize() -> void:
	GameState.records_path = "user://test_records_fb0208s.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)
	print("saved ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	GameState.hero_id = "knight"
	Interactions.gambler_chance = 1.0
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.spawner.enabled = false
	var g: Gambler = null
	for it in main.interactions.items:
		if it is Gambler:
			g = it
	main.player.global_position = g.global_position + Vector2(-12, 4)
	for i in 10:
		await physics_frame
	await _shot("rev_gambler_board")
	Gambler.forced_dice = [6, 6]
	g.interact()
	await create_timer(Gambler.ROLL_TIME + 0.3).timeout
	await _shot("rev_gambler_roll")
	main.player._iframes = 0.0
	main.player.hurt(99999.0)
	await create_timer(1.5).timeout
	main.game_over.close()
	Meta.add_embers(40 - Meta.embers())
	main.game_over.open(main._result(false))
	await _shot("rev_poor")
	main.game_over.close()
	Meta.add_embers(500 - Meta.embers())
	main.game_over.open(main._result(false))
	await _shot("rev_rich")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	quit()
