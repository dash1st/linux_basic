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
	if ProcIcons.has(name):
		return Rect2(0, 0, ProcIcons.SIZE, ProcIcons.SIZE)
	_init_extra()
	if _extra.has(name):
		return Rect2(_extra[name][1])
	assert(AtlasData.REGIONS.has(name), "atlas: 없는 이름 " + name)
	return Rect2(AtlasData.REGIONS[name])


static func has(name: String) -> bool:
	_init_extra()
	return AtlasData.REGIONS.has(name) or _extra.has(name) or ProcIcons.has(name)


## 0x72 시트 밖 그림은 모두 확장 묶음 한 장 (사제 영웅·마법 숲·Dajeki·붉은 악마 공격) — tools/sprites/pack_ext.gd
static func _init_extra() -> void:
	if not _extra.is_empty():
		return
	for n: String in ExtAtlasData.REGIONS:
		_extra[n] = [ExtAtlasData.SHEET, ExtAtlasData.REGIONS[n]]


## 한 장짜리 AtlasTexture (캐시)
static func texture(name: String) -> AtlasTexture:
	if not _textures.has(name):
		var t := AtlasTexture.new()
		_init_extra()
		if ProcIcons.has(name):
			t.atlas = ProcIcons.texture(name)  # 0.20.5: 코드로 그린 아이콘 (반지·장갑·장화 …)
		elif _extra.has(name):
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
