extends SceneTree
## 0.22 무기 트리 창 화면 (build/shots/tree_panel.png). 실행: godot --path . --resolution 960x540 -s res://tools/scripts/tree_panel_shot.gd

func _initialize() -> void:
	GameState.records_path = "user://test_records.cfg"
	_run.call_deferred()


func _run() -> void:
	GameState.hero_id = "ranger"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	var l := main.loadout
	l.apply({kind = "weapon_up", id = "longbow"})
	l.apply({kind = "weapon_branch", id = "longbow", branch = 0})
	l.apply({kind = "weapon_up", id = "longbow"})
	l.apply({kind = "weapon_branch", tier = 2, id = "longbow", branch = 1})
	l.apply({kind = "passive", id = "swift"})
	l.apply(Evolutions.available(l)[0])
	l.apply({kind = "weapon_new", id = "volley"})
	l.apply({kind = "weapon_up", id = "volley"})
	l.apply({kind = "weapon_branch", id = "volley", branch = 1})
	l.apply({kind = "weapon_new", id = "hawk"})
	main.pause_menu.open()
	main.pause_menu.open_tree()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/tree_panel.png")
	main.pause_menu.tree_panel.close()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/pause_menu.png")
	quit()
