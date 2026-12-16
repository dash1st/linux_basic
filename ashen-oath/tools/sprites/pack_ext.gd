extends SceneTree
## 0x72 DungeonTileset II 확장 그림(다른 사람들이 만든 무료 확장)을 한 장으로 모은다.
##   production/art/source/ext/priest/priest.png — 사제 영웅 (tools/sprites/draw_priest.py로 그림)
##   production/art/source/ext/forest/*.png   — Superdark "16x16 Enchanted Forest Characters" (낱장 프레임)
##   production/art/source/ext/red_demon/red_demon_attack.png — gelezo43 "red demon attack" (50x36 칸 9개)
##   production/art/source/ext/dajeki/chars_16x32.png — Dajeki가 0x72·Superdark·Anritool 캐릭터를 16x32 칸으로 모은 시트
##     (한 줄 = 한 캐릭터, 대기 4칸 + 달리기 4칸, 64줄)
##   production/art/source/ext/npc/npc_characters.png — 0x72 확장 NPC 시트 (16x32 칸, 왕·공주·주교·수녀·마을 사람·상인 등)
## 결과: assets/sprites/ext/ext_sheet.png + src/art/ext_atlas_data.gd (이름 → 영역, SpriteAtlas가 읽음)
## 실행: godot --headless --path . -s res://tools/sprites/pack_ext.gd

const SRC := "res://production/art/source/ext/"
const OUT_PNG := "res://assets/sprites/ext/ext_sheet.png"
const OUT_GD := "res://src/art/ext_atlas_data.gd"

