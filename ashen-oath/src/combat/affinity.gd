class_name Affinity
## 상성: 적 종족 4가지 × 직업 공격 계열 4가지.
## 계열마다 강한 종족 하나(x1.5)·약한 종족 하나(x0.6) — 한 직업으로는 못 덮는 종족이 꼭 생기고,
## 다른 직업과 함께하면 서로의 약점을 메운다.
##   물리(방패기사)    : 야수에 강함, 갑옷에 약함
##   마법(원소술사)    : 갑옷에 강함, 악마에 약함
##   그림자(그림자 사냥꾼): 악마에 강함, 언데드에 약함
##   신성(성직자)      : 언데드에 강함, 야수에 약함

const STRONG := 1.5
const WEAK := 0.6

const RACE_NAMES := {"beast": "야수", "armored": "갑옷", "undead": "언데드", "demon": "악마"}
const RACE_COLORS := {"beast": Color("c8a060"), "armored": Color("a8b4c8"), "undead": Color("9dd08a"), "demon": Color("e06a6a")}
const TYPE_NAMES := {"physical": "물리", "magic": "마법", "shadow": "그림자", "holy": "신성"}
## 계열 → [강한 종족, 약한 종족]
const TYPES := {
	"physical": ["beast", "armored"],
	"magic": ["armored", "demon"],
	"shadow": ["demon", "undead"],
	"holy": ["undead", "beast"],
}
const HERO_TYPE := {"knight": "physical", "elementalist": "magic", "shadow": "shadow", "cleric": "holy", "ranger": "physical", "alchemist": "magic"}
## 적 id → 종족
const RACE := {
	"goblin": "beast", "goblin_bomber": "beast", "lizard_hunter": "beast", "skeleton_archer": "undead",
	"dark_mage": "demon", "hex_priest": "demon", "spiderling": "beast", "spider_egg": "beast", "goblin_chief": "beast", "spider_queen": "beast",
	"orc_warrior": "armored", "stone_golem": "armored", "fallen_knight": "armored",
	"skeleton": "undead", "big_zombie": "undead", "rot_zombie": "undead", "phylactery": "undead", "lich": "undead",
	"plague_giant": "undead",
	"wolf": "beast", "gnoll": "beast", "werewolf": "beast", "cave_bear": "beast", "ghost": "undead",
	"mud_blob": "beast", "swamp_slime": "beast", "giant_slug": "beast", "frost_wight": "undead", "mimic": "armored",
	"blood_skeleton": "undead", "chort": "demon", "spore_shroom": "beast", "ogre": "beast", "red_fiend": "demon", "orc_brute": "armored",
	"fallen_angel": "demon", "gold_golem": "armored", "twin_blade": "armored",
	"shroom_small": "beast", "shroom_normal": "beast", "shroom_large": "beast", "tiny_slug": "beast", "gnoll_brute": "beast", "gnoll_scout": "beast", "gnoll_shaman": "beast", "gnoll_overseer": "beast", "forest_ent": "beast", "forest_centaur": "beast", "dark_cleric": "undead", "pumpkin_dude": "demon",
	"arbiter": "none",
	"orc_shaman": "demon", "imp": "demon", "shadow_assassin": "demon", "flame_spirit": "demon", "ashen_lord": "demon",
}


## 꺼 두면 상성 배율 없음 (예전 수치로 기능만 보는 테스트용)
static var enabled := true
## 0.18 상성 완충: 패링 성공 뒤 이 시각(ms)까지 내 공격의 상성 불리(x0.6)를 무시 (최소 x1.0)
static var break_until := 0


## 패링 성공 (ParryFeedback): 상성 돌파 시작
static func on_parry(seconds: float) -> void:
	break_until = Time.get_ticks_msec() + int(seconds * 1000.0)


static func breaking() -> bool:
	return Time.get_ticks_msec() < break_until


## 테스트: 0.16 이전 난이도(적 기본 배율 1, 층 배율 0.5/0.2) + 상성 끔
static var _held_cfg: Resource


static func neutral_for_tests() -> void:
	var c: GameConfig = load("res://assets/data/game_config.tres")
	_held_cfg = c  # 잡아 두지 않으면 캐시에서 풀려 Main이 원래 값을 다시 읽는다
	c.enemy_hp_base = 1.0
	c.enemy_dmg_base = 1.0
	c.floor_hp_scale = 0.5
	c.floor_dmg_scale = 0.2
	enabled = false


static func race_of(enemy_id: String) -> String:
	return RACE.get(enemy_id, "beast")


static func type_of(hero_id: String) -> String:
	return HERO_TYPE.get(hero_id, "physical")


## 이 직업이 이 적을 때릴 때 배율
static func mult(hero_id: String, enemy_id: String) -> float:
	return mult_race(hero_id, race_of(enemy_id))


static func mult_race(hero_id: String, r: String) -> float:
	if not enabled:
		return 1.0
	var t: Array = TYPES.get(type_of(hero_id), ["", ""])
	if r == "" or r == "none":
		return 1.0
	if r == t[0]:
		return STRONG
	if r == t[1]:
		return 1.0 if Time.get_ticks_msec() < break_until else WEAK
	return 1.0


## "물리 · 야수에 강함 · 갑옷에 약함"
static func hero_line(hero_id: String) -> String:
	var ty := type_of(hero_id)
	var t: Array = TYPES[ty]
	return "%s · %s↑ %s↓" % [TYPE_NAMES[ty], RACE_NAMES[t[0]], RACE_NAMES[t[1]]]


## 이 종족에 강한 계열·약한 계열 이름 ("마법에 약함 · 물리에 강함")
static func race_line(enemy_id: String) -> String:
	var r := race_of(enemy_id)
	if not RACE_NAMES.has(r):
		return "모습이 바뀐다 — 모습마다 안 통하는 힘이 있다"
	var weak_to := ""
	var resists := ""
	for ty in TYPES:
		if TYPES[ty][0] == r:
			weak_to = TYPE_NAMES[ty]
		elif TYPES[ty][1] == r:
			resists = TYPE_NAMES[ty]
	return "%s — %s에 약함, %s에 강함" % [RACE_NAMES[r], weak_to, resists]
