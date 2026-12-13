class_name DungeonFloor
extends Node2D
## 던전 한 층: 바닥·외벽(그리기) + 기둥·상자·벽 장식(노드). 시드로 결정적으로 생성.
## 0.19: 층 모양(FloorLayout) — 칸마다 바닥/벽/낭떠러지/용암. 벽은 모두가, 낭떠러지는 플레이어만 막는다(적은 밀려 떨어짐).
## 좌표: (0,0)이 바닥 왼쪽 위 모서리. 외벽은 바닥 바깥.
## 그림: 0x72 DungeonTileset II (CC0), SpriteAtlas로 꺼냄.
##
## 깊이 정렬이 필요한 것(기둥·상자)은 setup()에 넘긴 y_sort 부모에 붙인다.

## 바닥 타일 가중치: 대부분 floor_1, 가끔 다른 무늬
const FLOOR_WEIGHTS := {
	"floor_1": 300, "floor_2": 5, "floor_3": 4, "floor_5": 3, "floor_6": 3,
	# floor_4·7·8은 검은 구멍 무늬라 너무 튀어서 뺐다
}
const BANNERS := ["wall_banner_red", "wall_banner_blue", "wall_banner_green", "wall_banner_yellow"]

var config: GameConfig
## 장애물 발판 사각형들 (월드 좌표, 충돌 판정과 같음)
var obstacles: Array[Rect2] = []

var _floor_tiles: PackedStringArray
## 윗벽 앞면 장식: x칸 -> 이름 (wall_mid 대신 그림)
var _wall_decor := {}
var _fountain_cols: Array[int] = []
var _anim_t := 0.0
var _anim_frame := 0
var _sheet: Texture2D
## actors(y 정렬) 쪽에 붙인 기둥·상자 그림 (층을 다시 만들 때 지운다)
var _props: Array[Node] = []
var _sort_parent: Node2D
var seed_used := 0
## 층 모양 (FloorLayout.KINDS)
var layout := "hall"
## 칸 → FloorLayout.FLOOR/WALL/PIT/LAVA
var grid := PackedByteArray()
var lava_cells: Array[Vector2i] = []
## 이 층 크기 (칸). 0.19.5: 모양마다 다름 — 동굴은 훨씬 넓게 (FloorLayout.size_for)
var tiles := Vector2i(100, 76)
var _anim: Node2D
var _map_tex: ImageTexture

## 낭떠러지 충돌 층 (플레이어만 부딪힘)
const LAYER_PIT := 1 << 1


func setup(cfg: GameConfig, sort_parent: Node2D, seed_value: int = -1, kind: String = "hall") -> void:
	config = cfg
	_sort_parent = sort_parent
	_sheet = SpriteAtlas.sheet()
	var rng := RandomNumberGenerator.new()
	seed_used = cfg.arena_seed if seed_value < 0 else seed_value
	rng.seed = seed_used
	layout = kind
	_map_tex = null
	tiles = FloorLayout.size_for(kind, cfg.arena_tiles)
	grid = FloorLayout.generate(kind, tiles.x, tiles.y, rng)
	lava_cells.clear()
	for i in grid.size():
		if grid[i] == FloorLayout.LAVA:
			lava_cells.append(Vector2i(i % tiles.x, i / tiles.x))
	_roll_floor(rng)
	_roll_wall_decor(rng)
	_build_walls()
	_build_obstacles(rng, sort_parent)
	_build_lights(rng)
	_anim = DungeonAnim.new()
	_anim.fl = self
	add_child(_anim)
	queue_redraw()


## 다른 시드로 층을 새로 만든다 (다음 층). 벽·장애물·조명·장식 모두 교체
func rebuild(seed_value: int, kind: String = "hall") -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	obstacles.clear()
	_wall_decor.clear()
	_fountain_cols.clear()
	setup(config, _sort_parent, seed_value, kind)


## 바닥 영역 (월드 좌표)
func floor_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(tiles * config.tile_size))


func center() -> Vector2:
	return floor_rect().get_center()


## 미니맵용 한 칸 = 한 픽셀 그림 (벽 회색·낭떠러지 검정·용암 주황, 바닥은 비움)
func map_texture() -> ImageTexture:
	if _map_tex == null:
		var w := tiles.x
		var img := Image.create(w, tiles.y, false, Image.FORMAT_RGBA8)
		for i in grid.size():
			var col := Color(0, 0, 0, 0)
			match grid[i]:
				FloorLayout.WALL: col = Color(0.42, 0.38, 0.36, 0.85)
				FloorLayout.PIT: col = Color(0, 0, 0, 0.9)
				FloorLayout.LAVA: col = Color(0.9, 0.35, 0.1, 0.9)
			img.set_pixel(i % w, i / w, col)
		_map_tex = ImageTexture.create_from_image(img)
	return _map_tex


