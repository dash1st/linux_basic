extends SceneTree
## 0.20.16 크레딧 화면 확인용 사진: 타이틀(버튼) · 크레딧 위 · 중간(라이선스 전문)

func _initialize() -> void:
	GameState.records_path = "user://test_records_credits_shot.cfg"
	RunSave.path = "user://test_run_credits_shot.cfg"
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in 5:
		await process_frame
	await _shot("credits_0_title")
	title.open_credits()
	for i in 5:
		await process_frame
	await _shot("credits_1_top")
	title._credits._scroll.scroll_vertical = 900
	for i in 3:
		await process_frame
	await _shot("credits_2_mid")
	quit()
