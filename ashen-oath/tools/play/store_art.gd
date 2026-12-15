extends SceneTree
## 스토어 그래픽: 아이콘 512×512, 그래픽 이미지(feature graphic) 1024×500 → production/store/graphics/
## godot --headless --path . -s res://tools/play/store_art.gd

const OUT := "res://production/store/graphics/"
var sheet: Image
var ext: Image


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	sheet = (load("res://assets/sprites/0x72/dungeon_tileset_ii.png") as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	_icon()
	_feature()
	quit(0)


func _bg(w: int, h: int, c: Vector2, rad: float) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d := Vector2(x, y).distance_to(c) / rad
			var glow := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.06, 0.05, 0.08).lerp(Color(0.85, 0.36, 0.12), glow * glow * 0.9))
	return img


func _icon() -> void:
	var S := 512
	var img := _bg(S, S, Vector2(S / 2.0, S * 0.6), S * 0.62)
	_blit(img, _frame("knight_m_idle_anim_f0"), Vector2i(76, 92), 13)
	_blit(img, _frame("dwarf_m_idle_anim_f0"), Vector2i(262, 166), 11, true)
	img.save_png(OUT + "icon_512.png")
	print("saved icon_512")


func _feature() -> void:
	var W := 1024
	var H := 500
	var img := _bg(W, H, Vector2(W * 0.5, H * 0.72), W * 0.55)
	# 바닥 타일 줄
	var floor_r := SpriteAtlas.region("floor_1")
	for x in range(0, W, 48):
		_blit(img, sheet.get_region(Rect2i(floor_r)), Vector2i(x, H - 48), 3, false, 0.55)
	# 영웅 여섯 (가운데로 모임)
	var heroes := ["knight_m", "wizzard_m", "elf_m", "elf_f", "dwarf_m", "dwarf_f"]
	var xs := [228, 326, 424, 548, 646, 744]
	for i in heroes.size():
		var n: String = heroes[i] + "_idle_anim_f0"
		if not SpriteAtlas.has(n):
			continue
		var fr := _frame(n)
		_blit(img, fr, Vector2i(xs[i], H - 48 - fr.get_height() * 5), 5, i >= 3)
	# 양쪽 괴물
	for m in [["big_demon_idle_anim_f0", 20, 4, false], ["ogre_idle_anim_f0", 880, 4, true]]:
		if SpriteAtlas.has(m[0]):
			var fr := _frame(m[0])
			_blit(img, fr, Vector2i(m[1], H - 48 - fr.get_height() * m[2]), m[2], m[3], 0.9)
	img.save_png(OUT + "feature_1024x500_base.png")
	print("saved feature base")


func _frame(n: String) -> Image:
	return sheet.get_region(Rect2i(SpriteAtlas.region(n)))


func _blit(dst: Image, src: Image, at: Vector2i, k: int, flip := false, bright := 1.0) -> void:
	for y in src.get_height():
		for x in src.get_width():
			var p := src.get_pixel(src.get_width() - 1 - x if flip else x, y)
			if p.a < 0.5:
				continue
			p = Color(p.r * bright, p.g * bright, p.b * bright, 1.0)
			for dy in k:
				for dx in k:
					var px := at.x + x * k + dx
					var py := at.y + y * k + dy
					if px >= 0 and py >= 0 and px < dst.get_width() and py < dst.get_height():
						dst.set_pixel(px, py, p)
