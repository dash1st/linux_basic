class_name FlowField
extends RefCounted
## 벽이 많은 층(회랑·동굴·섬)에서 적이 길을 찾게 하는 거리 지도 (0.19 Phase 2).
## 살아 있는 플레이어 칸들에서 동시에 퍼지는 너비 우선 탐색 → 칸마다 "가장 가까운 플레이어까지 걸음 수".
## 적은 자기 칸 둘레 8칸 중 더 가까운 칸 쪽으로 간다 (곧장 갈 수 있으면 곧장).

var dungeon: DungeonFloor
var w := 0
var h := 0
var t := 16.0
## 지나갈 수 있는 칸 (바닥·용암, 기둥·상자 칸은 제외)
var open := PackedByteArray()
var dist := PackedInt32Array()

const FAR := 1 << 20
const NB := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


func setup(d: DungeonFloor) -> void:
	dungeon = d
	w = d.tiles.x
	h = d.tiles.y
	t = float(d.config.tile_size)
	open.resize(w * h)
	for i in w * h:
		var c := d.grid[i]
		open[i] = 1 if c == FloorLayout.FLOOR or c == FloorLayout.LAVA else 0
	for o in d.obstacles:
		var a := Vector2i(o.position / t)
		var b := Vector2i((o.end - Vector2.ONE) / t)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				if x >= 0 and y >= 0 and x < w and y < h:
					open[y * w + x] = 0
	dist.resize(w * h)
	dist.fill(FAR)


func update(points: Array) -> void:
	dist.fill(FAR)
	var q := PackedInt32Array()
	q.resize(w * h)
	var head := 0
	var tail := 0
	for p: Vector2 in points:
		var x := clampi(int(p.x / t), 0, w - 1)
		var y := clampi(int(p.y / t), 0, h - 1)
		var i := y * w + x
		if dist[i] != 0:
			dist[i] = 0
			q[tail] = i
			tail += 1
	while head < tail:
		var i := q[head]
		head += 1
		var nd := dist[i] + 1
		var x := i % w
		if x + 1 < w and open[i + 1] == 1 and dist[i + 1] > nd:
			dist[i + 1] = nd
			q[tail] = i + 1
			tail += 1
		if x > 0 and open[i - 1] == 1 and dist[i - 1] > nd:
			dist[i - 1] = nd
			q[tail] = i - 1
			tail += 1
		if i + w < w * h and open[i + w] == 1 and dist[i + w] > nd:
			dist[i + w] = nd
			q[tail] = i + w
			tail += 1
		if i - w >= 0 and open[i - w] == 1 and dist[i - w] > nd:
			dist[i - w] = nd
			q[tail] = i - w
			tail += 1


## p에서 가장 가까운 플레이어 쪽 방향 (모르면 ZERO)
func dir_at(p: Vector2) -> Vector2:
	var x := int(p.x / t)
	var y := int(p.y / t)
	if x < 0 or y < 0 or x >= w or y >= h:
		return Vector2.ZERO
	var here := dist[y * w + x]
	var best := here
	var bd := Vector2i.ZERO
	for d: Vector2i in NB:
		var nx := x + d.x
		var ny := y + d.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h:
			continue
		if d.x != 0 and d.y != 0 and (open[y * w + nx] == 0 or open[ny * w + x] == 0):
			continue  # 모서리를 깎아 지나가지 않게
		var v := dist[ny * w + nx]
		if v < best:
			best = v
			bd = d
	if bd == Vector2i.ZERO:
		return Vector2.ZERO
	# 칸 가운데를 향해 (벽 모서리에 걸리지 않게)
	var goal := (Vector2(x + bd.x, y + bd.y) + Vector2(0.5, 0.5)) * t
	return (goal - p).normalized()


## a에서 b까지 곧게 가도 벽·장애물에 안 막히나 (12px마다, 최대 24번 살핌 — 그보다 멀면 길 따르기)
func clear_line(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := int(d / 12.0)
	if n > 24:
		return false
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / (n + 1))
		var x := int(p.x / t)
		var y := int(p.y / t)
		if x < 0 or y < 0 or x >= w or y >= h or open[y * w + x] == 0:
			return false
	return true
