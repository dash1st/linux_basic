class_name TerrainView
extends Node2D
## Draws the stage's terrain in art pixels: AREA patches as tile cells with a
## 1-art-pixel rim and a shimmer (frames cycled every frame_time), then the solid
## features centred on their spots, lower ones in front. Hit features flash.
## Main creates it under the field and hands it each stage's TerrainField.
## Appearing and expiring features blink (terrain_blink_period, terrain_blink_alpha).
## Implements: design/combat-v2.md §3 (terrain features), story-011-terrain-features,
## story-022-living-terrain (blink), story-023-lodged-balls-release (a boulder holding
## lodge_release_min lodged balls glows: a pulsing lodge_glow_color disc behind it).

const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## Corners of the disc drawn per cell of a painted AREA patch.
const AREA_DISC_POINTS := 16

var _config: GameConfig
var _field: TerrainField
var _theme_id: StringName = &""
var _time: float = 0.0


## Injects the config (pixel scale, flash look).
func setup(config: GameConfig) -> void:
	_config = config


## Shows [param field] drawn with the art of [param theme] (null clears the view).
func show_field(field: TerrainField, theme: StageTheme) -> void:
	_field = field
	_theme_id = theme.id if theme != null else &""
	queue_redraw()


func _process(delta: float) -> void:
	if _field == null or _field.features.is_empty():
		return
	_time += delta
	for feature: Terrain in _field.features:
		feature.flash_left = maxf(feature.flash_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _config == null or _field == null:
		return
	var pixel: float = _config.pixel_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pixel, pixel))
	var solids: Array[Terrain] = []
	for feature: Terrain in _field.features:
		if feature.data.is_solid():
			solids.append(feature)
		else:
			_draw_area(feature, pixel, _alpha(feature))
	solids.sort_custom(func(a: Terrain, b: Terrain) -> bool: return a.position.y < b.position.y)
	for feature: Terrain in solids:
		var texture: Texture2D = feature.data.texture_for(_theme_id, 0)
		if texture == null:
			continue
		var tint := Color.WHITE
		if feature.flash_left > 0.0:
			tint = Color(_config.hit_flash_brightness, _config.hit_flash_brightness, _config.hit_flash_brightness)
		tint.a = _alpha(feature)
		var art_center: Vector2 = (feature.position / pixel).floor()
		if feature.lodged_count >= _config.lodge_release_min and _config.lodge_glow_period > 0.0:
			var pulse: float = 0.5 + 0.5 * sin(TAU * _time / _config.lodge_glow_period)
			var glow: Color = _config.lodge_glow_color
			glow.a *= lerpf(0.6, 1.0, pulse)
			var base: float = maxf(feature.data.radius / pixel, Art.size(texture).x * 0.5)
			draw_circle(art_center, roundf(base + 1.0 + _config.lodge_glow_pixels * pulse), glow)
		Art.draw_centered(self, texture, art_center, tint)


## Draw alpha of [param feature]: terrain_blink_alpha in the off half of each blink period.
func _alpha(feature: Terrain) -> float:
	var period: float = _config.terrain_blink_period
	if period <= 0.0 or not feature.is_blinking(_config.terrain_blink_time):
		return 1.0
	return _config.terrain_blink_alpha if fmod(_time, period) >= period * 0.5 else 1.0


## One patch: a tile per cell (shimmer frame from the clock) and a rim on every
## cell side that borders ground outside the patch, at [param alpha].
func _draw_area(feature: Terrain, pixel: float, alpha: float) -> void:
	if feature.data.area_texture != null:
		_draw_painted_area(feature, pixel, alpha)
		return
	var frame: int = floori(_time / feature.data.frame_time) if feature.data.frame_time > 0.0 else 0
	var texture: Texture2D = feature.data.texture_for(_theme_id, frame)
	var step: float = feature.cell_size / pixel
	for cell: Vector2i in feature.cells:
		var corner := Vector2(cell) * step
		if texture != null:
			Art.draw_tiled(self, texture, Rect2(corner, Vector2(step, step)), Color(1.0, 1.0, 1.0, alpha))
		for side: Vector2i in NEIGHBOURS:
			if _field.area_at_cell(cell + side) == feature:
				continue
			var rim := Rect2(corner, Vector2(step, step))
			match side:
				Vector2i.LEFT:
					rim.size.x = 1.0
				Vector2i.RIGHT:
					rim.position.x += step - 1.0
					rim.size.x = 1.0
				Vector2i.UP:
					rim.size.y = 1.0
				_:
					rim.position.y += step - 1.0
					rim.size.y = 1.0
			var rim_color: Color = feature.data.edge_color
			rim_color.a *= alpha
			draw_rect(rim, rim_color)


## A patch with a painted texture: one disc per cell (radius area_cell_round x the
## cell side, so neighbours merge into a blob with round edges), first a 1-art-pixel
## larger rim disc per cell, then the texture discs. The texture is mapped onto the
## whole field (centre-cropped, not stretched), so neighbouring discs line up.
func _draw_painted_area(feature: Terrain, pixel: float, alpha: float) -> void:
	var data: TerrainData = feature.data
	var step: float = feature.cell_size / pixel
	var radius: float = step * _config.area_cell_round
	var rim_color: Color = data.edge_color
	rim_color.a *= alpha
	for cell: Vector2i in feature.cells:
		draw_circle((Vector2(cell) + Vector2(0.5, 0.5)) * step, radius + 1.0, rim_color)
	var field: Vector2 = _config.field_size / pixel
	var source: Vector2 = data.area_texture.get_size()
	var scale: float = maxf(field.x / source.x, field.y / source.y)
	var used: Vector2 = field / scale / source
	var offset: Vector2 = (Vector2.ONE - used) * 0.5
	var shimmer: float = 0.0
	if data.frame_time > 0.0:
		shimmer = data.shimmer_amount * sin(PI * _time / data.frame_time)
	var tint := Color(1.0 + shimmer, 1.0 + shimmer, 1.0 + shimmer, alpha)
	for cell: Vector2i in feature.cells:
		var center: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * step
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i: int in AREA_DISC_POINTS:
			var point: Vector2 = center + Vector2.from_angle(TAU * i / AREA_DISC_POINTS) * radius
			points.append(point)
			uvs.append(offset + point / field * used)
		draw_colored_polygon(points, tint, uvs, data.area_texture)
