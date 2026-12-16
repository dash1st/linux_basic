extends SceneTree
## 화면 확인: 영웅 여섯 (+다른 모습)을 같은 크기로 나란히 — 화풍이 맞는지 (0.21.1 성직자 다시 그림)
func _initialize():
	var names := ["knight_m", "wizzard_m", "elf_m", "priest", "elf_f", "dwarf_m", "knight_f", "wizzard_f", "lizard_m", "priest_f", "lizard_f", "dwarf_f"]
	var img := Image.create(names.size() * 20 + 4, 34, false, Image.FORMAT_RGBA8)
	img.fill(Color("3a3440"))
	for i in names.size():
		var t := SpriteAtlas.texture(names[i] + "_idle_anim_f0").get_image()
		t.convert(Image.FORMAT_RGBA8)
		img.blend_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(4 + i * 20, 34 - t.get_height() - 2))
	img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	img.save_png("res://build/shots/heroes_lineup.png")
	quit()
