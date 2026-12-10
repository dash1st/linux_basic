class_name TerrainData
extends Resource
## One terrain feature type (boulder, tree, cactus, water, ice, lava, barrel, crystal...).
## Every number and the art live here; one .tres per type in assets/data/terrain/,
## listed in GameConfig.terrain_types and weighted per theme by StageTheme.terrain_weights.
## Solid kinds sit off the paths and interact with cannonballs (Main resolves it);
## AREA kinds cover a blob of path-grid cells, may sit on paths and act on the
## monsters inside them (speed, FROST duration, damage ticks, SHOCK chains).
## Implements: design/combat-v2.md §3 (terrain features), story-011-terrain-features.

## How a feature interacts with cannonballs and monsters.
enum Kind {
	BOULDER, ## Solid: reflects cannonballs (counts as a bounce).
	TREE, ## Solid, destructible: takes ball damage and stops the ball unless that hit breaks it.
	BARREL, ## Solid: a ball hit makes it explode (element damage in effect_radius), then it is gone.
	CRYSTAL, ## Passable: a ball passing through takes its element for the rest of its flight.
	AREA, ## Ground patch (water, bog, ice, lava): acts on the monsters standing in it.
}

@export_group("Identity")
## Id used for the theme weights (StageTheme.terrain_weights) and in logs.
@export var id: StringName = &""
## Behaviour of the feature (see Kind).
@export var kind: Kind = Kind.BOULDER

@export_group("Look")
## Sprite (solids, centred on the feature) or ground tile (AREA, one per covered
## cell); several entries cycle every frame_time s (the water shimmer).
@export var frames: Array[Texture2D] = []
## Per-theme sprite replacing frames (e.g. a sandstone boulder in the desert).
@export var theme_frames: Dictionary[StringName, Texture2D] = {}
## Seconds per frame when frames has more than one entry.
@export var frame_time: float = 0.5
## AREA: painted texture covering the whole field; each patch shows its own part of
## it through round cells (soft blob edges). When set, frames are not used.
@export var area_texture: Texture2D
## AREA with area_texture: brightness swing of the shimmer (0.06 = +/- 6 %), one
## cycle every 2 x frame_time s.
@export var shimmer_amount: float = 0.06
## AREA: colour of the 1-art-pixel rim drawn where the patch meets other ground.
@export var edge_color: Color = Color8(26, 28, 44)
## Colours of the pixel debris burst when the feature breaks (TREE).
@export var debris_colors: PackedColorArray = PackedColorArray([Color8(110, 72, 48), Color8(78, 150, 74)])

@export_group("Placement")
## Solids: collision radius (px) against cannonballs. AREA: radius (px) of the covered blob.
@export var radius: float = 24.0
## True for features monsters may walk through (AREA); solids never sit on a path.
@export var may_sit_on_path: bool = false
## AREA: random +/- px added to the radius per cell, so patches are not perfect circles.
@export var area_edge_jitter: float = 0.0

@export_group("Health")
## TREE: hit points; ball hits remove the ball's base damage.
@export var max_health: float = 0.0

@export_group("Element")
## Element of the feature: the crystal's ball element, the barrel's blast, the lava's ticks.
@export var element: Element.Type = Element.Type.PHYSICAL
## BARREL: blast damage. AREA: damage per tick to monsters inside (0 = none). Before matchups.
@export var damage: float = 0.0
## BARREL: blast radius (px) from the barrel's centre to a monster's edge.
@export var effect_radius: float = 0.0
## AREA: seconds between damage ticks while a monster stays inside.
@export var tick_interval: float = 0.0
## AREA: monsters resisting this element take no tick damage (fire monsters on lava).
@export var immune_if_resists: bool = false

@export_group("Area")
## AREA: speed multiplier for monsters inside (0.7 = 30 % slower, 1.25 = 25 % faster).
@export var speed_multiplier: float = 1.0
## AREA: FROST slow durations applied to monsters inside are multiplied by this.
@export var frost_duration_multiplier: float = 1.0
## AREA: a SHOCK hit on a monster inside chains to every monster in the same patch.
@export var shock_chain: bool = false
## AREA: monsters this many px outside the patch still count as in it for the chain
## (scaled by StageTheme.shock_chain_range_multiplier).
@export var shock_chain_margin: float = 0.0
## AREA: chained SHOCK damage = the hit's base damage x this.
@export var shock_chain_damage_ratio: float = 1.0


## True for every kind except AREA (solids interact with cannonballs).
func is_solid() -> bool:
	return kind != Kind.AREA


## Texture of [param frame] in the theme [param theme_id] (the theme sprite wins);
## null when no art is set.
func texture_for(theme_id: StringName, frame: int) -> Texture2D:
	if theme_frames.has(theme_id):
		return theme_frames[theme_id]
	if frames.is_empty():
		return null
	return frames[posmod(frame, frames.size())]
