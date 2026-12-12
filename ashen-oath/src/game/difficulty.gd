class_name Difficulty
## 난이도 5단계 (0.20). 타이틀에서 고르고 (위·아래 / W·S / 버튼), 한 단계를 정복하면 다음 단계가 열린다.
## 악몽부터는 "정말 못 깰" 정도: 적이 훨씬 세고 빠르고 많고, 층 회복이 줄거나 없고, 그 난이도에서만 나오는 적이 섞인다
## (EnemyDef.min_difficulty, 위 난이도는 아래 난이도의 추가 적도 모두 나온다).
## 협동: 방장의 난이도를 쓴다 (직업 글자 끝에 "@단계"를 붙여 보냄, 중계 서버는 글자만 저장).
## 저장: 기록 파일 [meta] difficulty(고른 것) · diff_open(열린 가장 높은 단계), 직업별 [직업] best_diff(정복한 가장 높은 단계)

const NOVICE := 0
const OATH := 1
const NIGHTMARE := 2
const HELL := 3
const ABYSS := 4

## hp/dmg = 적 체력·공격 배율, spawn = 생성량, speed = 적 이동 속도, elite = 엘리트 간격 배율(작을수록 자주),
## heal = 층 내려갈 때 회복 배율, elite_heal = 엘리트 잡을 때 회복 배율, xp = 적 경험치 배율, ember = 잿불 보상 배율
const LEVELS := [
	{"name": "견습", "color": Color("8fd88a"), "hp": 0.7, "dmg": 0.6, "spawn": 0.85, "speed": 1.0, "elite": 1.3, "heal": 1.5, "elite_heal": 1.5, "xp": 1.0, "ember": 0.6,
		"desc": "처음 하는 사람용. 적이 약하고 회복이 넉넉하다"},
	{"name": "맹세", "color": Color("e8d9a8"), "hp": 1.0, "dmg": 1.0, "spawn": 1.0, "speed": 1.0, "elite": 1.0, "heal": 1.0, "elite_heal": 1.0, "xp": 1.0, "ember": 1.0,
		"desc": "본래 난이도"},
	{"name": "악몽", "color": Color("c48cff"), "hp": 2.2, "dmg": 2.4, "spawn": 1.6, "speed": 1.15, "elite": 0.5, "heal": 0.25, "elite_heal": 0.3, "xp": 0.65, "ember": 2.0,
		"desc": "더 많고 빠르고 세다 · 악몽의 무리 (핏빛 해골·뿔 악마·포자 버섯)"},
	{"name": "지옥", "color": Color("ff6a4a"), "hp": 2.8, "dmg": 3.1, "spawn": 1.85, "speed": 1.22, "elite": 0.4, "heal": 0.0, "elite_heal": 0.0, "xp": 0.55, "ember": 3.0,
		"desc": "층 회복 없음 · 지옥의 군세 (오우거·붉은 악귀·오크 학살자)"},
	{"name": "심연", "color": Color("6a8cff"), "hp": 3.4, "dmg": 3.8, "spawn": 2.1, "speed": 1.3, "elite": 0.3, "heal": 0.0, "elite_heal": 0.0, "xp": 0.5, "ember": 5.0,
		"desc": "엘리트가 쉴 새 없이 · 심연의 사도 (타락 천사·황금 거인·쌍검 암살자)"},
]

## 이번 판 난이도 (Main이 판 시작 때 정함). 웨이브·적 속도가 읽는다
static var active := OATH


static func count() -> int:
	return LEVELS.size()


static func info(level: int = active) -> Dictionary:
	return LEVELS[clampi(level, 0, LEVELS.size() - 1)]


static func label(level: int = active) -> String:
	return str(info(level)["name"])


## 타이틀에서 고른 난이도 (열린 것까지만)
static func selected() -> int:
	return mini(int(_cfg().get_value("meta", "difficulty", OATH)), opened())


static func select(level: int) -> bool:
	if level < 0 or level >= LEVELS.size() or level > opened():
		return false
	var cfg := _cfg()
	cfg.set_value("meta", "difficulty", level)
	cfg.save(GameState.records_path)
	return true


## 열린 가장 높은 단계. 처음엔 맹세까지, 예전에 한 번이라도 정복했으면 악몽까지
static func opened() -> int:
	var cfg := _cfg()
	var o := int(cfg.get_value("meta", "diff_open", OATH))
	if o < NIGHTMARE:
		for id in Registry.HEROES:
			if cfg.get_value(id, "cleared", false):
				return NIGHTMARE
	return o


static func open_up_to(level: int) -> void:
	var cfg := _cfg()
	cfg.set_value("meta", "diff_open", maxi(int(cfg.get_value("meta", "diff_open", OATH)), mini(level, LEVELS.size() - 1)))
	cfg.save(GameState.records_path)


## 판 시작: 이번 판 난이도를 정하고 설정 복사본에 배율을 넣는다
static func begin_run(config: GameConfig, level: int) -> void:
	active = clampi(level, 0, LEVELS.size() - 1)
	var d := info()
	config.enemy_hp_base *= d["hp"]
	config.enemy_dmg_base *= d["dmg"]
	config.spawn_rate_start *= d["spawn"]
	config.spawn_rate_end *= d["spawn"]
	config.elite_start *= d["elite"]
	config.elite_interval *= d["elite"]
	config.floor_heal *= d["heal"]
	config.elite_heal *= d["elite_heal"]
	Enemy.diff_speed = d["speed"]
	Enemy.diff_xp = d["xp"]


## 판 결과: 정복했으면 다음 단계를 열고 직업 기록에 남긴다. 새로 열렸으면 true
static func record(hero_id: String, r: Dictionary) -> bool:
	r["difficulty"] = active
	if not r.get("victory", false):
		return false
	var cfg := _cfg()
	cfg.set_value(hero_id, "best_diff", maxi(int(cfg.get_value(hero_id, "best_diff", -1)), active))
	cfg.save(GameState.records_path)
	var before := opened()
	open_up_to(active + 1)
	return opened() > before


## 직업이 정복한 가장 높은 난이도 (-1 = 없음)
static func best(hero_id: String) -> int:
	return int(_cfg().get_value(hero_id, "best_diff", -1))


## 협동: 직업 글자 끝의 "@단계"
static func from_net(s: String) -> int:
	var i := s.find("@")
	return int(s.substr(i + 1)) if i >= 0 else OATH


static func strip_net(s: String) -> String:
	var i := s.find("@")
	return s.substr(0, i) if i >= 0 else s


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(GameState.records_path)
	return c
