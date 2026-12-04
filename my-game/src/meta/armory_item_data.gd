class_name ArmoryItemData
extends Resource
## One entry of the armory (the permanent shop between runs): a levelled upgrade
## (start wall HP, start TP, base power, gold gain) or a one-time unlock of a
## sub-weapon, active skill or passive. The number of levels is the number of
## costs; an unlock has exactly one cost. MetaProgress holds the bought levels.
## Implements: design/combat-v2.md §7, story-016-gold-armory.

## What buying a level does.
enum Kind {
	WALL_HP, ## +amount wall max HP at the start of every run, per level.
	START_TP, ## +amount tech points at the start of every run, per level.
	BASE_POWER, ## +amount (fraction) of the cannon's base damage, per level.
	GOLD_GAIN, ## +amount (fraction) gold earned, per level.
	UNLOCK, ## Unlocks the sub-weapon / active / passive whose id is unlock_id.
	HIRE, ## Hires the hero whose id is unlock_id at full energy; bought again after it dies (story-027).
}

## Save key of this item (unique among the armory items).
@export var id: StringName = &""
## Name on the armory row (short English; story 017 switches to Korean).
@export var display_name: String = ""
## One-line effect text on the armory row.
@export var description: String = ""
## 16x16 pixel icon.
@export var icon: Texture2D
## Effect of a level.
@export var kind: Kind = Kind.WALL_HP
## Effect per level (HP, TP or a fraction, see Kind). Unused by UNLOCK.
@export var amount: float = 0.0
## Gold price of each level, level 1 first. Its size is the max level.
@export var costs: PackedInt32Array = PackedInt32Array()
## UNLOCK: id of the SubWeaponData, ActiveSkillData or PassiveData it unlocks.
## HIRE: id of the HeroData it hires.
@export var unlock_id: StringName = &""


## Highest level (the number of costs).
func max_level() -> int:
	return costs.size()


## True for a one-time unlock (as opposed to a levelled upgrade).
func is_unlock() -> bool:
	return kind == Kind.UNLOCK


## True for a hero hire (re-buyable whenever the hero is not alive; story-027-hero-energy).
func is_hire() -> bool:
	return kind == Kind.HIRE
