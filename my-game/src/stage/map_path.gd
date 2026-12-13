class_name MapPath
extends RefCounted
## One monster path: a dense polyline (field px) from above the top edge to the
## wall line, with cumulative arc lengths so walkers move by distance.
## Beyond either end, positions continue along the end segment's direction.
## Implements: design/combat-v2.md §3 (procedural map), story-010-random-map-themes.

## Polyline points in field coordinates, top to bottom (y never decreases).
var points: PackedVector2Array
## Arc length (px) from the first point to each point.
var cumulative: PackedFloat32Array = PackedFloat32Array()
## Total arc length (px).
var length: float = 0.0


## Builds the path from [param path_points] (at least two, top to bottom).
func _init(path_points: PackedVector2Array) -> void:
	points = path_points
	cumulative.resize(points.size())
	for i: int in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
		cumulative[i] = length


## Position at arc length [param distance]; extrapolates past either end.
func sample(distance: float) -> Vector2:
	var i: int = _segment_at(distance)
	var segment_length: float = cumulative[i + 1] - cumulative[i]
	var t: float = (distance - cumulative[i]) / segment_length if segment_length > 0.0 else 0.0
	return points[i] + (points[i + 1] - points[i]) * t


## Unit walking direction at arc length [param distance].
func tangent(distance: float) -> Vector2:
	var i: int = _segment_at(distance)
	return (points[i + 1] - points[i]).normalized()


## Arc length where the path first reaches height [param y]; extrapolated along
## the first segment when [param y] lies above the start.
func distance_at_y(y: float) -> float:
	if y <= points[0].y:
		var first_dir: Vector2 = tangent(0.0)
		return (y - points[0].y) / first_dir.y if first_dir.y > 0.0 else 0.0
	for i: int in range(1, points.size()):
		if points[i].y >= y:
			var span: float = points[i].y - points[i - 1].y
			var t: float = (y - points[i - 1].y) / span if span > 0.0 else 0.0
			return lerpf(cumulative[i - 1], cumulative[i], t)
	return length


## X of the path at height [param y] (clamped to the path's ends).
func x_at_y(y: float) -> float:
	return sample(clampf(distance_at_y(y), 0.0, length)).x


## Shortest distance (px) from [param point] to the polyline.
func distance_to(point: Vector2) -> float:
	var best: float = INF
	for i: int in range(1, points.size()):
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, points[i - 1], points[i])
		best = minf(best, closest.distance_to(point))
	return best


## Index of the segment holding [param distance] (clamped to the end segments).
func _segment_at(distance: float) -> int:
	var last: int = points.size() - 2
	if distance <= 0.0:
		return 0
	if distance >= length:
		return last
	var low: int = 0
	var high: int = last
	while low < high:
		var mid: int = (low + high + 1) >> 1
		if cumulative[mid] <= distance:
			low = mid
		else:
			high = mid - 1
	return low
