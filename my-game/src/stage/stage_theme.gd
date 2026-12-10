class_name StageTheme
extends Resource
## One stage theme: the field's art (ground, trail and decoration tiles), the
## monster mix weights and the elemental environment modifiers of a stage.
## One .tres per theme lives in assets/data/themes/; GameConfig.stage_themes lists them.
## Implements: design/combat-v2.md §3 (themes table), story-010-random-map-themes,
## story-011-terrain-features (terrain weights).

@export_group("Identity")
## Short id used in logs and the debug theme override (e.g. &"desert").
@export var id: StringName = &""
## Name shown in the stage banner ("STAGE 2 · DESERT").
@export var display_name: String = ""

@export_group("Art")
## Painted field background (AI art). When set it covers the whole field, cropped to
## its shape, and ground_textures are not drawn.
@export var background_texture: Texture2D
## Ground tiles (GameConfig.map_ground_tile_pixels square); one is picked per cell by the map seed.
@export var ground_textures: Array[Texture2D] = []
## Trail tiles (GameConfig.map_path_tile_pixels square); paths are drawn as chains of them.
@export var path_textures: Array[Texture2D] = []
## Small decorations scattered off the paths (purely visual).
@export var decoration_textures: Array[Texture2D] = []
## Number of decorations scattered per stage.
@export var decoration_count: int = 28

@export_group("Monsters")
## Weight multiplier per EnemyData.id in this theme's wave mix (ids not listed: 1).
@export var monster_weight_multipliers: Dictionary[StringName, float] = {}
## Weight multiplier for monsters weak to each element, indexed by Element.Type
## (FIRE, FROST, SHOCK, PHYSICAL). A monster weak to several gets the product.
@export var weakness_weight_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])

@export_group("Environment")
## Outgoing damage multiplier per element in this stage, indexed by Element.Type.
@export var element_damage_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
## FROST slow durations are multiplied by this in this stage.
@export var frost_slow_duration_multiplier: float = 1.0
## SHOCK chain range multiplier over water: scales TerrainData.shock_chain_margin.
@export var shock_chain_range_multiplier: float = 1.0

@export_group("Terrain")
## Placement weight per TerrainData.id (GameConfig.terrain_types); ids not listed
## (or 0) never appear in this theme.
@export var terrain_weights: Dictionary[StringName, float] = {}


## Damage multiplier of [param element] in this stage (1 when not listed).
func damage_multiplier(element: Element.Type) -> float:
	return element_damage_multipliers[element] if element < element_damage_multipliers.size() else 1.0


## Wave-mix weight of [param data] in this stage: its base weight times the
## per-id multiplier times the multiplier of every element it is weak to.
func monster_weight(data: EnemyData) -> float:
	var result: float = data.weight * monster_weight_multipliers.get(data.id, 1.0)
	for element: Element.Type in data.weaknesses:
		if element < weakness_weight_multipliers.size():
			result *= weakness_weight_multipliers[element]
	return result
