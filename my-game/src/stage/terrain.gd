class_name Terrain
extends RefCounted
## One placed terrain feature on the stage map: its type data, centre, remaining
## health and, for AREA features, the path-grid cells it covers. Pure data; the
## TerrainField owns the placed features, TerrainView draws them, Main resolves
## their effects.
## Implements: design/combat-v2.md §3 (terrain features), story-011-terrain-features.

## Type data.
var data: TerrainData
## Centre (field px).
var position: Vector2 = Vector2.ZERO
## Remaining hit points (destructible kinds); starts at data.max_health.
var health: float = 0.0
## AREA: path-grid cells covered (each cell is one patch tile).
var cells: Array[Vector2i] = []
## Side (px) of one cell in cells.
var cell_size: float = 0.0
## Seconds of hit flash left (drawn by TerrainView).
var flash_left: float = 0.0
## True once removed from its field (broken tree, exploded barrel, expired).
var removed: bool = false
## Seconds until it expires (living terrain, story-022); below 0 = permanent.
var life_left: float = -1.0
## Cannonballs lodged in it (boulders, story-023); it glows at lodge_release_min.
var lodged_count: int = 0
## Seconds of its appear blink left (living terrain, story-022).
var appear_left: float = 0.0


## True while it blinks: appearing, or within [param blink_time] s of expiring.
func is_blinking(blink_time: float) -> bool:
	return appear_left > 0.0 or (life_left >= 0.0 and life_left < blink_time)


## A feature of [param terrain_data] centred at [param at].
func _init(terrain_data: TerrainData, at: Vector2) -> void:
	data = terrain_data
	position = at
	health = terrain_data.max_health


## Removes [param amount] health; returns true when that breaks the feature.
## Features without max_health never break.
func take_damage(amount: float) -> bool:
	if data.max_health <= 0.0:
		return false
	health -= amount
	return health <= 0.0


## Distance (px) from [param point] to the nearest covered cell (0 inside the patch,
## INF for a feature without cells).
func area_distance(point: Vector2) -> float:
	var best: float = INF
	for cell: Vector2i in cells:
		var top_left := Vector2(cell) * cell_size
		var nearest := Vector2(clampf(point.x, top_left.x, top_left.x + cell_size),
			clampf(point.y, top_left.y, top_left.y + cell_size))
		best = minf(best, nearest.distance_to(point))
	return best
