class_name ConstellationMap
extends Control
## Draws a main weapon's skill tree (design/combat-v6-skill-trees.md §2; v5 drew the
## constellation): a trunk from the start node through the tier bands (name and TP gate,
## shaded while locked), links from each node to the one it requires, nodes sized by
## kind and coloured by region with their rank, owned nodes lit, buyable ones pulsing,
## the selected one ringed. Interactive maps pan (drag), zoom (mouse wheel,
## two-finger pinch, zoom_by) and report taps on a star through node_tapped. Display
## only: the owner sets the owned, buyable and selected ids and calls queue_redraw.
## Used by the tree screen, the result screen and the armory's build view.

## A star was tapped (interactive maps only).
signal node_tapped(node: ConstellationNodeData)

## Colour per region (lit stars and owned links use them; CENTER is gold).
const REGION_COLORS: Dictionary[ConstellationNodeData.Region, Color] = {
	ConstellationNodeData.Region.CENTER: Color(1.0, 0.84, 0.43),
	ConstellationNodeData.Region.FROST: Color8(160, 230, 255),
	ConstellationNodeData.Region.FROST_CROSSBOW: Color8(120, 200, 230),
	ConstellationNodeData.Region.BALLISTA: Color8(214, 178, 120),
	ConstellationNodeData.Region.PHYSICAL: Color8(190, 198, 214),
	ConstellationNodeData.Region.HEROES: Color8(200, 150, 255),
	ConstellationNodeData.Region.WALL: Color8(176, 150, 120),
	ConstellationNodeData.Region.SHOCK: Color8(255, 220, 100),
	ConstellationNodeData.Region.TESLA: Color8(150, 170, 255),
	ConstellationNodeData.Region.FIRE: Color8(255, 140, 60),
	ConstellationNodeData.Region.FLAMETHROWER: Color8(240, 90, 70),
}
## Half the side of a node's icon tile (map units) per kind.
const KIND_RADIUS: Dictionary[ConstellationNodeData.Kind, float] = {
	ConstellationNodeData.Kind.START: 54.0,
	ConstellationNodeData.Kind.SMALL: 42.0,
	ConstellationNodeData.Kind.NOTABLE: 48.0,
	ConstellationNodeData.Kind.KEYSTONE: 52.0,
}
## Skill icons: res://assets/sprites/grok/skill_<effect>.png (ELEMENT: skill_element_<element>,
## start nodes: skill_start_<tree_main>), all lower case.
const ICON_DIR := "res://assets/sprites/grok/"
## Tile look: frame colours per state, fill, connector colours.
const TILE_FILL := Color(0.16, 0.2, 0.3)
const TILE_FILL_LOCKED := Color(0.17, 0.18, 0.22)
const FRAME_OWNED := Color(1.0, 0.8, 0.25)
const FRAME_OPEN := Color(0.92, 0.94, 1.0)
const FRAME_LOCKED := Color(0.36, 0.38, 0.45)
const FRAME_KEYSTONE := Color(0.85, 0.45, 1.0)
const ICON_LOCKED := Color(0.42, 0.42, 0.46)
const LINE_OWNED := Color(1.0, 0.78, 0.2)
const LINE_OPEN := Color(0.78, 0.8, 0.86)
const LINE_LOCKED := Color(0.26, 0.27, 0.32)
## Tint over the background painting (dims it so the tiles stand out).
const BACKGROUND_TINT := Color(0.55, 0.55, 0.6)
const LINK_OWNED_WIDTH := 5.0
const LINK_WIDTH := 2.5
const DIM_COLOR := Color(0.32, 0.34, 0.42)
const LINK_DIM := Color(0.3, 0.32, 0.4, 0.8)
const LINK_OPEN := Color(0.85, 0.86, 0.9, 0.7)
const OUTLINE := Color(0.1, 0.11, 0.17)
const SELECT_COLOR := Color.WHITE
## Map units of margin around the nodes (fit() and panning).
const MAP_MARGIN := 120.0
## Tier band names (ConstellationNodeData.Tier order).
const TIER_NAMES: Array[String] = ["1단 기본", "2단 핵심", "3단 영웅 협공", "4단 숙련", "5단 궁극"]
## Map units above a tier's first row where its band starts.
const TIER_BAND_TOP := 90.0
const TRUNK_COLOR := Color(0.55, 0.45, 0.3)
const LOCKED_SHADE := Color(0.0, 0.0, 0.0, 0.35)
const ZOOM_MIN := 0.3
const ZOOM_MAX := 2.0
## A release within this many px of the press is a tap.
const TAP_SLOP := 14.0
## Extra px around a star that still counts as tapping it.
const TAP_MARGIN := 14.0

