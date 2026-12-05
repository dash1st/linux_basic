class_name EnemyManager
extends Node
## 살아 있는 적 전체를 관리: 이동(추적 + 서로 밀어내기), 접촉 피해, 범위 검색.
## 적 노드는 y 정렬을 위해 actors 아래에 붙는다.

signal enemy_killed(enemy: Enemy)

const CELL := 32.0

var config: GameConfig
var player: Player
var actors: Node2D
var enemies: Array[Enemy] = []

var _grid := {}


func setup(cfg: GameConfig, p: Player, parent: Node2D) -> void:
	config = cfg
	player = p
	actors = parent


func spawn(def: EnemyDef, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.setup(def)
	e.position = pos
	e.died.connect(_on_died)
	actors.add_child(e)
	enemies.append(e)
	return e


func count() -> int:
	return enemies.size()


func _on_died(e: Enemy) -> void:
	enemies.erase(e)
	Fx.death_puff(actors, e.body_center())
	enemy_killed.emit(e)
	e.queue_free()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_rebuild_grid()
	var ppos := player.global_position
	var sep_r := config.enemy_separation
	for e in enemies:
		var to_player := ppos - e.global_position
		var desired := to_player.normalized() * e.def.speed
		# 주변 적과 겹치면 밀어낸다 (떼가 한 점에 뭉치지 않게)
		var push := Vector2.ZERO
		for other: Enemy in _neighbors(e.global_position):
			if other == e:
				continue
			var d := e.global_position - other.global_position
			var dist := d.length()
			if dist < sep_r and dist > 0.01:
				push += d / dist * (sep_r - dist) / sep_r
		desired += push * config.enemy_separation_force
		e.step(delta, desired)
		# 접촉 피해
		if to_player.length() < e.def.radius + config.player_radius + 2.0:
			player.hurt(e.def.damage, e.global_position)


func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func _rebuild_grid() -> void:
	_grid.clear()
	for e in enemies:
		var k := _key(e.global_position)
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append(e)


func _neighbors(p: Vector2) -> Array:
	var out := []
	var k := _key(p)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := k + Vector2i(dx, dy)
			if _grid.has(c):
				out.append_array(_grid[c])
	return out


# --- 무기용 검색 ---

## pos에서 가장 가까운 적 (max_dist 이내), 없으면 null
func nearest(pos: Vector2, max_dist: float = INF) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist * max_dist
	for e in enemies:
		var d := e.body_center().distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = e
	return best


## 원 안의 적들 (몸통 반경 포함)
func in_radius(pos: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		var rr := r + e.def.radius
		if e.body_center().distance_squared_to(pos) <= rr * rr:
			out.append(e)
	return out


## 부채꼴 안의 적들. dir 방향 기준 좌우 half_angle(라디안)
func in_arc(pos: Vector2, dir: Vector2, r: float, half_angle: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in in_radius(pos, r):
		var to := e.body_center() - pos
		if to.length() < 6.0 or absf(dir.angle_to(to)) <= half_angle:
			out.append(e)
	return out
