class_name SubWeaponLoadout
extends RefCounted
## Which sub-weapon sits in each wall slot and at what level, for one run. Pure
## state (no nodes): Main owns it, applies cards to it and builds the turrets
## from it; CardContext reads it to decide which sub-weapon cards are valid.
## Implements: design/combat-v2.md §5 (two slots, one weapon each, Lv 5 cap), story-013-sub-weapons-cards.

## Weapon per slot (null = empty pedestal). Size = slot count.
var slots: Array[SubWeaponData] = []

var _levels: Dictionary[SubWeaponData, int] = {}


## Starts with [param slot_count] empty slots.
func _init(slot_count: int) -> void:
	slots.resize(maxi(slot_count, 0))


## Level of [param weapon] (0 = not owned).
func level_of(weapon: SubWeaponData) -> int:
	return _levels.get(weapon, 0)


## True while at least one slot is empty.
func has_free_slot() -> bool:
	return slots.has(null)


## Slot index holding [param weapon], or -1.
func slot_of(weapon: SubWeaponData) -> int:
	return slots.find(weapon)


## Puts [param weapon] at Lv 1 into the first empty slot and returns the slot, or -1
## when it is already owned or every slot is taken.
func equip(weapon: SubWeaponData) -> int:
	if weapon == null or level_of(weapon) > 0 or not has_free_slot():
		return -1
	var slot: int = slots.find(null)
	slots[slot] = weapon
	_levels[weapon] = 1
	return slot


## Raises an owned [param weapon] one level (capped at its max_level) and returns
## the new level (0 = not owned).
func level_up(weapon: SubWeaponData) -> int:
	if level_of(weapon) <= 0:
		return 0
	_levels[weapon] = mini(level_of(weapon) + 1, weapon.max_level)
	return _levels[weapon]
