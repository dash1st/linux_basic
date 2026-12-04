class_name HeroRoster
extends RefCounted
## The run's heroes (design/combat-v3.md §7, story-024-heroes): which hired heroes are
## deployed, and each hero's level and skill level bought with TP. A new roster per run,
## so levels and deployment reset every run; hiring lasts while the hero lives
## (MetaProgress hero energy; a hero that dies is dismissed for the rest of the run,
## design/combat-v4.md §1, story-027-hero-energy).
## Pure logic; Main owns it, the service screen displays it.
##
## slots(stage) = min(hero_slots_start + floor((stage - 1) / hero_slots_every), hero_slots_max)
## level cost  = min(hero_level_cost_base + floor((level - 1) / hero_level_cost_step), hero_level_cost_max)
## skill cost  = min(hero_skill_cost_base + floor(skill_level / hero_skill_cost_step), hero_skill_cost_max)
## Level caps hero_max_level, skill caps hero_skill_max_level.

## Hired heroes, deployed first-come (at most slots(stage)).
var deployed: Array[HeroData] = []

var _config: GameConfig
var _heroes: Array[HeroData] = []
var _hired: Array[HeroData] = []
var _levels: Dictionary[StringName, int] = {}
var _skill_levels: Dictionary[StringName, int] = {}


## Every hero of [param config]; [param hired] are the ones the player owns.
func _init(config: GameConfig, hired: Array[HeroData]) -> void:
	_config = config
	for hero: HeroData in config.heroes:
		if hero != null:
			_heroes.append(hero)
			if hired.has(hero):
				_hired.append(hero)


## Every hero type in display order (hired or not).
func get_heroes() -> Array[HeroData]:
	return _heroes


## True when the player owns [param hero].
func is_hired(hero: HeroData) -> bool:
	return _hired.has(hero)


## True when [param hero] fights this stage.
func is_deployed(hero: HeroData) -> bool:
	return deployed.has(hero)


## Deploy slots in [param stage] (see the class formula).
func slot_count(stage: int) -> int:
	var every: int = maxi(_config.hero_slots_every, 1)
	@warning_ignore("integer_division")
	var bonus: int = (maxi(stage, 1) - 1) / every
	return mini(_config.hero_slots_start + bonus, _config.hero_slots_max)


## Fills the free slots of [param stage] with hired heroes in display order (run start).
func auto_deploy(stage: int) -> void:
	for hero: HeroData in _hired:
		if deployed.size() >= slot_count(stage):
			return
		if not deployed.has(hero):
			deployed.append(hero)


## Deploys [param hero] (when hired and a slot of [param stage] is free) or sends it
## back; returns true when something changed.
func toggle_deploy(hero: HeroData, stage: int) -> bool:
	if deployed.has(hero):
		deployed.erase(hero)
		return true
	if not is_hired(hero) or deployed.size() >= slot_count(stage):
		return false
	deployed.append(hero)
	return true


## [param hero] was hired mid-run (the service screen): it joins the hired heroes and
## takes a free slot of [param stage] when there is one.
func hire(hero: HeroData, stage: int) -> void:
	if not _heroes.has(hero) or _hired.has(hero):
		return
	_hired.append(hero)
	if deployed.size() < slot_count(stage):
		deployed.append(hero)


## [param hero] died: it is no longer hired nor deployed this run.
func dismiss(hero: HeroData) -> void:
	_hired.erase(hero)
	deployed.erase(hero)


## Level of [param hero] this run (starts at 1).
func level_of(hero: HeroData) -> int:
	return _levels.get(hero.id, 1)


## Skill level of [param hero] this run (starts at 1 so the skill button works from the first wave).
func skill_level_of(hero: HeroData) -> int:
	return _skill_levels.get(hero.id, 1)


## TP price of [param hero]'s next level (0 at the cap).
func level_cost(hero: HeroData) -> int:
	var level: int = level_of(hero)
	if level >= _config.hero_max_level:
		return 0
	@warning_ignore("integer_division")
	var step: int = (level - 1) / maxi(_config.hero_level_cost_step, 1)
	return mini(_config.hero_level_cost_base + step, _config.hero_level_cost_max)


## TP price of [param hero]'s next skill level (0 at the cap).
func skill_cost(hero: HeroData) -> int:
	var level: int = skill_level_of(hero)
	if level >= _config.hero_skill_max_level:
		return 0
	@warning_ignore("integer_division")
	var step: int = level / maxi(_config.hero_skill_cost_step, 1)
	return mini(_config.hero_skill_cost_base + step, _config.hero_skill_cost_max)


## True when hired [param hero] can take a level for [param points] TP.
func can_level(hero: HeroData, points: int) -> bool:
	return is_hired(hero) and level_of(hero) < _config.hero_max_level and points >= level_cost(hero)


## True when hired [param hero] can take a skill level for [param points] TP.
func can_skill(hero: HeroData, points: int) -> bool:
	return is_hired(hero) and skill_level_of(hero) < _config.hero_skill_max_level \
		and points >= skill_cost(hero)


## Raises [param hero]'s level (the caller pays level_cost first).
func buy_level(hero: HeroData) -> void:
	_levels[hero.id] = mini(level_of(hero) + 1, _config.hero_max_level)


## Raises [param hero]'s skill level (the caller pays skill_cost first).
func buy_skill(hero: HeroData) -> void:
	_skill_levels[hero.id] = mini(skill_level_of(hero) + 1, _config.hero_skill_max_level)