## 칸 값 (바닥 밖은 벽)
func cell_at(p: Vector2) -> int:
	var t := float(config.tile_size)
	var x := int(floorf(p.x / t))
	var y := int(floorf(p.y / t))
	if x < 0 or y < 0 or x >= tiles.x or y >= tiles.y:
		return FloorLayout.WALL
	return grid[y * tiles.x + x]


func cell(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= tiles.x or c.y >= tiles.y:
		return FloorLayout.WALL
	return grid[c.y * tiles.x + c.x]


## 벽인가 (투사체용 — 낭떠러지·용암 위로는 날아간다)
func is_wall(p: Vector2) -> bool:
	if cell_at(p) == FloorLayout.WALL or not floor_rect().has_point(p):
		return true
	for o in obstacles:
		if o.has_point(p):
			return true
	return false


## 벽·낭떠러지·장애물(기둥·상자) 위이거나 바닥 밖이면 true (생성·순간이동 자리 고르기용)
func is_blocked(p: Vector2, margin: float = 6.0) -> bool:
	if not floor_rect().has_point(p):
		return true
	for d in [Vector2.ZERO, Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin), Vector2(0, -margin)]:
		var c := cell_at(p + d)
		if c == FloorLayout.WALL or c == FloorLayout.PIT:
			return true
	for o in obstacles:
		if o.grow(margin).has_point(p):
			return true
	return false


func _process(delta: float) -> void:
	_anim_t += delta
	if _anim_t >= 0.15:
		_anim_t = 0.0
		_anim_frame = (_anim_frame + 1) % 3
		if is_instance_valid(_anim):
			_anim.queue_redraw()


# --- 생성 ---

func _roll_floor(rng: RandomNumberGenerator) -> void:
	var total := 0
	for k in FLOOR_WEIGHTS:
		total += FLOOR_WEIGHTS[k]
	var n := tiles.x * tiles.y
	_floor_tiles.resize(n)
	for i in n:
		var r := rng.randi_range(1, total)
		for k: String in FLOOR_WEIGHTS:
			r -= FLOOR_WEIGHTS[k]
			if r <= 0:
				_floor_tiles[i] = k
				break


func _roll_wall_decor(rng: RandomNumberGenerator) -> void:
	var x := 3
	while x < tiles.x - 3:
		if grid[x] != FloorLayout.FLOOR:
			x += 1
			continue
		var roll := rng.randf()
		if roll < 0.12:
			_fountain_cols.append(x)
			_wall_decor[x] = "fountain_red" if rng.randf() < 0.5 else "fountain_blue"
			x += 6
		elif roll < 0.30:
			_wall_decor[x] = BANNERS[rng.randi_range(0, BANNERS.size() - 1)]
			x += 4
		elif roll < 0.36:
			_wall_decor[x] = "wall_hole_1" if rng.randf() < 0.5 else "wall_hole_2"
			x += 3
		elif roll < 0.40:
			_wall_decor[x] = "wall_goo"  # 0.20.2: 초록 진액이 흘러내리는 벽
			x += 3
		else:
			x += 1


func _build_walls() -> void:
	var r := floor_rect()
	var t := float(config.tile_size)
	var body := StaticBody2D.new()
	body.name = "Walls"
	add_child(body)
	# 윗벽은 앞면(1칸)까지 막는다 — 플레이어가 벽 그림 위로 올라가지 않게
	_add_box(body, Rect2(-t, -2 * t, r.size.x + 2 * t, 2 * t))
	_add_box(body, Rect2(-t, r.size.y, r.size.x + 2 * t, t))
	_add_box(body, Rect2(-t, 0, t, r.size.y))
	_add_box(body, Rect2(r.size.x, 0, t, r.size.y))
	# 안쪽 벽 (가로로 이어진 칸끼리 한 상자)
	_add_runs(body, FloorLayout.WALL)
	var pits := StaticBody2D.new()
	pits.name = "Pits"
	pits.collision_layer = LAYER_PIT
	pits.collision_mask = 0
	add_child(pits)
	_add_runs(pits, FloorLayout.PIT)


func _add_runs(body: StaticBody2D, v: int) -> void:
	var t := float(config.tile_size)
	var w := tiles.x
	for y in tiles.y:
		var x := 0
		while x < w:
			if grid[y * w + x] != v:
				x += 1
				continue
			var x0 := x
			while x < w and grid[y * w + x] == v:
				x += 1
			_add_box(body, Rect2(x0 * t, y * t, (x - x0) * t, t))


