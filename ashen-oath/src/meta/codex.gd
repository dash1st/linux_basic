class_name Codex
## 도감: 만난(처치한) 적·미니보스·보스, 써 본 무기·진화, 얻은 반지. 기록 파일(GameState.records_path)의 [codex].
## 판 중에는 Main이 모아 두었다가(pending) 판이 끝나거나 층을 옮길 때 한 번에 저장한다 (처치마다 파일 쓰기 방지).

const ENEMIES := [
	["goblin", "고블린"], ["skeleton", "해골 병사"], ["orc_warrior", "오크 전사"], ["orc_shaman", "오크 주술사"],
	["imp", "임프"], ["big_zombie", "거대 좀비"], ["spiderling", "새끼 거미"], ["spider_egg", "거미 알"],
	["phylactery", "성물함"], ["rot_zombie", "썩은 시체"],
	["skeleton_archer", "해골 궁수"], ["goblin_bomber", "고블린 폭탄병"], ["dark_mage", "어둠 마법사"],
	["hex_priest", "저주 사제"], ["lizard_hunter", "도마뱀 추적자"],
	["wolf", "굶주린 늑대"], ["ghost", "유령"], ["gnoll", "놀 약탈자"], ["werewolf", "늑대인간"], ["cave_bear", "동굴 곰"],
	["mud_blob", "진흙 덩어리"], ["swamp_slime", "늪 슬라임"], ["giant_slug", "거대 민달팽이"], ["frost_wight", "서리 망자"], ["mimic", "미믹"],
	["blood_skeleton", "핏빛 해골"], ["chort", "뿔 악마"], ["spore_shroom", "포자 버섯"], ["ogre", "오우거"], ["red_fiend", "붉은 악귀"], ["orc_brute", "오크 학살자"], ["fallen_angel", "타락 천사"], ["gold_golem", "황금 거인"], ["twin_blade", "쌍검 암살자"],
	["shroom_small", "꼬마 버섯"], ["shroom_normal", "버섯"], ["shroom_large", "큰 버섯"], ["tiny_slug", "새끼 민달팽이"], ["gnoll_brute", "놀 무사"], ["gnoll_scout", "놀 척후병"], ["gnoll_shaman", "놀 주술사"], ["gnoll_overseer", "놀 감독관"], ["forest_ent", "고목 정령"], ["forest_centaur", "켄타우로스 궁수"], ["dark_cleric", "타락한 사제"], ["pumpkin_dude", "호박 머리"],
]
const MINIBOSSES := [["goblin_chief", "고블린 족장"], ["shadow_assassin", "그림자 암살자"], ["flame_spirit", "불꽃 정령"]]
const BOSSES := [["spider_queen", "거미 여왕"], ["stone_golem", "석상 골렘"], ["lich", "리치"],
	["fallen_knight", "타락한 기사"], ["plague_giant", "역병 거인"], ["ashen_lord", "잿빛 군주"],
	["arbiter", "균형의 심판자"]]


## 저장된 값 (처치 수 또는 1 = 발견)
static func count(key: String) -> int:
	var c := ConfigFile.new()
	c.load(GameState.records_path)
	return c.get_value("codex", key, 0)


## pending: { 키: 더할 수 } 를 한 번에 저장
static func flush(pending: Dictionary) -> void:
	if pending.is_empty():
		return
	var c := ConfigFile.new()
	c.load(GameState.records_path)
	for k: String in pending:
		c.set_value("codex", k, int(c.get_value("codex", k, 0)) + int(pending[k]))
	c.save(GameState.records_path)
	pending.clear()


## 발견한 항목 수 / 전체
## 도감에 세는 무기: 직업 무기만 (0.20.20 성직자에서 빠진 성스러운 오라처럼 얻을 수 없는 무기를 세면 100%를 못 채웠다 — 점검 3번)
static func weapon_ids() -> Array:
	var out := []
	for hero: String in WeaponTree.HERO_WEAPONS:
		for id: String in WeaponTree.HERO_WEAPONS[hero]:
			if Evolutions.LIST.has(id) and not out.has(id):
				out.append(id)
	return out


static func progress() -> Vector2i:
	var total := ENEMIES.size() + MINIBOSSES.size() + BOSSES.size() + weapon_ids().size() * 2 + Rings.LIST.size()
	var found := 0
	for e: Array in ENEMIES + MINIBOSSES + BOSSES:
		if count("enemy_" + e[0]) > 0:
			found += 1
	for id: String in weapon_ids():
		if count("weapon_" + id) > 0:
			found += 1
		if count("evo_" + id) > 0:
			found += 1
	for r: Array in Rings.LIST:
		if count("ring_" + r[0]) > 0:
			found += 1
	return Vector2i(found, total)
