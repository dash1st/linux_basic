extends SceneTree
## 앱 아이콘 만들기 (192x192): 어두운 배경 + 잿불 빛 + 기사·드워프 (픽셀 그대로 키움) → res://assets/ui/icon.png


func _initialize() -> void:
	var sheet := (load("res://assets/sprites/0x72/dungeon_tileset_ii.png") as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	var S := 192
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := Vector2(S / 2.0, S * 0.58)
	for y in S:
		for x in S:
			var d := Vector2(x, y).distance_to(c) / (S * 0.62)
			var glow := clampf(1.0 - d, 0.0, 1.0)
			var col := Color(0.06, 0.05, 0.08).lerp(Color(0.85, 0.36, 0.12), glow * glow * 0.9)
			img.set_pixel(x, y, col)
	_blit(img, sheet, Rect2i(128, 100, 16, 28), Vector2i(28, 34), 5)   # 기사
	_blit(img, sheet, Rect2i(128, 292, 16, 28), Vector2i(98, 62), 4, true)   # 드워프 (마주 봄)
	# 바닥 테두리
	for x in S:
		for y in range(S - 6, S):
			img.set_pixel(x, y, Color(0.25, 0.12, 0.06))
	img.save_png("res://assets/ui/icon.png")
	print("icon saved")
	quit(0)


func _blit(dst: Image, src: Image, r: Rect2i, at: Vector2i, k: int, flip := false) -> void:
	for y in r.size.y:
		for x in r.size.x:
			var sx := r.position.x + (r.size.x - 1 - x if flip else x)
			var p := src.get_pixel(sx, r.position.y + y)
			if p.a < 0.5:
				continue
			for dy in k:
				for dx in k:
					dst.set_pixel(at.x + x * k + dx, at.y + y * k + dy, p)
