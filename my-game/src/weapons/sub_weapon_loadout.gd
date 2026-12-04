class_name SubWeaponLoadout
extends RefCounted
## Which sub-weapon sits in each wall slot, at what level and endless rank, for
## one run. Pure state (no nodes): Main owns it, applies cards and service-screen
## purchases to it and builds the turrets from it; CardContext reads it to decide
## which sub-weapon cards are valid. A fresh one per run (slots, levels and ranks reset).
## Implements: design/combat-v2.md §5 (one weapon per slot), story-013-sub-weapons-cards,
## story-020-sub-weapon-slots-levels (slots grow per stage, Lv cap from the data,
## endless ranks past it, TP costs; design/combat-v3.md §3).

## Weapon per slot (null = empty pedestal). Size = slot count.
var slots: Array[SubWeaponData] = []

var _levels: Dictionary[SubWeaponData, int] = {}
var _ranks: Dictionary[SubWeaponData, int] = {}
var _config: GameConfig


## Starts with [param slot_count] empty slots; [param config] supplies the TP costs
## and the slot cap (null: no cap, costs of 1).
func _init(slot_count: int, config: GameConfig = null) -> void:
	slots.resize(maxi(slot_count, 0))
	_config = config


## Slot centres (px) for [param count] slots: split into a left and a right zone
## beside the cannon (the left one takes the odd slot), evenly spread in each,
## all at sub_slot_y and inside the screen.
static func slot_positions(count: int, config: GameConfig) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var left_count: int = ceili(count / 2.0)
	var right_count: int = count - left_count
	var middle: float = config.field_size.x * 0.5
	var zone: float = middle - config.sub_slot_cannon_gap - config.sub_slot_edge_x
	for i: int in left_count:
		positions.append(Vector2(config.sub_slot_edge_x + zone * (i + 0.5) / left_count, config.sub_slot_y))
	for i: int in right_count:
		positions.append(Vector2(middle + config.sub_slot_cannon_gap + zone * (i + 0.5) / right_count,
			config.sub_slot_y))
	return positions


## Level of [param weapon] (0 = not owned).
func level_of(weapon: SubWeaponData) -> int:
	return _levels.get(weapon, 0)


## Endless ranks of [param weapon] (bought after its max_level).
func rank_of(weapon: SubWeaponData) -> int:
	return _ranks.get(weapon, 0)


## Damage multiplier of [param weapon]'s endless ranks (1 + rank × tech_endless_rank_bonus).
func damage_scale(weapon: SubWeaponData) -> float:
	var bonus: float = _config.tech_endless_rank_bonus if _config != null else 0.0
	return 1.0 + rank_of(weapon) * bonus


## True while at least one slot is empty.
func has_free_slot() -> bool:
	return slots.has(null)


## Slot index holding [param weapon], or -1.
func slot_of(weapon: SubWeaponData) -> int:
	return slots.find(weapon)


## Adds one empty slot unless max_sub_slots is reached; returns whether it did.
func add_slot() -> bool:
	if _config != null and slots.size() >= _config.max_sub_slots:
		return false
	slots.append(null)
	return true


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


## TP the next service-screen purchase for [param weapon] costs: equip
## (sub_equip_cost), the next level (min(base + floor((L - 1) / step), max)) or,
## at max_level, the next endless rank (tech_endless_* formula).
func next_cost(weapon: SubWeaponData) -> int:
	if _config == null:
		return 1
	var level: int = level_of(weapon)
	if level <= 0:
		return _config.sub_equip_cost
	if level < weapon.max_level:
		return mini(_config.sub_level_cost_base + floori(float(level - 1) / maxi(_config.sub_level_cost_step, 1)),
			_config.sub_level_cost_max)
	return mini(_config.tech_endless_cost_base
		+ floori(float(rank_of(weapon)) / maxi(_config.tech_endless_cost_step, 1)), _config.tech_endless_cost_max)


## True when the next purchase for [param weapon] is possible with [param points] TP
## (equipping needs a free slot).
func can_buy(weapon: SubWeaponData, points: int) -> bool:
	if weapon == null or points < next_cost(weapon):
		return false
	return level_of(weapon) > 0 or has_free_slot()


## Makes the next purchase for [param weapon] (equip, level or rank) without
## checking TP; returns the slot it went into for an equip, else -1.
func buy(weapon: SubWeaponData) -> int:
	var level: int = level_of(weapon)
	if level <= 0:
		return equip(weapon)
	if level < weapon.max_level:
		level_up(weapon)
	else:
		_ranks[weapon] = rank_of(weapon) + 1
	return -1