## The stars to draw (map order).
var nodes: Array[ConstellationNodeData] = []
var owned_ids: Dictionary[StringName, bool] = {}
var buyable_ids: Dictionary[StringName, bool] = {}
var selected_id: StringName = &""
## Rank per owned node id (ranks over 1 are drawn as "rank/max").
var ranks: Dictionary[StringName, int] = {}
## TP gate per tier and the TP spent in the tree (tier bands; empty = no bands).
var tier_points: Array[int] = []
var spent: int = 0
## Whether drags, wheel, pinch and taps are handled.
var interactive: bool = true
## Background painting behind the map (fixed while panning); null = plain panel.
var background: Texture2D
## Whether notable and keystone names are drawn (when zoomed in enough).
var show_names: bool = true
## Screen px per map unit.
var zoom: float = 0.6
## Map point shown at the control's centre.
var focus: Vector2 = Vector2.ZERO

var _by_id: Dictionary[StringName, ConstellationNodeData] = {}
var _pulse: float = 0.0
var _press_at: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_moved: bool = false
var _touches: Dictionary[int, Vector2] = {}
var _pinch_distance: float = 0.0
var _bounds := Rect2()
var _icons: Dictionary[String, Texture2D] = {}
var _box := StyleBoxFlat.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE


## Sets the stars to draw (keeps the view).
func set_nodes(list: Array[ConstellationNodeData]) -> void:
	nodes = list
	_by_id.clear()
	_bounds = Rect2()
	for i: int in nodes.size():
		_by_id[nodes[i].id] = nodes[i]
		_bounds = Rect2(nodes[i].position, Vector2.ZERO) if i == 0 else _bounds.expand(nodes[i].position)
	_bounds = _bounds.grow(MAP_MARGIN)
	queue_redraw()


## Zooms so the whole map fits and centres it.
func fit() -> void:
	focus = _bounds.get_center()
	zoom = clampf(minf(size.x / maxf(_bounds.size.x, 1.0), size.y / maxf(_bounds.size.y, 1.0)),
		ZOOM_MIN, ZOOM_MAX)
	queue_redraw()


## Centres the view on map point [param at] at [param new_zoom].
func look_at_point(at: Vector2, new_zoom: float) -> void:
	focus = at
	zoom = clampf(new_zoom, ZOOM_MIN, ZOOM_MAX)
	queue_redraw()


## Multiplies the zoom by [param factor] around the view centre.
func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
	queue_redraw()


## Screen position (local) of map point [param at].
func to_screen(at: Vector2) -> Vector2:
	return size * 0.5 + (at - focus) * zoom


## The star under local point [param at] (null = none).
func node_at(at: Vector2) -> ConstellationNodeData:
	var best: ConstellationNodeData = null
	var best_distance: float = INF
	for node: ConstellationNodeData in nodes:
		var distance: float = to_screen(node.position).distance_to(at)
		if distance <= _radius(node) + TAP_MARGIN and distance < best_distance:
			best = node
			best_distance = distance
	return best


