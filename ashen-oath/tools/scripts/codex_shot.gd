extends SceneTree
## 도감 화면 스크린샷 (창 모드): godot --path . -s res://tools/scripts/codex_shot.gd -- res://production/qa/evidence/codex.png


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "res://production/qa/evidence/codex.png"
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	for i in 3:
		await process_frame
	title.open_codex()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)
	quit()
