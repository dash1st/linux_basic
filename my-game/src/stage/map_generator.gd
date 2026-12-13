class_name MapGenerator
extends RefCounted
## Pure map generation: (seed, config, theme) -> MapLayout. No nodes and no
## global randomness, so the same seed always gives the same map.
## Implements: design/combat-v2.md §3 (procedural map per stage), story-010-random-map-themes.
##
## Paths (all values from GameConfig, map_*):
##   count       = rng in [map_path_count_min, map_path_count_max]
##   start x     = sorted random x across the top at least map_path_min_spacing
##                 apart; end x likewise at the wall line, split between the two
##                 sides of the cannon clear circle; sorting keeps paths from crossing
##   control row r (of map_control_rows, y evenly from -map_path_overscan to the
##                 clear zone top): x = lerp(start, end, t) + wander in
##                 [-map_path_wander, map_path_wander] (rows 0 and last: no wander),
##                 then pushed apart to map_path_min_spacing
##   smoothing   = Catmull-Rom through the control rows (y stays monotonic), then a
##                 straight run through the clear zone down to the wall line
##   a layout is rejected (and regenerated, same path count) when any two paths get
##   closer than map_path_min_spacing or a path enters the cannon clear circle;
##   after map_generation_attempts the last one is kept.


## Builds the stage map for [param seed_value] with [param theme]'s tile counts.
static func generate(seed_value: int, config: GameConfig, theme: StageTheme) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var layout := MapLayout.new()
	layout.wall_line_y = config.wall_line_y
	layout.clear_zone_top = config.wall_line_y - config.map_wall_clear_zone
	layout.path_half_width = config.map_path_width * 0.5
	var attempts: int = maxi(config.map_generation_attempts, 1)
	var count: int = rng.randi_range(config.map_path_count_min, config.map_path_count_max)
	for attempt: int in attempts:
		layout.paths = _build_paths(config, rng, count)
		layout.attempts_used = attempt + 1
		if _is_valid(layout.paths, config):
			break
	_fill_path_cells(layout, config, theme, rng)
	_fill_ground(layout, config, theme, rng)
	_scatter_decorations(layout, config, theme, rng)
	return layout


## Leftmost and rightmost x a path centre may take.
static func _x_limits(config: GameConfig) -> Vector2:
	var inset: float = config.side_wall_width + config.map_edge_margin + config.map_path_width * 0.5
	return Vector2(inset, config.field_size.x - inset)


## Half-width of the band around the cannon's x that path ends must avoid at the
## wall line (0 when the cannon clear circle does not reach the wall line).
static func _cannon_end_half_gap(config: GameConfig) -> float:
	var radius: float = config.map_cannon_clear_radius + config.map_path_width * 0.5
	var dy: float = config.cannon_position.y - config.wall_line_y
	return sqrt(radius * radius - dy * dy) if radius > absf(dy) else 0.0


## [param count] random path polylines, sorted left to right.
static func _build_paths(config: GameConfig, rng: RandomNumberGenerator, count: int) -> Array[MapPath]:
	var limits: Vector2 = _x_limits(config)
	var spacing: float = config.map_path_min_spacing
	var starts: Array[float] = _spaced_values(count, limits.x, limits.y, spacing, rng)
	# Ends: split between the free stretches left and right of the cannon band.
	var gap: float = _cannon_end_half_gap(config)
	var left_end: float = minf(config.cannon_position.x - gap, limits.y)
	var right_start: float = maxf(config.cannon_position.x + gap, limits.x)
	var left_room: int = floori(maxf(left_end - limits.x, 0.0) / spacing) + 1 if left_end >= limits.x else 0
	var right_room: int = floori(maxf(limits.y - right_start, 0.0) / spacing) + 1 if right_start <= limits.y else 0
	var left_count: int = clampi(rng.randi_range(0, count), count - right_room, left_room)
	left_count = clampi(left_count, 0, count)
	var ends: Array[float] = _spaced_values(left_count, limits.x, left_end, spacing, rng)
	ends.append_array(_spaced_values(count - left_count, right_start, limits.y, spacing, rng))

	var rows: int = maxi(config.map_control_rows, 2)
	var top: float = -config.map_path_overscan
	var bottom: float = config.wall_line_y - config.map_wall_clear_zone
	# control[r][p] = x of path p at control row r.
	var control: Array[Array] = []
	for r: int in rows:
		var t: float = float(r) / (rows - 1)
		var row: Array[float] = []
		for p: int in count:
			var x: float = lerpf(starts[p], ends[p], t)
			if r > 0 and r < rows - 1:
				x += rng.randf_range(-config.map_path_wander, config.map_path_wander)
			row.append(clampf(x, limits.x, limits.y))
		row.sort()
		_spread(row, config.map_path_min_spacing, limits)
		control.append(row)

	var samples: int = maxi(config.map_path_samples_per_segment, 1)
	var row_step: float = (bottom - top) / (rows - 1)
	var all_points: Array[PackedVector2Array] = []
	for p: int in count:
		var points := PackedVector2Array()
		for r: int in rows - 1:
			# Catmull-Rom neighbours; the phantom row below the last continues straight down.
			var x0: float = control[maxi(r - 1, 0)][p]
			var x1: float = control[r][p]
			var x2: float = control[r + 1][p]
			var x3: float = control[mini(r + 2, rows - 1)][p]
			for s: int in samples:
				var t: float = float(s) / samples
				var x: float = 0.5 * ((2.0 * x1) + (-x0 + x2) * t
					+ (2.0 * x0 - 5.0 * x1 + 4.0 * x2 - x3) * t * t
					+ (-x0 + 3.0 * x1 - 3.0 * x2 + x3) * t * t * t)
				points.append(Vector2(clampf(x, limits.x, limits.y), top + (r + t) * row_step))
		points.append(Vector2(ends[p], bottom))
		points.append(Vector2(ends[p], config.wall_line_y))
		all_points.append(points)
	# The spline can swing neighbours a little closer than their control points:
	# re-spread every sample row (all paths share the sample heights).
	for i: int in all_points[0].size():
		var row_xs: Array[float] = []
		for p: int in count:
			row_xs.append(all_points[p][i].x)
		_spread(row_xs, config.map_path_min_spacing, limits)
		for p: int in count:
			all_points[p][i] = Vector2(row_xs[p], all_points[p][i].y)
	var paths: Array[MapPath] = []
	for points: PackedVector2Array in all_points:
		paths.append(MapPath.new(points))
	return paths