func _process(delta: float) -> void:
	if not is_visible_in_tree() or buyable_ids.is_empty():
		return
	_pulse = fmod(_pulse + delta * 3.0, TAU)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			_zoom_at(1.15, button.position)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			_zoom_at(1.0 / 1.15, button.position)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_dragging = true
				_drag_moved = false
				_press_at = button.position
			else:
				if _dragging and not _drag_moved and _touches.size() < 2:
					var node: ConstellationNodeData = node_at(button.position)
					if node != null:
						node_tapped.emit(node)
				_dragging = false
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging and _touches.size() < 2:
		if motion.position.distance_to(_press_at) > TAP_SLOP:
			_drag_moved = true
		if _drag_moved:
			focus -= motion.relative / zoom
			_clamp_focus()
			queue_redraw()
		accept_event()


func _input(event: InputEvent) -> void:
	# Pinch: raw touches (mouse emulation only carries the first finger).
	if not interactive or not is_visible_in_tree():
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and get_global_rect().has_point(touch.position):
			_touches[touch.index] = touch.position
		else:
			_touches.erase(touch.index)
		_pinch_distance = _touch_spread()
		if _touches.size() >= 2:
			_drag_moved = true
		return
	var drag := event as InputEventScreenDrag
	if drag != null and _touches.has(drag.index):
		_touches[drag.index] = drag.position
		if _touches.size() >= 2:
			var spread: float = _touch_spread()
			if _pinch_distance > 0.0 and spread > 0.0:
				var mid: Vector2 = _touch_mid() - get_global_rect().position
				_zoom_at(spread / _pinch_distance, mid)
			_pinch_distance = spread


func _touch_spread() -> float:
	if _touches.size() < 2:
		return 0.0
	var points: Array = _touches.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	return a.distance_to(b)


func _touch_mid() -> Vector2:
	var points: Array = _touches.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	return (a + b) * 0.5


## Zooms by [param factor] keeping the map point under local [param at] in place.
func _zoom_at(factor: float, at: Vector2) -> void:
	var before: Vector2 = focus + (at - size * 0.5) / zoom
	zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
	focus = before - (at - size * 0.5) / zoom
	_clamp_focus()
	queue_redraw()


func _clamp_focus() -> void:
	focus = focus.clamp(_bounds.position, _bounds.end)


func _radius(node: ConstellationNodeData) -> float:
	return maxf(KIND_RADIUS[node.kind] * zoom, 3.0)


func _draw() -> void:
	if background != null:
		var source: Vector2 = background.get_size()
		var cover: float = maxf(size.x / source.x, size.y / source.y)
		var used: Vector2 = size / cover
		draw_texture_rect_region(background, Rect2(Vector2.ZERO, size), Rect2((source - used) * 0.5, used),
			BACKGROUND_TINT)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.11, 0.6))
	var font: Font = get_theme_default_font()
	_draw_bands(font)
	var drawn: Dictionary[String, bool] = {}
	for node: ConstellationNodeData in nodes:
		for link_id: StringName in node.links:
			var other: ConstellationNodeData = _by_id.get(link_id)
			if other == null:
				continue
			var key: String = "%s|%s" % ([node.id, other.id] if String(node.id) < String(other.id)
				else [other.id, node.id])
			if drawn.has(key):
				continue
			drawn[key] = true
			_draw_link(node, other)
	for node: ConstellationNodeData in nodes:
		_draw_star(node, font)


