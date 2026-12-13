class_name FloorLayout
## 층 모양: 칸마다 바닥 / 벽 / 낭떠러지 / 용암. 시드로 결정적 (협동은 모두 같은 모양).
## 0.19.5 (사용자 피드백 "랜덤이되 서로 이어진 지도"): 틀만 넷이고 모양은 매번 새로 만든다.
##   hall    넓은 홀 — 트인 방 + 무너진 벽 조각 몇 개 (사방에서 적이 와 가장 어렵다 → 적 조금 덜)
##   rooms   미궁 방 — 크기가 제각각인 방 9~13개를 무작위로 놓고 통로로 잇는다 (최소 신장 트리 + 고리 2개)
##   cave    굽이 동굴 — 세포 자동자로 만든 굴, 맵이 훨씬 넓다(1.7배). 떨어진 굴은 구불구불한 굴길로 이음
##   islands 갈라진 다리 — 섬 여럿을 좁은 다리로 잇고 나머지는 낭떠러지 (적을 밀어 떨어뜨림)
## 모든 모양: 가운데(시작 자리)는 넓게 비우고, 떨어진 바닥 덩어리는 메우지 않고 길을 뚫어 잇는다
## (아주 작은 조각만 메움). 꾸불꾸불한 모양은 적이 오는 길이 좁아 쉬워서 적을 더 많이(SPAWN).

enum { FLOOR, WALL, PIT, LAVA }

const KINDS := ["hall", "rooms", "cave", "islands"]
const NAMES := {"hall": "넓은 홀", "rooms": "미궁 방", "cave": "굽이 동굴", "islands": "갈라진 다리", "arena": "보스방"}
## 기본 크기(설정의 arena_tiles)에 곱하는 배율
## arena = 보스방 (0.20.1): 문으로 들어가는 따로 된 방. 모서리를 깎은 팔각형, 벽·용암 없이 기둥 6개만 (DungeonFloor)
const SCALE := {"hall": 1.0, "rooms": 1.25, "cave": 1.7, "islands": 1.15, "arena": 0.5}
## 적 생성 배율 (홀은 사방에서 와 어려워 덜, 꾸불꾸불한 곳은 더)
const SPAWN := {"hall": 0.9, "rooms": 1.15, "cave": 1.3, "islands": 1.1, "arena": 1.0}
const SAFE := 7
## 이보다 작은 떨어진 바닥 조각은 잇지 않고 메움
const MIN_REGION := 14


static func size_for(kind: String, base: Vector2i) -> Vector2i:
	var k: float = SCALE.get(kind, 1.0)
	return Vector2i(roundi(base.x * k), roundi(base.y * k))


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
	if kind == "arena":
		_arena(g, w, h)
		return g
	match kind:
		"hall": _hall(g, w, h, rng)
		"rooms": _rooms(g, w, h, rng)
		"cave": _cave(g, w, h, rng)
		"islands": _islands(g, w, h, rng)
	_clear_center(g, w, h)
	_link(g, w, h, kind, rng)
	_lava(g, w, h, rng, 2 if kind == "hall" else maxi(3, w * h / 2600))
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


## 넓은 홀: 무너진 벽 조각·기둥 덩어리 몇 개 (가운데는 비움)
## 보스방: 네 모서리를 비스듬히 깎은 팔각형 (깎은 곳은 벽)
static func _arena(g: PackedByteArray, w: int, h: int) -> void:
	var cut := mini(w, h) / 4
	for y in h:
		for x in w:
			var dx := mini(x, w - 1 - x)
			var dy := mini(y, h - 1 - y)
			if dx + dy < cut:
				g[y * w + x] = WALL


