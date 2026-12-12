class_name BossArt
## 그림 파일로 된 보스 (0x72 시트에 없는 큰 그림). 가로로 칸을 늘어놓은 PNG 한 장 → 자세별 애니메이션.
## 잿빛 군주: 사용자가 제미나이로 만든 컨셉 시트를 tools/sprites/cut_ashen_lord.gd로 잘라 만든 64x72 칸 5개
##   run(서 있기 + 숨쉬기 1px), ready(전투 자세: 할퀴기·잿불 비), roar(포효: 화염 숨결), smash(날개: 잿빛 해일), dead(쓰러짐)

## 지금은 쓰는 보스 없음 (0.19.8에 잿빛 군주를 0x72 악마로 되돌림). 제미나이 그림 원본과 자르는 도구는 남겨 둠:
##   production/art/source/ashen_lord_sheet_gemini.webp → tools/sprites/cut_ashen_lord.gd
## 다시 쓰려면 아래처럼 넣는다:
##   "ashen_lord": {"path": "res://assets/sprites/bosses/ashen_lord.png", "cell": Vector2i(64, 72),
##     "poses": ["run", "ready", "smash", "roar", "dead"], "art_scale": 1.0 / 1.8, "lift": {"run": 7.0, ...}},
const SHEETS := {}

static var _cache := {}


static func has(kind: String) -> bool:
	return SHEETS.has(kind)


## 자세별 떠 있는 높이 (없으면 빈 사전 = 안 뜸)
static func lift(kind: String) -> Dictionary:
	return SHEETS[kind].get("lift", {}) if SHEETS.has(kind) else {}


static func art_scale(kind: String) -> float:
	return SHEETS[kind].art_scale if SHEETS.has(kind) else 1.0


static func frames(kind: String) -> SpriteFrames:
	if _cache.has(kind):
		return _cache[kind]
	var info: Dictionary = SHEETS[kind]
	var sheet: Texture2D = load(info.path)
	var img := sheet.get_image()
	var cell: Vector2i = info.cell
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var poses: Array = info.poses
	for i in poses.size():
		var name: String = poses[i]
		sf.add_animation(name)
		sf.set_animation_loop(name, true)
		var region := img.get_region(Rect2i(i * cell.x, 0, cell.x, cell.y))
		sf.add_frame(name, ImageTexture.create_from_image(region))
		if name == "run" or name == "ready":
			# 숨쉬기: 몸을 1px 눌러 내린 칸을 하나 더 (발은 그대로)
			sf.set_animation_speed(name, 2.5 if name == "run" else 5.0)
			var breath := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			breath.blit_rect(region, Rect2i(0, 0, cell.x, cell.y - 6), Vector2i(0, 1))
			breath.blit_rect(region, Rect2i(0, cell.y - 6, cell.x, 6), Vector2i(0, cell.y - 6))
			sf.add_frame(name, ImageTexture.create_from_image(breath))
	_cache[kind] = sf
	return sf


## 쓰러지는 모습: 쓰러진 그림이 잠깐 남았다가 재처럼 흩어지며 사라진다
static func corpse(parent: Node, e: Enemy) -> void:
	if not has(e.def.sprite) or not frames(e.def.sprite).has_animation("dead"):
		return
	var s := Sprite2D.new()
	s.texture = frames(e.def.sprite).get_frame_texture("dead", 0)
	s.global_position = e.global_position + e.sprite.position
	s.scale = e.sprite.scale
	s.flip_h = e.sprite.flip_h
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(s, "modulate", Color(0.5, 0.45, 0.45, 0.0), 1.3)
	tw.tween_callback(s.queue_free)