func _build_obstacles(rng: RandomNumberGenerator, sort_parent: Node2D) -> void:
	var t := config.tile_size
	var body := StaticBody2D.new()
	body.name = "Obstacles"
	add_child(body)
	if layout == "arena":
		# 보스방: 가운데를 둘러싼 기둥 6개 (잿빛 군주의 해일을 피할 곳). 상자 없음
		var mid := Vector2i(tiles.x / 2, tiles.y / 2)
		for off in [Vector2i(-8, -5), Vector2i(8, -5), Vector2i(-8, 5), Vector2i(8, 5), Vector2i(-14, 0), Vector2i(14, 0)]:
			var foot := Rect2(Vector2((mid + off) * t), Vector2(t, t))
			obstacles.append(foot)
			_add_box(body, foot)
			var prop := _make_prop("column", foot)
			sort_parent.add_child(prop)
			_props.append(prop)
		return
	var safe := Rect2(center() - Vector2(64, 64), Vector2(128, 128))  # 시작 지점은 비움
	var area := 0
	for c in grid:
		if c == FloorLayout.FLOOR:
			area += 1
	var k := area / 4800.0  # 예전 80x60 방 기준 개수를 바닥 넓이에 맞춘다
	if layout != "hall":
		k *= 0.5  # 벽이 많은 모양은 장애물을 덜
	var plan := [["column", roundi(config.pillar_count * k)], ["crate", roundi(config.crate_count * k)]]
	for item: Array in plan:
		var placed := 0
		var tries := 0
		while placed < item[1] and tries < 800:
			tries += 1
			var cell := Vector2i(rng.randi_range(1, tiles.x - 2), rng.randi_range(2, tiles.y - 2))
			var foot := Rect2(Vector2(cell * t), Vector2(t, t))
			var gap := t * (3 if item[0] == "column" else 1)
			if foot.intersects(safe) or _overlaps(foot.grow(gap)) or not _clear_around(cell, 1):
				continue
			obstacles.append(foot)
			_add_box(body, foot)
			var prop := _make_prop(item[0], foot)
			sort_parent.add_child(prop)
			_props.append(prop)
			placed += 1


## 발판(foot) 아래쪽 가운데가 노드 원점 → y 정렬이 발 기준으로 맞는다.
## 기둥·상자 그림에는 바닥 그림자가 이미 들어 있어 따로 그리지 않는다.
func _make_prop(kind: String, foot: Rect2) -> Node2D:
	var root := Node2D.new()
	root.name = kind.capitalize()
	root.position = Vector2(foot.get_center().x, foot.end.y)
	var s := Sprite2D.new()
	s.texture = SpriteAtlas.texture(kind)
	s.centered = false
	var size := SpriteAtlas.region(kind).size
	s.position = Vector2(-size.x / 2.0, -size.y)
	root.add_child(s)
	return root


func _build_lights(rng: RandomNumberGenerator) -> void:
	var t := float(config.tile_size)
	var lit := {}
	for c in lava_cells:
		var b := Vector2i(c.x / 5, c.y / 4)
		if lit.has(b):
			continue
		lit[b] = true
		var ll := PointLight2D.new()
		ll.texture = LightTex.radial()
		ll.color = Color("ff7a30")
		ll.energy = config.wall_light_energy * 0.8
		ll.texture_scale = config.wall_light_scale * 0.7
		ll.position = (Vector2(c) + Vector2(1, 1)) * t
		add_child(ll)
	for x: int in _wall_decor:
		var kind: String = _wall_decor[x]
		var col := Color("ffb46b")
		if kind == "fountain_blue":
			col = Color("6bb6ff")
		elif kind == "fountain_red":
			col = Color("ff6b5a")
		elif kind.begins_with("wall_hole"):
			continue
		elif kind == "wall_goo":
			col = Color("7aff6a")
		var light := PointLight2D.new()
		light.texture = LightTex.radial()
		light.color = col
		light.energy = config.wall_light_energy * rng.randf_range(0.85, 1.1)
		light.texture_scale = config.wall_light_scale
		light.position = Vector2((x + 0.5) * t, 4)
		add_child(light)


## 칸 둘레 r칸이 모두 바닥인가
func _clear_around(c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if cell(c + Vector2i(dx, dy)) != FloorLayout.FLOOR:
				return false
	return true


func _overlaps(rect: Rect2) -> bool:
	for p in obstacles:
		if p.intersects(rect):
			return true
	return false


func _add_box(body: StaticBody2D, rect: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.get_center()
	body.add_child(col)


static var _shadow_tex: Texture2D
static func _shadow_texture() -> Texture2D:
	if _shadow_tex == null:
		var img := Image.create(12, 5, false, Image.FORMAT_RGBA8)
		for y in 5:
			for x in 12:
				var d := pow((x - 5.5) / 6.0, 2) + pow((y - 2.0) / 2.5, 2)
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if d <= 1.0 else 0.0))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