## Trunk and tier bands: a line from the start down the middle, and per tier a header
## with its TP gate, shaded while the tree's spent TP are below it.
func _draw_bands(font: Font) -> void:
	if tier_points.is_empty() or nodes.is_empty():
		return
	var tops: Dictionary[int, float] = {}
	var start: Vector2 = Vector2.ZERO
	for node: ConstellationNodeData in nodes:
		if node.kind == ConstellationNodeData.Kind.START:
			start = node.position
			continue
		tops[node.tier] = minf(tops.get(node.tier, INF), node.position.y)
	var bottom: float = _bounds.end.y - MAP_MARGIN
	draw_line(to_screen(start), to_screen(Vector2(start.x, bottom)), TRUNK_COLOR, maxf(12.0 * zoom, 2.0), true)
	for node: ConstellationNodeData in nodes:
		if node.requires == &"" and node.kind != ConstellationNodeData.Kind.START:
			draw_line(to_screen(Vector2(start.x, node.position.y)), to_screen(node.position), TRUNK_COLOR,
				maxf(10.0 * zoom, 1.5), true)
	var font_size: int = clampi(roundi(22.0 * zoom), 11, 26)
	for tier: int in tops:
		var top: float = tops[tier] - TIER_BAND_TOP
		var next_top: float = tops.get(tier + 1, bottom + MAP_MARGIN) - TIER_BAND_TOP
		var gate: int = tier_points[tier] if tier < tier_points.size() else 0
		var band := Rect2(to_screen(Vector2(_bounds.position.x, top)),
			Vector2(_bounds.size.x * zoom, (next_top - top) * zoom))
		if spent < gate:
			draw_rect(band, LOCKED_SHADE)
		draw_line(band.position, band.position + Vector2(band.size.x, 0.0), TRUNK_COLOR, 2.0)
		var title: String = TIER_NAMES[tier] if tier < TIER_NAMES.size() else ""
		if gate > 0:
			title += "  ·  %d포인트%s" % [gate, "" if spent >= gate else " 필요"]
		# Keep the header on screen when the map is panned or zoomed past its left edge.
		var at := Vector2(maxf(band.position.x, 0.0) + 12.0, band.position.y + font_size + 6.0)
		draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, OUTLINE)
		draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color(1.0, 0.84, 0.43) if spent >= gate else Color(0.6, 0.6, 0.66))


## A connector between two linked nodes: down from the upper one, across, down into the
## lower one (an elbow, like a tree diagram), outlined; gold when both are owned.
func _draw_link(a: ConstellationNodeData, b: ConstellationNodeData) -> void:
	var top: ConstellationNodeData = a if a.position.y <= b.position.y else b
	var low: ConstellationNodeData = b if top == a else a
	var color: Color = LINE_LOCKED
	if owned_ids.has(a.id) and owned_ids.has(b.id):
		color = LINE_OWNED
	elif owned_ids.has(top.id):
		color = LINE_OPEN
	var from: Vector2 = to_screen(top.position)
	var to: Vector2 = to_screen(low.position)
	var points := PackedVector2Array([from])
	if absf(from.x - to.x) > 1.0:
		var mid_y: float = lerpf(from.y + _radius(top), to.y - _radius(low), 0.5)
		points.append(Vector2(from.x, mid_y))
		points.append(Vector2(to.x, mid_y))
	points.append(to)
	var width: float = maxf(10.0 * zoom, 2.0)
	draw_polyline(points, OUTLINE, width + maxf(4.0 * zoom, 1.5), false)
	draw_polyline(points, color, width, false)
	for corner: Vector2 in points:
		draw_rect(Rect2(corner - Vector2.ONE * width * 0.5, Vector2.ONE * width), color)


