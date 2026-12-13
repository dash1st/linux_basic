class_name SpriteAtlas
## 0x72 시트에서 이름으로 그림을 꺼내는 도우미. 좌표는 AtlasData(자동 생성).

static var _sheet: Texture2D
static var _textures := {}
static var _frames := {}


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(AtlasData.SHEET) as Texture2D
	return _sheet


static func region(name: String) -> Rect2:
	assert(AtlasData.REGIONS.has(name), "atlas: 없는 이름 " + name)
	return Rect2(AtlasData.REGIONS[name])


static func has(name: String) -> bool:
	return AtlasData.REGIONS.has(name)


## 한 장짜리 AtlasTexture (캐시)
static func texture(name: String) -> AtlasTexture:
	if not _textures.has(name):
		var t := AtlasTexture.new()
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
