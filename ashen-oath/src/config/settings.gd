class_name Settings
## 플레이어 설정 (user://settings.cfg): 소리, 화면 흔들림, 피해 숫자. 일시정지 메뉴에서 바꾼다.
## 바꾸면 바로 적용하고 저장. 게임을 켤 때 PlatformSetup이 load_and_apply()를 부른다.

static var path := "user://settings.cfg"
static var sound := true
static var shake := true
static var numbers := true


static func load_and_apply() -> void:
	var c := ConfigFile.new()
	c.load(path)
	sound = c.get_value("settings", "sound", true)
	shake = c.get_value("settings", "shake", true)
	numbers = c.get_value("settings", "numbers", true)
	apply()


static func apply() -> void:
	Sfx.muted = not sound
	Fx.numbers = numbers


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("settings", "sound", sound)
	c.set_value("settings", "shake", shake)
	c.set_value("settings", "numbers", numbers)
	c.save(path)


## 하나 바꾸고 적용·저장. key: "sound" / "shake" / "numbers"
static func toggle(key: String) -> bool:
	match key:
		"sound": sound = not sound
		"shake": shake = not shake
		"numbers": numbers = not numbers
	apply()
	save()
	return get_value(key)


static func get_value(key: String) -> bool:
	match key:
		"sound": return sound
		"shake": return shake
		_: return numbers
