class_name TerrainView
extends Node2D
## Draws the stage's terrain in art pixels: AREA patches as tile cells with a
## 1-art-pixel rim and a shimmer (frames cycled every frame_time), then the solid
## features centred on their spots, lower ones in front. Hit features flash.
## Main creates it under the field and hands it each stage's TerrainField.
## Implements: design/combat-v2.md §3 (terrain features), story-011-terrain-features.

const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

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
			_draw_area(feature, pixel)
	solids.sort_custom(func(a: Terrain, b: Terrain) -> bool: return a.position.y < b.position.y)
	for feature: Terrain in solids:
		var texture: Texture2D = feature.data.texture_for(_theme_id, 0)
		if texture == null:
			continue
		var tint := Color.WHITE
		if feature.flash_left > 0.0:
			tint = Color(_config.hit_flash_brightness, _config.hit_flash_brightness, _config.hit_flash_brightness)
		draw_texture(texture, (feature.position / pixel).floor() - (texture.get_size() * 0.5).floor(), tint)


## One patch: a tile per cell (shimmer frame from the clock) and a rim on every
## cell side that borders ground outside the patch.
func _draw_area(feature: Terrain, pixel: float) -> void:
	var frame: int = floori(_time / feature.data.frame_time) if feature.data.frame_time > 0.0 else 0
	var texture: Texture2D = feature.data.texture_for(_theme_id, frame)
	var step: float = feature.cell_size / pixel
	for cell: Vector2i in feature.cells:
		var corner := Vector2(cell) * step
		if texture != null:
			draw_texture_rect(texture, Rect2(corner, Vector2(step, step)), true)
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
			draw_rect(rim, feature.data.edge_color)
