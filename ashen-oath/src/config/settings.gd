class_name Settings
## 플레이어 설정 (user://settings.cfg): 소리, 화면 흔들림, 피해 숫자. 일시정지 메뉴에서 바꾼다.
## 바꾸면 바로 적용하고 저장. 게임을 켤 때 PlatformSetup이 load_and_apply()를 부른다.

static var path := "user://settings.cfg"
static var sound := true
static var shake := true
static var numbers := true
## 저사양 모드 (0.20.4, Perf): 빛·연출을 줄이고 적 상한을 낮춘다
static var low := false
## 저사양 모드를 사람이 직접 바꿨거나 자동으로 켰음 (그 뒤로는 자동 감지 안 함)
static var low_decided := false


static func load_and_apply() -> void:
	var c := ConfigFile.new()
	c.load(path)
	sound = c.get_value("settings", "sound", true)
	shake = c.get_value("settings", "shake", true)
	numbers = c.get_value("settings", "numbers", true)
	low = c.get_value("settings", "low", false)
	low_decided = c.get_value("settings", "low_decided", false)
	apply()


static func apply() -> void:
	Sfx.muted = not sound
	Fx.numbers = numbers
	Fx.low = low
	if Perf.inst != null and is_instance_valid(Perf.inst):
		Perf.inst.apply_all()


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("settings", "sound", sound)
	c.set_value("settings", "shake", shake)
	c.set_value("settings", "numbers", numbers)
	c.set_value("settings", "low", low)
	c.set_value("settings", "low_decided", low_decided)
	c.save(path)


## 하나 바꾸고 적용·저장. key: "sound" / "shake" / "numbers" / "low"
static func toggle(key: String) -> bool:
	match key:
		"sound": sound = not sound
		"shake": shake = not shake
		"numbers": numbers = not numbers
		"low":
			low = not low
			low_decided = true
	apply()
	save()
	return get_value(key)


static func get_value(key: String) -> bool:
	match key:
		"sound": return sound
		"shake": return shake
		"low": return low
		_: return numbers
