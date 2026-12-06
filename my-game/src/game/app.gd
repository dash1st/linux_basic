class_name App
extends Node
## Entry root (project main scene, app.tscn): owns the save and the armory
## progress (MetaProgress) and swaps one screen at a time under itself — the
## armory screen first, a run (main.tscn, given the progress through
## Main.setup()) on START, a fresh run on RETRY, the armory again on ARMORY.
## Applies the armory's requests (buy, loadout toggle) to MetaProgress and saves.
## No autoload: everything a screen needs is passed in.
## Implements: design/combat-v2.md §7 (armory before every run, back to it after
## game over), story-016-gold-armory.

const CONFIG: GameConfig = preload("res://assets/data/game_config.tres")
const ARMORY_SCENE: PackedScene = preload("res://src/ui/armory_screen.tscn")
const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

## Save file used instead of GameConfig.save_path when not empty (captures and
## tests). Set before the node enters the tree.
var save_path: String = ""

var _save: SaveData
var _meta: MetaProgress
var _screen: Node


func _ready() -> void:
	_save = SaveData.new(save_path if not save_path.is_empty() else CONFIG.save_path)
	_save.load_from_disk()
	_meta = MetaProgress.from_config(CONFIG)
	_meta.load_from(_save)
	show_armory()


## The armory progress (debug and capture output).
func get_meta_progress() -> MetaProgress:
	return _meta


## The screen currently shown: an ArmoryScreen or a Main.
func get_screen() -> Node:
	return _screen


## Replaces the current screen with the armory.
func show_armory() -> void:
	var armory: ArmoryScreen = ARMORY_SCENE.instantiate()
	armory.setup(_meta)
	armory.buy_requested.connect(_on_buy_requested)
	armory.skill_toggled.connect(_on_skill_toggled)
	armory.item_buy_requested.connect(_on_item_buy_requested)
	armory.main_selected.connect(_on_main_selected)
	armory.start_requested.connect(start_run, CONNECT_DEFERRED)
	_swap_to(armory)


## Replaces the current screen with a fresh run using the armory progress
## (ignored while the loadout is incomplete).
func start_run() -> void:
	if not _meta.is_loadout_ready():
		return
	var main: Main = MAIN_SCENE.instantiate()
	main.setup(_meta, _save)
	main.retry_requested.connect(start_run, CONNECT_DEFERRED)
	main.armory_requested.connect(show_armory, CONNECT_DEFERRED)
	_swap_to(main)


func _swap_to(screen: Node) -> void:
	if _screen != null:
		remove_child(_screen)
		_screen.queue_free()
	_screen = screen
	add_child(screen)


func _on_buy_requested(item: ArmoryItemData) -> void:
	if _meta.buy(item):
		# A weapon just unlocked on the pick is also picked.
		for main: MainWeaponData in _meta.get_mains():
			if main.id == item.unlock_id:
				_meta.select_main(main)
		_save_meta()


func _on_item_buy_requested(item: ItemData) -> void:
	if _meta.buy_item(item):
		_save_meta()


func _on_skill_toggled(skill: ActiveSkillData) -> void:
	if _meta.toggle_skill(skill):
		_save_meta()


## Stores the progress in the save, writes it and redraws the armory.
func _save_meta() -> void:
	_meta.store_to(_save)
	_save.save_to_disk()
	var armory: ArmoryScreen = _screen as ArmoryScreen
	if armory != null:
		armory.refresh()


## Picks the main weapon of the next run (design/combat-v5-constellation.md §1) and saves it.
func _on_main_selected(main: MainWeaponData) -> void:
	if _meta.select_main(main):
		_save_meta()
