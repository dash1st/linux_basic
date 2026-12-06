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
## Heroes (design/combat-v4.md §1): a HIRE item hires its hero at full energy; the
## hero stays hired while its saved energy is above 0 and its hire can be bought
## again once it died. Energy is kept as a fraction of the hero's max (0..1].
## Implements: story-016-gold-armory, story-027-hero-energy.

## Banked gold.
var total_gold: int = 0
## Active skills a run takes (GameConfig.loadout_size).
var loadout_size: int = 0
## Every hero type (GameConfig.heroes; the armory reads their max energy).
var heroes: Array[HeroData] = []
## Most of each shop item owned (GameConfig.item_max_stack; design/combat-v4.md §3).
var item_max_stack: int = 0

var _items: Array[ArmoryItemData] = []
var _skills: Array[ActiveSkillData] = []
var _default_loadout: Array[ActiveSkillData] = []
## Item id -> bought level (0 when absent).
var _levels: Dictionary[StringName, int] = {}
var _loadout: Array[ActiveSkillData] = []
## Hired hero id -> energy fraction in (0, 1] (absent = not hired).
var _hero_energy: Dictionary[StringName, float] = {}
var _shop_items: Array[ItemData] = []
## Shop item id -> owned count (absent = none).
var _item_counts: Dictionary[StringName, int] = {}
## Main weapons in pick order (the first is the free default) and the one picked for the
## next run (design/combat-v5-constellation.md §1).
var _mains: Array[MainWeaponData] = []
## The constellation map (the armory's build viewer reads it).
var _constellation: ConstellationData
var _selected_main: MainWeaponData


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
	var progress := MetaProgress.new(config.armory_items, config.active_skills, config.active_loadout,
		config.loadout_size)
	for hero: HeroData in config.heroes:
		if hero != null:
			progress.heroes.append(hero)
	progress.item_max_stack = maxi(config.item_max_stack, 0)
	for item: ItemData in config.shop_items:
		if item != null:
			progress._shop_items.append(item)
	for main: MainWeaponData in config.main_weapons:
		if main != null:
			progress._mains.append(main)
	progress._selected_main = progress._mains[0] if not progress._mains.is_empty() else null
	progress._constellation = config.constellation
	return progress


## Every main weapon in pick order.
## The constellation map (null when the config has none).
func get_constellation() -> ConstellationData:
	return _constellation


func get_mains() -> Array[MainWeaponData]:
	return _mains


## The main weapon of the next run (null only with no main weapons configured).
func selected_main() -> MainWeaponData:
	return _selected_main


## The armory UNLOCK item of [param main] (null for a free weapon).
func main_unlock_item(main: MainWeaponData) -> ArmoryItemData:
	for item: ArmoryItemData in _items:
		if item.is_unlock() and item.unlock_id == main.id:
			return item
	return null


## Picks [param main] for the next run when it is unlocked; returns true when it is now picked.
func select_main(main: MainWeaponData) -> bool:
	if main == null or not _mains.has(main) or not is_unlocked(main.id):
		return false
	_selected_main = main
	return true


## Shop items in shop order (story-029-shop-items).
func get_shop_items() -> Array[ItemData]:
	return _shop_items


## Owned count of shop [param item].
func item_count(item: ItemData) -> int:
	return _item_counts.get(item.id, 0) if item != null else 0


## Copy of the owned counts (item id -> count) for the HUD item bar.
func item_counts() -> Dictionary[StringName, int]:
	return _item_counts.duplicate()


## True when [param item] is sold here, below item_max_stack and affordable.
func can_buy_item(item: ItemData) -> bool:
	return item != null and _shop_items.has(item) and item_count(item) < item_max_stack \
			and total_gold >= item.price


## Buys one [param item] for its price. Returns false (nothing changes) when it cannot.
func buy_item(item: ItemData) -> bool:
	if not can_buy_item(item):
		return false
	total_gold -= item.price
	_item_counts[item.id] = item_count(item) + 1
	return true


## Takes one owned [param item] out of the stock. Returns false when none is owned.
func use_item(item: ItemData) -> bool:
	var owned: int = item_count(item)
	if owned <= 0:
		return false
	if owned == 1:
		_item_counts.erase(item.id)
	else:
		_item_counts[item.id] = owned - 1
	return true


