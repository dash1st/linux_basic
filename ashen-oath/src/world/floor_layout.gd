class_name FloorLayout
## 층 모양 (0.19 Phase 2): 칸마다 바닥 / 벽 / 낭떠러지 / 용암. 시드로 결정적 (협동은 모두 같은 모양).
##   hall    넓은 홀 — 지금까지의 네모난 방 (1층은 늘 이것). 용암 웅덩이 몇 개
##   cross   십자 회랑 — 가운데 방 + 십자 통로 + 네 모서리 방 + 둘레 통로. 좁은 길에서 적이 줄을 선다
##   cave    둥근 동굴 — 울퉁불퉁한 타원, 안쪽에 바위 덩어리
##   islands 갈라진 다리 — 섬 여러 개를 좁은 다리로 잇고 나머지는 낭떠러지 (적을 밀어 떨어뜨림)
## 가운데(시작 자리)는 늘 넓게 비우고, 가운데에서 못 가는 바닥은 벽(섬이면 낭떠러지)으로 메워 모든 바닥이 이어진다.

enum { FLOOR, WALL, PIT, LAVA }

const KINDS := ["hall", "cross", "cave", "islands"]
const NAMES := {"hall": "넓은 홀", "cross": "십자 회랑", "cave": "둥근 동굴", "islands": "갈라진 다리"}
const SAFE := 7


## n층의 모양 (1층은 홀, 그 뒤로는 시드로 섞되 바로 앞 층과는 다르게)
static func kind_for(n: int, seed_value: int) -> String:
	if n <= 1:
		return "hall"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	var prev := kind_for(n - 1, seed_value - 1000)
	var pool := KINDS.filter(func(k): return k != prev)
	return pool[rng.randi() % pool.size()]


static func generate(kind: String, w: int, h: int, rng: RandomNumberGenerator) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(w * h)
	g.fill(FLOOR)
	match kind:
		"cross": _cross(g, w, h, rng)
		"cave": _cave(g, w, h, rng)
		"islands": _islands(g, w, h, rng)
	_lava(g, w, h, rng, 2 if kind == "hall" else 3)
	_clear_center(g, w, h)
	_connect(g, w, h, PIT if kind == "islands" else WALL)
	return g


static func _put(g: PackedByteArray, w: int, h: int, x: int, y: int, v: int) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		g[y * w + x] = v


