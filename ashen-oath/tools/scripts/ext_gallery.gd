extends SceneTree
## 적 그림 모아 보기: 기존 0x72 적과 확장 그림 적을 같은 배율로 한 장에 (화풍이 어울리는지 확인용)
## godot --headless --path . -s res://tools/scripts/ext_gallery.gd

const IDS := ["goblin", "skeleton", "orc_warrior", "orc_shaman", "imp", "big_zombie", "lizard_hunter", "goblin_bomber",
	"hex_priest", "dark_mage", "skeleton_archer", "wolf", "ghost", "gnoll", "werewolf", "cave_bear",
	"shadow_assassin", "fallen_knight", "plague_giant", "stone_golem", "arbiter", "ashen_lord"]
const CELL := Vector2i(56, 56)
const COLS := 8
const ZOOM := 4


func _init() -> void:
	var rows := ceili(IDS.size() / float(COLS))
	var img := Image.create(CELL.x * COLS, CELL.y * rows, false, Image.FORMAT_RGBA8)
	img.fill(Color("2a2430"))
	for i in IDS.size():
		var d: EnemyDef = load("res://assets/data/enemies/%s.tres" % IDS[i])
		var n := d.sprite + "_run_anim_f1" if SpriteAtlas.has(d.sprite + "_run_anim_f1") else d.sprite + "_anim_f0"
		var t := SpriteAtlas.texture(n)
		var src := t.atlas.get_image().get_region(Rect2i(t.region))
		src.convert(Image.FORMAT_RGBA8)
		for y in src.get_height():
			for x in src.get_width():
				var c := src.get_pixel(x, y)
				if c.a > 0.0:
					src.set_pixel(x, y, Color(minf(c.r * d.tint.r, 1), minf(c.g * d.tint.g, 1), minf(c.b * d.tint.b, 1), c.a * d.tint.a))
		var cx := (i % COLS) * CELL.x + (CELL.x - src.get_width()) / 2
		var cy := (i / COLS) * CELL.y + CELL.y - 4 - src.get_height()
		img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(cx, cy))
	img.resize(img.get_width() * ZOOM, img.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path("res://production/qa/evidence/ext_gallery_0199.png"))
	print("ok gallery")
	quit()