## [게임 속 이름, 파일 접두사, 대기 파일 접미사, 걷기 파일 접미사, 프레임 수]
const FOREST := [
	["forest_golem", "Golem", "Idle", "Walk", 6],
	["forest_troll", "Troll", "Idle", "Walk", 4],
	["forest_guardian", "ForestGuardian", "Idle", "walk", 4],
	["forest_bandit", "Bandit", "Idle", "Walk", 4],
	# 0.20.2 숲의 무리
	["gnoll_brute", "GnollBrute", "Idle", "Walk", 4],
	["gnoll_scout", "GnollScout", "Idle", "Walk", 4],
	["gnoll_shaman", "GnollShaman", "Idle", "Walk", 4],
	["gnoll_overseer", "GnollOverseer", "Idle", "Walk", 4],
	["shroom_large", "LargeMushroom", "Idle", "Walk", 4],
	["shroom_normal", "NormalMushroom", "Idle", "Walk", 4],
	["shroom_small", "SmallMushroom", "Idle", "Walk", 4],
	["forest_ent", "Ent", "Idle", "Walk", 4],
	["forest_centaur", "Centaur_M", "Idle", "Walk", 4],
	["forest_fairy", "Fairy", "Idle + Walk", "Idle + Walk", 4],
	# 0.20.3 용병 동료·타락한 사제
	["merc_knight", "ElvenKnight", "Idle", "Walk", 4],
	["merc_ranger", "Ranger", "Idle", "Walk", 4],
	["merc_wizard", "Wizard", "Idle + Walk", "Idle + Walk", 4],
	["merc_cleric", "NormalCleric", "Idle + Walk", "Idle + Walk", 4],
	["dark_cleric", "TallCleric", "Idle + Walk", "Idle + Walk", 4],
]
## Dajeki 시트에서 쓰는 줄: [게임 속 이름, 시트 파일, 칸 크기, 줄 번호(0부터)]
const DAJEKI := [
	["dj_hooded_mage", "chars_16x32.png", Vector2i(16, 32), 0],     # 보라 두건 마법사 → 어둠 마법사
	["dj_plague_doctor", "chars_16x32.png", Vector2i(16, 32), 2],   # 역병 의사 → 저주 사제
	["dj_tall_skeleton", "chars_16x32.png", Vector2i(16, 32), 6],   # 키 큰 해골 → 해골 궁수
	["dj_ghost", "chars_16x32.png", Vector2i(16, 32), 24],          # 유령 (새 적)
	["dj_werewolf", "chars_16x32.png", Vector2i(16, 32), 26],       # 늑대인간 (새 적)
	["dj_caped_knight", "chars_16x32.png", Vector2i(16, 32), 49],   # 망토 기사 → 타락한 기사
	["dj_bear", "chars_32x32.png", Vector2i(32, 32), 5],            # 동굴 곰 (새 적)
	["dj_gnoll", "chars_32x32.png", Vector2i(32, 32), 6],           # 놀 약탈자 (새 적)
	["dj_wolf", "chars_32x32.png", Vector2i(32, 32), 10],           # 굶주린 늑대 (새 적)
	# 0.20 난이도 전용 적
	["dj_blood_skeleton", "chars_16x32.png", Vector2i(16, 32), 38], # 붉은 해골 → 핏빛 해골 (악몽)
	["dj_red_fiend", "chars_16x32.png", Vector2i(16, 32), 39],      # 붉은 뿔 괴물 → 붉은 악귀 (지옥)
	["dj_shroom", "chars_32x32.png", Vector2i(32, 32), 4],          # 큰 버섯 → 포자 버섯 (악몽)
	["dj_gold_golem", "chars_32x32.png", Vector2i(32, 32), 7],      # 황금 갑옷 → 황금 거인 (심연)
	["dj_orc_brute", "chars_32x32.png", Vector2i(32, 32), 8],       # 몽둥이 오크 → 오크 학살자 (지옥)
	["dj_twin_blade", "chars_32x32.png", Vector2i(32, 32), 0],      # 쌍검 → 쌍검 암살자 (심연)
]
## 칸을 그대로 쓰는 띠: [게임 속 이름, 파일, 첫 칸 위치, 칸 크기, 칸 수]
const STRIPS := [
	# 사제 영웅 (tools/sprites/draw_priest.py — 0.21.1 0x72 화풍으로 다시 그림, 대기 4 + 달리기 4 + 맞음 1, 남·여)
	["priest_idle_anim", "priest/priest.png", Vector2i(0, 0), Vector2i(16, 28), 4],
	["priest_run_anim", "priest/priest.png", Vector2i(64, 0), Vector2i(16, 28), 4],
	["priest_hit_anim", "priest/priest.png", Vector2i(128, 0), Vector2i(16, 28), 1],
	["priest_f_idle_anim", "priest/priest_f.png", Vector2i(0, 0), Vector2i(16, 28), 4],
	["priest_f_run_anim", "priest/priest_f.png", Vector2i(64, 0), Vector2i(16, 28), 4],
	["priest_f_hit_anim", "priest/priest_f.png", Vector2i(128, 0), Vector2i(16, 28), 1],
	["lich_boss_run_anim", "lich/lich.png", Vector2i(0, 0), Vector2i(32, 36), 4],  # 0.21.1 리치 (tools/sprites/draw_lich.py)
	["dj_mimic_run_anim", "dajeki/chars_16x16_nowalk.png", Vector2i(0, 128), Vector2i(16, 16), 4],  # 미믹 (물기)
	# 0.20.2 NPC 시트 (16x32 칸, 한 칸 = 한 사람, 움직임 없음 → 게임에서 숨쉬듯 흔든다)
	["npc_villager", "npc/npc_characters.png", Vector2i(0, 0), Vector2i(16, 32), 1],
	["npc_villager_f", "npc/npc_characters.png", Vector2i(16, 0), Vector2i(16, 32), 1],
	["npc_king", "npc/npc_characters.png", Vector2i(32, 0), Vector2i(16, 32), 1],
	["npc_princess", "npc/npc_characters.png", Vector2i(64, 0), Vector2i(16, 32), 1],
	["npc_bishop", "npc/npc_characters.png", Vector2i(96, 0), Vector2i(16, 32), 1],
	["npc_nun", "npc/npc_characters.png", Vector2i(48, 32), Vector2i(16, 32), 1],
	["npc_trader", "npc/npc_characters.png", Vector2i(80, 64), Vector2i(16, 32), 1],
	["npc_blacksmith", "npc/npc_characters.png", Vector2i(0, 32), Vector2i(16, 32), 1],
	["npc_captain", "npc/npc_characters.png", Vector2i(96, 32), Vector2i(16, 32), 1],
]
const DEMON_CELL := Vector2i(50, 36)
const DEMON_FRAMES := 9

var _rows: Array = []  ## [이름, [Image...]]


