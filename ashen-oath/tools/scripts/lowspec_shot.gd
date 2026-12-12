extends SceneTree
## 0.20.4 화면 확인: 타이틀·협동 대기실의 저사양 모드 버튼
## godot --path . --resolution 960x540 -s res://tools/scripts/lowspec_shot.gd


func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)


func _run() -> void:
	var title: Node = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await _shot("res://production/qa/evidence/lowspec_title_0204.png")
	title.selected = 0
	title.open_lobby()
	await _shot("res://production/qa/evidence/lowspec_lobby_0204.png")
	quit()
