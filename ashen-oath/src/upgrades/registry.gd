class_name Registry
## 데이터 목록. 내보내기(export)에서도 확실히 포함되도록 preload로 나열한다.

## 직업은 경로로 둔다 (preload하면 직업 → 스킬 스크립트 → Player → Registry 순환 참조가 생김)
const HEROES := {
	"knight": "res://assets/data/heroes/knight.tres",
	"elementalist": "res://assets/data/heroes/elementalist.tres",
	"shadow": "res://assets/data/heroes/shadow.tres",
	"cleric": "res://assets/data/heroes/cleric.tres",
	"ranger": "res://assets/data/heroes/ranger.tres",
	"alchemist": "res://assets/data/heroes/alchemist.tres",
}


static func hero(id: String) -> HeroDef:
	return load(HEROES.get(id, HEROES["knight"])) as HeroDef

const WEAPONS := {
	"shield_bash": preload("res://assets/data/weapons/shield_bash.tres"),
	"fireball": preload("res://assets/data/weapons/fireball.tres"),
	"throwing_axe": preload("res://assets/data/weapons/throwing_axe.tres"),
	"holy_aura": preload("res://assets/data/weapons/holy_aura.tres"),
	"lightning": preload("res://assets/data/weapons/lightning.tres"),
	"frost_orbit": preload("res://assets/data/weapons/frost_orbit.tres"),
	"dagger": preload("res://assets/data/weapons/dagger.tres"),
	"war_hammer": preload("res://assets/data/weapons/war_hammer.tres"),
	"shuriken": preload("res://assets/data/weapons/shuriken.tres"),
	"shadow_spikes": preload("res://assets/data/weapons/shadow_spikes.tres"),
	"holy_lance": preload("res://assets/data/weapons/holy_lance.tres"),
	"holy_chain": preload("res://assets/data/weapons/holy_chain.tres"),
	"holy_water": preload("res://assets/data/weapons/holy_water.tres"),
	"longbow": preload("res://assets/data/weapons/longbow.tres"),
	"snare": preload("res://assets/data/weapons/snare.tres"),
	"volley": preload("res://assets/data/weapons/volley.tres"),
	"flask_bomb": preload("res://assets/data/weapons/flask_bomb.tres"),
	"acid_flask": preload("res://assets/data/weapons/acid_flask.tres"),
	"elixir": preload("res://assets/data/weapons/elixir.tres"),
	# 0.21.2 직업마다 4번째 무기
	"whirl_blade": preload("res://assets/data/weapons/whirl_blade.tres"),
	"wind_blade": preload("res://assets/data/weapons/wind_blade.tres"),
	"poison_cloud": preload("res://assets/data/weapons/poison_cloud.tres"),
	"holy_bell": preload("res://assets/data/weapons/holy_bell.tres"),
	"hawk": preload("res://assets/data/weapons/hawk.tres"),
	"tesla_coil": preload("res://assets/data/weapons/tesla_coil.tres"),
}

const WEAPON_SCRIPTS := {
	"shield_bash": preload("res://src/weapons/shield_bash.gd"),
	"fireball": preload("res://src/weapons/fireball_weapon.gd"),
	"throwing_axe": preload("res://src/weapons/throwing_axe.gd"),
	"holy_aura": preload("res://src/weapons/holy_aura.gd"),
	"lightning": preload("res://src/weapons/lightning_weapon.gd"),
	"frost_orbit": preload("res://src/weapons/frost_orbit.gd"),
	"dagger": preload("res://src/weapons/dagger_weapon.gd"),
	"war_hammer": preload("res://src/weapons/war_hammer.gd"),
	"shuriken": preload("res://src/weapons/shuriken.gd"),
	"shadow_spikes": preload("res://src/weapons/shadow_spikes.gd"),
	"holy_lance": preload("res://src/weapons/holy_lance.gd"),
	"holy_chain": preload("res://src/weapons/holy_chain.gd"),
	"holy_water": preload("res://src/weapons/holy_water.gd"),
	"longbow": preload("res://src/weapons/longbow.gd"),
	"snare": preload("res://src/weapons/snare_trap.gd"),
	"volley": preload("res://src/weapons/arrow_volley.gd"),
	"flask_bomb": preload("res://src/weapons/flask_bomb.gd"),
	"acid_flask": preload("res://src/weapons/acid_flask.gd"),
	"elixir": preload("res://src/weapons/elixir.gd"),
	"whirl_blade": preload("res://src/weapons/whirl_blade.gd"),
	"wind_blade": preload("res://src/weapons/wind_blade.gd"),
	"poison_cloud": preload("res://src/weapons/poison_cloud.gd"),
	"holy_bell": preload("res://src/weapons/holy_bell.gd"),
	"hawk": preload("res://src/weapons/hawk.gd"),
	"tesla_coil": preload("res://src/weapons/tesla_coil.gd"),
}

const PASSIVES := {
	"might": preload("res://assets/data/passives/might.tres"),
	"focus": preload("res://assets/data/passives/focus.tres"),
	"reach": preload("res://assets/data/passives/reach.tres"),
	"swift": preload("res://assets/data/passives/swift.tres"),
	"vigor": preload("res://assets/data/passives/vigor.tres"),
	"magnet": preload("res://assets/data/passives/magnet.tres"),
	"armor": preload("res://assets/data/passives/armor.tres"),
	"fury": preload("res://assets/data/passives/fury.tres"),
	"regen": preload("res://assets/data/passives/regen.tres"),
	"whetstone": preload("res://assets/data/passives/whetstone.tres"),
	"twin_ring": preload("res://assets/data/passives/twin_ring.tres"),
	"sage_book": preload("res://assets/data/passives/sage_book.tres"),
	"parry_charm": preload("res://assets/data/passives/parry_charm.tres"),
}