static func _hall(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var c := Vector2(w / 2.0, h / 2.0)
	for i in rng.randi_range(2, 6):
		var p := Vector2(rng.randf_range(8, w - 12), rng.randf_range(8, h - 10))
		if p.distance_to(c) < SAFE + 10:
			continue
		if rng.randf() < 0.5:
			# 무너진 벽 한 줄 (가로 또는 세로), 가운데가 끊김
			var horiz := rng.randf() < 0.5
			var length := rng.randi_range(8, 16)
			var gap := rng.randi_range(2, length - 4)
			for k in length:
				if k >= gap and k < gap + 3:
					continue
				_put(g, w, h, int(p.x) + (k if horiz else 0), int(p.y) + (0 if horiz else k), WALL)
				_put(g, w, h, int(p.x) + (k if horiz else 1), int(p.y) + (1 if horiz else k), WALL)
		else:
			_disc(g, w, h, p, rng.randf_range(1.5, 3.0), WALL)


## 미궁 방: 제각각인 방을 무작위로 놓고 통로로 잇는다
static func _rooms(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	g.fill(WALL)
	var rooms: Array[Rect2i] = [Rect2i(w / 2 - 12, h / 2 - 9, 24, 18)]
	var want := rng.randi_range(9, 13)
	var tries := 0
	while rooms.size() < want and tries < 400:
		tries += 1
		var rw := rng.randi_range(11, 24)
		var rh := rng.randi_range(8, 17)
		var r := Rect2i(rng.randi_range(2, w - rw - 2), rng.randi_range(2, h - rh - 2), rw, rh)
		var ok := true
		for o in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
	for r in rooms:
		_rect(g, w, h, r, FLOOR)
		# 큰 방엔 기둥 덩어리 (엄폐물)
		if r.size.x >= 16 and r.size.y >= 12 and r != rooms[0] and rng.randf() < 0.6:
			_rect(g, w, h, Rect2i(r.get_center() - Vector2i(1, 1), Vector2i(2, 2)), WALL)
	# 통로: 가까운 방끼리 트리로 잇고 고리 2개 더 (막다른 길만 있지 않게)
	var linked := [0]
	var edges := []
	while linked.size() < rooms.size():
		var best := [-1, -1, INF]
		for i in linked:
			for j in rooms.size():
				if j in linked:
					continue
				var d := Vector2(rooms[i].get_center()).distance_to(Vector2(rooms[j].get_center()))
				if d < best[2]:
					best = [i, j, d]
		edges.append([best[0], best[1]])
		linked.append(best[1])
	for k in 2:
		var i := rng.randi() % rooms.size()
		var j := rng.randi() % rooms.size()
		if i != j:
			edges.append([i, j])
	for e in edges:
		_corridor(g, w, h, rooms[e[0]].get_center(), rooms[e[1]].get_center(), rng.randi_range(4, 6), rng.randf() < 0.5)


## ㄱ자 통로 (가로 먼저 / 세로 먼저)
static func _corridor(g: PackedByteArray, w: int, h: int, a: Vector2i, b: Vector2i, width: int, h_first: bool) -> void:
	var half := width / 2
	var corner := Vector2i(b.x, a.y) if h_first else Vector2i(a.x, b.y)
	for seg in [[a, corner], [corner, b]]:
		var p: Vector2i = seg[0]
		var q: Vector2i = seg[1]
		var r := Rect2i(Vector2i(mini(p.x, q.x) - half, mini(p.y, q.y) - half), Vector2i(absi(p.x - q.x) + width, absi(p.y - q.y) + width))
		_rect(g, w, h, r, FLOOR)


## 굽이 동굴: 세포 자동자 (무작위로 벽을 뿌리고 이웃 수로 다듬기 5번)
static func _cave(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	for y in h:
		for x in w:
			var edge := x < 2 or y < 2 or x >= w - 2 or y >= h - 2
			g[y * w + x] = WALL if edge or rng.randf() < 0.45 else FLOOR
	for pass_i in 5:
		var copy := g.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if (dx != 0 or dy != 0) and copy[(y + dy) * w + x + dx] == WALL:
							n += 1
				g[y * w + x] = WALL if n >= 5 else (FLOOR if n <= 3 else copy[y * w + x])
	# 가운데 시작 방 (조금 넓게)
	_disc(g, w, h, Vector2(w / 2.0, h / 2.0), SAFE + 3, FLOOR)


static func _islands(g: PackedByteArray, w: int, h: int, rng: RandomNumberGenerator) -> void:
	g.fill(PIT)
	var c := Vector2(w / 2.0, h / 2.0)
	var isl: Array[Vector2] = [c]
	var rads: Array[float] = [13.0]
	var tries := 0
	var want := clampi(roundi(9.0 * w * h / 7600.0), 9, 16)
	while isl.size() < want and tries < 400:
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


## 떨어진 바닥 덩어리를 가운데 덩어리와 잇는다 (메우지 않고 길을 뚫음).
## 섬은 다리, 동굴은 구불구불한 굴길, 나머지는 ㄱ자 통로
static func _link(g: PackedByteArray, w: int, h: int, kind: String, rng: RandomNumberGenerator) -> void:
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(-1)
	var regions: Array = []  # 덩어리마다 칸 번호들
	for i in g.size():
		if label[i] >= 0 or not (g[i] == FLOOR or g[i] == LAVA):
			continue
		var cells := PackedInt32Array()
		var stack := [i]
		label[i] = regions.size()
		while not stack.is_empty():
			var c: int = stack.pop_back()
			cells.append(c)
			var x := c % w
			var y := c / w
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] < 0 and (g[j] == FLOOR or g[j] == LAVA):
					label[j] = regions.size()
					stack.append(j)
		regions.append(cells)
	var main_id := label[(h / 2) * w + w / 2]
	if main_id < 0:
		return
	var main_cells: PackedInt32Array = regions[main_id]
	for r in regions.size():
		var cells: PackedInt32Array = regions[r]
		if r == main_id or cells.size() < MIN_REGION:
			continue
		# 가장 가까운 두 칸 (덩어리마다 몇 칸만 골라 견줌)
		var best := [Vector2.ZERO, Vector2.ZERO, INF]
		for s_i in mini(cells.size(), 40):
			var ca: int = cells[rng.randi() % cells.size()]
			var pa := Vector2(ca % w, ca / w)
			for t_i in mini(main_cells.size(), 160):
				var cb: int = main_cells[rng.randi() % main_cells.size()]
				var pb := Vector2(cb % w, cb / w)
				var d := pa.distance_squared_to(pb)
				if d < best[2]:
					best = [pa, pb, d]
		var a: Vector2 = best[0] + Vector2(0.5, 0.5)
		var b: Vector2 = best[1] + Vector2(0.5, 0.5)
		match kind:
			"islands": _bridge(g, w, h, a, b, 1.6)
			"cave": _tunnel(g, w, h, a, b, rng)
			_: _corridor(g, w, h, Vector2i(a), Vector2i(b), 3, rng.randf() < 0.5)


## 구불구불한 굴길: 대체로 목표 쪽으로, 가끔 옆으로 새며 뚫는다
static func _tunnel(g: PackedByteArray, w: int, h: int, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	var p := a
	var steps := 0
	while p.distance_to(b) > 1.5 and steps < 600:
		steps += 1
		var to := (b - p).normalized()
		var dir := to.rotated(rng.randf_range(-1.1, 1.1)) if rng.randf() < 0.35 else to
		p += dir
		p.x = clampf(p.x, 2.0, w - 3.0)
		p.y = clampf(p.y, 2.0, h - 3.0)
		_disc(g, w, h, p, rng.randf_range(1.4, 2.2), FLOOR)
	_disc(g, w, h, b, 1.8, FLOOR)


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
