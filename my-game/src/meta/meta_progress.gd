class_name MetaProgress
extends RefCounted
## Permanent progress between runs (the armory): banked gold, the bought level of
## each armory item, which sub-weapons / actives / passives are unlocked, and the
## chosen active-skill loadout; plus the run bonuses derived from them. Pure logic,
## no nodes and no singleton: the App root owns one, the armory screen displays it
## and Main reads it through Main.setup(). SaveData is only the storage format
## (load_from / store_to); unknown ids, out-of-range levels and an invalid loadout
## found there are dropped or reset, never trusted.
## Rules (design/combat-v2.md §7): every item is capped (max level = its number of
## costs); level n+1 costs costs[n]; anything no UNLOCK item names starts unlocked;
## the loadout is exactly loadout_size different unlocked active skills.
## Implements: story-016-gold-armory.

## Banked gold.
var total_gold: int = 0
## Active skills a run takes (GameConfig.loadout_size).
var loadout_size: int = 0

var _items: Array[ArmoryItemData] = []
var _skills: Array[ActiveSkillData] = []
var _default_loadout: Array[ActiveSkillData] = []
## Item id -> bought level (0 when absent).
var _levels: Dictionary[StringName, int] = {}
var _loadout: Array[ActiveSkillData] = []


## [param items] are the armory's items, [param skills] every active skill,
## [param default_loadout] the loadout of a fresh save, [param skill_count] the loadout size.
func _init(items: Array[ArmoryItemData], skills: Array[ActiveSkillData],
		default_loadout: Array[ActiveSkillData], skill_count: int) -> void:
	for item: ArmoryItemData in items:
		if item != null:
			_items.append(item)
	for skill: ActiveSkillData in skills:
		if skill != null:
			_skills.append(skill)
	_default_loadout = default_loadout
	loadout_size = maxi(skill_count, 0)
	_reset_loadout()


## Progress made of [param config]'s armory items, active skills and default
## loadout, with nothing bought.
static func from_config(config: GameConfig) -> MetaProgress:
	return MetaProgress.new(config.armory_items, config.active_skills, config.active_loadout,
		config.loadout_size)


## The armory items in display order.
func get_items() -> Array[ArmoryItemData]:
	return _items


## Every active skill (locked ones included).
func get_skills() -> Array[ActiveSkillData]:
	return _skills


## Bought level of [param item] (0 = none; an unlock is 0 or 1).
func level_of(item: ArmoryItemData) -> int:
	return _levels.get(item.id, 0)


## True when [param item] is at its max level (an unlock: bought).
func is_maxed(item: ArmoryItemData) -> bool:
	return level_of(item) >= item.max_level()


## Gold price of [param item]'s next level (0 when maxed).
func next_cost(item: ArmoryItemData) -> int:
	if is_maxed(item):
		return 0
	return maxi(item.costs[level_of(item)], 0)


## True when [param item] can take a level and total_gold covers its price.
func can_buy(item: ArmoryItemData) -> bool:
	return item != null and _items.has(item) and not is_maxed(item) and total_gold >= next_cost(item)


## Buys [param item]'s next level when can_buy(); returns true when bought.
func buy(item: ArmoryItemData) -> bool:
	if not can_buy(item):
		return false
	total_gold -= next_cost(item)
	_levels[item.id] = level_of(item) + 1
	return true


## Banks [param amount] gold (negative amounts are ignored).
func add_gold(amount: int) -> void:
	total_gold += maxi(amount, 0)


## True when the sub-weapon / active / passive with [param id] may be used: no
## UNLOCK item names it, or that item was bought.
func is_unlocked(id: StringName) -> bool:
	for item: ArmoryItemData in _items:
		if item.is_unlock() and item.unlock_id == id:
			return level_of(item) > 0
	return true


## Ids of everything still locked (CardContext keeps their cards out of the draw).
func locked_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item: ArmoryItemData in _items:
		if item.is_unlock() and level_of(item) == 0:
			ids.append(item.unlock_id)
	return ids


## The chosen skills, left skill-bar button first (a copy).
func loadout() -> Array[ActiveSkillData]:
	return _loadout.duplicate()


