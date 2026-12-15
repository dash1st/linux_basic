extends SceneTree
## 그래픽 이미지(1024×500)에 제목 글자 얹기 — 화면이 있어야 그려짐 (headless 아님)
## godot --path . -s res://tools/play/store_feature_text.gd   (먼저 store_art.gd로 바탕을 만든다)

const DIR := "res://production/store/graphics/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 500)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var bg := TextureRect.new()
	bg.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "feature_1024x500_base.png")))
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(bg)
	var font: Font = load("res://assets/fonts/galmuri/Galmuri11.ttf")
	for spec in [["잿빛 던전의 맹세", 88, 70, Color("ffcf5a")], ["몰려오는 적 사이에서 구르고, 패링하고, 살아남아라", 30, 196, Color("f3e6d0")]]:
		var shadow := Label.new()
		var l := Label.new()
		for x in [shadow, l]:
			x.text = spec[0]
			x.add_theme_font_override("font", font)
			x.add_theme_font_size_override("font_size", spec[1])
			x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			x.size = Vector2(1024, spec[1] + 20)
			x.position = Vector2(0, spec[2])
		shadow.position += Vector2(5, 5) if spec[1] > 40 else Vector2(3, 3)
		shadow.add_theme_color_override("font_color", Color(0.12, 0.04, 0.02))
		l.add_theme_color_override("font_color", spec[3])
		vp.add_child(shadow)
		vp.add_child(l)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(DIR + "feature_1024x500.png")
	print("saved feature")
	quit(0)
