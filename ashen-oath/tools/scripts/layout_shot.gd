extends SceneTree
## 0.19 화면 확인 (창 모드): 층 모양 4가지를 멀리서 본 모습 2x2 + 가까이 본 지형지물
## godot --path . --resolution 960x540 -s res://tools/scripts/layout_shot.gd -- <png> <가까이 png>


func _initialize() -> void:
	_run.call_deferred()


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.hero_id = "knight"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	main.hud.visible = false
	var out: Image = null
	var i := 0
	for kind in FloorLayout.KINDS:
		main.enemies.clear()
		main.dungeon.rebuild(5000 + i * 77, kind)
		main.terrain.populate(5000 + i * 77)
		main.player.global_position = main.dungeon.center()
		main.camera.limit_left = -100000
		main.camera.limit_top = -100000
		main.camera.limit_right = 100000
		main.camera.limit_bottom = 100000
		main.camera.target = null
		main.camera.global_position = main.dungeon.center()
		main.camera.zoom = Vector2.ONE * 0.29
		for k in 6:
			await process_frame
		var img := await _grab()
		if out == null:
			out = Image.create(img.get_width() * 2, img.get_height() * 2, false, img.get_format())
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 2) * img.get_width(), (i / 2) * img.get_height()))
		i += 1
	out.save_png(ProjectSettings.globalize_path(a[0] if a.size() > 0 else "res://production/qa/evidence/layouts_019.png"))
	# 가까이: 섬 + 통 + 용암
	main.enemies.clear()
	main.dungeon.rebuild(5000 + 3 * 77, "islands")
	main.terrain.populate(5000 + 3 * 77)
	var target := main.dungeon.center()
	for e in main.enemies.enemies:
		if e.def.prop == "barrel":
			target = e.global_position
			break
	main.camera.global_position = target
	main.camera.zoom = Vector2.ONE
	main.player.global_position = target + Vector2(-40, 10)
	for k in 30:
		await process_frame
	var near := await _grab()
	near.save_png(ProjectSettings.globalize_path(a[1] if a.size() > 1 else "res://production/qa/evidence/terrain_019.png"))
	print("saved")
	quit()