## True when [param skill] is in the loadout.
func is_in_loadout(skill: ActiveSkillData) -> bool:
	return _loadout.has(skill)


## True when exactly loadout_size skills are chosen (START allowed).
func is_loadout_ready() -> bool:
	return _loadout.size() == loadout_size


## Picks or drops [param skill]: a chosen skill is dropped; an unlocked one is
## added, replacing the oldest pick when the loadout is full. A locked or unknown
## skill changes nothing. Returns true when the loadout changed.
func toggle_skill(skill: ActiveSkillData) -> bool:
	if skill == null or not _skills.has(skill) or not is_unlocked(skill.id):
		return false
	if _loadout.has(skill):
		_loadout.erase(skill)
		return true
	if loadout_size <= 0:
		return false
	if _loadout.size() >= loadout_size:
		_loadout.pop_front()
	_loadout.append(skill)
	return true


## Extra wall max HP at the start of a run (WALL_HP levels).
func wall_hp_bonus() -> int:
	return roundi(_total(ArmoryItemData.Kind.WALL_HP))


## Tech points a run starts with (START_TP levels).
func start_tech_points() -> int:
	return roundi(_total(ArmoryItemData.Kind.START_TP))


## Fraction added to the cannon's base damage (BASE_POWER levels).
func damage_bonus() -> float:
	return _total(ArmoryItemData.Kind.BASE_POWER)


## Multiplier on gold earned (1 + the GOLD_GAIN levels' fraction).
func gold_multiplier() -> float:
	return 1.0 + _total(ArmoryItemData.Kind.GOLD_GAIN)


## Takes gold, levels, unlocks and loadout from [param save], dropping unknown ids,
## clamping levels to each item's max and resetting a loadout that is not exactly
## loadout_size different unlocked skills to the default.
func load_from(save: SaveData) -> void:
	total_gold = maxi(save.total_gold, 0)
	_levels.clear()
	for item: ArmoryItemData in _items:
		var level: int = save.armory_levels.get(item.id, 0)
		if item.is_unlock():
			level = 1 if save.unlocks.has(item.unlock_id) else 0
		_levels[item.id] = clampi(level, 0, item.max_level())
	_loadout.clear()
	for id: StringName in save.loadout:
		var skill: ActiveSkillData = _find_skill(id)
		if skill != null and is_unlocked(id) and not _loadout.has(skill) and _loadout.size() < loadout_size:
			_loadout.append(skill)
	if not is_loadout_ready():
		_reset_loadout()


## Writes gold, levels, unlocks and loadout into [param save] (not to disk).
func store_to(save: SaveData) -> void:
	save.total_gold = total_gold
	var levels: Dictionary[StringName, int] = {}
	var unlocked: Array[StringName] = []
	for item: ArmoryItemData in _items:
		if item.is_unlock():
			if level_of(item) > 0:
				unlocked.append(item.unlock_id)
		elif level_of(item) > 0:
			levels[item.id] = level_of(item)
	save.armory_levels = levels
	save.unlocks = unlocked
	var ids: Array[StringName] = []
	for skill: ActiveSkillData in _loadout:
		ids.append(skill.id)
	save.loadout = ids


## Sum of amount × level over the items of [param kind].
func _total(kind: ArmoryItemData.Kind) -> float:
	var total: float = 0.0
	for item: ArmoryItemData in _items:
		if item.kind == kind:
			total += item.amount * level_of(item)
	return total


func _find_skill(id: StringName) -> ActiveSkillData:
	for skill: ActiveSkillData in _skills:
		if skill.id == id:
			return skill
	return null


## The default loadout's unlocked skills, topped up with other unlocked skills
## (list order) up to loadout_size.
func _reset_loadout() -> void:
	_loadout.clear()
	var candidates: Array[ActiveSkillData] = []
	candidates.append_array(_default_loadout)
	candidates.append_array(_skills)
	for skill: ActiveSkillData in candidates:
		if _loadout.size() >= loadout_size:
			return
		if skill != null and not _loadout.has(skill) and is_unlocked(skill.id):
			_loadout.append(skill)
