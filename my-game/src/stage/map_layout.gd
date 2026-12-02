class_name MapLayout
extends RefCounted
## Result of MapGenerator for one stage: the monster paths, the path-tile mask
## (the trail drawn as tile chains), ground tile variants and decoration spots,
## plus the queries terrain placement (story-011) needs: on/off path, wall clear
## zone, cell lookups. Pure data, no nodes.
## Implements: design/combat-v2.md §3 (procedural map), story-010-random-map-themes.

## Monster paths, left to right.
var paths: Array[MapPath] = []
## Half the trail width (px): a point closer than this to a path polyline is on it.
var path_half_width: float = 0.0
## Side (px) of one path-mask cell.
var path_cell_size: float = 0.0
## Path-mask grid width in cells (the grid covers the field down to the wall line).
var path_columns: int = 0
## Path-mask grid height in cells.
var path_rows: int = 0
## Per cell (row-major): 0 = off path, otherwise 1 + index of the theme's trail tile.
var path_cells: PackedByteArray = PackedByteArray()
## Side (px) of one ground cell.
var ground_cell_size: float = 0.0
## Ground grid width in cells.
var ground_columns: int = 0
## Ground grid height in cells.
var ground_rows: int = 0
## Ground texture index per ground cell (row-major).
var ground_variants: PackedByteArray = PackedByteArray()
## Decoration centres (field px).
var decoration_positions: PackedVector2Array = PackedVector2Array()
## Texture index (theme decoration_textures) of each decoration.
var decoration_kinds: PackedByteArray = PackedByteArray()
## Y (px) where the clear zone above the wall begins; paths run straight below it.
var clear_zone_top: float = 0.0
## Y (px) of the wall line, where the paths end.
var wall_line_y: float = 0.0
## Generator attempts used before the layout met every constraint (debug).
var attempts_used: int = 0


## True when [param point] is within the trail width plus [param margin] of any path.
func is_on_path(point: Vector2, margin: float = 0.0) -> bool:
	return nearest_path_distance(point) <= path_half_width + margin


## Distance (px) from [param point] to the nearest path polyline.
func nearest_path_distance(point: Vector2) -> float:
	var best: float = INF
	for path: MapPath in paths:
		best = minf(best, path.distance_to(point))
	return best


## Index of the path nearest to [param point] (-1 when there are none).
func nearest_path_index(point: Vector2) -> int:
	var best: float = INF
	var index: int = -1
	for i: int in paths.size():
		var distance: float = paths[i].distance_to(point)
		if distance < best:
			best = distance
			index = i
	return index


## True inside the clear zone above the wall (between clear_zone_top and the wall line).
func is_in_wall_clear_zone(point: Vector2) -> bool:
	return point.y >= clear_zone_top and point.y <= wall_line_y


## Path-mask cell holding [param point] (may lie outside the grid).
func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / path_cell_size), floori(point.y / path_cell_size))


## Field-px centre of path-mask cell [param cell].
func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * path_cell_size


## True when path-mask cell [param cell] is drawn as trail (false outside the grid).
func is_path_cell(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= path_columns or cell.y >= path_rows:
		return false
	return path_cells[cell.y * path_columns + cell.x] != 0
