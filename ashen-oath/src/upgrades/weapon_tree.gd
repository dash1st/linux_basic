class_name WeaponTree
## 직업 전용 무기와 무기 테크 트리.
## - 직업마다 무기 3개 (시작 무기 + 카드로 얻는 2개). 레벨업 카드엔 내 직업 무기만 나온다.
## - 무기가 BRANCH_LEVEL이 될 때 두 갈래 중 하나를 고른다 → 배율 + 특수 효과(무기 코드가 Weapon.has()로 읽음).
## - 최대 레벨 + 짝 패시브 → 진화 (Evolutions).

const BRANCH_LEVEL := 3

## 직업 → 무기 id (첫 번째 = 시작 무기)
const HERO_WEAPONS := {
	"knight": ["shield_bash", "throwing_axe", "war_hammer"],
	"elementalist": ["fireball", "lightning", "frost_orbit"],
	"shadow": ["dagger", "shuriken", "shadow_spikes"],
	"cleric": ["holy_aura", "holy_lance", "holy_water"],
}

## 무기 id → [[갈래 이름, 설명, 피해 배율, 재사용 배율, 범위 배율, 개수 +, 특수], [두 번째 갈래]]
const LIST := {
	"shield_bash": [
		["가시 방패", "맞은 적 0.6초 기절, 피해 x1.2", 1.2, 1.0, 1.0, 0, "stun"],
		["성벽 방패", "앞뒤 모두 밀침, 범위 x1.3", 1.0, 1.0, 1.3, 0, "full"],
	],
	"throwing_axe": [
		["부메랑", "도끼가 돌아오며 한 번 더 벤다", 1.0, 1.0, 1.0, 0, "return"],
		["대도끼", "피해 x1.8, 도끼 크기 x1.4, 조금 느림 · 패링 성공 시 즉시 투척", 1.8, 1.15, 1.4, 0, "parry_fire"],
	],
	"war_hammer": [
		["지진", "0.35초 뒤 더 넓은 여진 (피해 절반)", 1.0, 1.0, 1.0, 0, "aftershock"],
		["파쇄", "피해 x1.4, 맞은 적 3초간 약점 노출(받는 피해 +25%)", 1.4, 1.0, 1.0, 0, "shatter"],
	],
	"fireball": [
		["화염 장판", "터진 자리에 2초 불길", 1.0, 1.0, 1.0, 0, "pool"],
		["연발", "화염구 +2, 피해 x0.75 · 스킬 쓰면 즉시 발사", 0.75, 1.0, 1.0, 2, "skill_fire"],
	],
	"lightning": [
		["연쇄 번개", "맞은 적에서 가까운 적 2명에게 튐", 1.0, 1.0, 1.0, 0, "chain"],
		["낙뢰 폭풍", "재사용 x0.6, 범위 x1.2 · 패링 성공 시 즉시 낙뢰", 1.0, 0.6, 1.2, 0, "parry_fire"],
	],
	"frost_orbit": [
		["얼음 감옥", "닿은 적 25% 확률로 0.8초 얼림(기절)", 1.0, 1.0, 1.0, 0, "freeze"],
		["눈보라", "고리 +1, 반경 x1.35 · 스킬 쓰면 얼음 파편 폭발", 1.0, 1.0, 1.35, 1, "skill_fire"],
	],
	"dagger": [
		["관통 단검", "단검이 적 3명을 꿰뚫음", 1.0, 1.0, 1.0, 0, "pierce"],
		["연투", "단검 +2, 재사용 x0.8 · 패링 성공 시 즉시 투척", 1.0, 0.8, 1.0, 2, "parry_fire"],
	],
	"shuriken": [
		["칼날 폭풍", "더 자주, 한 번 더 튐 · 스킬 쓰면 즉시 투척", 1.0, 0.7, 1.0, 1, "skill_fire"],
		["그림자 표식", "맞은 적 3초간 약점 노출(받는 피해 +25%)", 1.0, 1.0, 1.0, 0, "mark"],
	],
	"shadow_spikes": [
		["가시밭", "가시 +1, 범위 x1.5 · 패링 성공 시 즉시 솟음", 1.0, 1.0, 1.5, 1, "parry_fire"],
		["피의 가시", "가시에 맞은 적마다 체력 0.6 회복 (한 번에 최대 4)", 1.0, 1.0, 1.0, 0, "leech"],
	],
	"holy_aura": [
		["축복의 오라", "고동마다 나와 오라 안 동료 체력 1.5 회복", 1.0, 1.0, 1.0, 0, "bless"],
		["응징의 오라", "피해 x1.6 · 패링 성공 시 즉시 고동", 1.6, 1.0, 1.0, 0, "parry_fire"],
	],
	"holy_lance": [
		["심판의 창", "피해 x1.7, 굵기 x1.3 · 스킬 쓰면 즉시 창", 1.7, 1.0, 1.3, 0, "skill_fire"],
		["빛의 부채", "창 +2 (부채꼴) · 패링 성공 시 즉시 창", 1.0, 1.0, 1.0, 2, "parry_fire"],
	],
	"holy_water": [
		["성역", "웅덩이 범위 x1.4, 안에 있으면 회복 두 배", 1.0, 1.0, 1.4, 0, "sanctuary"],
		["정화의 불", "피해 x1.7 · 스킬 쓰면 즉시 웅덩이", 1.7, 1.0, 1.0, 0, "skill_fire"],
	],
}


## 이 직업이 카드로 얻을 수 있는 무기 (모르는 직업이면 전부)
static func pool(hero_id: String) -> Array:
	return HERO_WEAPONS.get(hero_id, Registry.WEAPONS.keys())


## 이 무기를 쓰는 직업 (없으면 "")
static func owner(weapon_id: String) -> String:
	for h in HERO_WEAPONS:
		if weapon_id in HERO_WEAPONS[h]:
			return h
	return ""
