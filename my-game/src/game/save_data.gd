class_name SaveData
extends RefCounted
## Small persistent save, stored as JSON at a user:// path (app data folder on
## desktop, IndexedDB on web — the web export syncs user:// to browser storage
## after files are closed): best score, mute setting, banked gold, armory upgrade
## levels, unlocked ids and the chosen skill loadout.
## A missing, unreadable or corrupt file — or a missing or wrongly typed key (an
## older save without the gold/armory keys) — just leaves that value's default
## (0 / not muted / nothing bought / no loadout); nothing here raises an error.
## Whether ids and levels make sense is MetaProgress's check, not this file's.
## Implements: story-006-score-high-score (best score), story-007-juice (mute kept),
## story-016-gold-armory (gold, armory levels, unlocks, loadout; backward compatible),
## story-025-flow-polish (first-run guide seen, best stage), story-027-hero-energy
## (hired heroes' energy; a save without it keeps v3 hero unlocks in unlocks).

const KEY_BEST_SCORE := "best_score"
const KEY_MUTED := "muted"
const KEY_TOTAL_GOLD := "total_gold"
const KEY_ARMORY_LEVELS := "armory_levels"
const KEY_UNLOCKS := "unlocks"
const KEY_LOADOUT := "loadout"
const KEY_GUIDE_SEEN := "guide_seen"
const KEY_BEST_STAGE := "best_stage"
const KEY_HERO_ENERGY := "hero_energy"
const KEY_ITEMS := "items"
const KEY_MAIN_WEAPON := "main_weapon"

## Best score of any finished run.
var best_score: int = 0
## True when sound effects are switched off.
var muted: bool = false
## Banked gold (spent in the armory).
var total_gold: int = 0
## Armory upgrade item id -> bought level.
var armory_levels: Dictionary[StringName, int] = {}
## Ids of the unlocked sub-weapons, actives and passives (ArmoryItemData.unlock_id).
var unlocks: Array[StringName] = []
## Ids of the chosen active skills, left skill-bar button first.
var loadout: Array[StringName] = []
## True once the first-run guide was shown (or skipped) (story-025-flow-polish).
var guide_seen: bool = false
## Highest stage reached in any run (story-025-flow-polish).
var best_stage: int = 0
## Hired hero id -> energy as a fraction of its max (story-027-hero-energy).
var hero_energy: Dictionary[StringName, float] = {}
## Owned shop items: item id -> count (story-029-shop-items; absent in older saves = none).
var items: Dictionary[StringName, int] = {}
## Main weapon picked for the next run (design/combat-v5-constellation.md §1; empty = the default).
var main_weapon: StringName = &""

var _path: String


## [param path] is the save file, e.g. GameConfig.save_path. When the build carries a
## version (project setting application/config/version, set by tools/release.sh), the
## version is added to the file name ("save.json" -> "save-v2.0.0.json") so every
## released version keeps its own save; on the web all versions share one origin's storage.
func _init(path: String) -> void:
	_path = versioned_path(path, String(ProjectSettings.get_setting("application/config/version", "")))


## Returns [param path] with "-v<version>" before its extension, or unchanged when
## [param version] is empty.
static func versioned_path(path: String, version: String) -> String:
	if version.is_empty():
		return path
	return "%s-v%s.%s" % [path.get_basename(), version, path.get_extension()]


## Reads the file. Leaves the default for any value that is missing or invalid.
## Returns true when the file existed and parsed.
func load_from_disk() -> bool:
	best_score = 0
	muted = false
	total_gold = 0
	armory_levels = {}
	unlocks = []
	loadout = []
	guide_seen = false
	best_stage = 0
	hero_energy = {}
	items = {}
	main_weapon = &""
	if not FileAccess.file_exists(_path):
		return false
	var text: String = FileAccess.get_file_as_string(_path)
	if text.is_empty():
		return false
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return false
	var values: Dictionary = json.data
	best_score = _to_count(values.get(KEY_BEST_SCORE))
	total_gold = _to_count(values.get(KEY_TOTAL_GOLD))
	var stored_muted: Variant = values.get(KEY_MUTED, false)
	if stored_muted is bool:
		muted = stored_muted
	var stored_levels: Variant = values.get(KEY_ARMORY_LEVELS)
	if stored_levels is Dictionary:
		var level_values: Dictionary = stored_levels
		for key: Variant in level_values:
			if key is String:
				armory_levels[StringName(key)] = _to_count(level_values[key])
	unlocks = _to_ids(values.get(KEY_UNLOCKS))
	loadout = _to_ids(values.get(KEY_LOADOUT))
	var stored_guide: Variant = values.get(KEY_GUIDE_SEEN, false)
	if stored_guide is bool:
		guide_seen = stored_guide
	best_stage = _to_count(values.get(KEY_BEST_STAGE))
	var stored_energy: Variant = values.get(KEY_HERO_ENERGY)
	if stored_energy is Dictionary:
		var energy_values: Dictionary = stored_energy
		for key: Variant in energy_values:
			var value: Variant = energy_values[key]
			if key is String and (value is float or value is int) and is_finite(float(value)):
				hero_energy[StringName(key)] = clampf(float(value), 0.0, 1.0)
	var stored_items: Variant = values.get(KEY_ITEMS)
	if stored_items is Dictionary:
		var item_values: Dictionary = stored_items
		for key: Variant in item_values:
			if key is String:
				items[StringName(key)] = _to_count(item_values[key])
	var stored_main: Variant = values.get(KEY_MAIN_WEAPON, "")
	if stored_main is String:
		main_weapon = StringName(stored_main)
	return true


## Writes every value. Returns false (with a warning) when the file cannot be
## written; the game carries on either way.
func save_to_disk() -> bool:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveData: cannot write %s (%s)" % [_path, error_string(FileAccess.get_open_error())])
		return false
	var levels: Dictionary = {}
	for key: StringName in armory_levels:
		levels[String(key)] = armory_levels[key]
	var energy: Dictionary = {}
	for key: StringName in hero_energy:
		energy[String(key)] = hero_energy[key]
	var owned: Dictionary = {}
	for key: StringName in items:
		owned[String(key)] = items[key]
	file.store_string(JSON.stringify({
		KEY_BEST_SCORE: best_score,
		KEY_MUTED: muted,
		KEY_TOTAL_GOLD: total_gold,
		KEY_ARMORY_LEVELS: levels,
		KEY_UNLOCKS: _to_strings(unlocks),
		KEY_LOADOUT: _to_strings(loadout),
		KEY_GUIDE_SEEN: guide_seen,
		KEY_BEST_STAGE: best_stage,
		KEY_HERO_ENERGY: energy,
		KEY_ITEMS: owned,
		KEY_MAIN_WEAPON: String(main_weapon),
	}))
	file.close()
	return true


## A JSON number as a count (finite, whole, at least 0); anything else is 0.
static func _to_count(value: Variant) -> int:
	if (value is float or value is int) and is_finite(float(value)):
		return maxi(int(value), 0)
	return 0


## A JSON array's string entries as ids (other entries are skipped); anything else is empty.
static func _to_ids(value: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	if value is Array:
		var entries: Array = value
		for entry: Variant in entries:
			if entry is String:
				ids.append(StringName(entry))
	return ids


## [param ids] as plain strings for JSON.
static func _to_strings(ids: Array[StringName]) -> Array[String]:
	var strings: Array[String] = []
	for id: StringName in ids:
		strings.append(String(id))
	return strings
