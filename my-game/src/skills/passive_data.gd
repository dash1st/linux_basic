class_name PassiveData
extends Resource
## One passive skill: what it shows (name, description, icon) and its value per
## level. The level count is the length of values (Lv 1..values.size()). One .tres
## per passive lives in assets/data/passives/; an UpgradeData card of category
## PASSIVE offers it. RunStats turns the owned levels into run values.
## Implements: design/combat-v2.md §5 (passives, max 4 owned, each Lv 3), story-014-passives.

## What the passive changes (RunStats reads the level's value per kind).
enum Kind {
	WALL_REGEN, ## The wall heals roundi(value) HP every interval_at(level) s.
	CRITICAL, ## value = chance per cannon / sub-weapon hit to deal GameConfig.crit_multiplier damage.
	EXPLOIT, ## value is added to GameConfig.weak_multiplier on weakness hits.
	EXECUTE, ## value = HP fraction under which a non-boss monster dies on any hit.
	COOLDOWN, ## value = fraction cut from active skill cooldowns (actives: story 015).
	MIDAS, ## value = extra fraction of gold earned (gold: story 016).
}

## Short name used in logs and debug output.
@export var id: StringName = &""
## Card and HUD title (short English).
@export var display_name: String = ""
## One-line card description; "{value}" and "{interval}" are replaced by the level's values.
@export var description: String = ""
## 16x16 pixel icon shown on the card and in the HUD row.
@export var icon: Texture2D
## What the passive changes.
@export var kind: Kind = Kind.CRITICAL
## Value at each level (index 0 = Lv 1). Its size is the max level.
@export var values: PackedFloat32Array = PackedFloat32Array()
## WALL_REGEN: seconds between heals at each level (index 0 = Lv 1).
@export var intervals: PackedFloat32Array = PackedFloat32Array()
## Show {value} as a percentage (0.15 -> "15%") instead of a plain number.
@export var value_is_percent: bool = true


## Highest level of the passive.
func max_level() -> int:
	return values.size()


## Value at [param level] (0 below Lv 1; levels past the max use the max).
func value_at(level: int) -> float:
	if level <= 0 or values.is_empty():
		return 0.0
	return values[mini(level, values.size()) - 1]


## Seconds between WALL_REGEN heals at [param level] (0 = none).
func interval_at(level: int) -> float:
	if level <= 0 or intervals.is_empty():
		return 0.0
	return intervals[mini(level, intervals.size()) - 1]


## The card description filled in with the values of [param level].
func describe(level: int) -> String:
	var value: float = value_at(level)
	var shown: String = "%d%%" % roundi(value * 100.0) if value_is_percent \
		else String.num(value, 2).trim_suffix(".0")
	return description.format({
		"value": shown,
		"interval": String.num(interval_at(level), 1).trim_suffix(".0"),
	})
