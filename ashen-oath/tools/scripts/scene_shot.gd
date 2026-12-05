extends SceneTree
## 씬 하나를 띄워 몇 프레임 뒤 화면을 3배로 저장한다 (창 모드).
## 실행: godot --path . -s res://tools/scripts/scene_shot.gd -- res://src/game/title.tscn res://production/qa/evidence/title.png


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("사용법: -- <씬 경로> <저장할 png 경로>")
		quit(1)
		return
	root.add_child((load(args[0]) as PackedScene).instantiate())
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var ok := img.save_png(ProjectSettings.globalize_path(args[1])) == OK
	print(("ok: " if ok else "FAIL: ") + "스크린샷 저장 " + args[1])
	quit(0 if ok else 1)
