class_name Meta
## 메타 진행: 판이 끝나면 "잿불"을 얻고, 타이틀의 "맹세의 화로"에서 영구 강화를 산다.
## 저장: GameState.records_path의 [meta] 칸 (기록과 같은 파일, 테스트는 다른 파일).

## [id, 이름, 설명(%s = 한 단계 값), 한 단계 값, 최대 단계, 기본 가격]  가격 = 기본 * (지금 단계 + 1)
const UPGRADES := [
	["vigor", "단련된 몸", "최대 체력 +%s", 8.0, 5, 40],
	["might", "날 선 맹세", "피해 +%s%%", 6.0, 5, 50],
	["swift", "가벼운 발", "이동 속도 +%s%%", 4.0, 3, 40],
	["magnet", "잿불 끌개", "보석 흡수 범위 +%s%%", 15.0, 3, 30],
	["wisdom", "옛 지혜", "경험치 +%s%%", 8.0, 3, 50],
	["reroll", "다시 뽑기", "레벨업 카드 다시 뽑기 +%s회", 1.0, 3, 60],
	["gift", "맹세의 선물", "시작할 때 카드 %s장", 1.0, 1, 120],
	["undying", "불굴", "판마다 한 번 쓰러져도 일어남 (체력 50%%)", 1.0, 1, 250],
]


## 잿불로 여는 직업: id → 가격
const HERO_UNLOCKS := {"shadow": 300, "ranger": 250, "alchemist": 350}


static func hero_unlocked(id: String) -> bool:
	return not HERO_UNLOCKS.has(id) or _cfg().get_value("meta", "hero_" + id, false)


static func unlock_hero(id: String) -> bool:
	if hero_unlocked(id) or embers() < HERO_UNLOCKS[id]:
		return false
	var cfg := _cfg()
	cfg.set_value("meta", "embers", embers() - HERO_UNLOCKS[id])
	cfg.set_value("meta", "hero_" + id, true)
	cfg.save(GameState.records_path)
	return true


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(GameState.records_path)
	return c


static func embers() -> int:
	return _cfg().get_value("meta", "embers", 0)


static func level(id: String) -> int:
	return _cfg().get_value("meta", id, 0)


static func info(id: String) -> Array:
	for u: Array in UPGRADES:
		if u[0] == id:
			return u
	return []


## 다음 단계 가격 (최대면 -1)
static func cost(id: String) -> int:
	var u := info(id)
	var lv := level(id)
	if u.is_empty() or lv >= u[4]:
		return -1
	return u[5] * (lv + 1)


static func describe(id: String) -> String:
	var u := info(id)
	var v: float = u[3]
	var s := str(int(v)) if is_equal_approx(v, roundf(v)) else str(v)
	return (u[2] as String) % s if (u[2] as String).contains("%s") else (u[2] as String).replace("%%", "%")


static func buy(id: String) -> bool:
	var c := cost(id)
	if c < 0 or embers() < c:
		return false
	var cfg := _cfg()
	cfg.set_value("meta", "embers", embers() - c)
	cfg.set_value("meta", id, level(id) + 1)
	cfg.save(GameState.records_path)
	return true


## 잿불 쓰기 (떠돌이 상인). 모자라면 false
static func spend(n: int) -> bool:
	if n < 0 or embers() < n:
		return false
	add_embers(-n)
	return true


static func add_embers(n: int) -> void:
	var cfg := _cfg()
	cfg.set_value("meta", "embers", embers() + n)
	cfg.save(GameState.records_path)


## 판 결과(Main._result)로 얻는 잿불
static func reward(r: Dictionary) -> int:
	var n := int(r.get("floor", 1)) * 15
	n += int(r.get("kills", 0)) / 25
	n += int(r.get("elites", 0)) * 5
	n += int(r.get("bosses", 0)) * 30
	n += int(r.get("parries", 0)) / 5
	if r.get("victory", false):
		n += 60
	return n


## 강화를 능력치에 적용 (판 시작 때 Main이 부름)
static func apply_to(stats: PlayerStats) -> void:
	stats.max_hp_bonus += 8.0 * level("vigor")
	stats.damage_mult += 0.06 * level("might")
	stats.move_mult += 0.04 * level("swift")
	stats.pickup_mult += 0.15 * level("magnet")
	stats.xp_mult += 0.08 * level("wisdom")


## 판 도중 정산 (0.19 피드백: 상점에서 쓸 잿불이 판이 끝나야만 들어와 아무것도 못 샀음).
## 층을 내려갈 때·상점을 열 때 지금까지의 판 보상(층·처치·엘리트·보스·패링·콤보·서약) 중 아직 안 받은 만큼을 준다.
## 판 끝 정산(_finish)은 embers_gained를 빼고 주므로 두 번 받지 않는다.
## grant=false: 판 도중 들어와 여러 층을 건너뛴 사람 — 건너뛴 층 보상은 주지 않고 기준만 맞춤
static func settle(main: Main, grant: bool = true) -> int:
	var r: Dictionary = main._result(false)
	var total := int(reward(r) * main.rings.ember_mult()) + main.combo_embers + main.oath.embers
	var now := maxi(0, total - main.embers_gained)
	main.embers_gained = maxi(main.embers_gained, total)
	if now <= 0 or not grant:
		return 0
	add_embers(now)
	Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 30), "잿불 +%d" % now, Color("ffb36b"), 10)
	return now
