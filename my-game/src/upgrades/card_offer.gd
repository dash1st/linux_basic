class_name CardOffer
extends RefCounted
## One card as offered: the card data plus the level it is at and the level
## picking it gives. Built by CardContext; shown by UpgradeCard; applied by Main.
## Implements: story-013-sub-weapons-cards (cards show "Lv a -> b" or NEW).

## The card.
var upgrade: UpgradeData
## Its level before the pick (0 = not taken / not owned).
var from_level: int = 0
## Its level after the pick.
var to_level: int = 1


func _init(card: UpgradeData, current_level: int) -> void:
	upgrade = card
	from_level = current_level
	to_level = current_level + 1


## True when the pick equips a new sub-weapon (shown as EQUIP / NEW).
func is_new_weapon() -> bool:
	return upgrade.category == UpgradeData.Category.SUB_WEAPON and from_level == 0
