class_name TerrainField
extends RefCounted
## The terrain features of one stage map: seeded, theme-weighted placement and the
## lookups Main needs (which area a point is in, the live feature list).
## Implements: design/combat-v2.md §3 (terrain features, placement), story-011-terrain-features.
##
## Placement (all values from GameConfig terrain_*, weights from StageTheme.terrain_weights):
##   count  = rng in [terrain_count_min, terrain_count_max]
##   type   = weighted pick among GameConfig.terrain_types with a theme weight above 0
##   spot   = up to terrain_placement_attempts random centres inside the side walls
##            (terrain_edge_margin) and between terrain_top_margin and the wall clear zone;
##            rejected when a solid touches a path (radius + terrain_path_margin), the
##            spot is inside the cannon clear circle, or it is closer than
##            r1 + r2 + terrain_min_spacing to a placed feature. A feature that finds
##            no spot is skipped.
##   AREA   = the path-grid cells whose centre lies within radius +/- area_edge_jitter.

## Placed features still on the map (removed ones are erased).
var features: Array[Terrain] = []

var _layout: MapLayout
## AREA cell -> the feature covering it.
var _area_cells: Dictionary[Vector2i, Terrain] = {}


## An empty field on [param layout] (its path grid sizes the AREA cells).
func _init(layout: MapLayout) -> void:
	_layout = layout


## Places the terrain of one stage for [param seed_value]; same seed, same field.
static func generate(seed_value: int, config: GameConfig, theme: StageTheme,
		layout: MapLayout) -> TerrainField:
	var field := TerrainField.new(layout)
	if theme == null:
		return field
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var types: Array[TerrainData] = theme_types(config, theme)
	var weights: PackedFloat32Array = theme_weights(types, theme)
	if types.is_empty():
		return field
	var count: int = rng.randi_range(config.terrain_count_min, config.terrain_count_max)
	var min_x: float = config.side_wall_width + config.terrain_edge_margin
	var max_x: float = config.field_size.x - config.side_wall_width - config.terrain_edge_margin
	for i: int in count:
		var data: TerrainData = types[rng.rand_weighted(weights)]
		for attempt: int in config.terrain_placement_attempts:
			var spot := Vector2(rng.randf_range(min_x + data.radius, max_x - data.radius),
				rng.randf_range(config.terrain_top_margin + data.radius, layout.clear_zone_top - data.radius))
			if field.can_place(data, spot, config):
				field.place(data, spot, rng)
				break
	return field


## Terrain types of [param config] with a weight above 0 in [param theme].
static func theme_types(config: GameConfig, theme: StageTheme) -> Array[TerrainData]:
	var types: Array[TerrainData] = []
	if theme == null:
		return types
	for data: TerrainData in config.terrain_types:
		if data != null and theme.terrain_weights.get(data.id, 0.0) > 0.0:
			types.append(data)
	return types


## The [param theme] weight of each entry of [param types] (for rand_weighted).
static func theme_weights(types: Array[TerrainData], theme: StageTheme) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	for data: TerrainData in types:
		weights.append(theme.terrain_weights.get(data.id, 0.0))
	return weights


## True when a [param data] feature centred at [param spot] keeps every placement rule
## (see the class description).
func can_place(data: TerrainData, spot: Vector2, config: GameConfig) -> bool:
	if not data.may_sit_on_path and _layout.is_on_path(spot, data.radius + config.terrain_path_margin):
		return false
	if spot.distance_to(config.cannon_position) < config.map_cannon_clear_radius + data.radius:
		return false
	if spot.y + data.radius > _layout.clear_zone_top:
		return false
	for other: Terrain in features:
		if spot.distance_to(other.position) < data.radius + other.data.radius + config.terrain_min_spacing:
			return false
	return true


## Adds a [param data] feature at [param at] without checking the placement rules and
## returns it. AREA cells already covered by another patch stay with that patch;
## [param rng] jitters the patch edge (null = a plain disc).
func place(data: TerrainData, at: Vector2, rng: RandomNumberGenerator = null) -> Terrain:
	var feature := Terrain.new(data, at)
	feature.cell_size = _layout.path_cell_size
	if not data.is_solid():
		var reach: float = data.radius + data.area_edge_jitter
		var first: Vector2i = _layout.cell_of(at - Vector2(reach, reach))
		var last: Vector2i = _layout.cell_of(at + Vector2(reach, reach))
		for row: int in range(maxi(first.y, 0), mini(last.y, _layout.path_rows - 1) + 1):
			for column: int in range(maxi(first.x, 0), mini(last.x, _layout.path_columns - 1) + 1):
				var cell := Vector2i(column, row)
				var jitter: float = rng.randf_range(-data.area_edge_jitter, data.area_edge_jitter) \
					if rng != null else 0.0
				if _layout.cell_center(cell).distance_to(at) <= data.radius + jitter \
						and not _area_cells.has(cell):
					feature.cells.append(cell)
					_area_cells[cell] = feature
	features.append(feature)
	return feature


## Y (px) where the wall clear zone begins on this field's map (nothing is placed below it).
func clear_zone_top() -> float:
	return _layout.clear_zone_top


## Takes [param feature] off the map (broken or exploded).
func remove(feature: Terrain) -> void:
	feature.removed = true
	features.erase(feature)
	for cell: Vector2i in feature.cells:
		if _area_cells.get(cell) == feature:
			_area_cells.erase(cell)


## AREA feature under [param point], or null.
func area_at(point: Vector2) -> Terrain:
	return area_at_cell(_layout.cell_of(point))


## AREA feature covering path-grid [param cell], or null.
func area_at_cell(cell: Vector2i) -> Terrain:
	return _area_cells.get(cell)