## The armory items in display order.
func get_items() -> Array[ArmoryItemData]:
	return _items


## Every active skill (locked ones included).
func get_skills() -> Array[ActiveSkillData]:
	return _skills


## Bought level of [param item] (0 = none; an unlock is 0 or 1; a hire is 1 while
## its hero is alive).
func level_of(item: ArmoryItemData) -> int:
	if item.is_hire():
		return 1 if is_hired(item.unlock_id) else 0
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
	if item.is_hire():
		_hero_energy[item.unlock_id] = 1.0
	else:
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


## True when the hero with [param id] is hired (alive with energy above 0).
func is_hired(id: StringName) -> bool:
	return _hero_energy.has(id)


## The hero type with [param id] (null when unknown).
func hero_data(id: StringName) -> HeroData:
	for hero: HeroData in heroes:
		if hero.id == id:
			return hero
	return null


## Saved energy of the hero with [param id] as a fraction of its max (0 = not hired).
func hero_energy(id: StringName) -> float:
	return _hero_energy.get(id, 0.0)


## Stores the energy fraction of hired hero [param id]; 0 or less means it died and
## its hire ends (the armory sells it again). Ignored for a hero that is not hired.
func set_hero_energy(id: StringName, fraction: float) -> void:
	if not _hero_energy.has(id):
		return
	if fraction <= 0.0:
		_hero_energy.erase(id)
	else:
		_hero_energy[id] = minf(fraction, 1.0)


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


## Takes gold, levels, unlocks, hero energy (a v3 hero unlock = hired at full energy)
## and loadout from [param save], dropping unknown ids,
## clamping levels to each item's max and resetting a loadout that is not exactly
## loadout_size different unlocked skills to the default.
func load_from(save: SaveData) -> void:
	total_gold = maxi(save.total_gold, 0)
	_levels.clear()
	for item: ArmoryItemData in _items:
		var level: int = save.armory_levels.get(item.id, 0)
		if item.is_unlock():
			level = 1 if save.unlocks.has(item.unlock_id) else 0
		elif item.is_hire():
			continue
		_levels[item.id] = clampi(level, 0, item.max_level())
	_hero_energy.clear()
	for item: ArmoryItemData in _items:
		if not item.is_hire():
			continue
		var id: StringName = item.unlock_id
		if save.hero_energy.has(id):
			var fraction: float = save.hero_energy[id]
			if fraction > 0.0:
				_hero_energy[id] = minf(fraction, 1.0)
		elif save.unlocks.has(id):
			# A v3 save: the hero bought as an unlock counts as hired at full energy.
			_hero_energy[id] = 1.0
	_item_counts.clear()
	for item: ItemData in _shop_items:
		var owned: int = clampi(save.items.get(item.id, 0), 0, item_max_stack)
		if owned > 0:
			_item_counts[item.id] = owned
	_loadout.clear()
	for id: StringName in save.loadout:
		var skill: ActiveSkillData = _find_skill(id)
		if skill != null and is_unlocked(id) and not _loadout.has(skill) and _loadout.size() < loadout_size:
			_loadout.append(skill)
	if not is_loadout_ready():
		_reset_loadout()
	_selected_main = _mains[0] if not _mains.is_empty() else null
	for main: MainWeaponData in _mains:
		if main.id == save.main_weapon and is_unlocked(main.id):
			_selected_main = main


## Writes gold, levels, unlocks, hero energy and loadout into [param save] (not to disk).
func store_to(save: SaveData) -> void:
	save.total_gold = total_gold
	var levels: Dictionary[StringName, int] = {}
	var unlocked: Array[StringName] = []
	for item: ArmoryItemData in _items:
		if item.is_unlock():
			if level_of(item) > 0:
				unlocked.append(item.unlock_id)
		elif item.is_hire():
			continue
		elif level_of(item) > 0:
			levels[item.id] = level_of(item)
	save.armory_levels = levels
	save.unlocks = unlocked
	save.hero_energy = _hero_energy.duplicate()
	save.items = _item_counts.duplicate()
	var ids: Array[StringName] = []
	for skill: ActiveSkillData in _loadout:
		ids.append(skill.id)
	save.loadout = ids
	save.main_weapon = _selected_main.id if _selected_main != null else &""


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
