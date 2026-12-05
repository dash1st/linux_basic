class_name DungeonFloor
extends Node2D
## 던전 한 층: 바닥·외벽(그리기) + 기둥·상자·벽 장식(노드). 시드로 결정적으로 생성.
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


func setup(cfg: GameConfig, sort_parent: Node2D, seed_value: int = -1) -> void:
	config = cfg
	_sort_parent = sort_parent
	_sheet = SpriteAtlas.sheet()
	var rng := RandomNumberGenerator.new()
	seed_used = cfg.arena_seed if seed_value < 0 else seed_value
	rng.seed = seed_used
	_roll_floor(rng)
	_roll_wall_decor(rng)
	_build_walls()
	_build_obstacles(rng, sort_parent)
	_build_lights(rng)
	queue_redraw()


## 다른 시드로 층을 새로 만든다 (다음 층). 벽·장애물·조명·장식 모두 교체
func rebuild(seed_value: int) -> void:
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
	setup(config, _sort_parent, seed_value)


## 바닥 영역 (월드 좌표)
func floor_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(config.arena_tiles * config.tile_size))


func center() -> Vector2:
	return floor_rect().get_center()


## 장애물(기둥·상자) 위이거나 바닥 밖이면 true
func is_blocked(p: Vector2, margin: float = 6.0) -> bool:
	if not floor_rect().has_point(p):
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
		if not _fountain_cols.is_empty():
			queue_redraw()


# --- 생성 ---

func _roll_floor(rng: RandomNumberGenerator) -> void:
	var total := 0
	for k in FLOOR_WEIGHTS:
		total += FLOOR_WEIGHTS[k]
	var n := config.arena_tiles.x * config.arena_tiles.y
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
	while x < config.arena_tiles.x - 3:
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


func _build_obstacles(rng: RandomNumberGenerator, sort_parent: Node2D) -> void:
	var t := config.tile_size
	var body := StaticBody2D.new()
	body.name = "Obstacles"
	add_child(body)
	var safe := Rect2(center() - Vector2(64, 64), Vector2(128, 128))  # 시작 지점은 비움
	var plan := [["column", config.pillar_count], ["crate", config.crate_count]]
	for item: Array in plan:
		var placed := 0
		var tries := 0
		while placed < item[1] and tries < 800:
			tries += 1
			var cell := Vector2i(rng.randi_range(1, config.arena_tiles.x - 2), rng.randi_range(2, config.arena_tiles.y - 2))
			var foot := Rect2(Vector2(cell * t), Vector2(t, t))
			var gap := t * (3 if item[0] == "column" else 1)
			if foot.intersects(safe) or _overlaps(foot.grow(gap)):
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
	for x: int in _wall_decor:
		var kind: String = _wall_decor[x]
		var col := Color("ffb46b")
		if kind == "fountain_blue":
			col = Color("6bb6ff")
		elif kind == "fountain_red":
			col = Color("ff6b5a")
		elif kind.begins_with("wall_hole"):
			continue
		var light := PointLight2D.new()
		light.texture = LightTex.radial()
		light.color = col
		light.energy = config.wall_light_energy * rng.randf_range(0.85, 1.1)
		light.texture_scale = config.wall_light_scale
		light.position = Vector2((x + 0.5) * t, 4)
		add_child(light)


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
	var w := config.arena_tiles.x
	var h := config.arena_tiles.y
	for y in h:
		for x in w:
			_tile(_floor_tiles[y * w + x], Vector2i(x, y))

	# 윗벽: y=-2 윗면, y=-1 앞면 (+ 장식)
	for x in range(-1, w + 1):
		_tile("wall_top_mid", Vector2i(x, -2))
		_tile("wall_mid", Vector2i(x, -1))
	for x: int in _wall_decor:
		var kind: String = _wall_decor[x]
		if kind.begins_with("fountain"):
			var c := "red" if kind == "fountain_red" else "blue"
			_tile("wall_fountain_top_1", Vector2i(x, -2))
			_tile("wall_fountain_mid_%s_anim_f%d" % [c, _anim_frame], Vector2i(x, -1))
			_tile("wall_fountain_basin_%s_anim_f%d" % [c, _anim_frame], Vector2i(x, 0))
		else:
			_tile(kind, Vector2i(x, -1))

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
