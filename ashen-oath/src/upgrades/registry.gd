class_name Registry
## 데이터 목록. 내보내기(export)에서도 확실히 포함되도록 preload로 나열한다.

const WEAPONS := {
	"shield_bash": preload("res://assets/data/weapons/shield_bash.tres"),
	"fireball": preload("res://assets/data/weapons/fireball.tres"),
}

const WEAPON_SCRIPTS := {
	"shield_bash": preload("res://src/weapons/shield_bash.gd"),
	"fireball": preload("res://src/weapons/fireball_weapon.gd"),
}

const PASSIVES := {
	"might": preload("res://assets/data/passives/might.tres"),
	"focus": preload("res://assets/data/passives/focus.tres"),
	"reach": preload("res://assets/data/passives/reach.tres"),
	"swift": preload("res://assets/data/passives/swift.tres"),
	"vigor": preload("res://assets/data/passives/vigor.tres"),
	"magnet": preload("res://assets/data/passives/magnet.tres"),
}