## A node as an icon tile: frame by state (gold owned, bright and pulsing buyable, grey
## locked; keystones purple), the skill icon (greyed while locked), a rank pill under it,
## a white ring when selected and, zoomed in, the name below.
func _draw_star(node: ConstellationNodeData, font: Font) -> void:
	var at: Vector2 = to_screen(node.position)
	var half: float = _radius(node)
	if not Rect2(Vector2.ZERO, size).grow(half + 60.0).has_point(at):
		return
	var owned: bool = owned_ids.has(node.id)
	var buyable: bool = buyable_ids.has(node.id)
	var tile := Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	var corner: float = half * 0.22
	var frame: Color = FRAME_OWNED if owned else (FRAME_OPEN if buyable else FRAME_LOCKED)
	if node.kind == ConstellationNodeData.Kind.KEYSTONE and not owned:
		frame = FRAME_KEYSTONE if buyable else FRAME_KEYSTONE.darkened(0.45)
	if buyable:
		var glow: float = 0.5 + 0.5 * sin(_pulse)
		_draw_round_rect(tile.grow(4.0 + 5.0 * glow), corner + 6.0, Color(frame, 0.2 + 0.35 * glow))
	if node.id == selected_id:
		_draw_round_rect(tile.grow(maxf(9.0 * zoom, 4.0)), corner + 8.0, SELECT_COLOR)
	_draw_round_rect(tile.grow(2.0), corner + 2.0, OUTLINE)
	_draw_round_rect(tile, corner, frame)
	var border: float = maxf(half * 0.12, 2.0)
	var inner: Rect2 = tile.grow(-border)
	_draw_round_rect(inner, maxf(corner - border, 1.0), TILE_FILL if owned or buyable else TILE_FILL_LOCKED)
	var icon: Texture2D = _icon(node)
	var icon_rect: Rect2 = inner.grow(-half * 0.06)
	if icon != null:
		var tint: Color = Color.WHITE if owned or buyable else ICON_LOCKED
		var source: Vector2 = icon.get_size()
		var fit: float = minf(icon_rect.size.x / source.x, icon_rect.size.y / source.y)
		var drawn: Vector2 = source * fit
		draw_texture_rect(icon, Rect2(icon_rect.get_center() - drawn * 0.5, drawn), false, tint)
	else:
		draw_circle(inner.get_center(), half * 0.45, REGION_COLORS[node.region] if owned or buyable else DIM_COLOR)
	if node.max_rank > 1 and zoom >= 0.3:
		var rank_size: int = clampi(roundi(17.0 * zoom), 9, 22)
		var rank_text: String = "%d/%d" % [ranks.get(node.id, 0), node.max_rank]
		var pill_w: float = rank_size * 2.6
		var pill := Rect2(Vector2(at.x - pill_w * 0.5, tile.end.y - rank_size * 0.6), Vector2(pill_w, rank_size * 1.2))
		_draw_round_rect(pill, pill.size.y * 0.5, OUTLINE)
		draw_string(font, Vector2(pill.position.x, pill.position.y + rank_size * 0.95), rank_text,
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, rank_size, FRAME_OWNED if owned else Color.WHITE)
	if show_names and zoom >= 0.9:
		var font_size: int = clampi(roundi(15.0 * zoom), 10, 20)
		var width: float = 150.0 * zoom
		var name_at := at + Vector2(-width * 0.5, half + font_size * 1.6)
		draw_string_outline(font, name_at, node.display_name, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 5, OUTLINE)
		draw_string(font, name_at, node.display_name, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
			Color.WHITE if owned or buyable else Color(0.7, 0.72, 0.78))


## The icon texture of [param node] (cached; null when that icon file does not exist yet).
func _icon(node: ConstellationNodeData) -> Texture2D:
	var key: String
	if node.kind == ConstellationNodeData.Kind.START:
		key = "start_" + String(node.tree_main)
	elif node.effect == ConstellationNodeData.Effect.ELEMENT:
		key = "element_" + String(Element.Type.keys()[node.element])
	else:
		key = String(ConstellationNodeData.Effect.keys()[node.effect])
	key = key.to_lower()
	if not _icons.has(key):
		var path: String = ICON_DIR + "skill_" + key + ".png"
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]


## Filled rounded rectangle.
func _draw_round_rect(rect: Rect2, radius: float, color: Color) -> void:
	_box.bg_color = color
	_box.set_corner_radius_all(roundi(minf(radius, minf(rect.size.x, rect.size.y) * 0.5)))
	_box.anti_aliasing = true
	draw_style_box(_box, rect)


func _draw_diamond(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, OUTLINE, 2.0, true)