func _init() -> void:
	for f: Array in FOREST:
		var idle := _load_seq("%sforest/%s_%s_" % [SRC, f[1], f[2]], f[4])
		var walk := _load_seq("%sforest/%s_%s_" % [SRC, f[1], f[3]], f[4])
		var box := _union_box(idle + walk)
		_rows.append([f[0] + "_idle_anim", idle.map(func(i: Image) -> Image: return i.get_region(box))])
		_rows.append([f[0] + "_run_anim", walk.map(func(i: Image) -> Image: return i.get_region(box))])
	var sheets := {}
	for d: Array in DAJEKI:
		if not sheets.has(d[1]):
			var im := Image.load_from_file(ProjectSettings.globalize_path(SRC + "dajeki/" + d[1]))
			im.convert(Image.FORMAT_RGBA8)
			sheets[d[1]] = im
		var dj: Image = sheets[d[1]]
		var cell: Vector2i = d[2]
		var cells: Array = []
		for i in 8:
			cells.append(dj.get_region(Rect2i(i * cell.x, d[3] * cell.y, cell.x, cell.y)))
		var box := _union_box(cells)
		_rows.append([d[0] + "_idle_anim", cells.slice(0, 4).map(func(i: Image) -> Image: return i.get_region(box))])
		_rows.append([d[0] + "_run_anim", cells.slice(4, 8).map(func(i: Image) -> Image: return i.get_region(box))])
	for st: Array in STRIPS:
		var im := Image.load_from_file(ProjectSettings.globalize_path(SRC + st[1]))
		im.convert(Image.FORMAT_RGBA8)
		var o: Vector2i = st[2]
		var cell: Vector2i = st[3]
		var cells: Array = []
		for i in int(st[4]):
			cells.append(im.get_region(Rect2i(o.x + i * cell.x, o.y, cell.x, cell.y)))
		_rows.append([st[0], cells])
	var strip := Image.load_from_file(ProjectSettings.globalize_path(SRC + "red_demon/red_demon_attack.png"))
	var demon: Array = []
	for i in DEMON_FRAMES:
		demon.append(strip.get_region(Rect2i(i * DEMON_CELL.x, 0, DEMON_CELL.x, DEMON_CELL.y)))
	_rows.append(["big_demon_attack", demon])

	var w := 0
	var h := 0
	for r: Array in _rows:
		var rw := 0
		var rh := 0
		for im: Image in r[1]:
			rw += im.get_width()
			rh = maxi(rh, im.get_height())
		w = maxi(w, rw)
		h += rh
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lines := PackedStringArray()
	var y := 0
	for r: Array in _rows:
		var x := 0
		var rh := 0
		var i := 0
		for im: Image in r[1]:
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
			lines.append('\t"%s_f%d": Rect2i(%d, %d, %d, %d),' % [r[0], i, x, y, im.get_width(), im.get_height()])
			x += im.get_width()
			rh = maxi(rh, im.get_height())
			i += 1
		y += rh
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/sprites/ext"))
	sheet.save_png(ProjectSettings.globalize_path(OUT_PNG))
	var gd := "class_name ExtAtlasData\n## 자동 생성 (tools/sprites/pack_ext.gd) — 손으로 고치지 말 것\n\nconst SHEET := \"%s\"\nconst REGIONS := {\n%s\n}\n" % [OUT_PNG, "\n".join(lines)]
	var fa := FileAccess.open(OUT_GD, FileAccess.WRITE)
	fa.store_string(gd)
	fa.close()
	print("ext sheet %dx%d, %d 칸" % [w, h, lines.size()])
	quit()


func _load_seq(prefix: String, n: int) -> Array:
	var out: Array = []
	for i in n:
		var im := Image.load_from_file(ProjectSettings.globalize_path("%s%d.png" % [prefix, i + 1]))
		im.convert(Image.FORMAT_RGBA8)
		out.append(im)
	return out


## 모든 프레임을 덮는 가장 작은 상자 (발 위치가 프레임마다 같도록 공통 상자로 자른다)
func _union_box(ims: Array) -> Rect2i:
	var box := Rect2i()
	for im: Image in ims:
		var r := im.get_used_rect()
		box = r if box.size == Vector2i.ZERO else box.merge(r)
	return box
