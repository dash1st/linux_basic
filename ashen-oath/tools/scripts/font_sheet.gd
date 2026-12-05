extends SceneTree
## 폰트 크기별 한글 렌더링 비교 캡처 (창 모드).
## 실행: godot --path . -s res://tools/scripts/font_sheet.gd -- res://production/qa/evidence/fonts.png

const SAMPLE := "패시브 쿨타임 구르기 통과 처치 34 분노 Lv 3"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b10"))
	var y := 6
	for size in [7, 8, 9, 10, 11, 12, 14, 16, 24]:
		var l := UiKit.label("%d: %s" % [size, SAMPLE], size)
		l.position = Vector2(6, y)
		root.add_child(l)
		y += size + 8
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(OS.get_cmdline_user_args()[0]))
	quit()
