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
## Star radius (map units) per kind.
const KIND_RADIUS: Dictionary[ConstellationNodeData.Kind, float] = {
	ConstellationNodeData.Kind.START: 28.0,
	ConstellationNodeData.Kind.SMALL: 22.0,
	ConstellationNodeData.Kind.NOTABLE: 17.0,
	ConstellationNodeData.Kind.KEYSTONE: 28.0,
}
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
	draw_line(to_screen(start), to_screen(Vector2(start.x, bottom)), TRUNK_COLOR, maxf(8.0 * zoom, 2.0), true)
	for node: ConstellationNodeData in nodes:
		if node.requires == &"" and node.kind != ConstellationNodeData.Kind.START:
			draw_line(to_screen(Vector2(start.x, node.position.y)), to_screen(node.position), TRUNK_COLOR,
				maxf(4.0 * zoom, 1.5), true)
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


func _draw_link(a: ConstellationNodeData, b: ConstellationNodeData) -> void:
	var a_owned: bool = owned_ids.has(a.id)
	var b_owned: bool = owned_ids.has(b.id)
	var color: Color = LINK_DIM
	var width: float = LINK_WIDTH
	if a_owned and b_owned:
		color = REGION_COLORS[b.region if b.region != ConstellationNodeData.Region.CENTER else a.region]
		width = LINK_OWNED_WIDTH
	elif a_owned or b_owned:
		color = LINK_OPEN
	draw_line(to_screen(a.position), to_screen(b.position), color, maxf(width * minf(zoom * 1.4, 1.0), 1.5),
		true)


func _draw_star(node: ConstellationNodeData, font: Font) -> void:
	var at: Vector2 = to_screen(node.position)
	var radius: float = _radius(node)
	if not Rect2(Vector2.ZERO, size).grow(radius + 60.0).has_point(at):
		return
	var region_color: Color = REGION_COLORS[node.region]
	var owned: bool = owned_ids.has(node.id)
	var buyable: bool = buyable_ids.has(node.id)
	if buyable:
		var glow: float = 0.5 + 0.5 * sin(_pulse)
		draw_circle(at, radius + 4.0 + 3.0 * glow, Color(region_color, 0.25 + 0.3 * glow))
	draw_circle(at, radius + 2.0, OUTLINE)
	var fill: Color = region_color if owned else (region_color.darkened(0.55) if buyable else DIM_COLOR)
	match node.kind:
		ConstellationNodeData.Kind.KEYSTONE:
			_draw_diamond(at, radius, fill)
		ConstellationNodeData.Kind.START:
			draw_circle(at, radius, fill)
			draw_circle(at, radius * 0.45, OUTLINE)
		_:
			draw_circle(at, radius, fill)
	if node.kind == ConstellationNodeData.Kind.NOTABLE:
		draw_arc(at, radius - 3.0, 0.0, TAU, 24, OUTLINE, 2.0, true)
	if node.id == selected_id:
		draw_arc(at, radius + 6.0, 0.0, TAU, 32, SELECT_COLOR, 3.0, true)
	if node.max_rank > 1 and zoom >= 0.35:
		var rank_size: int = clampi(roundi(15.0 * zoom), 9, 20)
		var rank_text: String = "%d/%d" % [ranks.get(node.id, 0), node.max_rank]
		var rank_at: Vector2 = at + Vector2(-radius * 1.4, rank_size * 0.35)
		draw_string_outline(font, rank_at, rank_text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.8,
			rank_size, 4, OUTLINE)
		draw_string(font, rank_at, rank_text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.8, rank_size,
			Color.WHITE)
	if show_names and zoom >= 0.45:
		var font_size: int = clampi(roundi(16.0 * zoom), 10, 20)
		var text_color: Color = region_color if owned or buyable else Color(0.7, 0.72, 0.78)
		var width: float = 130.0 * maxf(zoom, 1.0)
		draw_string_outline(font, at + Vector2(-width * 0.5, radius + font_size + 2.0), node.display_name,
			HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 5, OUTLINE)
		draw_string(font, at + Vector2(-width * 0.5, radius + font_size + 2.0), node.display_name,
			HORIZONTAL_ALIGNMENT_CENTER, width, font_size, text_color)


func _draw_diamond(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, OUTLINE, 2.0, true)