static func _rect(g: PackedByteArray, w: int, h: int, r: Rect2i, v: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_put(g, w, h, x, y, v)


static func _disc(g: PackedByteArray, w: int, h: int, c: Vector2, rad: float, v: int) -> void:
	for y in range(int(c.y - rad) - 1, int(c.y + rad) + 2):
		for x in range(int(c.x - rad) - 1, int(c.x + rad) + 2):
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= rad:
				_put(g, w, h, x, y, v)


static func _cross(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	g.fill(WALL)
	var cx := w / 2
	var cy := h / 2
	var cw := rng.randi_range(6, 8)
	_rect(g, w, h, Rect2i(0, cy - cw / 2, w, cw), FLOOR)  # 가로 통로
	_rect(g, w, h, Rect2i(cx - cw / 2, 0, cw, h), FLOOR)  # 세로 통로
	_rect(g, w, h, Rect2i(cx - 14, cy - 10, 28, 20), FLOOR)  # 가운데 방
	var ring := 5
	_rect(g, w, h, Rect2i(0, 0, w, ring), FLOOR)  # 둘레 통로
	_rect(g, w, h, Rect2i(0, h - ring, w, ring), FLOOR)
	_rect(g, w, h, Rect2i(0, 0, ring, h), FLOOR)
	_rect(g, w, h, Rect2i(w - ring, 0, ring, h), FLOOR)
	for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var rw := rng.randi_range(16, 22)
		var rh := rng.randi_range(12, 16)
		var x := 3 if corner.x == 0 else w - 3 - rw
		var y := 3 if corner.y == 0 else h - 3 - rh
		_rect(g, w, h, Rect2i(x, y, rw, rh), FLOOR)
		# 방 안 기둥 덩어리 (엄폐물)
		_rect(g, w, h, Rect2i(x + rw / 2 - 1, y + rh / 2 - 1, 2, 2), WALL)


static func _cave(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var c := Vector2(w / 2.0, h / 2.0)
	var rx := w / 2.0 - 2.0
	var ry := h / 2.0 - 2.0
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for y in h:
		for x in w:
			var d := Vector2((x + 0.5 - c.x) / rx, (y + 0.5 - c.y) / ry)
			var a := d.angle()
			var edge := 0.86 + 0.08 * sin(a * 3.0 + ph[0]) + 0.05 * sin(a * 5.0 + ph[1]) + 0.04 * sin(a * 9.0 + ph[2])
			if d.length() > edge:
				g[y * w + x] = WALL
	for i in rng.randi_range(9, 13):
		var p := Vector2(rng.randf_range(8, w - 8), rng.randf_range(8, h - 8))
		if p.distance_to(c) < SAFE + 6:
			continue
		_disc(g, w, h, p, rng.randf_range(1.5, 3.6), WALL)
		if rng.randf() < 0.5:
			_disc(g, w, h, p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), rng.randf_range(1.2, 2.4), WALL)
	# 거칠게 다듬기 (외톨이 칸 정리)
	for pass_i in 2:
		var copy := g.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if (dx != 0 or dy != 0) and copy[(y + dy) * w + x + dx] == WALL:
							n += 1
				if n >= 6:
					g[y * w + x] = WALL
				elif n <= 1:
					g[y * w + x] = FLOOR


static func _islands(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	g.fill(PIT)
	var c := Vector2(w / 2.0, h / 2.0)
	var isl: Array[Vector2] = [c]
	var rads: Array[float] = [13.0]
	var tries := 0
	while isl.size() < 9 and tries < 300:
		tries += 1
		var p := Vector2(rng.randf_range(10, w - 10), rng.randf_range(9, h - 9))
		var r := rng.randf_range(7.5, 11.0)
		var ok := true
		for i in isl.size():
			if p.distance_to(isl[i]) < r + rads[i] + 3.0:
				ok = false
				break
		if ok:
			isl.append(p)
			rads.append(r)
	for i in isl.size():
		_disc(g, w, h, isl[i], rads[i], FLOOR)
	# 다리: 가운데에서 시작해 가장 가까운 연결된 섬과 잇기 (트리)
	var linked := [0]
	while linked.size() < isl.size():
		var best := [-1, -1, INF]
		for a in linked:
			for b in isl.size():
				if b in linked:
					continue
				var d := isl[a].distance_to(isl[b])
				if d < best[2]:
					best = [a, b, d]
		_bridge(g, w, h, isl[best[0]], isl[best[1]], 2.0 if rng.randf() < 0.6 else 2.6)
		linked.append(best[1])
	# 고리 하나 더 (막다른 길만 있지 않게)
	if isl.size() > 3:
		_bridge(g, w, h, isl[1], isl[isl.size() - 1], 1.6)


static func _bridge(g: PackedByteArray, w: int, h: int, a: Vector2, b: Vector2, half: float) -> void:
	var steps := int(a.distance_to(b) * 2.0) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for y in range(int(p.y - half) - 1, int(p.y + half) + 2):
			for x in range(int(p.x - half) - 1, int(p.x + half) + 2):
				if absf(x + 0.5 - p.x) <= half and absf(y + 0.5 - p.y) <= half:
					_put(g, w, h, x, y, FLOOR)


## 용암 웅덩이: 바닥 위에만, 가운데에서 떨어진 곳에
static func _lava(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator, n: int) -> void:
	var c := Vector2(w / 2.0, h / 2.0)
	var placed := 0
	var tries := 0
	while placed < n and tries < 300:
		tries += 1
		var p := Vector2i(rng.randi_range(4, w - 8), rng.randi_range(4, h - 6))
		if Vector2(p).distance_to(c) < SAFE + 8:
			continue
		var sz := Vector2i(rng.randi_range(3, 5), rng.randi_range(2, 3))
		var ok := true
		for y in range(p.y - 1, p.y + sz.y + 1):
			for x in range(p.x - 1, p.x + sz.x + 1):
				if x < 0 or y < 0 or x >= w or y >= h or g[y * w + x] != FLOOR:
					ok = false
		if not ok:
			continue
		_rect(g, w, h, Rect2i(p, sz), LAVA)
		placed += 1


static func _clear_center(g: PackedByteArray, w: int, h: int) -> void:
	_disc(g, w, h, Vector2(w / 2.0, h / 2.0), SAFE, FLOOR)


## 가운데에서 걸어서 못 가는 바닥·용암은 fill로 메운다 (모든 바닥이 이어지게)
static func _connect(g: PackedByteArray, w: int, h: int, fill: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var start := (h / 2) * w + w / 2
	var stack := [start]
	seen[start] = 1
	while not stack.is_empty():
		var i: int = stack.pop_back()
		var x := i % w
		var y := i / w
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var j := ny * w + nx
			if seen[j] == 0 and (g[j] == FLOOR or g[j] == LAVA):
				seen[j] = 1
				stack.append(j)
	for i in g.size():
		if seen[i] == 0 and (g[i] == FLOOR or g[i] == LAVA):
			g[i] = fill
