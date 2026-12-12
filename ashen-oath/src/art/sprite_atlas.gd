class_name SpriteAtlas
## 0x72 시트에서 이름으로 그림을 꺼내는 도우미. 좌표는 AtlasData(자동 생성).

static var _sheet: Texture2D
## 0x72 시트 밖 그림 (코드로 그린 직업 그림): 이름 → [PNG 경로, 영역]
static var _extra := {}
static var _extra_tex := {}
static var _textures := {}
static var _frames := {}


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(AtlasData.SHEET) as Texture2D
	return _sheet


static func region(name: String) -> Rect2:
	_init_extra()
	if _extra.has(name):
		return Rect2(_extra[name][1])
	assert(AtlasData.REGIONS.has(name), "atlas: 없는 이름 " + name)
	return Rect2(AtlasData.REGIONS[name])


static func has(name: String) -> bool:
	_init_extra()
	return AtlasData.REGIONS.has(name) or _extra.has(name)


## 성직자(사제) 16x28: 대기 4 + 달리기 4 (tools/sprites/draw_priest.py)
static func _init_extra() -> void:
	if not _extra.is_empty():
		return
	var path := "res://assets/sprites/heroes/priest.png"
	for i in 4:
		_extra["priest_idle_anim_f%d" % i] = [path, Rect2i(16 * i, 0, 16, 28)]
		_extra["priest_run_anim_f%d" % i] = [path, Rect2i(64 + 16 * i, 0, 16, 28)]
	# 0x72 확장 (다른 사람들이 만든 무료 확장: 마법 숲 캐릭터, 붉은 악마 공격) — tools/sprites/pack_ext.gd
	for n: String in ExtAtlasData.REGIONS:
		_extra[n] = [ExtAtlasData.SHEET, ExtAtlasData.REGIONS[n]]


## 한 장짜리 AtlasTexture (캐시)
static func texture(name: String) -> AtlasTexture:
	if not _textures.has(name):
		var t := AtlasTexture.new()
		_init_extra()
		if _extra.has(name):
			var path: String = _extra[name][0]
			if not _extra_tex.has(path):
				_extra_tex[path] = load(path)
			t.atlas = _extra_tex[path]
		else:
			t.atlas = sheet()
		t.region = region(name)
		_textures[name] = t
	return _textures[name]


## "<prefix>_f0..fN" 프레임을 모은다. 예: frame_names("knight_m_run_anim")
static func frame_names(prefix: String) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	while has("%s_f%d" % [prefix, i]):
		out.append("%s_f%d" % [prefix, i])
		i += 1
	return out


## 캐릭터용 SpriteFrames. anims = { "idle": "knight_m_idle_anim", ... }
static func sprite_frames(key: String, anims: Dictionary, fps: float = 8.0) -> SpriteFrames:
	if _frames.has(key):
		return _frames[key]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim: String in anims:
		sf.add_animation(anim)
		sf.set_animation_speed(anim, fps)
		sf.set_animation_loop(anim, true)
		for n in frame_names(anims[anim]):
			sf.add_frame(anim, texture(n))
	_frames[key] = sf
	return sf