## [param count] sorted random values in [[param low], [param high]] at least
## [param spacing] apart (evenly spread when the range is too short for that).
static func _spaced_values(count: int, low: float, high: float, spacing: float,
		rng: RandomNumberGenerator) -> Array[float]:
	var values: Array[float] = []
	if count <= 0:
		return values
	var slack: float = (high - low) - spacing * (count - 1)
	if slack < 0.0:
		var step: float = (high - low) / maxi(count - 1, 1)
		for i: int in count:
			values.append(low + step * i)
		return values
	for i: int in count:
		values.append(rng.randf_range(0.0, slack))
	values.sort()
	for i: int in count:
		values[i] += low + spacing * i
	return values


## Pushes the sorted [param xs] apart to at least [param spacing] inside
## [param limits] (shifts right, then back left from the right edge).
static func _spread(xs: Array[float], spacing: float, limits: Vector2) -> void:
	for i: int in range(1, xs.size()):
		xs[i] = maxf(xs[i], xs[i - 1] + spacing)
	if xs.is_empty():
		return
	xs[xs.size() - 1] = minf(xs[xs.size() - 1], limits.y)
	for i: int in range(xs.size() - 2, -1, -1):
		xs[i] = minf(xs[i], xs[i + 1] - spacing)
	xs[0] = maxf(xs[0], limits.x)


## True when the paths keep their spacing at every sample and stay out of the cannon circle.
static func _is_valid(paths: Array[MapPath], config: GameConfig) -> bool:
	var clear: float = config.map_cannon_clear_radius + config.map_path_width * 0.5
	for path: MapPath in paths:
		if path.distance_to(config.cannon_position) < clear:
			return false
	# Every path has the same sample heights, so point i of each path lies on one row.
	for i: int in paths[0].points.size():
		for p: int in range(1, paths.size()):
			var gap: float = paths[p].points[i].x - paths[p - 1].points[i].x
			if gap < config.map_path_min_spacing and not is_equal_approx(gap, config.map_path_min_spacing):
				return false
	return true


## Marks every path-grid cell whose centre lies on a path as trail.
static func _fill_path_cells(layout: MapLayout, config: GameConfig, theme: StageTheme,
		rng: RandomNumberGenerator) -> void:
	layout.path_cell_size = config.map_path_tile_pixels * config.pixel_scale
	layout.path_columns = ceili(config.field_size.x / layout.path_cell_size)
	layout.path_rows = ceili(config.wall_line_y / layout.path_cell_size)
	layout.path_cells.resize(layout.path_columns * layout.path_rows)
	var variants: int = maxi(theme.path_textures.size() if theme != null else 1, 1)
	for row: int in layout.path_rows:
		for column: int in layout.path_columns:
			var centre: Vector2 = layout.cell_center(Vector2i(column, row))
			var value: int = 0
			if layout.is_on_path(centre):
				value = 1 + rng.randi_range(0, variants - 1)
			layout.path_cells[row * layout.path_columns + column] = value


## Picks a ground texture variant per ground cell.
static func _fill_ground(layout: MapLayout, config: GameConfig, theme: StageTheme,
		rng: RandomNumberGenerator) -> void:
	layout.ground_cell_size = config.map_ground_tile_pixels * config.pixel_scale
	layout.ground_columns = ceili(config.field_size.x / layout.ground_cell_size)
	layout.ground_rows = ceili(config.wall_line_y / layout.ground_cell_size)
	var variants: int = maxi(theme.ground_textures.size() if theme != null else 1, 1)
	for i: int in layout.ground_columns * layout.ground_rows:
		layout.ground_variants.append(rng.randi_range(0, variants - 1))


## Scatters the theme's decorations off the paths, the side walls and the wall clear zone.
static func _scatter_decorations(layout: MapLayout, config: GameConfig, theme: StageTheme,
		rng: RandomNumberGenerator) -> void:
	if theme == null or theme.decoration_textures.is_empty():
		return
	var margin: float = config.map_decoration_margin
	var min_x: float = config.side_wall_width + margin
	var max_x: float = config.field_size.x - config.side_wall_width - margin
	for i: int in theme.decoration_count:
		for attempt: int in config.map_decoration_attempts:
			var spot := Vector2(rng.randf_range(min_x, max_x), rng.randf_range(0.0, layout.clear_zone_top))
			if not layout.is_on_path(spot, margin):
				layout.decoration_positions.append(spot)
				layout.decoration_kinds.append(rng.randi_range(0, theme.decoration_textures.size() - 1))
				break
