class_name CardContext
extends RefCounted
## The run state the card draw depends on: each card's current and max level and
## whether it may be offered now. Per category:
## - STAT: level = times picked (counted here); REPAIR only while the wall is damaged.
## - SUB_WEAPON: level = the loadout's level; level 0 (EQUIP) needs a free slot.
## - PASSIVE: level = RunStats.passive_level; level 0 (NEW) needs fewer than
##   max_passives owned. Maxed passives (level = PassiveData.max_level) leave the pool.
## Cards for a sub-weapon or passive whose id is in locked_ids (not unlocked in the
## armory) are never offered.
## A new category adds a branch to level_of, max_level_of and is_offerable, plus
## its apply in Main. Main owns it and sets wall_damaged before a draw.
## Implements: design/combat-v2.md §5 (capped cards), story-013-sub-weapons-cards,
## story-014-passives, story-016-gold-armory (locked items stay out).

## The run's turret slots.
var loadout: SubWeaponLoadout
## The run's stats, which hold the owned passive levels.
var run_stats: RunStats
## Most different passives owned at once (GameConfig.max_passives).
var max_passives: int = 0
## True while the wall has less than its max HP (set by Main before each draw).
var wall_damaged: bool = false
## Ids of the sub-weapons and passives still locked in the armory (MetaProgress.locked_ids()).
var locked_ids: Array[StringName] = []
## This run's main weapon: cards it cannot use are not drawn (BOUNCES needs wall bounces,
## BALLS_PER_SHOT needs balls; design/combat-v5-constellation.md §1). Null = all cards.
var main_weapon: MainWeaponData

var _card_levels: Dictionary[UpgradeData, int] = {}


func _init(weapon_loadout: SubWeaponLoadout, stats: RunStats, passive_cap: int) -> void:
	loadout = weapon_loadout
	run_stats = stats
	max_passives = passive_cap


## Current level of [param card] (0 = never taken).
func level_of(card: UpgradeData) -> int:
	match card.category:
		UpgradeData.Category.SUB_WEAPON:
			return loadout.level_of(card.sub_weapon)
		UpgradeData.Category.PASSIVE:
			return run_stats.passive_level(card.passive)
		_:
			return _card_levels.get(card, 0)


## Highest level [param card] can reach.
func max_level_of(card: UpgradeData) -> int:
	match card.category:
		UpgradeData.Category.SUB_WEAPON:
			return card.sub_weapon.max_level if card.sub_weapon != null else 0
		UpgradeData.Category.PASSIVE:
			return card.passive.max_level() if card.passive != null else 0
		_:
			return card.max_level


## True when [param card] may be drawn now: below its max level and applicable.
func is_offerable(card: UpgradeData) -> bool:
	if card == null or level_of(card) >= max_level_of(card):
		return false
	match card.category:
		UpgradeData.Category.SUB_WEAPON:
			if card.sub_weapon == null or locked_ids.has(card.sub_weapon.id):
				return false
			return level_of(card) > 0 or loadout.has_free_slot()
		UpgradeData.Category.PASSIVE:
			if card.passive == null or locked_ids.has(card.passive.id):
				return false
			return level_of(card) > 0 or run_stats.owned_passives().size() < max_passives
		_:
			if main_weapon != null:
				if card.effect == UpgradeData.Effect.BOUNCES and main_weapon.bounces >= 0:
					return false
				if card.effect == UpgradeData.Effect.BALLS_PER_SHOT and main_weapon.is_beam():
					return false
			return card.effect != UpgradeData.Effect.WALL_REPAIR or wall_damaged


## The offer for [param card] at its current level.
func offer_for(card: UpgradeData) -> CardOffer:
	return CardOffer.new(card, level_of(card))


## Counts a pick of a card whose level is tracked here (STAT). Sub-weapon levels
## live in the loadout, passive levels in RunStats.
func record_pick(card: UpgradeData) -> void:
	if card.category == UpgradeData.Category.STAT:
		_card_levels[card] = level_of(card) + 1
