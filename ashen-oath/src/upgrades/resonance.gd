class_name Resonance
## 0.22 직업 공명: 같은 직업 무기 둘 이상이 맞는 갈래(Lv3 1차 갈래)를 고르면 모든 무기에 보너스.
## need = {무기 id: [맞는 1차 갈래 번호들]} — 이 중 2개 이상 맞으면 켜진다. 효과 처리는 DeepPerks.

const NEED_COUNT := 2

## 직업 → [공명 {name, desc, need, effect} × 2]
const LIST := {
	"knight": [
		{name = "철벽의 맹세", desc = "기절·둔화한 적에게 모든 무기 피해 +30%",
			need = {"shield_bash": [0], "war_hammer": [0], "whirl_blade": [1]}, effect = "cc30"},
		{name = "분노의 맹세", desc = "적을 쓰러뜨리면 3초 동안 모든 무기 피해 +15%",
			need = {"throwing_axe": [1], "war_hammer": [1], "whirl_blade": [0]}, effect = "rage"},
	],
	"elementalist": [
		{name = "불꽃 번개", desc = "불타는 적을 때리면 20% 확률로 폭발",
			need = {"fireball": [0, 1], "lightning": [0, 1]}, effect = "ignite_boom"},
		{name = "얼음 바람", desc = "둔화·기절한 적을 쓰러뜨리면 얼음 파편이 터져 둘레를 둔화",
			need = {"frost_orbit": [0, 1], "wind_blade": [0, 1]}, effect = "ice_shatter"},
	],
	"shadow": [
		{name = "그림자 암살", desc = "체력 30% 밑의 적에게 모든 무기 피해 +40%",
			need = {"dagger": [1], "shuriken": [1], "poison_cloud": [0]}, effect = "finisher"},
		{name = "맹독의 그림자", desc = "독·출혈·화상 중인 적에게 치명타 확률 +20%",
			need = {"dagger": [0], "shuriken": [0], "shadow_spikes": [0], "poison_cloud": [1]}, effect = "toxic_crit"},
	],
	"cleric": [
		{name = "심판의 빛", desc = "약점 노출된 적을 쓰러뜨리면 빛이 터져 둘레에 피해",
			need = {"holy_chain": [1], "holy_lance": [0, 1], "holy_water": [1]}, effect = "judge"},
		{name = "넘치는 은총", desc = "체력이 가득 찬 동안 모든 무기 피해 +20%",
			need = {"holy_chain": [0], "holy_water": [0], "holy_bell": [0, 1]}, effect = "overflow"},
	],
	"ranger": [
		{name = "명사수", desc = "멀리(120 넘게) 있는 적에게 모든 무기 피해 +30%",
			need = {"longbow": [0, 1], "volley": [0, 1]}, effect = "far"},
		{name = "사냥의 표식", desc = "약점 노출된 적을 때리면 20% 확률로 매가 덮쳐 추가 피해",
			need = {"snare": [0, 1], "hawk": [0, 1]}, effect = "hunt"},
	],
	"alchemist": [
		{name = "연쇄 반응", desc = "적을 쓰러뜨리면 15% 확률로 폭발",
			need = {"flask_bomb": [0, 1], "elixir": [1], "tesla_coil": [0]}, effect = "chain_react"},
		{name = "산성 촉매", desc = "독·출혈·둔화 중인 적에게 모든 무기 피해 +35%",
			need = {"acid_flask": [0, 1], "tesla_coil": [1], "elixir": [0]}, effect = "catalyst"},
	],
}


static func for_hero(hero_id: String) -> Array:
	return LIST.get(hero_id, [])


## 이 공명에서 맞춘 무기 수
static func matched(r: Dictionary, weapons: Dictionary) -> int:
	var n := 0
	for id: String in r.need:
		if weapons.has(id) and (weapons[id] as Weapon).branch in r.need[id]:
			n += 1
	return n


## 켜진 공명들
static func active(hero_id: String, weapons: Dictionary) -> Array:
	var out := []
	for r: Dictionary in for_hero(hero_id):
		if matched(r, weapons) >= NEED_COUNT:
			out.append(r)
	return out


## 공명 조건을 사람이 읽을 글로 ("회전 베기·칼바람" …)
static func need_text(r: Dictionary) -> String:
	var parts := []
	for id: String in r.need:
		var nm: String = Registry.WEAPONS[id].display_name
		var bs: Array = r.need[id]
		if bs.size() >= 2:
			parts.append(nm)
		else:
			parts.append("%s·%s" % [nm, WeaponTree.LIST[id][bs[0]][0]])
	return " / ".join(parts)
