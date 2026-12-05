class_name Registry
## 데이터 목록. 내보내기(export)에서도 확실히 포함되도록 preload로 나열한다.

const WEAPONS := {
	"shield_bash": preload("res://assets/data/weapons/shield_bash.tres"),
	"fireball": preload("res://assets/data/weapons/fireball.tres"),
	"throwing_axe": preload("res://assets/data/weapons/throwing_axe.tres"),
	"holy_aura": preload("res://assets/data/weapons/holy_aura.tres"),
}

const WEAPON_SCRIPTS := {
	"shield_bash": preload("res://src/weapons/shield_bash.gd"),
	"fireball": preload("res://src/weapons/fireball_weapon.gd"),
	"throwing_axe": preload("res://src/weapons/throwing_axe.gd"),
	"holy_aura": preload("res://src/weapons/holy_aura.gd"),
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
}