# --- 그리기 ---

func _tile(name: String, cell: Vector2i) -> void:
	var r := SpriteAtlas.region(name)
	var t := config.tile_size
	# 16보다 큰 타일은 아래 기준으로 맞춘다
	var pos := Vector2(cell.x * t, (cell.y + 1) * t - r.size.y)
	draw_texture_rect_region(_sheet, Rect2(pos, r.size), r)


func _draw() -> void:
	if config == null:
		return
	var w := tiles.x
	var h := tiles.y
	var t := float(config.tile_size)
	for y in h:
		for x in w:
			match grid[y * w + x]:
				FloorLayout.WALL:
					var below := cell(Vector2i(x, y + 1))
					_tile("wall_mid" if below != FloorLayout.WALL and y + 1 < h else "wall_top_mid", Vector2i(x, y))
				FloorLayout.PIT:
					var rr := Rect2(x * t, y * t, t, t)
					draw_rect(rr, Color(0.015, 0.012, 0.03))
					if cell(Vector2i(x, y - 1)) == FloorLayout.FLOOR or cell(Vector2i(x, y - 1)) == FloorLayout.LAVA:
						# 위쪽 바닥의 낭떠러지 면
						draw_rect(Rect2(rr.position, Vector2(t, 5)), Color(0.22, 0.18, 0.2))
						draw_rect(Rect2(rr.position + Vector2(0, 5), Vector2(t, 3)), Color(0.1, 0.08, 0.1))
				_:
					_tile(_floor_tiles[y * w + x], Vector2i(x, y))

	# 윗벽: y=-2 윗면, y=-1 앞면 (+ 장식)
	for x in range(-1, w + 1):
		_tile("wall_top_mid", Vector2i(x, -2))
		_tile("wall_mid", Vector2i(x, -1))
	for x: int in _wall_decor:
		var kind: String = _wall_decor[x]
		if not kind.begins_with("fountain"):
			_tile(kind, Vector2i(x, -1))
		if kind == "wall_goo":
			_tile("wall_goo_base", Vector2i(x, 0))

	# 옆벽 (위에서 본 벽 가장자리)
	for y in range(-1, h):
		_tile("wall_edge_mid_left", Vector2i(-1, y))
		_tile("wall_edge_mid_right", Vector2i(w, y))
	_tile("wall_edge_top_left", Vector2i(-1, -2))
	_tile("wall_edge_top_right", Vector2i(w, -2))

	# 아랫벽: 윗면만 보인다
	for x in range(0, w):
		_tile("wall_top_mid", Vector2i(x, h))
	_tile("wall_edge_bottom_left", Vector2i(-1, h))
	_tile("wall_edge_bottom_right", Vector2i(w, h))


## 움직이는 것만 따로 다시 그린다 (분수·용암) — 바닥 전체를 0.15초마다 다시 그리지 않게
class DungeonAnim extends Node2D:
	var fl: DungeonFloor

	func _draw() -> void:
		var f := fl
		for x: int in f._wall_decor:
			var kind: String = f._wall_decor[x]
			if kind.begins_with("fountain"):
				var c := "red" if kind == "fountain_red" else "blue"
				f._tile_on(self, "wall_fountain_top_%d" % (1 + x % 3), Vector2i(x, -2))  # 0.20.3: 위 장식 3가지
				f._tile_on(self, "wall_fountain_mid_%s_anim_f%d" % [c, f._anim_frame], Vector2i(x, -1))
				f._tile_on(self, "wall_fountain_basin_%s_anim_f%d" % [c, f._anim_frame], Vector2i(x, 0))
		var t := float(f.config.tile_size)
		var ph := f._anim_frame
		for c in f.lava_cells:
			var r := Rect2(Vector2(c) * t, Vector2(t, t))
			draw_rect(r, Color(0.75, 0.18, 0.05))
			var k := (c.x * 7 + c.y * 13 + ph) % 3
			draw_rect(Rect2(r.position + Vector2(2 + k * 3, 3 + (k * 5) % 8), Vector2(5, 3)), Color(1.0, 0.55, 0.12))
			draw_rect(Rect2(r.position + Vector2(9 - k * 2, 10 - k), Vector2(3, 2)), Color(1.0, 0.85, 0.35))
			if f.cell(c + Vector2i(0, -1)) != FloorLayout.LAVA:
				draw_rect(Rect2(r.position, Vector2(t, 2)), Color(0.35, 0.08, 0.04))


func _tile_on(ci: CanvasItem, name: String, c: Vector2i) -> void:
	var r := SpriteAtlas.region(name)
	var t := config.tile_size
	ci.draw_texture_rect_region(_sheet, Rect2(Vector2(c.x * t, (c.y + 1) * t - r.size.y), r.size), r)
