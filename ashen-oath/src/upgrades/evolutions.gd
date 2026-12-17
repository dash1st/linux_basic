class_name Evolutions
## 무기 진화: 최대 레벨 무기 + 짝이 되는 패시브(1단계 이상) → 레벨업·상자 카드 맨 앞에 "진화" 카드.
## 진화하면 이름이 바뀌고 피해·재사용·범위·개수가 크게 오른다 (무기마다 배율).

## 무기 id → [필요 패시브 id, 진화 이름, 설명, 피해 배율, 재사용 배율, 범위 배율, 개수 +]
const LIST := {
	"shield_bash": ["armor", "성채 방패", "피해 x2, 범위 x1.4, 더 자주", 2.0, 0.7, 1.4, 0],
	"fireball": ["focus", "태양 화구", "피해 x1.8, 폭발 x1.5, 한 발 더", 1.8, 0.7, 1.5, 1],
	"throwing_axe": ["might", "폭풍 도끼", "피해 x2, 도끼 2개 더", 2.0, 0.8, 1.3, 2],
	"holy_aura": ["regen", "빛의 성소", "피해 x2.2, 범위 x1.5", 2.2, 0.8, 1.5, 0],
	"holy_chain": ["regen", "천상의 족쇄", "피해 x2, 사슬 3개 더, 묶는 시간 x1.6, 더 자주", 2.0, 0.75, 1.6, 3],
	"lightning": ["fury", "천둥 심판", "피해 x1.8, 2번 더 떨어짐, 더 자주", 1.8, 0.6, 1.3, 2],
	"frost_orbit": ["reach", "혹한의 왕관", "피해 x1.8, 고리 2개 더, 범위 x1.4", 1.8, 1.0, 1.4, 2],
	"dagger": ["whetstone", "그림자 칼날 비", "피해 x1.8, 단검 3개 더, 훨씬 자주", 1.8, 0.6, 1.0, 3],
	"war_hammer": ["vigor", "대지의 분노", "피해 x2, 충격 x1.5", 2.0, 0.8, 1.5, 0],
	"shuriken": ["swift", "그림자 회오리", "피해 x1.8, 두 번 더 튐, 더 자주", 1.8, 0.7, 1.0, 2],
	"shadow_spikes": ["fury", "심연의 가시숲", "피해 x1.8, 가시 2개 더", 1.8, 0.8, 1.3, 2],
	"holy_lance": ["focus", "대천사의 창", "피해 x2, 창 1개 더, 더 자주", 2.0, 0.75, 1.3, 1],
	"holy_water": ["reach", "생명의 샘", "피해 x1.8, 웅덩이 x1.5", 1.8, 0.8, 1.5, 1],
	"longbow": ["swift", "바람의 장궁", "피해 x1.4, 화살 1발 더, 조금 더 자주", 1.4, 0.8, 1.0, 1],
	"snare": ["reach", "사냥꾼의 덫밭", "피해 x1.5, 덫 1개 더, 범위 x1.3", 1.5, 0.8, 1.3, 1],
	"volley": ["twin_ring", "천공의 화살비", "피해 x1.4, 범위 x1.3", 1.4, 0.8, 1.3, 0],
	"flask_bomb": ["might", "용의 숨결", "피해 x1.7, 폭발 x1.25, 플라스크 1개 더", 1.7, 0.75, 1.25, 1],
	"acid_flask": ["sage_book", "연금술사의 늪", "피해 x1.5, 장판 x1.25, 1개 더", 1.5, 0.8, 1.25, 1],
	"elixir": ["regen", "생명의 영약", "효과 x2, 범위 x1.4, 더 자주", 2.0, 0.7, 1.4, 0],
	"whirl_blade": ["swift", "폭풍 칼춤", "피해 x1.8, 범위 x1.4, 더 자주", 1.8, 0.7, 1.4, 0],
	"wind_blade": ["swift", "태풍의 낫", "피해 x1.7, 칼날 2개 더", 1.7, 0.8, 1.3, 2],
	"poison_cloud": ["sage_book", "죽음의 안개", "피해 x1.8, 연기 x1.4, 1개 더", 1.8, 0.85, 1.4, 1],
	"holy_bell": ["vigor", "천상의 종", "피해 x2, 범위 x1.4, 더 자주", 2.0, 0.7, 1.4, 0],
	"hawk": ["focus", "폭풍 매", "피해 x1.8, 매 공격 2번 더", 1.8, 0.8, 1.0, 2],
	"tesla_coil": ["armor", "뇌신의 탑", "피해 x1.8, 번개 2개 더, 범위 x1.3", 1.8, 0.8, 1.3, 2],
}


## 진화한 무기 아이콘 (0.20.2: 0x72 시트에 있었지만 안 쓰던 무기 그림). 없으면 원래 아이콘
## 0.20.5: 이름과 안 맞던 것(성채 방패=전투 도끼, 태양 화구=검, 천둥 심판=철퇴 …)은 코드로 그린 아이콘으로
const ICONS := {
	"shield_bash": "pi_shield_gold", "fireball": "pi_sun", "throwing_axe": "weapon_double_axe",
	"holy_aura": "pi_halo_gold", "lightning": "pi_bolt_storm", "frost_orbit": "pi_crown_ice",
	"dagger": "weapon_katana", "war_hammer": "weapon_hammer", "shadow_spikes": "pi_spikes_big",
	"holy_lance": "pi_lance_gold", "holy_chain": "pi_chain_gold", "longbow": "weapon_bow_2", "shuriken": "pi_shuriken_dark",
}


static func icon_for(weapon_id: String, base: String) -> String:
	return ICONS.get(weapon_id, base)


## 무기 칸에 그릴 아이콘 (진화했으면 진화 아이콘)
static func icon_of(w: Weapon) -> String:
	return icon_for(w.def.id, w.def.icon) if w.evolved else w.def.icon


## 0.22 이 무기의 진화 줄 (1차 갈래에 따라 이름·추가 perk가 다름): [패시브, 이름, 설명, 피해, 재사용, 범위, 개수 +, perk]
static func entry_for(w: Weapon) -> Array:
	var e: Array = LIST[w.def.id].duplicate()
	var v := DeepTree.evo_variant(w.def.id, w.branch)
	if v.is_empty():
		e.append("")
	else:
		e[1] = v[0]
		e[2] = "%s · %s" % [e[2], v[1]]
		e.append(v[2])
	return e


static func passive_for(weapon_id: String) -> String:
	return LIST[weapon_id][0] if LIST.has(weapon_id) else ""


## 지금 진화할 수 있는 무기 카드들
static func available(loadout: Loadout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in loadout.weapons:
		var w: Weapon = loadout.weapons[id]
		if w.evolved or not w.is_max() or not LIST.has(id):
			continue
		var e := entry_for(w)
		if loadout.passives.get(e[0], 0) >= 1:
			out.append({"kind": "evolve", "id": id, "title": e[1], "desc": "진화! " + e[2], "icon": icon_for(id, w.def.icon), "level": 0})
	return out
