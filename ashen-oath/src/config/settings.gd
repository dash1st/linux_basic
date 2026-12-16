class_name Settings
## 플레이어 설정 (user://settings.cfg): 소리, 음악·효과음 크기(0.21.1), 화면 흔들림, 피해 숫자. 일시정지 메뉴에서 바꾼다.
## 바꾸면 바로 적용하고 저장. 게임을 켤 때 PlatformSetup이 load_and_apply()를 부른다.

static var path := "user://settings.cfg"
static var sound := true
static var shake := true
static var numbers := true
## 0.21.1 음악·효과음 크기: 0~STEPS 단계 (0 = 끔, STEPS = 100%). 누를 때마다 한 단계씩 줄고 0 다음은 100%
const STEPS := 4
static var music := STEPS
static var sfx := STEPS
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
	music = clampi(int(c.get_value("settings", "music", STEPS)), 0, STEPS)
	sfx = clampi(int(c.get_value("settings", "sfx", STEPS)), 0, STEPS)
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
	c.set_value("settings", "music", music)
	c.set_value("settings", "sfx", sfx)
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


## 크기 단계 → 더할 dB (0단계 = -80 = 안 들림)
static func level_db(step: int) -> float:
	return -80.0 if step <= 0 else linear_to_db(float(step) / STEPS)


## 음악·효과음 크기 한 단계 바꾸기 (100 → 75 → 50 → 25 → 끔 → 100). 바뀐 단계를 돌려준다
static func cycle(key: String) -> int:
	if key == "music":
		music = STEPS if music <= 0 else music - 1
	else:
		sfx = STEPS if sfx <= 0 else sfx - 1
	apply()
	save()
	return music if key == "music" else sfx


## 버튼 글: "100%" / "끔"
static func level_text(step: int) -> String:
	return "끔" if step <= 0 else "%d%%" % (100 * step / STEPS)


static func get_value(key: String) -> bool:
	match key:
		"sound": return sound
		"shake": return shake
		"low": return low
		_: return numbers
